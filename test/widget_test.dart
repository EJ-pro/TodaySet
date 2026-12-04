import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todayset/app.dart';
import 'package:todayset/core/widgets.dart';
import 'package:todayset/features/intro/intro_screen.dart';

void main() {
  Future<void> acceptHealthNotice(
    WidgetTester tester, {
    String label = 'I understand, continue',
  }) async {
    expect(find.text(label), findsOneWidget);
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  void phoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  testWidgets('skip setup, spin, and see the draw', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(const TodaySetApp(showIntro: false));
    await acceptHealthNotice(tester);
    expect(find.text('Where do you train?'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text("What's today's set?"), findsOneWidget);

    // The center tab button opens the Spin sheet.
    await tester.tap(find.byTooltip('Spin a workout'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Spin'));
    await tester.pumpAndSettle();
    // Let the slot roll finish.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Start workout'), findsOneWidget);
    expect(find.byIcon(Icons.lock_open), findsWidgets);
  });

  testWidgets('first-run steps go through to the home screen', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(const TodaySetApp(showIntro: false));
    await acceptHealthNotice(tester);
    await tester.tap(find.text('No equipment'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('How experienced are you?'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('lb'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('About you'), findsOneWidget);
    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();
    expect(find.text('Any injuries?'), findsOneWidget);
    await tester.tap(find.text('Knee'));
    await tester.tap(find.text('Start spinning'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Spin a workout'));
    await tester.pumpAndSettle();
    expect(find.text('Bodyweight · Beginner'), findsOneWidget);
  });

  testWidgets('Korean device shows Korean text', (tester) async {
    phoneSize(tester);
    tester.platformDispatcher.localeTestValue = const Locale('ko');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);

    await tester.pumpWidget(const TodaySetApp(showIntro: false));
    await tester.pumpAndSettle();
    expect(find.text('시작하기 전에'), findsOneWidget);
    await acceptHealthNotice(tester, label: '이해했어요, 계속하기');
    expect(find.text('어디서 운동하나요?'), findsOneWidget);

    await tester.tap(find.text('건너뛰기'));
    await tester.pumpAndSettle();
    expect(find.text('오늘은 뭐 할까요?'), findsOneWidget);
    await tester.tap(find.byTooltip('운동 뽑기'));
    await tester.pumpAndSettle();
    expect(find.text('헬스장 · 초급'), findsOneWidget);
  });

  testWidgets('intro shows the English tagline, then the app', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(const TodaySetApp());
    expect(find.text("Spin today's workout."), findsOneWidget);
    await tester.pump(IntroScreen.hold);
    await tester.pumpAndSettle();
    expect(find.text("Spin today's workout."), findsNothing);
    expect(find.text('Before you start'), findsOneWidget);
  });

  testWidgets('intro follows the device language (Korean)', (tester) async {
    phoneSize(tester);
    tester.platformDispatcher.localeTestValue = const Locale('ko');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    await tester.pumpWidget(const TodaySetApp());
    await tester.pump();
    expect(find.text('오늘 할 운동, 뽑아서 정해요.'), findsOneWidget);
    await tester.pump(IntroScreen.hold);
    await tester.pumpAndSettle();
    expect(find.text('시작하기 전에'), findsOneWidget);
  });
}
