import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

/// Text field and button to add someone by friend code. The text stays when
/// the request fails and is cleared when it works.
class AddByCodeCard extends StatefulWidget {
  const AddByCodeCard({super.key});

  @override
  State<AddByCodeCard> createState() => _AddByCodeCardState();
}

class _AddByCodeCardState extends State<AddByCodeCard> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final cubit = context.read<FriendsCubit>();
    final code = _controller.text.trim();
    if (code.isEmpty || cubit.state.isAddingByCode) return;

    final result = await cubit.addByCode(code);
    if (!mounted) return;

    final l10n = context.l10n;
    result.fold(
      (failure) => _showError(localizedErrorMessage(l10n, failure.code)),
      (outcome) {
        _controller.clear();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                outcome == FriendRequestOutcome.accepted
                    ? l10n.friendRequestAcceptedNotice
                    : l10n.friendRequestSentNotice,
              ),
            ),
          );
      },
    );
  }

  void _showError(String message) => ErrorSnackBar.show(context, message);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final adding = context.select<FriendsCubit, bool>(
      (c) => c.state.isAddingByCode,
    );

    return Container(
      key: const Key('add-by-code-card'),
      padding: EdgeInsetsDirectional.all(tokens.spacing.lg),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(tokens.radius.md),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.friendsAddByCodeTitle,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: tokens.spacing.md),
          // A code is Latin letters and digits: always left-to-right.
          Directionality(
            textDirection: TextDirection.ltr,
            child: TextField(
              key: const Key('add-by-code-field'),
              controller: _controller,
              enabled: !adding,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              maxLength: 16,
              onSubmitted: (_) => _submit(),
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 18,
                letterSpacing: 2,
              ),
              decoration: InputDecoration(
                labelText: l10n.friendCodeFieldLabel,
                hintText: 'XXXX-XXXX',
                counterText: '',
              ),
            ),
          ),
          SizedBox(height: tokens.spacing.md),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _controller,
            builder: (context, value, _) => GameButton(
              key: const Key('add-by-code-button'),
              label: l10n.friendAddButton,
              size: GameButtonSize.md,
              isLoading: adding,
              onPressed: value.text.trim().isEmpty ? null : _submit,
            ),
          ),
        ],
      ),
    );
  }
}
