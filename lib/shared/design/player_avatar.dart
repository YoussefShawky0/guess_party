import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';

/// The username's initial in a circle. The color comes from a fixed palette
/// and only depends on the name, so a player always looks the same.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    required this.name,
    this.size = 40,
    this.showDot = false,
    this.avatarId,
    this.frameId = FrameId.plain,
    this.fitFrame = false,
  });

  final String name;

  /// The face diameter. A frame is painted outside this box, unless
  /// [fitFrame] is set.
  final double size;

  /// [size] is the whole square the avatar may use: a framed face shrinks
  /// (see [faceIn]) so that its frame ends at that square. The widget is
  /// [size] wide and high either way, so rows keep their size.
  final bool fitFrame;

  /// Drawn around the face; the 640 px frame pictures are 1.667 x the avatar
  /// (the face is 384 px in the middle).
  final FrameId frameId;

  /// How far a frame reaches past the face on each side, as part of [size].
  static const frameOverhang = (640 / 384 - 1) / 2;

  /// The smallest face that still gets its frame. Below it the frame is only
  /// a smudge, so it is left out and takes no room. The Home tab face (29) is
  /// the smallest one that is framed.
  static const minFramedFace = 28.0;

  static bool _drawsFrame(double size, FrameId frame) =>
      frame != FrameId.plain && size >= minFramedFace;

  /// Layout room to keep free on each side of a face of [size] so that
  /// [frame] touches nothing. Zero for the plain avatar and for a face too
  /// small to be framed.
  static double roomFor(double size, FrameId frame) =>
      _drawsFrame(size, frame) ? size * frameOverhang : 0;

  /// The face diameter to use so that the face and its [frame] together fit a
  /// [box]-sized square. The plain face (or one that would be too small to
  /// frame) keeps the whole [box].
  static double faceIn(double box, FrameId frame) =>
      framedIn(box, frame) ? box / (1 + 2 * frameOverhang) : box;

  /// Whether a face fitted into [box] still gets its [frame].
  static bool framedIn(double box, FrameId frame) =>
      _drawsFrame(box / (1 + 2 * frameOverhang), frame);

  /// Catalog id of an illustrated avatar. When null or unknown the letter
  /// avatar is shown instead.
  final String? avatarId;

  /// Warning-yellow dot (for example "account not secured yet").
  final bool showDot;

  /// Stable across runs and platforms (unlike `String.hashCode`).
  static int stableHash(String value) {
    var hash = 0;
    for (final unit in value.trim().toLowerCase().codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return hash;
  }

  static Color colorFor(String name) =>
      AppColors.avatarColors[stableHash(name) % AppColors.avatarColors.length];

  /// The colour behind the face: the PNG's own for a valid [avatarId], else
  /// the letter colour.
  static Color backgroundFor({required String name, String? avatarId}) =>
      AvatarCatalog.isValid(avatarId)
      ? AvatarCatalog.backgroundOf(avatarId!)
      : colorFor(name);

  static String initialOf(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) => fitFrame
      ? SizedBox.square(
          dimension: size,
          child: Center(
            child: _face(
              context,
              faceIn(size, frameId),
              // A box too small to hold a frame gets none: the face keeps
              // the whole box.
              framedIn(size, frameId) ? frameId : FrameId.plain,
            ),
          ),
        )
      : _face(context, size, frameId);

  Widget _face(BuildContext context, double size, FrameId frameId) {
    final color = colorFor(name);
    final onColor =
        ThemeData.estimateBrightnessForColor(color) == Brightness.dark
        ? Colors.white
        : AppColors.textDark;
    final dot = size * 0.3;
    final frameAsset = _drawsFrame(size, frameId) ? frameId.asset : null;
    final overhang = size * frameOverhang;

    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: AvatarCatalog.isValid(avatarId)
                  ? ClipOval(
                      child: Image.asset(
                        AvatarCatalog.assetFor(avatarId!),
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.medium,
                        excludeFromSemantics: true,
                      ),
                    )
                  : DecoratedBox(
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          initialOf(name),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: onColor,
                                fontSize: size * 0.45,
                                height: 1,
                              ),
                        ),
                      ),
                    ),
            ),
            if (frameAsset != null)
              Positioned(
                left: -overhang,
                top: -overhang,
                right: -overhang,
                bottom: -overhang,
                child: IgnorePointer(
                  child: Image.asset(
                    frameAsset,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.medium,
                    excludeFromSemantics: true,
                    // A missing frame must never hide the face.
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            if (showDot)
              PositionedDirectional(
                end: -dot * 0.1,
                bottom: -dot * 0.1,
                child: Container(
                  key: const Key('player-avatar-dot'),
                  width: dot,
                  height: dot,
                  decoration: BoxDecoration(
                    color: AppColors.warning,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      width: 2,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
