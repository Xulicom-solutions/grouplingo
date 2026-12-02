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

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const TranslationException(
          'The translation service returned an invalid response.',
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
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
