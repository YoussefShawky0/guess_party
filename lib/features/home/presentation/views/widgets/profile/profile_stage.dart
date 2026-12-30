import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/name_color.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/presentation/code_actions.dart';

import 'profile_case_board.dart';

const double _avatarSize = 108;
const double _ring = 4;

/// The case board at the top of Me, with the avatar, name and friend code.
/// It extends behind the status bar and looks the same in both themes.
class ProfileStage extends StatelessWidget {
  const ProfileStage({
    super.key,
    required this.userInfo,
    required this.onEditAvatar,
    this.friendCode,
    this.frameId = FrameId.plain,
    this.nameColor = NameColor.none,
  });

  final UserInfo userInfo;
  final VoidCallback onEditAvatar;

  /// Replaces the white avatar ring and reserves room for the larger frame.
  final FrameId frameId;

  /// The owner's season name colour, outlined in the board's ink.
  final NameColor nameColor;

  /// Null while the code is unavailable. The pill is hidden in that case.
  final String? friendCode;

  @override
  Widget build(BuildContext context) {
    final canPop = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
    final statusTop = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemBars(Theme.of(context), onColour: true),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
        child: LayoutBuilder(
          builder: (context, constraints) =>
              _layout(context, constraints.maxWidth, statusTop, canPop),
        ),
      ),
    );
  }

  Widget _layout(
    BuildContext context,
    double width,
    double statusTop,
    bool canPop,
  ) {
    final backSpace = canPop ? 24.0 : 0.0;
    final room = PlayerAvatar.roomFor(_avatarSize - 2 * _ring, frameId);
    var avatarTop = backSpace + 38 + room;
    ProfileCaseBoardGeometry boardAt(double lowerShift) =>
        ProfileCaseBoardGeometry(
          width: width,
          statusTop: statusTop,
          topShift: backSpace,
          lowerShift: lowerShift,
          avatarTop: avatarTop,
        );
    var board = boardAt(0);
    final center = width / 2;
    final avatarHalf = _avatarSize / 2 + room;
    final avatarBand = Rect.fromLTRB(
      center - avatarHalf,
      0,
      center + avatarHalf,
      double.infinity,
    );
    if (board.photoBounds.take(2).any(avatarBand.overlaps)) {
      avatarTop = board.upperPhotoBottom - statusTop + room + 6;
    }
    final shift = avatarTop - (backSpace + 38) + room;
    board = boardAt(shift);
    final avatarRect = Rect.fromLTWH(
      center - _avatarSize / 2,
      statusTop + avatarTop,
      _avatarSize,
      _avatarSize,
    );

    final freeWidth = math.max(
      0.0,
      board.sceneWidth - 2 * (104 * board.scale + 8),
    );
    final fullWidth = math.max(0.0, board.sceneWidth - 16);
    final name = userInfo.username;
    final fit = _measureName(context, name, freeWidth, fullWidth);
    final nameTop = fit.belowPhotos
        ? board.lowerPhotoBottom + 8
        : avatarRect.bottom + room + 6;
    final nameRect = Rect.fromLTWH(
      center - fit.size.width / 2,
      nameTop,
      fit.size.width,
      fit.size.height,
    );
    final color = nameColor.on(profileCaseBoardInk);
    final nameStyle = fit.style.copyWith(color: color ?? Colors.white);

    final code = friendCode;
    final hasCode = code != null && code.isNotEmpty;
    final codeLabel = context.l10n.profileFriendCode;
    final formatted = hasCode ? formatFriendCode(code) : '';
    final codeStyle = softText(context, size: 14, color: Colors.white).copyWith(
      height: 24 / 14,
      inherit: false,
      leadingDistribution: TextLeadingDistribution.even,
    );
    final codeHeavy =
        softText(context, size: 14, weight: 700, color: Colors.white).copyWith(
          height: 24 / 14,
          inherit: false,
          leadingDistribution: TextLeadingDistribution.even,
        );
    final labelSize = hasCode
        ? _measure(context, codeLabel, codeStyle).size
        : Size.zero;
    final numberSize = hasCode
        ? _measure(
            context,
            formatted,
            codeHeavy,
            direction: TextDirection.ltr,
          ).size
        : Size.zero;
    final pillWidth =
        labelSize.width.ceilToDouble() + numberSize.width.ceilToDouble() + 29;
    final [lowerLeft, lowerRight] = board.photoBounds.skip(2).toList();
    final pillGap =
        2 * math.min(center - lowerLeft.right, lowerRight.left - center) - 8;
    final pillBelow = pillWidth > pillGap;
    final pillTop = math.max(
      nameRect.bottom + 4,
      pillBelow ? board.lowerPhotoBottom + 8 : 0,
    );
    final pillHeight =
        6.0 +
        (pillWidth > fullWidth
            ? labelSize.height + numberSize.height
            : math.max(labelSize.height, numberSize.height));
    final tapHeight = math.max(44.0, pillHeight);
    final tapTop = pillTop - (tapHeight - pillHeight) / 2;
    final height = math.max(
      statusTop + backSpace + 300,
      math.max(
        board.lowerPhotoBottom + 29,
        (hasCode ? tapTop + tapHeight : nameRect.bottom) + 16,
      ),
    );

    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          Positioned.fill(child: ProfileCaseBoard(geometry: board)),
          Positioned(
            left: avatarRect.left,
            top: avatarRect.top,
            width: _avatarSize,
            height: _avatarSize,
            child: _AvatarButton(
              userInfo: userInfo,
              onTap: onEditAvatar,
              frameId: frameId,
            ),
          ),
          if (color != null)
            Positioned.fromRect(
              rect: nameRect,
              child: ExcludeSemantics(
                child: RichText(
                  text: TextSpan(
                    text: fit.display,
                    style: fit.style.copyWith(
                      foreground: Paint()
                        ..color = profileCaseBoardInk
                        ..style = PaintingStyle.stroke
                        ..strokeWidth = 5
                        ..strokeJoin = StrokeJoin.round,
                    ),
                  ),
                  locale: Localizations.localeOf(context),
                  textScaler: MediaQuery.textScalerOf(context),
                  textAlign: TextAlign.center,
                  maxLines: fit.lines,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          Positioned.fromRect(
            rect: nameRect,
            child: Text.rich(
              TextSpan(text: fit.display, semanticsLabel: name),
              textAlign: TextAlign.center,
              maxLines: fit.lines,
              overflow: TextOverflow.ellipsis,
              style: nameStyle,
            ),
          ),
          if (hasCode)
            Positioned(
              top: tapTop,
              left: center - math.min(fullWidth, pillWidth) / 2,
              width: math.min(fullWidth, pillWidth),
              height: tapHeight,
              child: _CodePill(
                code: code,
                label: codeLabel,
                formatted: formatted,
                labelStyle: codeStyle,
                codeStyle: codeHeavy,
              ),
            ),
          if (canPop)
            PositionedDirectional(
              top: statusTop + 4,
              start: 4,
              width: 48,
              height: 48,
              child: const BackButton(color: Colors.white),
            ),
        ],
      ),
    );
  }
}

({Size size, bool overflow}) _measure(
  BuildContext context,
  String text,
  TextStyle style, {
  double width = double.infinity,
  int lines = 1,
  TextDirection? direction,
}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textAlign: TextAlign.center,
    textDirection: direction ?? Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    locale: Localizations.localeOf(context),
    maxLines: lines,
    ellipsis: '…',
  )..layout(maxWidth: width);
  final result = (size: painter.size, overflow: painter.didExceedMaxLines);
  painter.dispose();
  return result;
}

({String display, Size size, TextStyle style, int lines, bool belowPhotos})
_measureName(
  BuildContext context,
  String name,
  double freeWidth,
  double fullWidth,
) {
  final words = RegExp(r'\S+').allMatches(name).toList();
  final baseStyle =
      softText(context, size: 30, weight: 800, color: Colors.white).copyWith(
        height: 40 / 30,
        inherit: false,
        leadingDistribution: TextLeadingDistribution.even,
      );

  String? wrapAtSpace(TextStyle style, double width, {bool ellipsis = false}) {
    bool fits(String text) =>
        !_measure(context, text, style, width: width).overflow;
    if (!ellipsis &&
        words.any((word) => !fits(name.substring(word.start, word.end)))) {
      return null;
    }
    for (final word in words.skip(1).toList().reversed) {
      final first = name.substring(0, word.start).trimRight();
      final second = name.substring(word.start);
      if (fits(first) && (ellipsis || fits(second))) return '$first\n$second';
    }
    return null;
  }

  for (final (width, lines, minimum, below) in [
    (freeWidth, 1, 24, false),
    (freeWidth, 2, 20, false),
    (fullWidth, 1, 20, true),
  ]) {
    for (var size = 30; size >= minimum; size--) {
      final style = baseStyle.copyWith(fontSize: size.toDouble());
      final display = lines == 1 ? name : wrapAtSpace(style, width);
      if (display == null) continue;
      final metrics = _measure(
        context,
        display,
        style,
        width: width,
        lines: lines,
      );
      if (!metrics.overflow) {
        return (
          display: display,
          size: Size(
            lines == 1 ? math.min(width, metrics.size.width.ceil() + 1) : width,
            metrics.size.height,
          ),
          style: style,
          lines: lines,
          belowPhotos: below,
        );
      }
    }
  }

  final style = baseStyle.copyWith(fontSize: 20);
  final wrapped = wrapAtSpace(style, fullWidth, ellipsis: true);
  final display = wrapped ?? name;
  final lines = wrapped == null ? 1 : 2;
  final metrics = _measure(
    context,
    display,
    style,
    width: fullWidth,
    lines: lines,
  );
  return (
    display: display,
    size: Size(fullWidth, metrics.size.height),
    style: style,
    lines: lines,
    belowPhotos: true,
  );
}

/// The whole avatar is the button; the gold "Change" badge sits on its corner.
class _AvatarButton extends StatelessWidget {
  const _AvatarButton({
    required this.userInfo,
    required this.onTap,
    required this.frameId,
  });

  final UserInfo userInfo;
  final VoidCallback onTap;
  final FrameId frameId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const outer = _avatarSize;

    return Semantics(
      button: true,
      label: l10n.changeAvatar,
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        key: const Key('profile-avatar-edit'),
        onTap: onTap,
        radius: outer / 2,
        child: SizedBox(
          width: outer,
          height: outer,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(_ring),
                decoration: BoxDecoration(
                  color: frameId == FrameId.plain
                      ? Colors.white
                      : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: PlayerAvatar(
                  name: userInfo.username,
                  size: _avatarSize - _ring * 2,
                  avatarId: AvatarCatalog.resolve(
                    userInfo.avatarId,
                    seed: userInfo.id,
                  ),
                  frameId: frameId,
                ),
              ),
              PositionedDirectional(
                start: -6,
                bottom: 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 0,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.rewardGold,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    l10n.profileChange,
                    style: softText(
                      context,
                      size: 14,
                      weight: 700,
                      color: AppColors.textDark,
                    ).copyWith(height: 25 / 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Copies the friend code on tap. The code reads left to right in either locale.
class _CodePill extends StatelessWidget {
  const _CodePill({
    required this.code,
    required this.label,
    required this.formatted,
    required this.labelStyle,
    required this.codeStyle,
  });

  final String code;
  final String label;
  final String formatted;
  final TextStyle labelStyle;
  final TextStyle codeStyle;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label: $formatted',
      hint: context.l10n.friendCodeCopy,
      excludeSemantics: true,
      onTap: () => copyFriendCode(context, code),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: const Key('profile-friend-code'),
          customBorder: const StadiumBorder(),
          onTap: () => copyFriendCode(context, code),
          child: Center(
            child: DecoratedBox(
              key: const Key('profile-code-shape'),
              decoration: const ShapeDecoration(
                color: Color(0x99050D18),
                shape: StadiumBorder(),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 3,
                ),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 3,
                  children: [
                    Text(label, style: labelStyle),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(formatted, style: codeStyle),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
