import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/friends/domain/entities/friend_history.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_person_avatar.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:intl/intl.dart';

part 'friend_history_recent_row.dart';

/// `football_players` -> `Football Players`, for a category the app does not
/// know yet.
String _fallbackCategory(String key) => key
    .split('_')
    .where((word) => word.isNotEmpty)
    .map((word) => word[0].toUpperCase() + word.substring(1))
    .join(' ');

String _categoryLabel(BuildContext context, String key) =>
    context.l10n.categoryName(key, _fallbackCategory(key));

String _dateLabel(BuildContext context, DateTime date) {
  final locale = Localizations.localeOf(context).toString();
  try {
    return DateFormat.yMMMd(locale).format(date.toLocal());
  } catch (_) {
    return DateFormat.yMMMd().format(date.toLocal());
  }
}

class HistoryStage extends StatelessWidget {
  const HistoryStage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsetsDirectional.all(16),
    decoration: BoxDecoration(
      color: Theme.of(context).brightness == Brightness.dark
          ? AppColors.of(context).surfaceLight
          : AppColors.of(context).surface,
      borderRadius: BorderRadius.circular(26),
    ),
    child: child,
  );
}

class HistoryCard extends StatelessWidget {
  const HistoryCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    return Container(
      padding: EdgeInsetsDirectional.all(tokens.spacing.lg),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colors.cardBorder.withValues(alpha: .5)),
        ),
      ),
      child: child,
    );
  }
}

class HistoryMutedText extends StatelessWidget {
  const HistoryMutedText(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: softText(context, size: 13, color: color),
  );
}

class HistoryColumns extends StatelessWidget {
  const HistoryColumns({
    super.key,
    required this.me,
    required this.friend,
    this.myNumber,
    this.friendNumber,
  });

  final FriendPerson me;
  final FriendPerson friend;
  final int? myNumber;
  final int? friendNumber;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: _StagePerson(key: const Key('friend-history-me'), person: me),
        ),
        if (myNumber != null && friendNumber != null)
          Flexible(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final (id, value) in [
                  ('me', myNumber),
                  ('friend', friendNumber),
                ])
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$value',
                          key: Key('friend-history-$id-number'),
                          style: theme.headlineSmall!.copyWith(
                            color: AppColors.of(context).textPrimary,
                            fontSize: 28,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: _StagePerson(
            key: const Key('friend-history-friend'),
            person: friend,
          ),
        ),
      ],
    );
  }
}

class _StagePerson extends StatelessWidget {
  const _StagePerson({super.key, required this.person});

  final FriendPerson person;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      FriendPersonAvatar(person: person, size: 56),
      const SizedBox(height: 5),
      Text(
        person.displayName,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge!.copyWith(
          color: AppColors.of(context).textPrimary,
          fontSize: 16,
        ),
      ),
    ],
  );
}

/// Category, date and rounds of one game, plus a note when the two people did
/// not play the same rounds.
class HistoryGameFacts extends StatelessWidget {
  const HistoryGameFacts({super.key, required this.game, this.color});

  final FriendHistoryGame game;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    return Column(
      key: const Key('friend-history-latest-facts'),
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: tokens.spacing.md,
          runSpacing: tokens.spacing.xs,
          children: [
            HistoryMutedText(
              _categoryLabel(context, game.category),
              color: color,
            ),
            HistoryMutedText(_dateLabel(context, game.playedAt), color: color),
            HistoryMutedText(
              l10n.friendHistoryRounds(game.sharedRounds),
              color: color,
            ),
          ],
        ),
        if (!game.comparable) ...[
          SizedBox(height: tokens.spacing.xs),
          HistoryMutedText(l10n.friendHistoryDifferentRounds, color: color),
        ],
      ],
    );
  }
}
