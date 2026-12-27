import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/cups/presentation/cup_text.dart';
import 'package:guess_party/features/report/domain/repositories/report_repository.dart';
import 'package:guess_party/features/report/presentation/cubit/report_cubit.dart';
import 'package:guess_party/features/report/presentation/cubit/report_state.dart';
import 'package:guess_party/features/report/presentation/widgets/report_actions_step.dart';
import 'package:guess_party/features/report/presentation/widgets/report_reasons_step.dart';
import 'package:guess_party/features/report/presentation/widgets/report_sent_step.dart';
import 'package:guess_party/features/report/presentation/widgets/report_sheet_parts.dart';
import 'package:guess_party/l10n/l10n.dart';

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
          child: switch (state.step) {
            ReportStep.actions => ReportActionsStep(
              target: target,
              state: state,
            ),
            ReportStep.reasons => ReportReasonsStep(
              target: target,
              state: state,
            ),
            ReportStep.sent => ReportSentStep(target: target, state: state),
          },
        ),
      ),
    );
  }
}
