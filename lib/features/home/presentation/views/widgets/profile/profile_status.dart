import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';

/// Loading, a failed load, or the moment after signing out. The back button
/// stays reachable.
class ProfileStatus extends StatelessWidget {
  const ProfileStatus({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final canPop = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
    return SafeArea(
      child: Stack(
        children: [
          Center(
            child: message == null
                ? CircularProgressIndicator(color: AppColors.primary)
                : Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      message!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
          ),
          if (canPop)
            const PositionedDirectional(top: 4, start: 4, child: BackButton()),
        ],
      ),
    );
  }
}
