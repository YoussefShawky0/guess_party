import 'dart:math';

/// A random category out of [active] (not empty), other than [except] when
/// there is any other.
String pickSurpriseCategory(
  Iterable<String> active, {
  String? except,
  Random? random,
}) {
  final candidates = active.toSet().toList();
  if (candidates.length > 1) candidates.remove(except);
  return candidates[(random ?? Random()).nextInt(candidates.length)];
}
