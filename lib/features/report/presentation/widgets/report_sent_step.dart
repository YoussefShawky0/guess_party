import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/report/presentation/cubit/report_cubit.dart';
import 'package:guess_party/features/report/presentation/cubit/report_state.dart';
import 'package:guess_party/features/report/presentation/widgets/report_sheet_parts.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// Last step: the report went out; offer to block as well.
class ReportSentStep extends StatelessWidget {
  const ReportSentStep({super.key, required this.target, required this.state});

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
        Image.asset(
          'assets/images/crew/round_calm.png',
          height: 116,
          excludeFromSemantics: true,
        ),
        ReportTitle(l10n.reportSentTitle, target.name),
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
        ReportProblem(state.error),
        ReportGhostButton(
          label: l10n.reportKeepOpen,
          onTap: state.busy ? null : () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
