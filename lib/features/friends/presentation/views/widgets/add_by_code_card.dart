import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// Text field and button to add someone by friend code. The text stays when
/// the request fails and is cleared when it works.
class AddByCodeCard extends StatefulWidget {
  const AddByCodeCard({super.key});

  @override
  State<AddByCodeCard> createState() => _AddByCodeCardState();
}

class _AddByCodeCardState extends State<AddByCodeCard> {
  final _controller = TextEditingController();
  String? _message;
  bool _failed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final cubit = context.read<FriendsCubit>();
    final code = _controller.text.trim();
    if (code.isEmpty || cubit.state.isAddingByCode) return;

    setState(() => _message = null);
    final result = await cubit.addByCode(code);
    if (!mounted) return;

    final l10n = context.l10n;
    setState(() {
      result.fold(
        (failure) {
          _failed = true;
          _message = localizedErrorMessage(l10n, failure.code);
        },
        (outcome) {
          _controller.clear();
          _failed = false;
          _message = outcome == FriendRequestOutcome.accepted
              ? l10n.friendRequestAcceptedNotice
              : l10n.friendRequestSentNotice;
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final theme = Theme.of(context);
    final adding = context.select<FriendsCubit, bool>(
      (c) => c.state.isAddingByCode,
    );
    final shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    );

    return Column(
      key: const Key('add-by-code-card'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 2, bottom: 9),
          child: Semantics(
            header: true,
            child: Text(
              l10n.friendsAddByCodeTitle,
              style: theme.textTheme.titleLarge!.copyWith(
                color: colors.textPrimary,
                fontSize: 17,
              ),
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Semantics(
                label: l10n.friendCodeFieldLabel,
                child: TextField(
                  key: const Key('add-by-code-field'),
                  controller: _controller,
                  textDirection: TextDirection.ltr,
                  textAlign: Directionality.of(context) == TextDirection.rtl
                      ? TextAlign.right
                      : TextAlign.left,
                  enabled: !adding,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.done,
                  autocorrect: false,
                  enableSuggestions: false,
                  maxLength: 16,
                  onSubmitted: (_) => _submit(),
                  style: theme.textTheme.titleLarge!.copyWith(
                    color: colors.textPrimary,
                    fontSize: 16,
                  ),
                  decoration: InputDecoration(
                    hintText: l10n.friendCodeFieldLabel,
                    hintTextDirection: Directionality.of(context),
                    hintStyle: softText(context, size: 16),
                    counterText: '',
                    filled: true,
                    fillColor: colors.surface,
                    border: shape,
                    enabledBorder: shape,
                    disabledBorder: shape,
                    focusedBorder: shape.copyWith(
                      borderSide: const BorderSide(
                        color: AppColors.primaryLight,
                      ),
                    ),
                    contentPadding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    constraints: const BoxConstraints(minHeight: 52),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 9),
            SizedBox(
              width: 88,
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _controller,
                builder: (context, value, _) => GameButton(
                  key: const Key('add-by-code-button'),
                  label: l10n.friendAddButton,
                  size: GameButtonSize.md,
                  variant: GameButtonVariant.secondary,
                  isLoading: adding,
                  onPressed: value.text.trim().isEmpty ? null : _submit,
                ),
              ),
            ),
          ],
        ),
        if (_message case final message?)
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 6, start: 2),
            child: Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: softText(
                  context,
                  size: 13,
                  color: _failed
                      ? Theme.of(context).colorScheme.error
                      : colors.textPrimary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
