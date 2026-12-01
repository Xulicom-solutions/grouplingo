import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:grouplingo/app.dart';

void main() {
  testWidgets('GroupLingo app shell renders', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: GroupLingoApp()),
    );

    expect(find.text('GroupLingo'), findsOneWidget);
  });
}
