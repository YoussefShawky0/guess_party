import 'package:flutter/material.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/presentation/views/widgets/local_role_reveal/reveal_card_frame.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

/// Pass-the-phone step: the back of the playing card. Shows who the device
/// goes to; the role is on the other side.
class PassPhoneCard extends StatelessWidget {
  final Player player;
  final bool isTablet;

  const PassPhoneCard({
    super.key,
    required this.player,
    required this.isTablet,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final glyphStyle = (textTheme.headlineMedium ?? const TextStyle()).copyWith(
      color: Colors.white.withValues(alpha: 0.08),
      fontSize: isTablet ? 34 : 28,
    );

    return RevealCardFrame(
      face: AppColors.primary,
      edge: AppColors.buttonPrimaryEdge,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Card-back pattern: the game's own question mark, tilted.
          RepaintBoundary(
            child: CustomPaint(
              painter: _GlyphPatternPainter(
                style: glyphStyle,
                textDirection: Directionality.of(context),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(isTablet ? 28 : 20),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: ScaleDownToFit(child: _whoIsNext(context)),
                  ),
                ),
                const SizedBox(height: 12),
                _protectHint(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _whoIsNext(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: PlayerAvatar(
            name: player.username,
            size: isTablet ? 112 : 96,
            avatarId: AvatarCatalog.resolve(
              player.avatarId,
              seed: player.userId,
            ),
          ),
        ),
        SizedBox(height: isTablet ? 24 : 20),
        Text(
          context.l10n.passPhoneTo,
          textAlign: TextAlign.center,
          style: textTheme.titleMedium?.copyWith(
            color: Colors.white.withValues(alpha: 0.8),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          player.username,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: (isTablet ? textTheme.displayMedium : textTheme.displaySmall)
              ?.copyWith(color: Colors.white),
        ),
      ],
    );
  }

  Widget _protectHint(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FaIcon(
            FontAwesomeIcons.eyeSlash,
            color: Colors.white,
            size: isTablet ? 18 : 14,
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              context.l10n.protectRole,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tiles tilted question marks over the card, alternating direction.
class _GlyphPatternPainter extends CustomPainter {
  _GlyphPatternPainter({required this.style, required this.textDirection});

  final TextStyle style;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    final glyph = TextPainter(
      text: TextSpan(text: '?', style: style),
      textDirection: textDirection,
    )..layout();
    final step = (style.fontSize ?? 28) * 1.9;
    var row = 0;
    for (var y = step / 2; y < size.height + step; y += step, row++) {
      final shift = row.isOdd ? step / 2 : 0.0;
      var col = 0;
      for (var x = shift; x < size.width + step; x += step, col++) {
        canvas
          ..save()
          ..translate(x, y)
          ..rotate((row + col).isEven ? -0.3 : 0.3);
        glyph.paint(canvas, Offset(-glyph.width / 2, -glyph.height / 2));
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_GlyphPatternPainter old) =>
      old.style != style || old.textDirection != textDirection;
}
