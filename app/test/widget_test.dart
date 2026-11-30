import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:crm_app/screens/login.dart';

void main() {
  testWidgets('Login screen shows', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    expect(find.text('Gravity CRM'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
  });
}
