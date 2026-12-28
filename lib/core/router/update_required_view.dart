import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// The page of an app that is too old to play. It never navigates: the router
/// sends the player on as soon as the gate opens.
class UpdateRequiredView extends StatefulWidget {
  const UpdateRequiredView({
    super.key,
    required this.storeUpdate,
    required this.onUpdate,
    required this.onRetry,
  });

  /// Whether this build can update itself from the store. Other builds only
  /// tell the player where to get the new version.
  final bool storeUpdate;
  final Future<void> Function() onUpdate;

  /// Asks the server again: null without a good answer, true when this version
  /// is still too old, false when the gate has opened.
  final Future<bool?> Function() onRetry;

  @override
  State<UpdateRequiredView> createState() => _UpdateRequiredViewState();
}

enum _Notice { none, stillOld, noAnswer }

class _UpdateRequiredViewState extends State<UpdateRequiredView> {
  bool _busy = false;
  _Notice _notice = _Notice.none;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    await action();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _retry() => _run(() async {
    final stillOld = await widget.onRetry();
    if (!mounted) return;
    setState(() {
      _notice = switch (stillOld) {
        null => _Notice.noAnswer,
        true => _Notice.stillOld,
        false => _Notice.none,
      };
    });
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/images/crew/tall_look.png',
                      height: 140,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.updateRequiredTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontSize: 22, color: colors.textPrimary),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.updateRequiredBody,
                      textAlign: TextAlign.center,
                      style: softText(context),
                    ),
                    const SizedBox(height: 24),
                    if (widget.storeUpdate) ...[
                      GameButton(
                        label: l10n.updateRequiredUpdateNow,
                        onPressed: _busy ? null : () => _run(widget.onUpdate),
                      ),
                    ] else
                      Text(
                        l10n.updateRequiredAskFriend,
                        textAlign: TextAlign.center,
                        style: softText(context, weight: 600),
                      ),
                    const SizedBox(height: 12),
                    GameButton(
                      label: l10n.updateRequiredTryAgain,
                      variant: GameButtonVariant.secondary,
                      isLoading: _busy,
                      onPressed: _busy ? null : _retry,
                    ),
                    if (_notice != _Notice.none) ...[
                      const SizedBox(height: 12),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          _notice == _Notice.stillOld
                              ? l10n.updateRequiredStillOld
                              : l10n.updateRequiredNoAnswer,
                          textAlign: TextAlign.center,
                          style: softText(context),
                        ),
                      ),
                    ],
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
