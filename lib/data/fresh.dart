import 'dart:math';

/// Picks up to [n] items the learner has not seen yet from [items]. When every
/// item has been seen, the cycle starts again (reshuffled), so practice keeps
/// rotating instead of repeating the same questions.
///
/// Returns the picked items and whether the pool was exhausted (all seen).
(List<T>, bool) pickFresh<T>(List<T> items, List<String> seen, String Function(T) id, {int n = 1, Random? rnd}) {
  final r = rnd ?? Random();
  final seenSet = seen.toSet();
  final fresh = items.where((x) => !seenSet.contains(id(x))).toList()..shuffle(r);
  if (fresh.length >= n) return (fresh.take(n).toList(), false);
  // Not enough unseen items: use what is left, then the least recently seen.
  final order = {for (var i = 0; i < seen.length; i++) seen[i]: i};
  final old = items.where((x) => seenSet.contains(id(x))).toList()
    ..sort((a, b) => (order[id(a)] ?? 0).compareTo(order[id(b)] ?? 0));
  return ([...fresh, ...old].take(n).toList(), true);
}

/// Stable short id for a piece of text.
String textId(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
  }
  return h.toRadixString(36);
}
