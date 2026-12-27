import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/terms_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the acceptance in [SharedPreferences] and sends it to the server.
///
/// Memory is the source of truth for this session, so a broken preferences
/// store only means the choice is not remembered after a restart.
///
/// Someone who agrees before any account exists leaves a pre-sign-in
/// acceptance. The next account that signs in on this phone takes it, once.
/// An account's acceptance is sent only while that account is signed in.
class StoredTermsService extends ChangeNotifier implements TermsService {
  StoredTermsService({
    required SharedPreferences? preferences,
    required CurrentUserSource users,
    required TermsRemote remote,
    this.askTimeout = const Duration(seconds: 3),
  }) : _preferences = preferences,
       _users = users,
       _remote = remote {
    _load();
    _changes = _users.userIdChanges.listen((id) {
      _sync();
      // Signing out is followed by the auth coordinator's own navigation, which
      // asks the router; waking it here could cover a screen for a frame.
      if (id != null) notifyListeners();
    });
    _sync();
  }

  static const _acceptedPrefix = 'terms.accepted.';
  static const _sentPrefix = 'terms.sent.';
  static const _preSignInKey = 'terms.pre_sign_in';

  /// How long an existing player waits on the splash for the server's answer.
  final Duration askTimeout;

  final SharedPreferences? _preferences;
  final CurrentUserSource _users;
  final TermsRemote _remote;
  late final StreamSubscription<String?> _changes;

  final _accepted = <String, int>{};
  final _sent = <String, int>{};
  final _sending = <String>{};
  int _preSignIn = 0;

  bool _synced = false;
  String? _user;
  TermsStatus _status = TermsStatus.checking;

  @override
  TermsStatus get status {
    // Sign-in can reach the router before the stream tells us: look now.
    _sync();
    return _status;
  }

  @override
  Future<void> accept() async {
    _sync();
    final id = _user;
    if (id == null) {
      _preSignIn = currentTermsVersion;
      _put(_preSignInKey, _preSignIn);
    } else {
      _accepted[id] = currentTermsVersion;
      _put('$_acceptedPrefix$id', currentTermsVersion);
    }
    _status = TermsStatus.accepted;
    notifyListeners();
    if (id != null) await _send(id);
  }

  /// Decides once per signed-in account, and once when nobody is.
  void _sync() {
    final id = _users.currentUserId;
    if (_synced && id == _user) return;
    _synced = true;
    _user = id;
    if (id == null) {
      // Whoever signs in next must have agreed first, so the name page never
      // meets an account that still has to be checked.
      _status = _preSignIn > 0 ? TermsStatus.accepted : TermsStatus.needed;
      return;
    }
    _takePreSignIn(id);
    if (_isCurrent(_accepted[id] ?? 0)) {
      _status = TermsStatus.accepted;
      unawaited(_send(id));
    } else {
      _status = TermsStatus.checking;
      unawaited(_ask(id));
    }
  }

  void _takePreSignIn(String id) {
    if (_preSignIn == 0) return;
    if ((_accepted[id] ?? 0) < _preSignIn) {
      _accepted[id] = _preSignIn;
      _put('$_acceptedPrefix$id', _preSignIn);
    }
    _preSignIn = 0;
    _remove(_preSignInKey);
  }

  /// A phone with no record for this account: the server may know it.
  Future<void> _ask(String id) async {
    var version = 0;
    try {
      version = await _remote.fetchVersion().timeout(askTimeout);
    } catch (_) {
      // No answer is the same as "not accepted": the rules page comes up.
    }
    if (_user != id || _status != TermsStatus.checking) return;
    if (_isCurrent(version)) {
      _accepted[id] = version;
      _sent[id] = version;
      _put('$_acceptedPrefix$id', version);
      _put('$_sentPrefix$id', version);
      _status = TermsStatus.accepted;
    } else {
      _status = TermsStatus.needed;
    }
    notifyListeners();
  }

  Future<void> _send(String id) async {
    final version = _accepted[id] ?? 0;
    if (version <= (_sent[id] ?? 0) || _sending.contains(id)) return;
    // The server records the acceptance for whoever is signed in.
    if (_users.currentUserId != id) return;
    _sending.add(id);
    try {
      await _remote.accept(version);
      _sent[id] = version;
      _put('$_sentPrefix$id', version);
    } catch (_) {
      // Missing function, server error or no network: sent again later.
    } finally {
      _sending.remove(id);
    }
  }

  bool _isCurrent(int version) => version >= currentTermsVersion;

  void _load() {
    try {
      final prefs = _preferences;
      if (prefs == null) return;
      for (final key in prefs.getKeys()) {
        if (key.startsWith(_acceptedPrefix)) {
          _accepted[key.substring(_acceptedPrefix.length)] =
              prefs.getInt(key) ?? 0;
        } else if (key.startsWith(_sentPrefix)) {
          _sent[key.substring(_sentPrefix.length)] = prefs.getInt(key) ?? 0;
        }
      }
      _preSignIn = prefs.getInt(_preSignInKey) ?? 0;
    } catch (_) {
      // Unreadable preferences count as no record.
    }
  }

  void _put(String key, int value) {
    final saved = _preferences?.setInt(key, value);
    if (saved != null) unawaited(saved.then<void>((_) {}, onError: (_) {}));
  }

  void _remove(String key) {
    final removed = _preferences?.remove(key);
    if (removed != null) {
      unawaited(removed.then<void>((_) {}, onError: (_) {}));
    }
  }

  @override
  void dispose() {
    unawaited(_changes.cancel());
    super.dispose();
  }
}
