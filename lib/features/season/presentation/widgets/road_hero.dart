import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guess_party/features/season/presentation/widgets/season_cat.dart';
import 'package:guess_party/features/season/presentation/widgets/season_top_bar.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/features/season/presentation/season_palette.dart';

const _heroBlue = Color(0xFF1C4D8D);
const _rays = Color(0xFF25589A);
const _buttonBlue = Color(0xFF133A6B);
const _subtitle = Color(0xFFDBE2EF);

/// The blue top of the road page: back, title, balance, the cat, the name of
/// the season and one line under it. The cat and the name open the season
/// page. The colours are the same in both themes, like every coloured stage.
class RoadHero extends StatelessWidget {
  const RoadHero({
    super.key,
    required this.name,
    required this.subtitle,
    required this.coins,
    required this.onSeason,
  });

  final String name;
  final String subtitle;
  final int? coins;

  /// Null while there is no season page to go to.
  final VoidCallback? onSeason;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)),
      child: ColoredBox(
        color: _heroBlue,
        child: CustomPaint(
          painter: const _RaysPainter(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: 282 + top),
            child: Column(
              children: [
                SizedBox(height: top + 18),
                SeasonTopBar(
                  button: _buttonBlue,
                  foreground: Colors.white,
                  title: context.l10n.seasonRoadTitle,
                  coins: coins,
                ),
                Semantics(
                  button: onSeason != null,
                  label: '$name, $subtitle',
                  excludeSemantics: true,
                  onTap: onSeason,
                  child: InkWell(
                    key: const Key('road-hero'),
                    onTap: onSeason,
                    child: Column(
                      children: [
                        // The cat starts 10 px above the end of the top bar.
                        SizedBox(
                          height: 146,
                          child: OverflowBox(
                            maxHeight: 162,
                            alignment: Alignment.topCenter,
                            child: Transform.translate(
                              offset: const Offset(0, -11.5),
                              child: const SeasonCat(size: 162),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                          child: Column(
                            children: [
                              Text(
                                name,
                                textAlign: TextAlign.center,
                                style: seasonText(
                                  context,
                                  size: 25,
                                  weight: 800,
                                  color: Colors.white,
                                ).copyWith(height: 1.2),
                              ),
                              Text(
                                subtitle,
                                textAlign: TextAlign.center,
                                style: seasonText(
                                  context,
                                  size: 15,
                                  color: _subtitle,
                                ).copyWith(height: 1.35),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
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

/// 14 lighter wedges around the cat.
class _RaysPainter extends CustomPainter {
  const _RaysPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, 165);
    final paint = Paint()..color = _rays;
    for (var i = 0; i < 14; i++) {
      final a = i * 2 * math.pi / 14;
      final b = a + math.pi / 14;
      canvas.drawPath(
        Path()
          ..moveTo(centre.dx, centre.dy)
          ..lineTo(centre.dx + 400 * math.cos(a), centre.dy + 400 * math.sin(a))
          ..lineTo(centre.dx + 400 * math.cos(b), centre.dy + 400 * math.sin(b))
          ..close(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) => false;
}
