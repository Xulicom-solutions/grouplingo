import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/languages.dart';
import '../../../core/services/translation_service.dart';
import 'translator_providers.dart';

class TextTranslatorScreen extends ConsumerStatefulWidget {
  const TextTranslatorScreen({super.key});

  @override
  ConsumerState<TextTranslatorScreen> createState() =>
      _TextTranslatorScreenState();
}

class _TextTranslatorScreenState
    extends ConsumerState<TextTranslatorScreen> {
  final TextEditingController _inputController = TextEditingController();

  String _sourceCode = 'auto';
  String _targetCode = 'en';
  String _detectedCode = '';
  String? _errorMessage;
  String? _translatedText;
  bool _isLoading = false;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  SupportedLanguage _languageFor(String code) {
    return supportedLanguages.firstWhere(
      (language) => language.code == code,
      orElse: () => supportedLanguages.first,
    );
  }

  Future<void> _prepareTranslation() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _errorMessage = 'Enter text to translate.';
        _translatedText = null;
        _detectedCode = '';
      });
      return;
    }

    if (_sourceCode != 'auto' && _sourceCode == _targetCode) {
      setState(() {
        _errorMessage = 'Choose a target language different from the source.';
        _translatedText = null;
      });
      return;
    }

    setState(() {
      _errorMessage = null;
      _translatedText = null;
      _isLoading = true;
      _detectedCode =
          _sourceCode == 'auto' ? detectLanguage(text) : _sourceCode;
    });

    try {
      final result =
          await ref.read(translationServiceProvider).translate(
                TranslationRequest(
                  text: text,
                  sourceLanguage: _sourceCode,
                  targetLanguage: _targetCode,
                ),
              );
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _translatedText = result.translatedText;
        _detectedCode = _sourceCode == 'auto'
            ? result.detectedLanguage
            : _sourceCode;
      });
    } on TranslationException catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = error.message;
        _translatedText = null;
      });
    }
  }

  Future<void> _copyResult() async {
    final text = _translatedText;
    if (text == null) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Translation copied')),
    );
  }

  Future<void> _shareResult() async {
    final text = _translatedText;
    if (text == null) return;
    await SharePlus.instance.share(ShareParams(text: text));
  }

  @override
  Widget build(BuildContext context) {
    final sourceLanguages =
        supportedLanguages.where((language) => language.code != 'auto').toList();
    final detectedName = _detectedCode.isEmpty
        ? null
        : _languageFor(_detectedCode).name;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Text Translator'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _sourceCode,
                        decoration: const InputDecoration(
                          labelText: 'Source language',
                          border: OutlineInputBorder(),
                        ),
                        items: supportedLanguages
                            .map(
                              (language) => DropdownMenuItem(
                                value: language.code,
                                child: Text(language.name),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _sourceCode = value);
                          }
                        },
                      ),
                      if (detectedName != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Detected: $detectedName',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: 16),
                      TextField(
                        controller: _inputController,
                        maxLines: 6,
                        minLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Paste or type a message',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) {
                          if (_errorMessage != null) {
                            setState(() => _errorMessage = null);
                          }
                        },
                      ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _errorMessage!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _targetCode,
                decoration: const InputDecoration(
                  labelText: 'Translate to',
                  border: OutlineInputBorder(),
                ),
                items: sourceLanguages
                    .map(
                      (language) => DropdownMenuItem(
                        value: language.code,
                        child: Text(language.name),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _targetCode = value);
                  }
                },
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _isLoading ? null : _prepareTranslation,
                icon: _isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.translate),
                label: Text(_isLoading ? 'Preparing...' : 'Translate'),
              ),
              if (_translatedText != null) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Translation',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(_translatedText!),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            TextButton.icon(
                              onPressed: _copyResult,
                              icon: const Icon(Icons.copy),
                              label: const Text('Copy'),
                            ),
                            const SizedBox(width: 8),
                            TextButton.icon(
                              onPressed: _shareResult,
                              icon: const Icon(Icons.share),
                              label: const Text('Share'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
