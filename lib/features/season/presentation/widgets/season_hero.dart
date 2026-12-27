import 'package:flutter/material.dart';
import 'package:guess_party/features/season/presentation/season_art.dart';
import 'package:guess_party/features/season/presentation/widgets/season_top_bar.dart';
import 'package:guess_party/features/season/presentation/season_palette.dart';

const _buttonPlum = Color(0xFF4A1A56);
const _subtitle = Color(0xFFFFE9C4);

/// The sunset over the pyramids with the name of the season and what is left
/// of it. The picture and its colours are the same in both themes.
class SeasonHero extends StatelessWidget {
  const SeasonHero({
    super.key,
    required this.name,
    required this.subtitle,
    required this.coins,
  });

  final String name;
  final String? subtitle;
  final int coins;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: 238 + top),
        child: Stack(
          children: [
            Positioned.fill(
              child: ExcludeSemantics(
                child: Image.asset(
                  SeasonArt.pharaohsScene,
                  fit: BoxFit.cover,
                  alignment: Alignment.bottomCenter,
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: top + 18),
                SeasonTopBar(
                  button: _buttonPlum,
                  foreground: Colors.white,
                  coins: coins,
                ),
                // Room for the scene, then the title in the corner.
                const SizedBox(height: 103),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(22, 0, 22, 16),
                  child: Semantics(
                    header: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: seasonText(
                            context,
                            size: 29,
                            weight: 800,
                            color: Colors.white,
                          ).copyWith(height: 1.15),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: seasonText(
                              context,
                              size: 15,
                              weight: 600,
                              color: _subtitle,
                            ).copyWith(height: 1.35),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
