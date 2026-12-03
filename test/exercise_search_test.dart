import 'package:flutter_test/flutter_test.dart';
import 'package:todayset/data/catalog.g.dart';
import 'package:todayset/data/sample_exercises.dart';
import 'package:todayset/domain/exercise_search.dart';
import 'package:todayset/domain/models.dart';

void main() {
  test('ignores case, spaces and hyphens', () {
    expect(normalizeForSearch('Pull-Up'), 'pullup');
    expect(normalizeForSearch('벤치 프레스'), '벤치프레스');
    final hits = searchExercises(kSampleExercises, query: 'pull up');
    expect(hits.first.id, 'pull_up');
  });

  test('finds by Korean name', () {
    final squat = kSampleExercises.firstWhere((e) => e.id == 'barbell_squat');
    expect(squat.nameKo, isNotEmpty);
    final hits = searchExercises(
      kSampleExercises,
      query: squat.nameKo.substring(0, 2),
    );
    expect(hits, contains(squat));
  });

  test('names starting with the query come first', () {
    expect(
      searchExercises(kSampleExercises, query: 'goblet').first.id,
      'goblet_squat',
    );
    final hits = searchExercises(kSampleExercises, query: 'squat');
    expect(
      hits.map((e) => e.id),
      containsAll(['squat', 'goblet_squat', 'barbell_squat']),
    );
    // Korean "스쿼트" starts the Korean name of the bodyweight squat.
    expect(searchExercises(kSampleExercises, query: '스쿼트').first.id, 'squat');
  });

  test('part filter and empty query keep catalog order', () {
    final legs = searchExercises(kSampleExercises, part: BodyPart.legs);
    expect(
      legs,
      kSampleExercises.where((e) => e.part == BodyPart.legs).toList(),
    );
  });

  test('no match gives an empty list', () {
    expect(searchExercises(kSampleExercises, query: 'zzzz'), isEmpty);
  });

  test('full catalog includes exercises that are not drawable', () {
    final cardio = searchExercises(kCatalog, part: BodyPart.cardio);
    expect(cardio, isNotEmpty);
    expect(cardio.any((e) => !e.drawable), isTrue);
  });
}
