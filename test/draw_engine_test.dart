import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:todayset/data/catalog.g.dart';
import 'package:todayset/data/sample_exercises.dart';
import 'package:todayset/domain/draw_engine.dart';
import 'package:todayset/domain/models.dart';

void main() {
  final engine = DrawEngine(kSampleExercises);
  const gymAdvanced = DrawSettings(
    count: 6,
    access: EquipmentAccess.gym,
    level: Level.advanced,
  );

  test('returns the requested count', () {
    final result = engine.draw(gymAdvanced, random: Random(1));
    expect(result.length, 6);
  });

  test('only uses equipment the user has', () {
    const s = DrawSettings(count: 5, access: EquipmentAccess.bodyweight);
    for (var seed = 0; seed < 100; seed++) {
      final result = engine.draw(s, random: Random(seed));
      expect(result.every((e) => e.equipment == Equipment.bodyweight), isTrue);
    }
  });

  test('beginners never get harder exercises', () {
    const s = DrawSettings(count: 6, level: Level.beginner);
    for (var seed = 0; seed < 100; seed++) {
      final result = engine.draw(s, random: Random(seed));
      expect(result.every((e) => e.minLevel == Level.beginner), isTrue);
    }
  });

  test(
    'no repeated movement pattern and at most one heavy lower-back lift',
    () {
      for (var seed = 0; seed < 200; seed++) {
        final result = engine.draw(gymAdvanced, random: Random(seed));
        final patterns = result.map((e) => e.pattern).toSet();
        expect(patterns.length, result.length);
        expect(
          result.where((e) => e.heavyLowerBack).length,
          lessThanOrEqualTo(1),
        );
      }
    },
  );

  test('compound lifts come first', () {
    for (var seed = 0; seed < 100; seed++) {
      final result = engine.draw(gymAdvanced, random: Random(seed));
      final firstIsolation = result.indexWhere((e) => !e.compound);
      if (firstIsolation == -1) continue;
      expect(result.skip(firstIsolation).every((e) => !e.compound), isTrue);
    }
  });

  test('chosen parts only', () {
    const s = DrawSettings(parts: {BodyPart.chest, BodyPart.arms}, count: 4);
    for (var seed = 0; seed < 100; seed++) {
      final result = engine.draw(s, random: Random(seed));
      expect(
        result.every(
          (e) => e.part == BodyPart.chest || e.part == BodyPart.arms,
        ),
        isTrue,
      );
    }
  });

  test('locked exercises are kept on respin', () {
    final first = engine.draw(gymAdvanced, random: Random(3));
    final keep = first.take(2).toList();
    final again = engine.draw(gymAdvanced, random: Random(99), locked: keep);
    expect(again.length, 6);
    for (final e in keep) {
      expect(again.contains(e), isTrue);
    }
  });

  test('a part trained in the last 48 hours comes up less often', () {
    final now = DateTime(2026, 12, 3, 12);
    final trained = {BodyPart.legs: now.subtract(const Duration(hours: 1))};
    const s = DrawSettings(
      count: 1,
      access: EquipmentAccess.gym,
      level: Level.advanced,
    );
    var legs = 0;
    var chest = 0;
    for (var seed = 0; seed < 600; seed++) {
      final part = engine
          .draw(s, random: Random(seed), lastTrained: trained, now: now)
          .single
          .part;
      if (part == BodyPart.legs) legs++;
      if (part == BodyPart.chest) chest++;
    }
    expect(legs, lessThan(chest));
  });

  test('hidden exercises never come up', () {
    final hidden = {'push_up', 'dumbbell_bench_press', 'barbell_bench_press'};
    const s = DrawSettings(
      parts: {BodyPart.chest},
      count: 3,
      level: Level.advanced,
    );
    for (var seed = 0; seed < 100; seed++) {
      final result = engine.draw(s, random: Random(seed), excluded: hidden);
      expect(result.any((e) => hidden.contains(e.id)), isFalse);
    }
  });

  test('swap candidates keep the part and the rules', () {
    for (var seed = 0; seed < 100; seed++) {
      final workout = engine.draw(gymAdvanced, random: Random(seed));
      final current = workout.first;
      final options = engine.swapCandidates(
        current,
        workout,
        gymAdvanced,
        random: Random(seed),
      );
      final others = workout.where((e) => e.id != current.id);
      for (final o in options) {
        expect(o.part, current.part);
        expect(workout.contains(o), isFalse);
        expect(others.any((e) => e.pattern == o.pattern), isFalse);
        if (o.heavyLowerBack) {
          expect(others.any((e) => e.heavyLowerBack), isFalse);
        }
      }
    }
  });

  test('workout title names up to two parts', () {
    final squat = engine.byId('barbell_squat')!;
    final bench = engine.byId('dumbbell_bench_press')!;
    final curl = engine.byId('dumbbell_bicep_curl')!;
    expect(workoutTitle([squat, bench]), 'Legs + Chest day');
    expect(workoutTitle([squat, bench, curl]), 'Full body day');
  });

  test('full catalog: unique ids, unclassified clips never drawn', () {
    expect(kCatalog.map((e) => e.id).toSet().length, kCatalog.length);
    final full = DrawEngine(kCatalog);
    const s = DrawSettings(count: 8, level: Level.advanced);
    for (var seed = 0; seed < 100; seed++) {
      final result = full.draw(s, random: Random(seed));
      expect(result.length, 8);
      expect(result.every((e) => e.drawable), isTrue);
    }
  });

  test('daily seed is the same all day', () {
    expect(
      DrawEngine.dailySeed(DateTime(2026, 12, 3, 1)),
      DrawEngine.dailySeed(DateTime(2026, 12, 3, 23)),
    );
  });
}
