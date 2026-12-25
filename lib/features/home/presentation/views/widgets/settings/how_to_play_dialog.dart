import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/game/presentation/round/round_rules.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/page_header.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';

Future<void> showHowToPlayDialog({required BuildContext context}) {
  return Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => const _HowToPlayPage(),
    ),
  );
}

class _HowToPlayPage extends StatelessWidget {
  const _HowToPlayPage();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: AppColors.of(context).background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PageHeader(title: l10n.howToPlay),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                    children: [
                      _Step(
                        color: AppColors.stageInnocent,
                        title: l10n.howPlayWordTitle,
                        caption: l10n.howPlayWordBody,
                        picture: Text(
                          l10n.howPlayWordExample,
                          style: Theme.of(context).textTheme.headlineSmall!
                              .copyWith(
                                color: Colors.white,
                                fontSize: 17,
                                height: 1.3,
                              ),
                        ),
                      ),
                      _Step(
                        color: AppColors.stageTalk,
                        title: l10n.howPlayHintTitle,
                        caption: l10n.howPlayHintBody,
                        picture: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _CrewPicture(asset: 'tall_look', width: 47),
                            _CrewPicture(asset: 'round_look', width: 47),
                          ],
                        ),
                      ),
                      _Step(
                        color: AppColors.stageVote,
                        title: l10n.howPlayVoteTitle,
                        caption: l10n.howPlayVoteBody,
                        picture: const _VotePicture(),
                      ),
                      _Step(
                        color: AppColors.stageImposter,
                        title: l10n.howPlayRevealTitle,
                        caption: l10n.howPlayRevealBody(
                          correctVotePoints,
                          imposterEscapePoints,
                        ),
                        picture: const _CrewPicture(
                          asset: 'imposter_calm',
                          width: 72,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const _ModeCard(),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
                  child: GameButton(
                    label: l10n.howPlayAction,
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.color,
    required this.title,
    required this.caption,
    required this.picture,
  });

  final Color color;
  final String title;
  final String caption;
  final Widget picture;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        spacing: 14,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 96,
              height: 96,
              alignment: Alignment.center,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(22),
              ),
              child: picture,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall!.copyWith(
                    fontSize: 18,
                    height: 1.3,
                  ),
                ),
                Text(caption, style: softText(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CrewPicture extends StatelessWidget {
  const _CrewPicture({required this.asset, required this.width});

  final String asset;
  final double width;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/crew/$asset.png',
    width: width,
    filterQuality: FilterQuality.medium,
  );
}

class _VotePicture extends StatelessWidget {
  const _VotePicture();

  Widget _face(String id, double size, Color border, double stroke) {
    return DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, color: border),
      child: Padding(
        padding: EdgeInsets.all(stroke),
        child: PlayerAvatar(name: '', avatarId: id, size: size - 2 * stroke),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 90,
      height: 40,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _face('a09', 30, Colors.white, 2),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: _face('a05', 30, Colors.white, 2),
          ),
          _face('a14', 40, GameTokens.of(context).reward.gold, 3),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _mode(context, l10n.howPlayOnline, l10n.howPlayOnlineBody),
            const VerticalDivider(
              width: 21,
              thickness: 1,
              color: AppColors.buttonPrimaryEdge,
            ),
            _mode(context, l10n.howPlayShared, l10n.howPlaySharedBody),
          ],
        ),
      ),
    );
  }

  Widget _mode(BuildContext context, String title, String caption) => Expanded(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall!.copyWith(fontSize: 17, height: 1.3),
        ),
        const SizedBox(height: 8),
        Text(caption, textAlign: TextAlign.center, style: softText(context)),
      ],
    ),
  );
}
