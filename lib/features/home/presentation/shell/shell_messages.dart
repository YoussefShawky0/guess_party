import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/shared/design/feature_icon.dart';

import '../cubit/home_cubit.dart';
import '../cubit/home_state.dart';
import 'shell_tab.dart';

class ShellMessages extends StatefulWidget {
  const ShellMessages({super.key, required this.child});

  final Widget child;

  @override
  State<ShellMessages> createState() => _ShellMessagesState();
}

class _ShellMessagesState extends State<ShellMessages> {
  int _pendingChallenges = 0;
  bool _avatarSaveFailed = false;
  VoidCallback? _closeMessage;

  bool get _canAnnounce =>
      ShellTab.of(context, HomeTab.play) || ShellTab.of(context, HomeTab.arena);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tab = context.dependOnInheritedWidgetOfExactType<ShellTab>()?.tab;
    final close = _closeMessage;
    _closeMessage = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      close?.call();
      if (tab != null) {
        _announceChallenges();
        _announceAvatarFailure();
      }
    });
  }

  void _announceChallenges() {
    if (_pendingChallenges == 0 || !_canAnnounce) return;
    final message = context.l10n.challengesCompleted(_pendingChallenges);
    _pendingChallenges = 0;
    final messenger = ScaffoldMessenger.of(context);
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    messenger.removeCurrentSnackBar();
    _remember(
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.radius.md),
            side: BorderSide(color: colors.cardBorder),
          ),
          duration: const Duration(seconds: 3),
          content: Row(
            children: [
              const FeatureIcon(GameFeature.shield, size: 24),
              SizedBox(width: tokens.spacing.md),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.labelLarge!.copyWith(
                    color: colors.textPrimary,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _announceAvatarFailure() {
    final shell = context.getInheritedWidgetOfExactType<ShellTab>()!;
    if (!_avatarSaveFailed || !HomeTab.values.any(shell.visible)) return;
    _avatarSaveFailed = false;
    final messenger = ScaffoldMessenger.of(context);
    messenger.removeCurrentSnackBar();
    _remember(
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.avatarSaveFailed,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
      ),
    );
  }

  void _remember(
    ScaffoldFeatureController<SnackBar, SnackBarClosedReason> line,
  ) {
    final messenger = ScaffoldMessenger.of(context);
    var open = true;
    line.closed.then((_) => open = false);
    _closeMessage = () {
      if (open && messenger.mounted) line.close();
    };
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<HomeCubit, HomeState>(
          listener: (context, state) {
            if (state is! HomeLoaded || !state.avatarSaveFailed) return;
            _avatarSaveFailed = true;
            _announceAvatarFailure();
          },
        ),
        BlocListener<ChallengesCubit, ChallengesState>(
          listenWhen: (previous, current) =>
              current.announcement != null &&
              previous.announcement?.id != current.announcement?.id,
          listener: (_, state) {
            _pendingChallenges += state.announcement!.keys.length;
            _announceChallenges();
          },
        ),
      ],
      child: widget.child,
    );
  }
}
