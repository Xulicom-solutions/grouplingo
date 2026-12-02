import 'dart:convert';

import 'package:http/http.dart' as http;

import 'translation_service.dart';

class BackendTranslationService implements TranslationService {
  BackendTranslationService({
    required this.endpoint,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String endpoint;
  final http.Client _client;

  static const String configuredEndpoint =
      String.fromEnvironment('TRANSLATION_API_URL');

  factory BackendTranslationService.fromEnvironment() {
    return BackendTranslationService(endpoint: configuredEndpoint);
  }

  @override
  Future<TranslationResult> translate(TranslationRequest request) async {
    if (endpoint.isEmpty) {
      throw const TranslationException(
        'The secure translation backend is not configured. '
        'Set TRANSLATION_API_URL when starting the app.',
      );
    }

    final uri = Uri.tryParse(endpoint);
    if (uri == null || !uri.hasScheme || uri.scheme != 'https') {
      throw const TranslationException(
        'The translation backend URL must use HTTPS.',
      );
    }

    try {
      final response = await _client
          .post(
            uri,
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'text': request.text,
              'sourceLanguage': request.sourceLanguage,
              'targetLanguage': request.targetLanguage,
            }),
          )
          .timeout(const Duration(seconds: 30));

      final isSuccess = response.statusCode >= 200 && response.statusCode < 300;
      final contentType = response.headers['content-type'] ?? 'unknown';
      final isJsonResponse =
          contentType.contains('application/json') ||
          contentType.contains('+json');

      if (!isSuccess && !isJsonResponse) {
        throw TranslationException(
          'The translation backend returned HTTP ${response.statusCode} '
          'with a non-JSON response ($contentType). Check that '
          'TRANSLATION_API_URL points to your deployed Vercel '
          '/api/translate endpoint.',
        );
      }

      Object? decoded;
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        if (!isSuccess) {
          throw TranslationException(
            'The translation backend returned HTTP ${response.statusCode} '
            'with a non-JSON response. Check that TRANSLATION_API_URL points '
            'to your deployed Vercel /api/translate endpoint.',
          );
        }
        throw TranslationException(
          'The translation endpoint returned HTTP ${response.statusCode} '
          'but not JSON ($contentType). Vercel may be serving a web page '
          'instead of the function. Set TRANSLATION_API_URL to the full '
          'deployed URL ending in /api/translate and confirm that '
          'api/translate.js is deployed.',
        );
      }

      if (decoded is! Map<String, dynamic>) {
        throw const TranslationException(
          'The translation service returned an invalid response.',
        );
      }

      if (!isSuccess) {
        final serverMessage =
            decoded['message']?.toString() ?? 'The translation request failed.';
        throw TranslationException(serverMessage);
      }

      final translatedText = decoded['translatedText']?.toString();
      if (translatedText == null || translatedText.isEmpty) {
        throw const TranslationException(
          'The translation service did not return translated text.',
        );
      }

      return TranslationResult(
        translatedText: translatedText,
        detectedLanguage:
            decoded['detectedLanguage']?.toString() ?? 'auto',
      );
    } on FormatException {
      throw const TranslationException(
        'The translation service returned invalid JSON.',
      );
    } on TranslationException {
      rethrow;
    } catch (_) {
      throw const TranslationException(
        'Could not reach the translation service. Check your connection.',
      );
    }
  }
}
