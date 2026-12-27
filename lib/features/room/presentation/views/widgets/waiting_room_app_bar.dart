import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/page_header.dart';

class WaitingRoomAppBar extends StatelessWidget {
  const WaitingRoomAppBar({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => PageHeader(
    title: context.l10n.waitingStageTitle,
    // The light stage is the same colour as the default disc.
    buttonColor: Theme.of(context).brightness == Brightness.light
        ? AppColors.of(context).background
        : null,
    onBack: onBack,
  );
}
