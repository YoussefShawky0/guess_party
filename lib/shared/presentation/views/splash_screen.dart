import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.session,
    this.gateDecides = false,
  });

  final AuthSessionService session;

  /// The rules gate sent the player here to wait and will move on by itself,
  /// to the place that was asked for.
  final bool gateDecides;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.gateDecides) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final userId = widget.session.currentUserId;
      context.go(userId == null ? AppRoutes.auth : AppRoutes.home);
    });
  }

  @override
  Widget build(BuildContext context) {
    return const AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(color: CrewSceneColors.nightSky),
    );
  }
}
