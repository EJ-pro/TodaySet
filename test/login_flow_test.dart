import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todayset/app.dart';
import 'package:todayset/auth/auth_service.dart';
import 'package:todayset/auth/login_provider.dart';

void main() {
  void phoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  testWidgets('login comes after the health notice and before setup', (
    tester,
  ) async {
    phoneSize(tester);
    final auth = FakeAuthService();
    await tester.pumpWidget(TodaySetApp(showIntro: false, auth: auth));
    await tester.tap(find.text('I understand, continue'));
    await tester.pumpAndSettle();

    // Test locale is en_US on Android: Google first, Kakao behind "Other".
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with Kakao'), findsNothing);
    await tester.tap(find.text('Other ways to sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Continue with Kakao'), findsOneWidget);

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(auth.attempts, [LoginProvider.google]);
    expect(find.text('Where do you train?'), findsOneWidget);
  });

  testWidgets('signing out returns to the login screen', (tester) async {
    phoneSize(tester);
    final auth = FakeAuthService(user: const AuthUser(id: 'u1'));
    await tester.pumpWidget(TodaySetApp(showIntro: false, auth: auth));
    await tester.tap(find.text('I understand, continue'));
    await tester.pumpAndSettle();
    expect(find.text('Where do you train?'), findsOneWidget);

    await auth.signOut();
    await tester.pumpAndSettle();
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('without a server there is no login screen', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(const TodaySetApp(showIntro: false));
    await tester.tap(find.text('I understand, continue'));
    await tester.pumpAndSettle();
    expect(find.text('Where do you train?'), findsOneWidget);
  });
}
