import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/add_by_code_card.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_code_card.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_rows.dart';
import 'package:guess_party/features/home/presentation/shell/shell_tab.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/design/tab_title.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';
import 'package:guess_party/shared/widgets/game_dialog.dart';

part 'widgets/crew_body.dart';
part 'widgets/crew_sections.dart';

/// My friend code, requests, friends and blocked people.
/// Needs a [FriendsCubit] above it.
class FriendsView extends StatelessWidget {
  /// Guests who have a friend see a card inviting them to secure the account.
  final bool isGuest;

  const FriendsView({super.key, this.isGuest = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.of(context).background,
      body: SafeArea(
        child: BlocBuilder<FriendsCubit, FriendsState>(
          builder: (context, state) {
            if (state.overview == null) {
              return Column(
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: SizedBox(
                        width: double.infinity,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 18,
                          ),
                          child: TabTitle(context.l10n.tabCrew),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: state.loadError != null && !state.isLoading
                        ? _LoadError(code: state.loadError!)
                        : const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                  ),
                ],
              );
            }
            return _FriendsBody(state: state, isGuest: isGuest);
          },
        ),
      ),
    );
  }
}
