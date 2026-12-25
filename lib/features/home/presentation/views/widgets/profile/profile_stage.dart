import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_code_card.dart'
    show formatFriendCode;
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

// The white ring is part of the 108, as in the drawing.
const double _avatarSize = 108;
const double _ring = 4;

/// The blue top of the Me page: avatar, name and friend code. It reaches
/// behind the status bar and keeps the same blue in both themes.
class ProfileStage extends StatelessWidget {
  const ProfileStage({
    super.key,
    required this.userInfo,
    required this.onEditAvatar,
    this.friendCode,
  });

  final UserInfo userInfo;
  final VoidCallback onEditAvatar;

  /// Null while missing or failed: no pill then.
  final String? friendCode;

  @override
  Widget build(BuildContext context) {
    final canPop = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
    final top = MediaQuery.paddingOf(context).top;
    final code = friendCode;
    final rtl = Directionality.of(context) == TextDirection.rtl;

    // White status bar icons on the blue, in both themes.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemBars(Theme.of(context), onColour: true),
      child: DecoratedBox(
        decoration: BoxDecoration(
          // CSS 200deg: down and a little away from the start corner, so the
          // light corner is the top start one in both directions.
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            transform: GradientRotation(rtl ? math.pi / 9 : -math.pi / 9),
            stops: const [0, .6, 1],
            colors: const [
              AppColors.primaryLight,
              AppColors.stageTalk,
              Color(0xFF133A6B),
            ],
          ),
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(34),
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    18,
                    top + (canPop ? 44 : 22),
                    18,
                    14,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _AvatarButton(userInfo: userInfo, onTap: onEditAvatar),
                      const SizedBox(height: 4),
                      Text(
                        userInfo.username,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: Colors.white,
                              fontSize: 30,
                              height: 1.35,
                            ),
                      ),
                      if (code != null && code.isNotEmpty)
                        _CodePill(code: code),
                    ],
                  ),
                ),
              ),
            ),
            if (canPop)
              PositionedDirectional(
                top: top + 4,
                start: 4,
                child: const BackButton(color: Colors.white),
              ),
          ],
        ),
      ),
    );
  }
}

/// The whole avatar is the button; the gold "Change" badge sits on its corner.
class _AvatarButton extends StatelessWidget {
  const _AvatarButton({required this.userInfo, required this.onTap});

  final UserInfo userInfo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    const outer = _avatarSize;

    return Semantics(
      button: true,
      label: l10n.changeAvatar,
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        key: const Key('profile-avatar-edit'),
        onTap: onTap,
        radius: outer / 2,
        child: SizedBox(
          width: outer,
          height: outer,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(_ring),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: PlayerAvatar(
                  name: userInfo.username,
                  size: _avatarSize - _ring * 2,
                  avatarId: AvatarCatalog.resolve(
                    userInfo.avatarId,
                    seed: userInfo.id,
                  ),
                ),
              ),
              PositionedDirectional(
                start: -6,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.reward.gold,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    l10n.profileChange,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 14,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Friend code ABCD-2345": always left to right, tap copies the code.
class _CodePill extends StatelessWidget {
  const _CodePill({required this.code});

  final String code;

  Future<void> _copy(BuildContext context) async {
    final message = context.l10n.friendCodeCopied;
    await Clipboard.setData(ClipboardData(text: formatFriendCode(code)));
    if (!context.mounted) return;
    ErrorSnackBar.showSuccess(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = softText(context, size: 14, color: Colors.white);
    final heavy = Theme.of(
      context,
    ).textTheme.headlineSmall?.copyWith(fontSize: 14, color: Colors.white);
    final formatted = formatFriendCode(code);

    return Semantics(
      button: true,
      label: '${l10n.profileFriendCode}: $formatted',
      hint: l10n.friendCodeCopy,
      excludeSemantics: true,
      onTap: () => _copy(context),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: const Key('profile-friend-code'),
          customBorder: const StadiumBorder(),
          onTap: () => _copy(context),
          // The pill is small; the tap area is 44 high.
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Center(
              widthFactor: 1,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: Colors.black.withValues(alpha: 0.2),
                  shape: const StadiumBorder(),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 5,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    runAlignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    children: [
                      Text(l10n.profileFriendCode, style: label),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(formatted, style: heavy),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
