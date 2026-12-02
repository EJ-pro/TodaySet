import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:todayset/app.dart';

void main() {
  testWidgets('spin shows today\'s set', (tester) async {
    await tester.pumpWidget(const TodaySetApp());
    expect(find.text('TodaySet'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Spin'), 200);
    await tester.tap(find.text('Spin'));
    await tester.pumpAndSettle();
    // Let the slot roll finish.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text("Today's set"), findsOneWidget);
    expect(find.byType(ListTile), findsWidgets);
  });
}
