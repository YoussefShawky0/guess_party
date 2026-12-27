import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/services/app_icon_service.dart';
import 'package:guess_party/features/home/presentation/views/widgets/app_icon_tile.dart';
import 'package:guess_party/features/rewards/presentation/views/widgets/frame_tile.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/page_header.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

/// "App icon": the icon in use, the free icons and the Mystery Collection.
///
/// The phone remembers the choice, so this page keeps no copy beyond what it
/// shows: it reads the icon again whenever the app comes back to the front.
/// An icon of the collection can be looked at but never applied.
class AppIconView extends StatefulWidget {
  const AppIconView({super.key, required this.service});

  final AppIconService service;

  @override
  State<AppIconView> createState() => _AppIconViewState();
}

class _AppIconViewState extends State<AppIconView> with WidgetsBindingObserver {
  static const _free = [LauncherIcon.classic, LauncherIcon.sunset];
  static const _packTop = [
    LauncherIcon.night,
    LauncherIcon.door,
    LauncherIcon.face,
  ];
  static const _packBottom = [LauncherIcon.shadow, LauncherIcon.lens];

  LauncherIcon _inUse = LauncherIcon.classic;
  LauncherIcon _selected = LauncherIcon.classic;
  bool _applying = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refresh());
  }

  /// A failed read keeps what is shown: classic at first, never a dead page.
  Future<void> _refresh() async {
    if (_applying) return;
    final LauncherIcon icon;
    try {
      icon = await widget.service.current();
    } catch (_) {
      return;
    }
    if (!mounted || _applying) return;
    setState(() {
      // A choice the player has not touched follows the phone.
      if (_selected == _inUse) _selected = icon;
      _inUse = icon;
    });
  }

  Future<void> _apply() async {
    final icon = _selected;
    if (_applying || !icon.isFree || icon == _inUse) return;
    setState(() => _applying = true);
    LauncherIcon? result;
    try {
      result = await widget.service.apply(icon);
    } catch (_) {
      result = null;
    }
    if (!mounted) return;
    final done = result == icon;
    setState(() {
      _applying = false;
      if (result != null) _inUse = result;
    });
    final l10n = context.l10n;
    if (done) {
      ErrorSnackBar.showSuccess(context, l10n.appIconChanged);
    } else {
      ErrorSnackBar.show(context, l10n.appIconFailed);
    }
  }

  void _select(LauncherIcon icon) {
    if (_applying) return;
    setState(() => _selected = icon);
  }

  Widget _tile(LauncherIcon icon) {
    final l10n = context.l10n;
    return AppIconTile(
      key: Key('app-icon-tile-${icon.name}'),
      icon: icon,
      title: l10n.launcherIconName(icon),
      caption: icon == _inUse
          ? l10n.appIconInUse
          : icon.isFree
          ? l10n.appIconFree
          : l10n.appIconSoon,
      selected: icon == _selected,
      onTap: _applying ? null : () => _select(icon),
    );
  }

  Widget _row(List<LauncherIcon> icons) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [for (final icon in icons) Expanded(child: _tile(icon))],
    ),
  );

  Widget _button() {
    final l10n = context.l10n;
    final canApply = _selected.isFree && _selected != _inUse;
    return GameButton(
      key: const Key('app-icon-button'),
      label: _selected == _inUse
          ? l10n.appIconInUse
          : canApply
          ? l10n.appIconUse
          : l10n.appIconPackSoon,
      variant: GameButtonVariant.reward,
      fontSize: 18,
      isLoading: _applying,
      onPressed: canApply ? () => unawaited(_apply()) : null,
    );
  }

  /// Stays on screen: the free icons are at the top of a page longer than most
  /// phones, and the button must be seen right after picking one.
  Widget _bottom() {
    final canApply = _selected.isFree && _selected != _inUse;
    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(17, 8, 17, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                if (canApply)
                  Text(
                    context.l10n.appIconNote,
                    key: const Key('app-icon-note'),
                    textAlign: TextAlign.center,
                    style: softText(context),
                  ),
                _button(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: AppColors.of(context).background,
      bottomNavigationBar: _bottom(),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Stage(icon: _selected),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(17, 10, 17, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      _Header(title: l10n.appIconFree),
                      _row(_free),
                      _Header(
                        title: l10n.appIconPack,
                        note: l10n.appIconSoon,
                        noteColor:
                            Theme.of(context).brightness == Brightness.dark
                            ? frameGold(context)
                            : AppColors.of(context).textSecondary,
                      ),
                      _row(_packTop),
                      _row(_packBottom),
                    ],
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

/// The blue top: back button, title, the chosen icon big and the app's name.
class _Stage extends StatelessWidget {
  const _Stage({required this.icon});

  final LauncherIcon icon;

  static const double _picture = 122;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.stageTalk,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
        ),
        child: Padding(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  // The stage is blue in both themes, so the title row uses
                  // the dark colours of the theme.
                  Theme(
                    data: theme.copyWith(
                      extensions: const [AppColorsTheme.dark, GameTokens.dark],
                    ),
                    child: PageHeader(
                      title: context.l10n.appIconTitle,
                      buttonColor: AppColors.surface,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 14),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(_picture * .27),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x66000000),
                          offset: Offset(0, 8),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                    child: AppIconPicture(
                      key: const Key('app-icon-hero'),
                      icon: icon,
                      size: _picture,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                    child: Text(
                      context.l10n.appName,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontSize: 15,
                        height: 1.2,
                        color: Colors.white,
                      ),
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

class _Header extends StatelessWidget {
  const _Header({required this.title, this.note, this.noteColor});

  final String title;
  final String? note;
  final Color? noteColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(3, 8, 3, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        spacing: 8,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: 18,
                  color: AppColors.of(context).textPrimary,
                ),
              ),
            ),
          ),
          if (note != null)
            Text(
              note!,
              style: softText(context, size: 15, weight: 700, color: noteColor),
            ),
        ],
      ),
    );
  }
}
