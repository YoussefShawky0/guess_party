import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:guess_party/core/services/app_version_service.dart';

/// A server that answers as the test says.
class FakeMinimumVersionRemote implements MinimumVersionRemote {
  /// What `get_minimum_app_version` returns.
  Object? answer = '0.0.0';

  /// Thrown when set (missing function, no network).
  Object? failure;

  /// Holds the answer until it completes.
  Completer<Object?>? hold;

  /// The platform of each call: the only thing the server is told.
  final platforms = <String>[];

  @override
  Future<Object?> fetchMinimum(String platform) async {
    platforms.add(platform);
    if (failure case final error?) throw error;
    return hold?.future ?? answer;
  }
}

/// The version gate as a router or page test wants it.
class FakeAppVersionService extends ChangeNotifier
    implements AppVersionService {
  FakeAppVersionService({bool required = false}) : _required = required;

  bool _required;
  int checks = 0;
  int resumes = 0;

  /// What the next [check] does: opens the gate when set, and answers so.
  bool? opensOnCheck;
  bool answers = true;

  @override
  bool get updateRequired => _required;

  set updateRequired(bool value) {
    if (value == _required) return;
    _required = value;
    notifyListeners();
  }

  @override
  Future<bool> check() async {
    checks++;
    if (opensOnCheck case final open?) updateRequired = !open;
    return answers;
  }

  @override
  void onResume() => resumes++;
}
