import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:grouplingo/app.dart';
import 'package:grouplingo/core/services/translation_service.dart';
import 'package:grouplingo/features/translator/translator_providers.dart';

class _FakeTranslationService implements TranslationService {
  @override
  Future<TranslationResult> translate(TranslationRequest request) async {
    return const TranslationResult(
      translatedText: 'Hello',
      detectedLanguage: 'fr',
    );
  }
}

void main() {
  testWidgets('GroupLingo app shell renders', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          translationServiceProvider.overrideWithValue(
            _FakeTranslationService(),
          ),
        ],
        child: const GroupLingoApp(),
      ),
    );

    expect(find.text('Text Translator'), findsOneWidget);
    expect(find.text('Source language'), findsOneWidget);
    expect(find.text('Translate to'), findsOneWidget);
  });

  testWidgets('translator displays a backend result', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          translationServiceProvider.overrideWithValue(
            _FakeTranslationService(),
          ),
        ],
        child: const GroupLingoApp(),
      ),
    );

    await tester.enterText(
      find.byType(TextField),
      'Bonjour',
    );
    await tester.tap(find.text('Translate'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Hello'), findsOneWidget);
  });
}
