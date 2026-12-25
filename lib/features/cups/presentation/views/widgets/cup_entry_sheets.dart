import 'package:dartz/dartz.dart' show Either;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/design/game_button.dart';

/// Opens "Create a cup". Pops with the id of the new cup.
///
/// Sheets are separate routes and do not see the page's providers, so the
/// cubit is passed along.
Future<String?> showCreateCupSheet({
  required BuildContext context,
  required CupsCubit cubit,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: AppColors.of(context).surface,
  builder: (_) => BlocProvider<CupsCubit>.value(
    value: cubit,
    child: const _CupEntrySheet(mode: _Mode.create),
  ),
);

/// Opens "Join with a code". Pops with the id of the cup.
Future<String?> showJoinCupSheet({
  required BuildContext context,
  required CupsCubit cubit,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: AppColors.of(context).surface,
  builder: (_) => BlocProvider<CupsCubit>.value(
    value: cubit,
    child: const _CupEntrySheet(mode: _Mode.join),
  ),
);

enum _Mode { create, join }

/// Characters a cup name may never contain: control characters.
final _controlCharacters = RegExp(r'[\u0000-\u001F\u007F-\u009F]');

/// Direction marks that travel with a code copied out of a message: the shared
/// text isolates the code, and the server only ignores case, spaces and dashes.
final _invisibleMarks = RegExp(
  r'[\u200B-\u200F\u202A-\u202E\u2060-\u2069\uFEFF]',
);

/// A code as pasted, without spaces around it or invisible direction marks.
String cleanCode(String text) => text.replaceAll(_invisibleMarks, '').trim();

/// 2 to 24 characters once trimmed, counted as code points like the server.
bool isValidCupName(String text) {
  final length = text.trim().runes.length;
  return length >= 2 && length <= 24;
}

class _CupEntrySheet extends StatefulWidget {
  const _CupEntrySheet({required this.mode});

  final _Mode mode;

  @override
  State<_CupEntrySheet> createState() => _CupEntrySheetState();
}

class _CupEntrySheetState extends State<_CupEntrySheet> {
  final _controller = TextEditingController();

  /// Last failure. Shown inside the sheet: a snackbar would sit behind it.
  AppErrorCode? _error;

  bool get _isCreate => widget.mode == _Mode.create;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _valid(String text) =>
      _isCreate ? isValidCupName(text) : cleanCode(text).isNotEmpty;

  Future<void> _submit() async {
    final cubit = context.read<CupsCubit>();
    final text = _isCreate
        ? _controller.text.trim()
        : cleanCode(_controller.text);
    if (!_valid(text) || cubit.state.isBusy) return;
    setState(() => _error = null);

    final Either<Failure, String> result = _isCreate
        ? await cubit.create(text)
        : await cubit.join(text);
    if (!mounted) return;
    result.fold(
      (failure) => setState(() => _error = failure.code),
      (id) => Navigator.of(context).pop(id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final busy = context.select<CupsCubit, bool>((c) => c.state.isBusy);
    final prefix = _isCreate ? 'cup-create' : 'cup-join';
    // Too long cannot be typed away by the field itself (the server counts
    // code points, the field counts characters), so say it here.
    final shownError =
        _error ??
        (_isCreate && _controller.text.trim().runes.length > 24
            ? AppErrorCode.invalidCupName
            : null);

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsetsDirectional.fromSTEB(
          tokens.spacing.lg,
          tokens.spacing.lg,
          tokens.spacing.lg,
          tokens.spacing.xl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isCreate ? l10n.cupCreateTitle : l10n.cupJoinTitle,
              style: Theme.of(context).textTheme.titleLarge!.copyWith(
                color: colors.textPrimary,
                fontSize: 19,
              ),
            ),
            SizedBox(height: tokens.spacing.xs),
            Text(
              _isCreate ? l10n.cupNameHelp : l10n.cupJoinHelp,
              style: softText(context, size: 13),
            ),
            SizedBox(height: tokens.spacing.md),
            // A code is Latin letters and digits: always left-to-right.
            Directionality(
              textDirection: _isCreate
                  ? Directionality.of(context)
                  : TextDirection.ltr,
              child: TextField(
                key: Key('$prefix-field'),
                controller: _controller,
                enabled: !busy,
                autofocus: true,
                textCapitalization: _isCreate
                    ? TextCapitalization.sentences
                    : TextCapitalization.characters,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                enableSuggestions: _isCreate,
                maxLength: _isCreate ? null : 16,
                inputFormatters: [
                  if (_isCreate)
                    FilteringTextInputFormatter.deny(_controlCharacters),
                ],
                onChanged: (_) => setState(() => _error = null),
                onSubmitted: (_) => _submit(),
                style: Theme.of(context).textTheme.titleLarge!.copyWith(
                  color: colors.textPrimary,
                  fontSize: 18,
                  letterSpacing: _isCreate ? 0 : 2,
                ),
                decoration: InputDecoration(
                  labelText: _isCreate
                      ? l10n.cupNameLabel
                      : l10n.cupCodeFieldLabel,
                  hintText: _isCreate ? null : 'XXXX-XXXX',
                  counterText: '',
                ),
              ),
            ),
            if (shownError != null)
              Padding(
                padding: EdgeInsetsDirectional.only(top: tokens.spacing.sm),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    localizedErrorMessage(l10n, shownError),
                    key: Key('$prefix-error'),
                    style: softText(
                      context,
                      size: 13,
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ),
            SizedBox(height: tokens.spacing.md),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (context, value, _) => GameButton(
                key: Key('$prefix-submit'),
                label: _isCreate ? l10n.cupCreateAction : l10n.cupJoinAction,
                size: GameButtonSize.md,
                isLoading: busy,
                onPressed: _valid(value.text) ? _submit : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
