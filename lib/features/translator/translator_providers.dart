import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/backend_translation_service.dart';
import '../../../core/services/translation_service.dart';

final translationServiceProvider = Provider<TranslationService>((ref) {
  return BackendTranslationService.fromEnvironment();
});
