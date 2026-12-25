/// A whole number >= 0, whether it arrived as an int or as 3.0. Null for
/// anything else (text, null, NaN, fractions, negatives).
int? wholeCount(Object? value) {
  if (value is! num || !value.isFinite || value != value.truncate()) {
    return null;
  }
  final whole = value.toInt();
  return whole < 0 ? null : whole;
}
