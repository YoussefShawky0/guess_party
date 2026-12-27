import 'package:flutter/material.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/presentation/season_art.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';

/// The round picture of a season item: the character, or the victory move on
/// its teal background. Frames have no round picture.
class SeasonLook extends StatelessWidget {
  const SeasonLook({super.key, required this.item, required this.size});

  final SeasonItem item;
  final double size;

  static const victoryBackground = Color(0xFF0F766E);

  @override
  Widget build(BuildContext context) {
    final path = item.isAvatar
        ? AvatarCatalog.assetFor(item.lookId)
        : SeasonArt.pyramid;
    return ExcludeSemantics(
      child: ClipOval(
        child: ColoredBox(
          color: item.isAvatar
              ? AvatarCatalog.backgroundOf(item.lookId)
              : victoryBackground,
          // The victory picture sits a little inside its disc, as drawn.
          child: Padding(
            padding: EdgeInsets.all(item.isAvatar ? 0 : size * 5 / 104),
            child: Image.asset(
              path,
              width: item.isAvatar ? size : size * 94 / 104,
              height: item.isAvatar ? size : size * 94 / 104,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      ),
    );
  }
}
