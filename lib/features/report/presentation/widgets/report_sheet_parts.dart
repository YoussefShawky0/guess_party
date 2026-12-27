import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/features/cups/presentation/cup_text.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// Who the sheet is about. [avatarId] is already resolved; null draws the
/// letter avatar (a message of someone who has left).
typedef ReportTarget = ({String playerId, String name, String? avatarId});

/// Colors and text styles the steps of the player sheet share.
class ReportLook {
  const ReportLook(this.context);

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

/// A heading with the name apart, so the title itself says nothing about
/// anyone's gender.
class ReportTitle extends StatelessWidget {
  const ReportTitle(this.title, this.name, {super.key});

  final String title;
  final String name;

  @override
  Widget build(BuildContext context) {
    final look = ReportLook(context);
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

class ReportGhostButton extends StatelessWidget {
  const ReportGhostButton({
    super.key,
    required this.label,
    required this.onTap,
  });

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
        textStyle: ReportLook(context).heavy(16),
      ),
      child: Text(label, textAlign: TextAlign.center),
    ),
  );
}

class ReportProblem extends StatelessWidget {
  const ReportProblem(this.code, {super.key});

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
            color: ReportLook(context).danger,
          ),
        ),
      ),
    );
  }
}
