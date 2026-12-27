import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// Style of the quiet text action under the vote button: the light secondary
/// text colour, readable on the page in both modes.
ButtonStyle quietActionStyle(BuildContext context) =>
    TextButton.styleFrom(foregroundColor: AppColors.of(context).textSecondary);

/// The confirm button, shown only once someone is picked. Its place is always
/// kept, so nothing jumps: before a pick it holds "voted 1 of 4" instead.
///
/// The button is laid out (but hidden) with the widest label any pick could
/// give, so it is as tall before the pick as after it. Long names are cut for
/// the same reason.
class VoteConfirmSlot extends StatelessWidget {
  const VoteConfirmSlot({
    super.key,
    this.buttonKey,
    required this.candidateNames,
    required this.pickedName,
    required this.submitted,
    required this.total,
    required this.onConfirm,
    this.sending = false,
  });

  static const int _longestName = 14;

  final Key? buttonKey;

  /// Every name that can be picked.
  final List<String> candidateNames;
  final String? pickedName;
  final int submitted;
  final int total;
  final VoidCallback onConfirm;
  final bool sending;

  static String _short(String name) {
    final letters = name.characters;
    return letters.length <= _longestName
        ? name
        : '${letters.take(_longestName - 1)}…';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = pickedName;
    final widest = candidateNames
        .map((candidate) => l10n.roundConfirmVote(_short(candidate)))
        .fold<String>('', (a, b) => b.length > a.length ? b : a);
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        Visibility(
          visible: name != null,
          maintainSize: true,
          maintainState: true,
          maintainAnimation: true,
          child: GameButton(
            key: buttonKey,
            label: name == null ? widest : l10n.roundConfirmVote(_short(name)),
            semanticLabel: name == null
                ? null
                : l10n.roundConfirmVoteSemantics(name),
            isLoading: sending,
            onPressed: name == null || sending ? null : onConfirm,
          ),
        ),
        if (name == null)
          Positioned.fill(
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: GameTokens.of(context).spacing.md,
                ),
                child: Text(
                  l10n.roundVotedCount(submitted, total),
                  textAlign: TextAlign.center,
                  style: softText(context, size: 14),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
