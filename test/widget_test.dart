import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormrent/main.dart';

void main() {
  testWidgets('login opens role-aware registration form', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.text('DormRent'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);

    await tester.tap(find.text('New to DormRent? Create an account'));
    await tester.pumpAndSettle();

    expect(find.text('Join DormRent'), findsOneWidget);
    expect(find.text('Student number'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('account-role')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Property Owner').last);
    await tester.pumpAndSettle();

    expect(find.text('Student number'), findsNothing);
  });
}
