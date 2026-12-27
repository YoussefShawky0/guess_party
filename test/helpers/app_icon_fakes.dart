import 'dart:async';

import 'package:guess_party/core/services/app_icon_service.dart';

/// A hand-written [AppIconService]: remembers the icon like the phone does.
class FakeAppIconService implements AppIconService {
  FakeAppIconService({
    this.icon = LauncherIcon.classic,
    this.isSupported = true,
  });

  LauncherIcon icon;
  bool failRead = false;
  bool failApply = false;

  /// While set, a change waits for it.
  Completer<void>? hold;
  int reads = 0;
  final applied = <LauncherIcon>[];

  @override
  final bool isSupported;

  @override
  Future<LauncherIcon> current() async {
    reads++;
    if (failRead) throw StateError('read');
    return icon;
  }

  @override
  Future<LauncherIcon> apply(LauncherIcon next) async {
    applied.add(next);
    await hold?.future;
    if (failApply) throw StateError('apply');
    return icon = next;
  }
}
