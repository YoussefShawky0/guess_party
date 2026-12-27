import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/cups/domain/entities/cup_detail.dart';
import 'package:guess_party/features/cups/presentation/cup_text.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';

import 'cup_card.dart' show cupTimeText;
import 'cup_standing_row.dart';

class CupStage extends StatelessWidget {
  const CupStage({super.key, required this.cup, required this.podium});

  final CupDetail cup;
  final List<CupMember> podium;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final dark = theme.brightness == Brightness.dark;
    final caption = softText(
      context,
      size: 13,
      color: dark ? AppColors.textSecondary : null,
    );
    final champions = cup.champions;
    final members = cup.members.where((member) => member.active).length;
    final sharedPlaces =
        podium.map((member) => member.place).toSet().length < podium.length;
    return Container(
      padding: const EdgeInsetsDirectional.all(16),
      decoration: BoxDecoration(
        color: dark ? colors.surfaceLight : colors.surface,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: FeatureIcon(GameFeature.cup, size: 44)),
          Text(
            cup.name,
            key: const Key('cup-name'),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.headlineSmall!.copyWith(
              color: colors.textPrimary,
              fontSize: 22,
              height: 1.3,
            ),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 3,
            children: [
              Text(
                l10n.cupMembersCount(members) + l10n.cupMetadataComma,
                style: caption,
              ),
              Text(
                cupTimeText(context, cup.endsIn),
                key: const Key('cup-time-left'),
                style: caption,
              ),
            ],
          ),
          Text(
            l10n.cupGamesCount(cup.games),
            key: const Key('cup-games'),
            textAlign: TextAlign.center,
            style: caption,
          ),
          const SizedBox(height: 14),
          if (cup.isFinished)
            if (champions.isEmpty)
              Text(
                l10n.cupNoChampion,
                key: const Key('cup-no-champion'),
                textAlign: TextAlign.center,
                style: caption,
              )
            else
              Column(
                key: const Key('cup-champions'),
                children: [
                  Text(
                    l10n.cupChampionsTitle(champions.length),
                    style: theme.textTheme.titleLarge!.copyWith(
                      color: dark ? AppColors.rewardGold : colors.textPrimary,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final champion in champions)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Padding(
                            // Room on every side: champions can be tied, one
                            // under the other.
                            padding: EdgeInsets.all(
                              PlayerAvatar.roomFor(48, champion.frameId),
                            ),
                            child: CupMemberAvatar(member: champion, size: 48),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              memberName(l10n, champion),
                              key: Key('cup-champion-${champion.id}'),
                              style: theme.textTheme.titleLarge!.copyWith(
                                color: colors.textPrimary,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              )
          else if (podium.isEmpty)
            Text(
              cup.members.length < 3
                  ? l10n.cupPodiumNeedsMembers
                  : l10n.cupPodiumWaiting,
              textAlign: TextAlign.center,
              style: caption,
            )
          else
            Row(
              key: const Key('cup-podium'),
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (index, member) in [
                  podium[1],
                  podium[0],
                  podium[2],
                ].indexed) ...[
                  if (index > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _PodiumPlace(
                      member: member,
                      showPlace: sharedPlaces,
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _PodiumPlace extends StatelessWidget {
  const _PodiumPlace({required this.member, required this.showPlace});

  final CupMember member;
  final bool showPlace;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context).textTheme;
    final gold = GameTokens.of(context).reward.gold;
    final place = member.place!;
    final winner = place == 1;
    final height = switch (place) {
      1 => 72.0,
      2 => 44.0,
      _ => 30.0,
    };
    final caption = softText(
      context,
      size: 13,
      color: Theme.of(context).brightness == Brightness.dark
          ? AppColors.textSecondary
          : null,
    );

    return Semantics(
      key: Key('cup-member-${member.id}'),
      label: [
        memberName(l10n, member),
        l10n.cupPlace(place),
        l10n.cupPoints(member.points),
        l10n.cupGamesCount(member.played),
        if (member.isMe) l10n.cupYou,
        if (!member.active) l10n.cupLeftTag,
      ].join(', '),
      excludeSemantics: true,
      child: Column(
        children: [
          Container(
            key: showPlace ? null : Key('cup-member-place-${member.id}'),
            foregroundDecoration: winner
                ? BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: gold, width: 4),
                  )
                : null,
            // The winner's gold ring is the mark of first place.
            child: CupMemberAvatar(
              member: member,
              size: winner ? 62 : 50,
              frameId: winner ? FrameId.plain : null,
              fitFrame: true,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            memberName(l10n, member),
            key: Key('cup-member-name-${member.id}'),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.titleLarge!.copyWith(
              color: AppColors.of(context).textPrimary,
              fontSize: 16,
            ),
          ),
          if (showPlace || member.isMe || !member.active)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 4,
              children: [
                if (showPlace)
                  Text(
                    '$place',
                    key: Key('cup-member-place-${member.id}'),
                    style: caption,
                  ),
                if (member.isMe) Text(l10n.cupYou, style: caption),
                if (!member.active) Text(l10n.cupLeftTag, style: caption),
              ],
            ),
          const SizedBox(height: 5),
          Container(
            width: double.infinity,
            constraints: BoxConstraints(minHeight: height),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: winner ? gold : AppColors.buttonSecondaryEdge,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(14),
              ),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${member.points}',
                key: Key('cup-member-points-${member.id}'),
                style: theme.headlineSmall!.copyWith(
                  color: winner ? AppColors.textDark : AppColors.textPrimary,
                  fontSize: 20,
                  height: 1.1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
