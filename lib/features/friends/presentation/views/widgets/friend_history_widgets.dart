import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/friends/domain/entities/friend_history.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_person_avatar.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:intl/intl.dart';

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
        color: colors.surface,
        borderRadius: BorderRadius.circular(tokens.radius.md),
        border: Border.all(color: colors.cardBorder),
      ),
      child: child,
    );
  }
}

class HistoryMutedText extends StatelessWidget {
  const HistoryMutedText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(color: AppColors.of(context).textMuted, fontSize: 14),
  );
}

/// Me and the friend side by side, each with an optional number underneath.
/// The numbers are separate widgets, never one "4 - 2" string.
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
    final tokens = GameTokens.of(context);
    // Equal heights, so the numbers line up when only one name wraps.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _PersonColumn(
              columnKey: const Key('friend-history-me'),
              numberKey: const Key('friend-history-me-number'),
              person: me,
              nameLines: 1,
              number: myNumber,
            ),
          ),
          SizedBox(width: tokens.spacing.md),
          Expanded(
            child: _PersonColumn(
              columnKey: const Key('friend-history-friend'),
              numberKey: const Key('friend-history-friend-number'),
              person: friend,
              nameLines: 2,
              number: friendNumber,
            ),
          ),
        ],
      ),
    );
  }
}

class _PersonColumn extends StatelessWidget {
  const _PersonColumn({
    required this.columnKey,
    required this.numberKey,
    required this.person,
    required this.nameLines,
    required this.number,
  });

  final Key columnKey;
  final Key numberKey;
  final FriendPerson person;
  final int nameLines;
  final int? number;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    return Column(
      key: columnKey,
      children: [
        FriendPersonAvatar(person: person, size: 56),
        SizedBox(height: tokens.spacing.sm),
        Text(
          person.displayName,
          maxLines: nameLines,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (number != null) ...[
          SizedBox(height: tokens.spacing.xs),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$number',
              key: numberKey,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 36,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Category, date and rounds of one game, plus a note when the two people did
/// not play the same rounds.
class HistoryGameFacts extends StatelessWidget {
  const HistoryGameFacts({super.key, required this.game});

  final FriendHistoryGame game;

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
            HistoryMutedText(_categoryLabel(context, game.category)),
            HistoryMutedText(_dateLabel(context, game.playedAt)),
            HistoryMutedText(l10n.friendHistoryRounds(game.sharedRounds)),
          ],
        ),
        if (!game.comparable) ...[
          SizedBox(height: tokens.spacing.xs),
          HistoryMutedText(l10n.friendHistoryDifferentRounds),
        ],
      ],
    );
  }
}

class HistoryStat extends StatelessWidget {
  const HistoryStat({super.key, required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return HistoryCard(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$value',
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.textMuted, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class HistoryRecentRow extends StatelessWidget {
  const HistoryRecentRow({
    super.key,
    required this.game,
    required this.me,
    required this.friend,
  });

  final FriendHistoryGame game;
  final FriendPerson me;
  final FriendPerson friend;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    return Container(
      margin: EdgeInsetsDirectional.only(bottom: tokens.spacing.sm),
      padding: EdgeInsetsDirectional.all(tokens.spacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(tokens.radius.md),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  _categoryLabel(context, game.category),
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(width: tokens.spacing.sm),
              Text(
                _dateLabel(context, game.playedAt),
                style: TextStyle(color: colors.textMuted, fontSize: 13),
              ),
            ],
          ),
          Text(
            l10n.friendHistoryRounds(game.sharedRounds),
            style: TextStyle(color: colors.textMuted, fontSize: 13),
          ),
          SizedBox(height: tokens.spacing.xs),
          if (game.comparable)
            Row(
              children: [
                Expanded(
                  child: _ScorePair(name: me.displayName, score: game.myScore),
                ),
                SizedBox(width: tokens.spacing.md),
                Expanded(
                  child: _ScorePair(
                    name: friend.displayName,
                    score: game.friendScore,
                  ),
                ),
              ],
            )
          else
            Text(
              l10n.friendHistoryDifferentRounds,
              style: TextStyle(color: colors.textSecondary, fontSize: 14),
            ),
        ],
      ),
    );
  }
}

class _ScorePair extends StatelessWidget {
  const _ScorePair({required this.name, required this.score});

  final String name;
  final int? score;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        // Not Expanded: the score stays next to its own name.
        Flexible(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: colors.textSecondary, fontSize: 14),
          ),
        ),
        SizedBox(width: GameTokens.of(context).spacing.sm),
        Text(
          '${score ?? 0}',
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class HistoryEmpty extends StatelessWidget {
  const HistoryEmpty({
    super.key,
    required this.title,
    required this.buttonLabel,
    required this.onPressed,
  });

  final String title;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    return Column(
      key: const Key('friend-history-empty'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.history_rounded, size: 48, color: colors.textMuted),
        SizedBox(height: tokens.spacing.md),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: tokens.spacing.lg),
        GameButton(
          key: const Key('friend-history-create-room'),
          label: buttonLabel,
          size: GameButtonSize.md,
          onPressed: onPressed,
        ),
      ],
    );
  }
}
