import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/features/cups/presentation/cup_text.dart';
import 'package:guess_party/features/report/domain/entities/report_category.dart';
import 'package:guess_party/features/report/domain/repositories/report_repository.dart';
import 'package:guess_party/features/report/presentation/cubit/report_cubit.dart';
import 'package:guess_party/features/report/presentation/cubit/report_state.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// Who the sheet is about. [avatarId] is already resolved; null draws the
/// letter avatar (a message of someone who has left).
typedef ReportTarget = ({String playerId, String name, String? avatarId});

/// Lets the screen that opened the sheet close it. A change of page already
/// takes the sheet along; this is for a screen that swaps its content in place
/// (hints to voting), where the sheet would stay over the vote.
class PlayerActionsHandle {
  Route<void>? _route;

  /// After the frame, so it is safe to call while a widget is being disposed.
  void close() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final route = _route;
      _route = null;
      if (route != null && route.isActive) route.navigator?.removeRoute(route);
    });
  }
}

/// Mute, report or block one player of an Online room. The sheet never shows
/// a role or a word, only a name and a face.
///
/// [onMute] returns null when it worked. [onBlocked] runs once the server
/// confirmed the block. A mute or block ends the sheet and says so in a
/// snackbar taken from the caller's messenger before the sheet opened.
Future<void> showPlayerActionsSheet(
  BuildContext context, {
  required ReportTarget target,
  required ReportRepository repository,
  required Future<AppErrorCode?> Function() onMute,
  required VoidCallback onBlocked,
  String? messageId,
  PlayerActionsHandle? handle,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  final colors = AppColors.of(context);
  final radius = GameTokens.of(context).radius.lg + 8;
  final done = await showModalBottomSheet<ReportDone>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: colors.surface,
    barrierColor: const Color(0xA8040A14),
    constraints: const BoxConstraints(maxWidth: 600),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
    ),
    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : null,
    builder: (sheetContext) {
      handle?._route = ModalRoute.of(sheetContext) as Route<void>?;
      return BlocProvider(
        create: (_) => ReportCubit(
          repository: repository,
          playerId: target.playerId,
          messageId: messageId,
          mute: onMute,
          onBlocked: onBlocked,
        ),
        child: _PlayerActionsSheet(target: target),
      );
    },
  );
  final name = isolate(target.name);
  final text = switch (done) {
    ReportDone.muted => l10n.reportMutedNotice(name),
    ReportDone.blocked => l10n.reportBlockedNotice(name),
    null => null,
  };
  if (text == null || !messenger.mounted) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

class _Look {
  const _Look(this.context);

  final BuildContext context;

  bool get dark => Theme.of(context).brightness == Brightness.dark;
  AppColorsTheme get colors => AppColors.of(context);
  Color get rule =>
      dark ? const Color(0xFF1D3F69) : AppColors.settingsDividerLight;
  Color get ring => dark ? const Color(0xFF6E8BAB) : colors.textSecondary;
  Color get danger =>
      dark ? AppColors.imposterCardIcon : AppColors.settingsDangerLight;
  Color get gold {
    final reward = GameTokens.of(context).reward;
    return dark ? reward.gold : reward.edge;
  }

  TextStyle heavy(double size) => Theme.of(context).textTheme.titleLarge!
      .copyWith(fontSize: size, height: 1.3, color: colors.textPrimary);
}

class _PlayerActionsSheet extends StatelessWidget {
  const _PlayerActionsSheet({required this.target});

  final ReportTarget target;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ReportCubit, ReportState>(
      listenWhen: (previous, current) =>
          current.done != null && previous.done != current.done,
      // A sheet that is already closing must not pop again: that would take
      // the screen under it along.
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent ?? false) {
          Navigator.of(context).pop(state.done);
        }
      },
      builder: (context, state) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          // Each step starts at its top, also after scrolling the last one.
          key: ValueKey(state.step),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: switch (state.step) {
              ReportStep.actions => _actions(context, state),
              ReportStep.reasons => _reasons(context, state),
              ReportStep.sent => _sent(context, state),
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _actions(BuildContext context, ReportState state) {
    final l10n = context.l10n;
    final look = _Look(context);
    final cubit = context.read<ReportCubit>();
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          spacing: 14,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
              ),
              child: PlayerAvatar(
                name: target.name,
                avatarId: target.avatarId,
                size: 56,
              ),
            ),
            Expanded(
              child: Text(
                isolate(target.name),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: look.heavy(24),
              ),
            ),
          ],
        ),
      ),
      _ActionRow(
        icon: GameFeature.sound,
        title: l10n.reportMuteTitle,
        body: l10n.reportMuteBody,
        onTap: state.busy ? null : cubit.mute,
      ),
      _ActionRow(
        icon: GameFeature.flag,
        title: l10n.reportSendTitle,
        body: l10n.reportSendBody,
        onTap: state.busy ? null : cubit.openReasons,
      ),
      _ActionRow(
        icon: GameFeature.shield,
        title: l10n.reportBlockTitle,
        body: l10n.reportBlockBody,
        danger: true,
        onTap: state.busy ? null : cubit.block,
      ),
      _Problem(state.error),
      _Ghost(
        label: l10n.reportClose,
        onTap: state.busy ? null : () => Navigator.of(context).pop(),
      ),
    ];
  }

  List<Widget> _reasons(BuildContext context, ReportState state) {
    final l10n = context.l10n;
    final cubit = context.read<ReportCubit>();
    return [
      _Title(l10n.reportReasonsTitle, target.name),
      const SizedBox(height: 8),
      for (final category in ReportCategory.values)
        _ReasonRow(
          label: _label(l10n, category),
          selected: state.category == category,
          onTap: () => cubit.select(category),
        ),
      const SizedBox(height: 12),
      GameButton(
        key: const Key('report-send'),
        label: l10n.reportSendButton,
        isLoading: state.busy,
        onPressed: state.category == null ? null : cubit.send,
      ),
      _Problem(state.error),
      _Ghost(
        label: l10n.reportBack,
        onTap: state.busy ? null : cubit.closeReasons,
      ),
    ];
  }

  List<Widget> _sent(BuildContext context, ReportState state) {
    final l10n = context.l10n;
    final cubit = context.read<ReportCubit>();
    return [
      Image.asset(
        'assets/images/crew/round_calm.png',
        height: 116,
        excludeFromSemantics: true,
      ),
      _Title(l10n.reportSentTitle, target.name),
      Padding(
        padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
        child: Text(
          l10n.reportSentBody,
          textAlign: TextAlign.center,
          style: softText(
            context,
            size: 16,
            weight: 400,
            color: AppColors.of(context).textSecondary,
          ).copyWith(height: 1.5),
        ),
      ),
      GameButton(
        key: const Key('report-block'),
        label: l10n.reportBlockTitle,
        isLoading: state.busy,
        onPressed: cubit.block,
      ),
      _Problem(state.error),
      _Ghost(
        label: l10n.reportKeepOpen,
        onTap: state.busy ? null : () => Navigator.of(context).pop(),
      ),
    ];
  }

  String _label(AppLocalizations l10n, ReportCategory category) =>
      switch (category) {
        ReportCategory.abuse => l10n.reportReasonAbuse,
        ReportCategory.harassment => l10n.reportReasonHarassment,
        ReportCategory.name => l10n.reportReasonName,
        ReportCategory.spam => l10n.reportReasonSpam,
        ReportCategory.other => l10n.reportReasonOther,
      };
}

/// A heading with the name apart, so the title itself says nothing about
/// anyone's gender.
class _Title extends StatelessWidget {
  const _Title(this.title, this.name);

  final String title;
  final String name;

  @override
  Widget build(BuildContext context) {
    final look = _Look(context);
    return Column(
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: look.heavy(25),
          ),
        ),
        Text(
          isolate(name),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: softText(context, size: 15, weight: 500),
        ),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
    this.danger = false,
  });

  final GameFeature icon;
  final String title;
  final String body;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final look = _Look(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: look.rule)),
      ),
      child: Semantics(
        button: true,
        enabled: onTap != null,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
              child: Row(
                spacing: 14,
                children: [
                  FeatureIcon(icon),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: look
                              .heavy(18)
                              .copyWith(color: danger ? look.danger : null),
                        ),
                        Text(
                          body,
                          style: softText(context, size: 14, weight: 500),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReasonRow extends StatelessWidget {
  const _ReasonRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = _Look(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: look.rule)),
      ),
      child: Semantics(
        button: true,
        inMutuallyExclusiveGroup: true,
        checked: selected,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
              child: Row(
                spacing: 14,
                children: [
                  Expanded(child: Text(label, style: look.heavy(18))),
                  ExcludeSemantics(
                    child: Container(
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected ? look.gold : look.ring,
                          width: 3,
                        ),
                      ),
                      child: selected
                          ? DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: look.gold,
                              ),
                              child: const SizedBox.square(dimension: 12.7),
                            )
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Ghost extends StatelessWidget {
  const _Ghost({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: AppColors.of(context).textMuted,
        textStyle: _Look(context).heavy(16),
      ),
      child: Text(label, textAlign: TextAlign.center),
    ),
  );
}

class _Problem extends StatelessWidget {
  const _Problem(this.code);

  final AppErrorCode? code;

  @override
  Widget build(BuildContext context) {
    final code = this.code;
    if (code == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Semantics(
        liveRegion: true,
        child: Text(
          localizedErrorMessage(context.l10n, code),
          key: const Key('report-problem'),
          textAlign: TextAlign.center,
          style: softText(
            context,
            size: 14,
            weight: 600,
            color: _Look(context).danger,
          ),
        ),
      ),
    );
  }
}
