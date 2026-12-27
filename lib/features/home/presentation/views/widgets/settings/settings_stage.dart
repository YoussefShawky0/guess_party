import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/features/rewards/presentation/own_frame_builder.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/blue_stage.dart';
import 'package:guess_party/shared/design/page_header.dart';

import 'settings_account_card.dart';

class SettingsStage extends StatelessWidget {
  const SettingsStage({
    super.key,
    required this.session,
    required this.avatarId,
    required this.onSecure,
  });

  final AuthSessionService? session;
  final String? avatarId;
  final VoidCallback onSecure;

  @override
  Widget build(BuildContext context) {
    final account = session;
    return BlueStage(
      bottomRadius: 30,
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(
                    title: context.l10n.settings,
                    buttonColor: AppColors.primaryDark,
                    foregroundColor: Colors.white,
                    backTargetSize: 48,
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      16,
                      16,
                      16,
                      8,
                    ),
                  ),
                  if (account != null && account.currentUserId != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                      child: OwnFrameBuilder(
                        builder: (context, frame) => SettingsAccountCard(
                          session: account,
                          avatarId: avatarId,
                          frameId: frame,
                          onSecure: onSecure,
                        ),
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
