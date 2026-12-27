import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/features/report/domain/entities/report_category.dart';
import 'package:guess_party/features/report/presentation/cubit/report_cubit.dart';
import 'package:guess_party/features/report/presentation/cubit/report_state.dart';
import 'package:guess_party/features/report/presentation/widgets/report_sheet_parts.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

/// Second step: pick one reason and send.
class ReportReasonsStep extends StatelessWidget {
  const ReportReasonsStep({
    super.key,
    required this.target,
    required this.state,
  });

  final ReportTarget target;
  final ReportState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<ReportCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ReportTitle(l10n.reportReasonsTitle, target.name),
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
        ReportProblem(state.error),
        ReportGhostButton(
          label: l10n.reportBack,
          onTap: state.busy ? null : cubit.closeReasons,
        ),
      ],
    );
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
    final look = ReportLook(context);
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
