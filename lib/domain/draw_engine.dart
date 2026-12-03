import 'dart:math';

import 'models.dart';

/// Picks today's exercises. Looks random, but follows the rules in
/// docs/02 Dev/뽑기 엔진 명세.md so a draw is safe and makes sense.
class DrawEngine {
  DrawEngine(this.exercises);

  final List<Exercise> exercises;

  /// A part trained within this window is drawn less often.
  static const Duration recoveryWindow = Duration(hours: 48);
  static const double freshWeight = 4;
  static const double recoveringWeight = 1;

  Exercise? byId(String id) {
    for (final e in exercises) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// Exercises the settings allow, before any drawing.
  List<Exercise> eligible(
    DrawSettings settings, {
    Set<String> excluded = const {},
  }) {
    final parts = settings.allRandom ? BodyPart.values.toSet() : settings.parts;
    final allowed = settings.access.allowed;
    return exercises
        .where(
          (e) =>
              e.drawable &&
              !excluded.contains(e.id) &&
              parts.contains(e.part) &&
              allowed.contains(e.equipment) &&
              e.minLevel.index <= settings.level.index,
        )
        .toList();
  }

  /// Returns up to [DrawSettings.count] exercises, compounds first.
  /// [locked] exercises are always kept. May return fewer when the
  /// settings leave too few valid exercises.
  List<Exercise> draw(
    DrawSettings settings, {
    required Random random,
    List<Exercise> locked = const [],
    Map<BodyPart, DateTime> lastTrained = const {},
    Set<String> excluded = const {},
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    final pool = eligible(settings, excluded: excluded);
    final picked = <Exercise>[...locked];
    final usedPatterns = picked.map((e) => e.pattern).toSet();
    var heavyBack = picked.where((e) => e.heavyLowerBack).length;

    final partOrder = settings.parts.toList()..shuffle(random);
    var slot = 0;

    bool fits(Exercise e) =>
        !picked.contains(e) &&
        !usedPatterns.contains(e.pattern) &&
        !(e.heavyLowerBack && heavyBack >= 1);

    double partWeight(BodyPart part) {
      final last = lastTrained[part];
      if (last == null) return freshWeight;
      return clock.difference(last) < recoveryWindow
          ? recoveringWeight
          : freshWeight;
    }

    while (picked.length < settings.count) {
      final candidates = pool.where(fits).toList();
      if (candidates.isEmpty) break;

      List<Exercise> choices;
      if (settings.allRandom) {
        final parts = candidates.map((e) => e.part).toSet().toList();
        final part = _weighted(parts, partWeight, random);
        choices = candidates.where((e) => e.part == part).toList();
      } else {
        // Chosen parts take turns so the workout stays balanced.
        final part = partOrder[slot % partOrder.length];
        slot++;
        choices = candidates.where((e) => e.part == part).toList();
        if (choices.isEmpty) choices = candidates;
      }

      final next = choices[random.nextInt(choices.length)];
      picked.add(next);
      usedPatterns.add(next.pattern);
      if (next.heavyLowerBack) heavyBack++;
    }

    final compounds = picked.where((e) => e.compound);
    final others = picked.where((e) => !e.compound);
    return [...compounds, ...others];
  }

  /// Replacements for [current] inside [workout]: same body part, same
  /// equipment and level rules, no pattern used by the other exercises,
  /// and the lower-back limit still holds.
  List<Exercise> swapCandidates(
    Exercise current,
    List<Exercise> workout,
    DrawSettings settings, {
    required Random random,
    Set<String> excluded = const {},
    Set<String> skip = const {},
    int count = 3,
  }) {
    final others = workout.where((e) => e.id != current.id).toList();
    final usedPatterns = others.map((e) => e.pattern).toSet();
    final heavyBack = others.where((e) => e.heavyLowerBack).length;
    final base = settings.copyWith(parts: {current.part});
    final candidates =
        eligible(base, excluded: excluded)
            .where(
              (e) =>
                  e.id != current.id &&
                  !skip.contains(e.id) &&
                  !workout.contains(e) &&
                  !usedPatterns.contains(e.pattern) &&
                  !(e.heavyLowerBack && heavyBack >= 1),
            )
            .toList()
          ..shuffle(random);
    return candidates.take(count).toList();
  }

  /// Same number for everyone on the same calendar day.
  /// Used for the "today's common draw".
  static int dailySeed(DateTime day) =>
      day.year * 10000 + day.month * 100 + day.day;

  static T _weighted<T>(
    List<T> items,
    double Function(T) weight,
    Random random,
  ) {
    final total = items.fold<double>(0, (sum, item) => sum + weight(item));
    var roll = random.nextDouble() * total;
    for (final item in items) {
      roll -= weight(item);
      if (roll <= 0) return item;
    }
    return items.last;
  }
}
