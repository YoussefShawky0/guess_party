import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';
import 'package:guess_party/features/cups/presentation/cubit/room_cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/views/widgets/cup_card.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/design/game_button.dart';

/// Opens the picker of the cup a waiting room plays for (host only).
///
/// Sheets are separate routes and do not see the page's providers, so the
/// cubit is passed along. It belongs to the waiting room and outlives the
/// sheet: the room may start while the sheet is open, and nothing here waits
/// for it.
Future<void> showCupPickerSheet({
  required BuildContext context,
  required RoomCupCubit cubit,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: AppColors.of(context).surface,
  builder: (_) => BlocProvider<RoomCupCubit>.value(
    value: cubit,
    child: const CupPickerSheet(),
  ),
);

/// My running cups, to play for one of them or for none.
class CupPickerSheet extends StatefulWidget {
  const CupPickerSheet({super.key});

  @override
  State<CupPickerSheet> createState() => _CupPickerSheetState();
}

class _CupPickerSheetState extends State<CupPickerSheet> {
  /// Last failed choice. Shown inside the sheet: a snackbar would sit behind it.
  AppErrorCode? _error;

  @override
  void initState() {
    super.initState();
    // Refreshes the list; the old one stays on screen meanwhile.
    final cubit = context.read<RoomCupCubit>();
    if (!cubit.state.isLoadingChoices) cubit.loadChoices();
  }

  Future<void> _choose(String? cupId) async {
    final cubit = context.read<RoomCupCubit>();
    if (_error != null) setState(() => _error = null);
    final code = await cubit.choose(cupId);
    // The room may have started while this was running.
    if (!mounted) return;
    if (code == null) {
      Navigator.of(context).pop();
    } else if (code != AppErrorCode.duplicateAction) {
      setState(() => _error = code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);

    return SafeArea(
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          tokens.spacing.lg,
          tokens.spacing.lg,
          tokens.spacing.lg,
          tokens.spacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.cupPickerTitle,
              style: Theme.of(context).textTheme.titleLarge!.copyWith(
                color: colors.textPrimary,
                fontSize: 19,
              ),
            ),
            SizedBox(height: tokens.spacing.xs),
            Text(l10n.cupPickerHelp, style: softText(context, size: 13)),
            SizedBox(height: tokens.spacing.md),
            if (_error != null)
              Padding(
                padding: EdgeInsetsDirectional.only(bottom: tokens.spacing.md),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    localizedErrorMessage(l10n, _error!),
                    key: const Key('cup-picker-action-error'),
                    style: softText(
                      context,
                      size: 13,
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ),
            Flexible(
              child: BlocBuilder<RoomCupCubit, RoomCupState>(
                builder: (context, state) => _content(context, state),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, RoomCupState state) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final choices = state.choices;

    if (choices == null) {
      if (state.choicesError != null && !state.isLoadingChoices) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              localizedErrorMessage(l10n, state.choicesError!),
              key: const Key('cup-picker-error'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge!.copyWith(
                color: colors.textPrimary,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 16),
            GameButton(
              key: const Key('cup-picker-retry'),
              label: l10n.retry,
              size: GameButtonSize.md,
              onPressed: () => context.read<RoomCupCubit>().loadChoices(),
            ),
          ],
        );
      }
      return Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: 24),
        child: Center(
          child: CircularProgressIndicator(
            key: const Key('cup-picker-loading'),
            color: AppColors.primary,
          ),
        ),
      );
    }

    final selected = state.roomCup?.cup?.id;
    final saving = state.isSaving;
    return ListView(
      shrinkWrap: true,
      children: [
        _Option(
          optionKey: const Key('cup-picker-none'),
          title: l10n.cupPickerNone,
          selected: selected == null,
          enabled: !saving,
          onTap: () => _choose(null),
        ),
        for (final CupSummary cup in choices)
          _Option(
            optionKey: Key('cup-picker-${cup.id}'),
            title: cup.name,
            subtitle: cupTimeText(context, cup.endsIn),
            selected: selected == cup.id,
            enabled: !saving,
            onTap: () => _choose(cup.id),
          ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.optionKey,
    required this.title,
    required this.selected,
    required this.enabled,
    required this.onTap,
    this.subtitle,
  });

  final Key optionKey;
  final String title;
  final String? subtitle;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      selected: selected,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: colors.cardBorder.withValues(alpha: .5)),
          ),
        ),
        child: ListTile(
          key: optionKey,
          minTileHeight: 56,
          enabled: enabled,
          onTap: onTap,
          contentPadding: EdgeInsets.zero,
          title: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge!.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: subtitle == null
              ? null
              : Text(subtitle!, style: softText(context, size: 13)),
          trailing: selected
              ? const Icon(Icons.check_circle, color: AppColors.success)
              : null,
        ),
      ),
    );
  }
}
