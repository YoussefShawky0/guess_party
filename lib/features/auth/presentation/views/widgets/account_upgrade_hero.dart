import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

/// The player's own avatar with a shield badge on its lower end edge.
///
/// Not secured: amber shield. Secured: green shield with a check (a different
/// icon, not only another colour). When [secured] turns true the badge does
/// one short bounce; with reduced motion it just changes.
class AccountUpgradeHero extends StatefulWidget {
  const AccountUpgradeHero({
    super.key,
    required this.name,
    required this.avatarId,
    required this.secured,
  });

  final String name;
  final String avatarId;
  final bool secured;

  static const double avatarSize = 88;
  static const double badgeSize = 36;

  @override
  State<AccountUpgradeHero> createState() => _AccountUpgradeHeroState();
}

class _AccountUpgradeHeroState extends State<AccountUpgradeHero>
    with SingleTickerProviderStateMixin {
  // Rests at 1 (no scale); only a change to secured plays it, once.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const GameMotion().slow,
    value: 1,
  );

  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.35,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.35,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 60,
    ),
  ]).animate(_controller);

  @override
  void didUpdateWidget(AccountUpgradeHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.secured &&
        widget.secured &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final secured = widget.secured;
    final ring = Theme.of(context).scaffoldBackgroundColor;
    return SizedBox(
      width: AccountUpgradeHero.avatarSize,
      height: AccountUpgradeHero.avatarSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          PlayerAvatar(
            name: widget.name,
            avatarId: widget.avatarId,
            size: AccountUpgradeHero.avatarSize,
          ),
          PositionedDirectional(
            end: -8,
            bottom: -6,
            child: ScaleTransition(
              scale: _scale,
              child: Container(
                key: Key(
                  secured
                      ? 'account-upgrade-badge-done'
                      : 'account-upgrade-badge',
                ),
                width: AccountUpgradeHero.badgeSize,
                height: AccountUpgradeHero.badgeSize,
                decoration: BoxDecoration(
                  color: secured ? AppColors.success : AppColors.warning,
                  shape: BoxShape.circle,
                  border: Border.all(color: ring, width: 3),
                ),
                child: Icon(
                  secured ? Icons.verified_user : Icons.shield,
                  size: 20,
                  color: AppColors.textDark,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
