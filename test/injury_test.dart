import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:todayset/data/repository.dart';
import 'package:todayset/data/sample_exercises.dart';
import 'package:todayset/domain/draw_engine.dart';
import 'package:todayset/domain/injury.dart';
import 'package:todayset/domain/models.dart';
import 'package:todayset/state/app_state.dart';

void main() {
  const squat = Exercise(
    id: 'barbell-back-squat',
    name: 'Squat',
    part: BodyPart.legs,
    equipment: Equipment.barbell,
    pattern: 'squat',
    heavyLowerBack: true,
  );
  const pushUp = Exercise(
    id: 'push-ups',
    name: 'Push-up',
    part: BodyPart.chest,
    equipment: Equipment.bodyweight,
    pattern: 'horizontal-press',
  );
  const boxJump = Exercise(
    id: 'box-jump',
    name: 'Box Jump',
    part: BodyPart.legs,
    equipment: Equipment.bodyweight,
    pattern: 'misc-box-jump',
  );

  test('risks come from the pattern, the lower-back flag and the id', () {
    expect(injuryRisks(squat), {
      InjuryArea.knee,
      InjuryArea.hip,
      InjuryArea.lowerBack,
    });
    expect(injuryRisks(pushUp), {InjuryArea.shoulder, InjuryArea.wrist});
    expect(injuryRisks(boxJump), {InjuryArea.knee, InjuryArea.ankle});
  });

  test('free text finds areas in Korean and English', () {
    expect(areasInText('왼쪽 무릎 연골 수술'), {InjuryArea.knee});
    expect(areasInText('Lower back pain, sore wrist'), {
      InjuryArea.lowerBack,
      InjuryArea.wrist,
    });
    // 발목·손목 contain 목 but are not the neck.
    expect(areasInText('발목 염좌'), {InjuryArea.ankle});
    expect(areasInText('손목'), {InjuryArea.wrist});
    expect(areasInText('목 디스크'), {InjuryArea.neck, InjuryArea.lowerBack});
    expect(areasInText(''), isEmpty);
  });

  test('an injury keeps matching exercises out of draws', () {
    final state = AppState(engine: DrawEngine(kSampleExercises));
    expect(state.injuryBlocked, isEmpty);

    state.setInjuries({InjuryArea.knee}, '');
    final blocked = state.injuryBlocked;
    expect(blocked, isNotEmpty);
    for (final e in kSampleExercises.where((e) => blocked.contains(e.id))) {
      expect(injuryRisks(e), contains(InjuryArea.knee));
    }

    state.updateSettings(state.settings.copyWith(parts: {BodyPart.legs}));
    for (var seed = 0; seed < 20; seed++) {
      for (final e in state.draw(Random(seed))) {
        expect(injuryRisks(e).contains(InjuryArea.knee), isFalse, reason: e.id);
      }
    }
    for (final e in state.dailyDraw()) {
      expect(injuryRisks(e).contains(InjuryArea.knee), isFalse, reason: e.id);
    }

    // The free-text note counts too.
    state.setInjuries({}, '어깨 회전근개');
    expect(state.activeInjuries, {InjuryArea.shoulder});
  });

  test('weight log keeps one entry per day and restores', () async {
    final repo = MemoryRepository();
    final state = AppState(engine: DrawEngine(kSampleExercises), repository: repo);
    state.logWeight(80, at: DateTime(2026, 12, 1, 8));
    state.logWeight(79.5, at: DateTime(2026, 12, 1, 21));
    state.logWeight(79, at: DateTime(2026, 12, 3, 8));
    state.setProfile(heightCm: 178, birthYear: 1995, sex: Sex.male);
    state.setInjuries({InjuryArea.wrist}, 'left wrist');
    await state.flush();

    expect(state.weights.map((w) => w.kg), [79.5, 79]);
    expect(state.currentWeightKg, 79);

    final restored = AppState(
      engine: DrawEngine(kSampleExercises),
      repository: repo,
      stored: await repo.load(),
    );
    expect(restored.weights.map((w) => w.kg), [79.5, 79]);
    expect(restored.heightCm, 178);
    expect(restored.birthYear, 1995);
    expect(restored.sex, Sex.male);
    expect(restored.injuries, {InjuryArea.wrist});
    expect(restored.injuryNote, 'left wrist');

    restored.deleteWeight(restored.weights.first.id);
    await restored.flush();
    expect((await repo.load()).weights.single.weightKg, 79);
  });
}
