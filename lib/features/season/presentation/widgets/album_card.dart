import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/season/domain/entities/season_album.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/domain/season_catalog.dart';
import 'package:guess_party/features/season/presentation/season_art.dart';
import 'package:guess_party/features/season/presentation/season_palette.dart';
import 'package:guess_party/features/season/presentation/widgets/season_look.dart';
import 'package:guess_party/l10n/l10n.dart';

const _emptySlot = Color(0xFF7F93D8);
const _lockedRing = Color(0xFF4B5FA8);
const _lockedCard = Color(0xFF1E2F6B);
const _countGold = Color(0xFFFFD76A);

/// A started season of an album: its name, "complete" or how many characters
/// there are, and the set. What is not owned is a dashed "?" and the legendary
/// a dark shape.
class AlbumCard extends StatelessWidget {
  const AlbumCard({super.key, required this.season});

  final AlbumSeason season;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final collectable = [
      for (final id in SeasonCatalog.itemIds(season.id))
        if (_isCollectable(SeasonCatalog.kindOf(season.id, id))) id,
    ];
    final owned = [
      for (final id in collectable)
        if (season.item(id)?.owned ?? false) id,
    ];
    final legendaryId = SeasonCatalog.itemIds(season.id).firstWhere(
      (id) => SeasonCatalog.kindOf(season.id, id) == SeasonItemKind.legendary,
      orElse: () => '',
    );
    final legendary = season.item(legendaryId);
    final name = SeasonArt.shortName(l10n, season.id);
    return Semantics(
      label: season.isComplete
          ? l10n.seasonAlbumCardComplete(name)
          : l10n.seasonAlbumCard(name, owned.length, collectable.length),
      excludeSemantics: true,
      child: Container(
        key: Key('album-${season.id}'),
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(
          color: season.isComplete || owned.isNotEmpty
              ? SeasonArt.albumCard(season.id)
              : _lockedCard,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    name,
                    style: seasonText(
                      context,
                      size: 20,
                      weight: 800,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (season.isComplete)
                  const _Stamp()
                else
                  Text(
                    l10n.seasonOwnedCount(owned.length, collectable.length),
                    style: seasonText(
                      context,
                      size: 15,
                      weight: 700,
                      color: _countGold,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              spacing: 9,
              children: [
                if (legendary != null)
                  _Legendary(item: legendary, shown: legendary.owned),
                Expanded(
                  child: Column(
                    spacing: 9,
                    children: [
                      for (var i = 0; i < collectable.length; i += 2)
                        Row(
                          spacing: 9,
                          children: [
                            for (final id in collectable.skip(i).take(2))
                              Expanded(
                                child: Center(
                                  child: season.item(id)?.owned == true
                                      ? SeasonLook(
                                          item: season.item(id)!,
                                          size: 74,
                                        )
                                      : const _EmptySlot(),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static bool _isCollectable(SeasonItemKind? kind) =>
      kind == SeasonItemKind.avatar || kind == SeasonItemKind.victory;
}

class _Stamp extends StatelessWidget {
  const _Stamp();

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -4 * math.pi / 180,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        decoration: BoxDecoration(
          color: SeasonPalette.gold,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(color: SeasonPalette.goldEdge, offset: Offset(0, 3)),
          ],
        ),
        child: Text(
          context.l10n.seasonComplete,
          style: seasonText(
            context,
            size: 15,
            weight: 700,
            color: SeasonPalette.navy,
          ),
        ),
      ),
    );
  }
}

class _Legendary extends StatelessWidget {
  const _Legendary({required this.item, required this.shown});

  final SeasonItem item;
  final bool shown;

  @override
  Widget build(BuildContext context) {
    final look = SeasonLook(item: item, size: 118);
    return SizedBox(
      width: 128,
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: shown ? SeasonPalette.gold : _lockedRing,
                spreadRadius: 4,
              ),
            ],
          ),
          // Not won yet: the same picture, dark and half there.
          child: shown
              ? look
              : Opacity(
                  opacity: .55,
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.matrix(<double>[
                      0.12, 0, 0, 0, 0, //
                      0, 0.12, 0, 0, 0, //
                      0, 0, 0.12, 0, 0, //
                      0, 0, 0, 1, 0,
                    ]),
                    child: look,
                  ),
                ),
        ),
      ),
    );
  }
}

class _EmptySlot extends StatelessWidget {
  const _EmptySlot();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _DashedCircle(_emptySlot),
      child: SizedBox.square(
        dimension: 74,
        child: Center(
          child: Text(
            '؟',
            style: seasonText(
              context,
              size: 24,
              weight: 800,
              color: _emptySlot,
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedCircle extends CustomPainter {
  const _DashedCircle(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final radius = size.width / 2 - 1.5;
    final circumference = 2 * math.pi * radius;
    const dash = 9.0;
    final count = (circumference / (dash + 6)).round();
    final sweep = 2 * math.pi / count;
    for (var i = 0; i < count; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: size.center(Offset.zero), radius: radius),
        i * sweep,
        sweep * dash / (dash + 6),
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedCircle old) => old.color != color;
}

/// A season that has not started: its name and the day it does.
class UpcomingAlbumCard extends StatelessWidget {
  const UpcomingAlbumCard({super.key, required this.season});

  final Season season;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final name = SeasonArt.shortName(l10n, season.id);
    final start = SeasonArt.startsOn(l10n, season.startDay);
    return Semantics(
      label: '$name, $start',
      excludeSemantics: true,
      child: Container(
        key: Key('album-upcoming-${season.id}'),
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 8,
          children: [
            Flexible(
              child: Text(
                name,
                style: seasonText(
                  context,
                  size: 20,
                  weight: 800,
                  color: colors.textPrimary,
                ),
              ),
            ),
            Text(
              start,
              style: seasonText(
                context,
                size: 15,
                weight: 700,
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
