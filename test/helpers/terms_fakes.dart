import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/terms_service.dart';

/// Who is signed in, changed by the test.
class FakeUsers implements CurrentUserSource {
  FakeUsers([this.id]);

  String? id;
  final _changes = StreamController<String?>.broadcast();

  @override
  String? get currentUserId => id;

  @override
  Stream<String?> get userIdChanges => _changes.stream;

  /// Changes the session and tells the listeners, like Supabase does.
  void signIn(String? userId) {
    id = userId;
    _changes.add(userId);
  }

  /// Changes the session without any event yet: the router can be asked
  /// before the stream delivers.
  void switchQuietly(String? userId) => id = userId;
}

/// A server that answers as the test says.
class FakeTermsRemote implements TermsRemote {
  FakeTermsRemote(this.users);

  final FakeUsers users;

  /// What `get_my_terms_version` returns.
  int version = 0;

  /// Thrown by both calls when set (missing function, no network).
  Object? failure;

  /// Holds the answer of `get_my_terms_version` until it completes.
  Completer<int>? hold;

  int fetches = 0;

  /// The account that was signed in at each `accept_terms` call.
  final accepts = <({String? user, int version})>[];

  @override
  Future<int> fetchVersion() async {
    fetches++;
    if (failure case final error?) throw error;
    return hold?.future ?? version;
  }

  @override
  Future<void> accept(int version) async {
    accepts.add((user: users.id, version: version));
    if (failure case final error?) throw error;
  }
}

/// The gate as a router test wants it: a status that the test moves.
class FakeTermsService extends ChangeNotifier implements TermsService {
  FakeTermsService(this._status);

  TermsStatus _status;
  int accepts = 0;

  @override
  TermsStatus get status => _status;

  set status(TermsStatus value) {
    _status = value;
    notifyListeners();
  }

  @override
  Future<void> accept() async {
    accepts++;
    status = TermsStatus.accepted;
  }
}
