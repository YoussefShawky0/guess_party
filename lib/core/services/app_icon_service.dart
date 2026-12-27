/// The launcher icons a player can pick.
///
/// The names are a permanent contract with Android: each one is an
/// `activity-alias` in the manifest, and a phone may hold any of them after an
/// update. Never rename or remove one.
enum LauncherIcon {
  classic(isFree: true),
  sunset(isFree: true),
  night(),
  door(),
  face(),
  shadow(),
  lens();

  const LauncherIcon({this.isFree = false});

  /// The others belong to the Mystery Collection, which is not on sale yet.
  final bool isFree;

  String get asset => 'assets/icons/launcher/$name.png';
}

/// Reads and changes the app's icon on the phone's launcher.
///
/// The phone itself remembers the choice; nothing is saved by the app or sent
/// to the server.
abstract interface class AppIconService {
  /// False where the icon cannot change (everything but Android for now). The
  /// feature is hidden then, and the other members must not be called.
  bool get isSupported;

  Future<LauncherIcon> current();

  /// Returns the icon that is really in use afterwards. Throws when the phone
  /// refuses the change; the old icon stays then.
  Future<LauncherIcon> apply(LauncherIcon icon);
}
