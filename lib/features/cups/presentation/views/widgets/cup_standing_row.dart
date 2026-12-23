import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/cups/domain/entities/cup_detail.dart';
import 'package:guess_party/features/cups/presentation/cup_text.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

/// One line of the standings. A single row: place, avatar, name, points, so the
/// points always sit next to the name they belong to.
class CupStandingRow extends StatelessWidget {
  const CupStandingRow({super.key, required this.member});

  final CupMember member;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final name = memberName(l10n, member);
    final place = member.place;

    return Container(
      key: Key('cup-member-${member.id}'),
      margin: EdgeInsetsDirectional.only(bottom: tokens.spacing.sm),
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: tokens.spacing.md,
        vertical: tokens.spacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(tokens.radius.md),
        border: Border.all(
          color: member.isMe ? AppColors.primaryLight : colors.cardBorder,
          width: member.isMe ? 2 : 1,
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: place == null
                  ? null
                  : Semantics(
                      label: l10n.cupPlace(place),
                      excludeSemantics: true,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$place',
                          key: Key('cup-member-place-${member.id}'),
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
            ),
            SizedBox(width: tokens.spacing.sm),
            // A deleted account has no avatar: the letter avatar stays neutral.
            PlayerAvatar(
              name: member.isDeleted ? '?' : name,
              size: 40,
              avatarId: member.isDeleted
                  ? null
                  : AvatarCatalog.resolve(member.avatarId, seed: member.id),
            ),
            SizedBox(width: tokens.spacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // The name and its points share one line, whatever the
                  // size of the text.
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          key: Key('cup-member-name-${member.id}'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: member.active
                                ? colors.textPrimary
                                : colors.textMuted,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      SizedBox(width: tokens.spacing.sm),
                      // Never wider than this: on a narrow screen with large
                      // text the number shrinks a little, and the name gives
                      // way instead.
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 96),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerEnd,
                          child: Text(
                            l10n.cupPoints(member.points),
                            key: Key('cup-member-points-${member.id}'),
                            maxLines: 1,
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: tokens.spacing.sm,
                    children: [
                      if (member.isMe) _tag(context, l10n.cupYou),
                      if (member.champion)
                        _tag(context, l10n.cupChampion, gold: true),
                      if (!member.active) _tag(context, l10n.cupLeftTag),
                      _tag(context, l10n.cupGamesCount(member.played)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tag(BuildContext context, String text, {bool gold = false}) {
    final colors = AppColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (gold) ...[
          const FaIcon(
            FontAwesomeIcons.trophy,
            size: 11,
            color: AppColors.goldMedal,
          ),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              color: gold ? AppColors.goldMedal : colors.textMuted,
              fontSize: 12,
              fontWeight: gold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }
}
