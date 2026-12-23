/// A whole number >= 0, whether it arrived as an int or as 3.0. Null for
/// anything else (text, null, NaN, fractions, negatives).
int? wholeCount(Object? value) {
  if (value is! num || !value.isFinite || value != value.truncate()) {
    return null;
  }
  final whole = value.toInt();
  return whole < 0 ? null : whole;
}

/// A place: a whole number >= 1.
int? wholePlace(Object? value) {
  final place = wholeCount(value);
  return place == null || place < 1 ? null : place;
}

/// Text that is not empty once trimmed.
String? filledText(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;
