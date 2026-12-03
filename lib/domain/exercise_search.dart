import 'models.dart';

final RegExp _separators = RegExp(r'[\s\-_()·,./]+');

/// Lowercase without spaces or punctuation, so "pull up", "Pull-Up" and
/// "pullup" all match, and "벤치 프레스" matches "벤치프레스".
String normalizeForSearch(String text) =>
    text.toLowerCase().replaceAll(_separators, '');

/// Exercises matching [query] (English or Korean name) and [part].
///
/// With a query: names starting with it first, then names containing it,
/// then drawable exercises before the rest. Without one: catalog order.
List<Exercise> searchExercises(
  Iterable<Exercise> all, {
  String query = '',
  BodyPart? part,
}) {
  final q = normalizeForSearch(query);
  final hits = <({Exercise e, int rank})>[];
  for (final e in all) {
    if (part != null && e.part != part) continue;
    if (q.isEmpty) {
      hits.add((e: e, rank: 0));
      continue;
    }
    final en = normalizeForSearch(e.name);
    final ko = normalizeForSearch(e.nameKo);
    final int rank;
    if (en.startsWith(q) || ko.startsWith(q)) {
      rank = 0;
    } else if (en.contains(q) || ko.contains(q)) {
      rank = 1;
    } else {
      continue;
    }
    hits.add((e: e, rank: rank * 2 + (e.drawable ? 0 : 1)));
  }
  if (q.isNotEmpty) {
    // List.sort is not stable; break ties by original position.
    final order = {for (var i = 0; i < hits.length; i++) hits[i].e.id: i};
    hits.sort((a, b) {
      final byRank = a.rank.compareTo(b.rank);
      return byRank != 0 ? byRank : order[a.e.id]!.compareTo(order[b.e.id]!);
    });
  }
  return [for (final h in hits) h.e];
}
