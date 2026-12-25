import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/room/presentation/cubit/countdown_cubit.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/game_button.dart';

class CountdownScreen extends StatefulWidget {
  final String roomId;

  const CountdownScreen({super.key, required this.roomId});

  @override
  State<CountdownScreen> createState() => _CountdownScreenState();
}

class _CountdownScreenState extends State<CountdownScreen>
    with SingleTickerProviderStateMixin {
  int _countdown = 3;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  Timer? _tickTimer;
  Timer? _goTimer;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.2).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.elasticOut),
    );

    _startCountdown();
  }

  void _startCountdown() {
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_countdown > 0) {
        setState(() => _countdown--);
        _animationController.forward(from: 0);
      } else {
        timer.cancel();
        _showGoAndResolve();
      }
    });
  }

  void _showGoAndResolve() {
    setState(() => _countdown = -1);
    _animationController.forward(from: 0);

    // Wait for the "GO!" animation, then verify the round exists.
    _goTimer = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      context.read<CountdownCubit>().resolveRound();
    });
  }

  void _navigate(CountdownReady ready) {
    if (!mounted) return;
    if (ready.isLocal) {
      context.go(AppRoutes.roomRoleReveal(widget.roomId));
    } else {
      context.go(AppRoutes.roomGame(widget.roomId));
    }
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _goTimer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CountdownCubit, CountdownState>(
      listener: (context, state) {
        if (state is CountdownReady) _navigate(state);
      },
      builder: (context, state) {
        if (state is CountdownRoundUnavailable) {
          return _buildUnavailable(context, state);
        }
        return _buildCountdown(context);
      },
    );
  }

  Widget _buildUnavailable(BuildContext context, CountdownRoundUnavailable s) {
    final l10n = AppLocalizations.of(context);
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    localizedErrorMessage(l10n, s.code),
                    textAlign: TextAlign.center,
                    style: text.headlineSmall!.copyWith(
                      fontSize: 20,
                      height: 1.3,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  GameButton(
                    label: l10n.retry,
                    onPressed: () =>
                        context.read<CountdownCubit>().resolveRound(),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => context.go(AppRoutes.home),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 48),
                      foregroundColor: colors.textMuted,
                      textStyle: text.labelLarge!.copyWith(fontSize: 16),
                    ),
                    child: Text(l10n.goBack),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCountdown(BuildContext context) {
    final isTablet = MediaQuery.sizeOf(context).width > 600;
    final display = Theme.of(context).textTheme.displayLarge!;

    return Scaffold(
      backgroundColor: AppColors.of(context).background,
      body: SafeArea(
        child: Center(
          child: Semantics(
            liveRegion: true,
            child: AnimatedBuilder(
              animation: _scaleAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _scaleAnimation.value,
                  child: _countdown > 0
                      ? Text(
                          '$_countdown',
                          style: display.copyWith(
                            fontSize: isTablet ? 180 : 150,
                            height: 1.1,
                            color: AppColors.primary,
                          ),
                        )
                      : Text(
                          AppLocalizations.of(context).countdownGo,
                          style: display.copyWith(
                            fontSize: isTablet ? 120 : 100,
                            height: 1.1,
                            color: AppColors.success,
                          ),
                        ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
