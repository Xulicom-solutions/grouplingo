class SupportedLanguage {
  const SupportedLanguage({
    required this.code,
    required this.name,
  });

  final String code;
  final String name;
}

const List<SupportedLanguage> supportedLanguages = [
  SupportedLanguage(code: 'auto', name: 'Auto-detect'),
  SupportedLanguage(code: 'en', name: 'English'),
  SupportedLanguage(code: 'fr', name: 'French'),
  SupportedLanguage(code: 'ar', name: 'Arabic'),
  SupportedLanguage(code: 'dz', name: 'Algerian Arabic (Darja)'),
];

String detectLanguage(String text) {
  final normalized = text.toLowerCase();

  if (RegExp(r'[\u0600-\u06FF]').hasMatch(text)) {
    final darjaMarkers = RegExp(
      r'\b(?:rak|raki|wach|kifach|nshallah|labas|dir|diri|darna|bghit)\b',
    );
    if (darjaMarkers.hasMatch(normalized)) {
      return 'dz';
    }
    return 'ar';
  }

  final frenchMarkers = RegExp(
    r'\b(?:bonjour|merci|salut|comment|pourquoi|avec|dans|est|vous)\b',
  );
  if (frenchMarkers.hasMatch(normalized)) {
    return 'fr';
  }

  if (RegExp(r'[a-z]').hasMatch(normalized)) {
    return 'en';
  }

  return 'auto';
}
