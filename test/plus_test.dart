import 'package:flutter_test/flutter_test.dart';
import 'package:todayset/data/sample_exercises.dart';
import 'package:todayset/domain/draw_engine.dart';
import 'package:todayset/purchase/plus.dart';
import 'package:todayset/state/app_state.dart';

void main() {
  group('yearlySavingPercent', () {
    PlusOffer offer(PlusPlan p, double raw) =>
        PlusOffer(plan: p, price: '$raw', rawPrice: raw);

    test('rounds the saving down', () {
      expect(
        yearlySavingPercent({
          PlusPlan.monthly: offer(PlusPlan.monthly, 3900),
          PlusPlan.yearly: offer(PlusPlan.yearly, 29000),
        }),
        38, // 29000 / 46800 = 0.6196...
      );
    });

    test('null without both prices or without a saving', () {
      expect(
        yearlySavingPercent({PlusPlan.monthly: offer(PlusPlan.monthly, 3900)}),
        isNull,
      );
      expect(
        yearlySavingPercent({
          PlusPlan.monthly: offer(PlusPlan.monthly, 1000),
          PlusPlan.yearly: offer(PlusPlan.yearly, 12000),
        }),
        isNull,
      );
    });

    test('product ids round-trip', () {
      for (final p in PlusPlan.values) {
        expect(PlusPlan.fromProductId(p.productId), p);
      }
      expect(PlusPlan.fromProductId('other'), isNull);
    });
  });

  test('Plus lifts the respin limit without spending free respins', () {
    final state = AppState(engine: DrawEngine(kSampleExercises));
    for (var i = 0; i < AppState.freeRespins; i++) {
      expect(state.useRespin(), isTrue);
    }
    expect(state.respinsLeft, 0);
    expect(state.useRespin(), isFalse);

    state.setPlus(true);
    expect(state.respinsLeft, greaterThan(1000));
    expect(state.useRespin(), isTrue);

    state.setPlus(false);
    expect(state.respinsLeft, 0);
  });
}
