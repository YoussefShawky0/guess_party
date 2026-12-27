import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/core/services/app_icon_service.dart';

class AndroidAppIconService implements AppIconService {
  const AndroidAppIconService();

  static const _channel = MethodChannel('guess_party/app_icon');

  @override
  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<LauncherIcon> current() => _invoke('current');

  @override
  Future<LauncherIcon> apply(LauncherIcon icon) => _invoke('apply', icon.name);

  Future<LauncherIcon> _invoke(String method, [String? id]) async {
    final active = await _channel.invokeMethod<String>(method, id);
    return LauncherIcon.values.firstWhere(
      (icon) => icon.name == active,
      orElse: () => LauncherIcon.classic,
    );
  }
}
