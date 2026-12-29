import 'dart:async';

import 'package:guess_party/core/error/app_error_code.dart';

const _scheme = 'io.supabase.guessparty';
const _host = 'login-callback';
// The mail service may add the slash.
const _paths = {'', '/'};

sealed class AuthLinkDecision {
  const AuthLinkDecision();
}

/// A one-time code to trade for a session on this phone.
class AcceptAuthCode extends AuthLinkDecision {
  const AcceptAuthCode(this.code);
  final String code;
}

class ShowAuthLinkError extends AuthLinkDecision {
  const ShowAuthLinkError();
}

class IgnoreAuthLink extends AuthLinkDecision {
  const IgnoreAuthLink();
}

/// Only the app's own callback address with a one-time code is accepted.
/// A link that already carries session tokens is never used: it could sign
/// the player in as someone else.
AuthLinkDecision decideAuthLink(Uri link) {
  if (link.scheme != _scheme ||
      link.host != _host ||
      !_paths.contains(link.path)) {
    return const IgnoreAuthLink();
  }
  try {
    final query = link.queryParameters;
    final fragment = Uri.splitQueryString(link.fragment);
    bool has(String key) => query.containsKey(key) || fragment.containsKey(key);

    if (has('access_token') || has('refresh_token')) {
      return const IgnoreAuthLink();
    }
    if (has('error') || has('error_code') || has('error_description')) {
      return const ShowAuthLinkError();
    }
    final code = query['code'];
    if (code != null && code.isNotEmpty) return AcceptAuthCode(code);
  } on FormatException {
    // Broken percent-encoding: not a link this app sent.
  }
  return const IgnoreAuthLink();
}

/// Listens to incoming links and trades accepted codes for a session.
/// The link itself is never logged or reported.
class AuthLinkHandler {
  AuthLinkHandler({
    required Stream<Uri> links,
    required Future<void> Function(String code) exchange,
    required void Function() onError,
  }) : _links = links,
       _exchange = exchange,
       _onError = onError;

  final Stream<Uri> _links;
  final Future<void> Function(String code) _exchange;
  final void Function() _onError;

  final _seenCodes = <String>{};
  StreamSubscription<Uri>? _subscription;

  void start() {
    _subscription ??= _links.listen(_handle, onError: (Object _) {});
  }

  Future<void> _handle(Uri link) async {
    switch (decideAuthLink(link)) {
      case IgnoreAuthLink():
        return;
      case ShowAuthLinkError():
        _onError();
      case AcceptAuthCode(:final code):
        // The system can deliver the same link twice; a code works once.
        if (!_seenCodes.add(code)) return;
        try {
          await _exchange(code);
        } catch (error) {
          // A code that never reached the server is still unused: the same
          // link may be tried again.
          if (appErrorCodeFrom(error) == AppErrorCode.network) {
            _seenCodes.remove(code);
          }
          _onError();
        }
    }
  }

  Future<void> close() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
