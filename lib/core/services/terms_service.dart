import 'package:flutter/foundation.dart';

/// The version of the player rules. Raise it when the rules change in a way
/// that everyone must accept again.
const currentTermsVersion = 1;

/// Where the player stands for the account signed in now (or for this phone
/// when nobody is signed in).
enum TermsStatus {
  /// The server is still being asked: the app waits on the splash.
  checking,

  /// The rules page must come first.
  needed,

  accepted,
}

/// The server side of the acceptance. Both calls may fail at any time: the
/// function can be missing, or there can be no network.
abstract interface class TermsRemote {
  /// The version this account accepted, 0 when none.
  Future<int> fetchVersion();

  /// Records the acceptance for the signed-in account.
  Future<void> accept(int version);
}

/// Who accepted which version of the rules, kept per account on this phone and
/// sent to the server when possible. Notifies when [status] changes, so the
/// router can re-check its redirect.
abstract interface class TermsService implements Listenable {
  /// Settled once per account, at app start or at sign-in. It only moves from
  /// [TermsStatus.checking] to a final answer, or to [TermsStatus.accepted]:
  /// a game in progress is never interrupted.
  TermsStatus get status;

  /// Saves the acceptance on the phone first, then tries the server. Never
  /// throws: a failed send is repeated later.
  Future<void> accept();
}
