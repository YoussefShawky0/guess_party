import 'dart:convert';

import 'package:guess_party/features/stats/domain/badge_summary.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [BadgeSummaryStore] on `SharedPreferences`.
/// Every key includes the user id, so accounts never see each other's data.
class SharedPrefsBadgeSummaryStore implements BadgeSummaryStore {
  const SharedPrefsBadgeSummaryStore();

  static String summaryKey(String userId) => 'stats.summary.$userId';

  @override
  Future<BadgeSummary?> read(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(summaryKey(userId));
    if (raw == null) return null;
    try {
      return BadgeSummary.tryFromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String userId, BadgeSummary summary) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(summaryKey(userId), jsonEncode(summary.toJson()));
  }

  @override
  Future<void> clear(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(summaryKey(userId));
  }
}
