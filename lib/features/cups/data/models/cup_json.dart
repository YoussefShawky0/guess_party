import 'package:guess_party/core/data/json_readers.dart';

export 'package:guess_party/core/data/json_readers.dart' show wholeCount;

/// A place: a whole number >= 1.
int? wholePlace(Object? value) {
  final place = wholeCount(value);
  return place == null || place < 1 ? null : place;
}

/// Text that is not empty once trimmed.
String? filledText(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;
