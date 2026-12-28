import 'package:flutter/foundation.dart';

/// The oldest app version the server still lets play, per platform.
abstract interface class MinimumVersionRemote {
  /// The minimum for [platform] ('android' or 'ios'), such as "1.2.0".
  /// Anything but a text is a bad answer.
  Future<Object?> fetchMinimum(String platform);
}

/// Whether this install is too old to play. Notifies only when [updateRequired]
/// changes, so the router can re-check its redirect.
abstract interface class AppVersionService implements Listenable {
  /// False until a good answer says otherwise: the app never waits for it, and
  /// a failed, late or bad answer never closes the gate.
  bool get updateRequired;

  /// Asks again when the last good answer is missing or older than 30 minutes.
  void onResume();

  /// Asks the server again. Returns false when no good answer came back.
  /// Never throws.
  Future<bool> check();
}

final _version = RegExp(r'^(\d+)\.(\d+)\.(\d+)(-.+)?$');

/// The three numbers of "x.y.z" or "x.y.z-suffix", or null when unreadable.
List<int>? parseAppVersion(String text) {
  final match = _version.firstMatch(text.trim());
  if (match == null) return null;
  final numbers = [for (var i = 1; i <= 3; i++) int.tryParse(match[i]!)];
  return numbers.contains(null) ? null : numbers.cast<int>();
}

/// True only when both versions are readable and [installed] is lower.
bool isBelowMinimum(String installed, String minimum) {
  final have = parseAppVersion(installed);
  final need = parseAppVersion(minimum);
  if (have == null || need == null) return false;
  for (var i = 0; i < 3; i++) {
    if (have[i] != need[i]) return have[i] < need[i];
  }
  return false;
}
