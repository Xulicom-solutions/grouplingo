import 'package:material_ui/material_ui.dart';

class GroupLingoApp extends StatelessWidget {
  const GroupLingoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GroupLingo',
      debugShowCheckedModeBanner: false,
      home: const Scaffold(
        body: Center(
          child: Text('GroupLingo'),
        ),
      ),
    );
  }
}
