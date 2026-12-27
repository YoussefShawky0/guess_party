import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/services/app_icon_service.dart';
import 'package:guess_party/features/rewards/presentation/views/widgets/frame_tile.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// A launcher icon drawn like the phone draws it: corners of 27% of the side.
/// On a room narrower than [size] (a small phone) the whole picture shrinks.
class AppIconPicture extends StatelessWidget {
  const AppIconPicture({super.key, required this.icon, required this.size});

  final LauncherIcon icon;

  /// The side; the picture is decoded at this size, not at full size.
  final double size;

  @override
  Widget build(BuildContext context) {
    final cacheWidth = (size * MediaQuery.devicePixelRatioOf(context)).ceil();
    // Scaling a fixed square, not measuring: the tiles sit in an
    // IntrinsicHeight row, which cannot ask a LayoutBuilder.
    return ExcludeSemantics(
      child: FittedBox(
        child: SizedBox.square(
          dimension: size,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(size * .27),
            child: Image.asset(
              icon.asset,
              fit: BoxFit.cover,
              cacheWidth: cacheWidth,
            ),
          ),
        ),
      ),
    );
  }
}

/// One choice of the App icon page: the picture, its name and one caption
/// line. The chosen tile has a gold border.
class AppIconTile extends StatelessWidget {
  const AppIconTile({
    super.key,
    required this.icon,
    required this.title,
    required this.caption,
    required this.selected,
    required this.onTap,
  });

  final LauncherIcon icon;
  final String title;
  final String caption;
  final bool selected;

  /// Null while a change is being applied.
  final VoidCallback? onTap;

  static const double picture = 76;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final gold = frameGold(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(20);
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      label: '$title, $caption',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: colors.surface,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: selected ? gold : Colors.transparent,
                width: 3,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 14, 4, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIconPicture(icon: icon, size: picture),
                  const SizedBox(height: 7),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: softText(
                      context,
                      size: 15,
                      weight: 700,
                      color: colors.textPrimary,
                    ),
                  ),
                  Text(
                    caption,
                    textAlign: TextAlign.center,
                    style: softText(
                      context,
                      size: 13,
                      weight: selected ? 700 : 500,
                      color: selected && dark ? gold : colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
