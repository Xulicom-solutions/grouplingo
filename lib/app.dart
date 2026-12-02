import 'package:material_ui/material_ui.dart';

import 'features/translator/text_translator_screen.dart';

class GroupLingoApp extends StatelessWidget {
  const GroupLingoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GroupLingo',
      debugShowCheckedModeBanner: false,
      home: const TextTranslatorScreen(),
    );
  }
}
