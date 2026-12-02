import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:grouplingo/core/services/backend_translation_service.dart';
import 'package:grouplingo/core/services/translation_service.dart';

void main() {
  test('backend translation service parses a successful response', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.headers['content-type'], 'application/json');
      expect(
        jsonDecode(request.body),
        {
          'text': 'Bonjour',
          'sourceLanguage': 'fr',
          'targetLanguage': 'en',
        },
      );

      return http.Response(
        jsonEncode({
          'translatedText': 'Hello',
          'detectedLanguage': 'fr',
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final service = BackendTranslationService(
      endpoint: 'https://api.example.com/translate',
      client: client,
    );

    final result = await service.translate(
      const TranslationRequest(
        text: 'Bonjour',
        sourceLanguage: 'fr',
        targetLanguage: 'en',
      ),
    );

    expect(result.translatedText, 'Hello');
    expect(result.detectedLanguage, 'fr');
  });

  test('backend translation service rejects HTTP without HTTPS', () async {
    final service = BackendTranslationService(
      endpoint: 'http://api.example.com/translate',
    );

    await expectLater(
      service.translate(
        const TranslationRequest(
          text: 'Hello',
          sourceLanguage: 'en',
          targetLanguage: 'fr',
        ),
      ),
      throwsA(
        isA<TranslationException>().having(
          (error) => error.message,
          'message',
          contains('HTTPS'),
        ),
      ),
    );
  });
}
