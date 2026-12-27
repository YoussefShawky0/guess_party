import 'package:flutter/material.dart';
import 'package:guess_party/features/season/presentation/season_art.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';

/// The Pharaoh Cat: the animated picture, or the still avatar when the phone
/// asks for reduced motion (or the animation cannot be read).
class SeasonCat extends StatelessWidget {
  const SeasonCat({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    Widget still() => ClipOval(
      child: Image.asset(
        AvatarCatalog.assetFor('a53'),
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: MediaQuery.disableAnimationsOf(context)
            ? still()
            : Image.asset(
                SeasonArt.animatedCat,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => still(),
              ),
      ),
    );
  }
}
