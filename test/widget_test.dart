import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:car_care/models/user_model.dart';
import 'package:car_care/widgets/shared_widgets.dart';
import 'package:car_care/core/app_theme.dart';
import 'package:car_care/screens/auth/splash_screen.dart';

void main() {
  test('owner requesting mechanic is not approved', () {
    final user = UserModel.fromJson('a', {
      'role': 'owner',
      'requestedRole': 'mechanic',
    });
    expect(user.isMechanic, false);
    expect(user.mechanicPending, true);
  });
  test('approved mechanic has mechanic role', () {
    expect(UserModel.fromJson('b', {'role': 'mechanic'}).isMechanic, true);
  });
  test('incomplete profile does not grant mechanic access', () {
    final user = UserModel.fromJson('x', {'role': 'unknown'});
    expect(user.isMechanic, false);
    expect(user.uid, 'x');
  });
  test('email validation', () {
    expect(validateEmail('omar@example.com'), isNull);
    expect(validateEmail('not-an-email'), isNotNull);
    expect(validateEmail(''), isNotNull);
  });
  test('registration password validation and confirmation', () {
    expect(validatePassword('123', registering: true), isNotNull);
    expect(validatePassword('ValidPass123', registering: true), isNull);
    expect(validateConfirmation('wrong', 'ValidPass123'), isNotNull);
    expect(validateConfirmation('ValidPass123', 'ValidPass123'), isNull);
  });
  test('light and dark theme use matching brightness', () {
    expect(AppTheme.build(Brightness.light).brightness, Brightness.light);
    expect(AppTheme.build(Brightness.dark).brightness, Brightness.dark);
  });
  testWidgets('splash displays CarCare and progress', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    expect(find.text('CarCare'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
  testWidgets('empty panel renders a real message', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: EmptyPanel(message: 'No records yet')),
      ),
    );
    expect(find.text('No records yet'), findsOneWidget);
  });
  testWidgets('busy primary button cannot submit twice', (tester) async {
    var presses = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PrimaryButton(
            label: 'Save',
            busy: true,
            onPressed: () => presses++,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(FilledButton));
    expect(presses, 0);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
