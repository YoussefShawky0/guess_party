/// Centralised route path constants.
/// Use [AppRoutes.xxx] constants for simple routes and the static builder
/// methods (e.g. [AppRoutes.roomGame]) wherever a roomId is required.
class AppRoutes {
  AppRoutes._();

  // ── Simple routes ────────────────────────────────────────────────────────
  static const String splash = '/';
  static const String auth = '/auth';
  static const String login = '/login';
  static const String resetPassword = '/reset-password';
  static const String terms = '/terms';
  static const String rules = '/rules';
  static const String updateRequired = '/update-required';
  static const String accountUpgrade = '/account-upgrade';
  static const String home = '/home';
  static const String profile = '/profile';
  static const String arena = '/arena';
  static const String settings = '/settings';
  static const String createRoom = '/create-room';
  static const String joinRoom = '/join-room';
  static const String stats = '/stats';
  static const String friends = '/friends';
  static const String store = '/store';
  static const String frames = '/frames';
  static const String appIcon = '/app-icon';
  static const String road = '/road';
  static const String season = '/season';
  static const String album = '/album';

  // ── Route templates (GoRouter path: definitions — keep :roomId syntax) ──
  static const String cupTemplate = '/cups/:cupId';
  static const String friendHistoryTemplate = '/friends/:userId/history';
  static const String friendAlbumTemplate = '/album/:userId';
  static const String roomWaitingTemplate = '/room/:roomId/waiting';
  static const String roomCountdownTemplate = '/room/:roomId/countdown';
  static const String roomRoleRevealTemplate = '/room/:roomId/role-reveal';
  static const String roomGameTemplate = '/room/:roomId/game';
  static const String roomLocalGameTemplate = '/room/:roomId/local-game';
  static const String roomGameOverTemplate = '/room/:roomId/game-over';

  /// The pages of a game in progress, in both modes. The update gate never
  /// interrupts them (see [isPlayPath]).
  static const List<String> _playTemplates = [
    roomWaitingTemplate,
    roomCountdownTemplate,
    roomRoleRevealTemplate,
    roomGameTemplate,
    roomLocalGameTemplate,
    roomGameOverTemplate,
  ];

  /// Whether [path] is a waiting room, countdown, role reveal, game or results
  /// page.
  static bool isPlayPath(String path) {
    final parts = path.split('/');
    return _playTemplates.any((template) {
      final wanted = template.split('/');
      if (wanted.length != parts.length) return false;
      for (var i = 0; i < wanted.length; i++) {
        final isParam = wanted[i].startsWith(':');
        if (isParam ? parts[i].isEmpty : wanted[i] != parts[i]) return false;
      }
      return true;
    });
  }

  // ── Route builders (context.go / context.push navigation) ────────────────
  static String cup(String cupId) => '/cups/${Uri.encodeComponent(cupId)}';
  static String friendHistory(String userId) =>
      '/friends/${Uri.encodeComponent(userId)}/history';
  static String friendAlbum(String userId) =>
      '/album/${Uri.encodeComponent(userId)}';
  static String roomWaiting(String roomId) => '/room/$roomId/waiting';
  static String roomCountdown(String roomId) => '/room/$roomId/countdown';
  static String roomRoleReveal(String roomId) => '/room/$roomId/role-reveal';
  static String roomGame(String roomId) => '/room/$roomId/game';
  static String roomLocalGame(String roomId) => '/room/$roomId/local-game';
  static String roomGameOver(String roomId) => '/room/$roomId/game-over';
}
