import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/features/cups/presentation/cup_text.dart';
import 'package:guess_party/features/report/presentation/cubit/report_cubit.dart';
import 'package:guess_party/features/report/presentation/cubit/report_state.dart';
import 'package:guess_party/features/report/presentation/widgets/report_sheet_parts.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// First step: who it is about and the three things to do.
class ReportActionsStep extends StatelessWidget {
  const ReportActionsStep({
    super.key,
    required this.target,
    required this.state,
  });

  final ReportTarget target;
  final ReportState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final look = ReportLook(context);
    final cubit = context.read<ReportCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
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
        ReportProblem(state.error),
        ReportGhostButton(
          label: l10n.reportClose,
          onTap: state.busy ? null : () => Navigator.of(context).pop(),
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
    final look = ReportLook(context);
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
