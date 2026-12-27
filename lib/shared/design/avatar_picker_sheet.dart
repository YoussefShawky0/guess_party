import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';

/// What the player did in the avatar picker.
sealed class AvatarPickerResult {
  const AvatarPickerResult();
}

/// An avatar the player may use was tapped.
final class AvatarPicked extends AvatarPickerResult {
  const AvatarPicked(this.id);

  final String id;
}

/// A locked avatar was tapped. The picker is already closed; the caller opens
/// the locked-avatar sheet for [id].
final class AvatarPickerLocked extends AvatarPickerResult {
  const AvatarPickerLocked(this.id);

  final String id;
}

/// Bottom sheet with every avatar in sections: Free, Disguises, Animals.
/// Pops with an [AvatarPickerResult], or null when dismissed.
///
/// [canUse] says which avatars may be picked (default: the free ones). Read it
/// from the store at the moment the picker opens, so a pack bought a minute
/// ago is usable. Locked avatars stay fully visible with a lock badge. A paid
/// section is hidden when nothing in it is usable, the store is not
/// [storeAvailable] and the selected avatar is not in it.
///
/// [trialId] is an avatar that is usable only because of a running 24-hour
/// trial: it gets a "24h" badge (with a spoken label) instead of a lock.
Future<AvatarPickerResult?> showAvatarPicker(
  BuildContext context, {
  required String? selectedId,
  bool Function(String id) canUse = AvatarCatalog.isFree,
  bool storeAvailable = false,
  String? trialId,
  bool includeEarned = false,
  List<String> seasonIds = const [],
}) {
  return showModalBottomSheet<AvatarPickerResult>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: AppColors.of(context).surface,
    builder: (_) => AvatarPickerSheet(
      selectedId: selectedId,
      canUse: canUse,
      storeAvailable: storeAvailable,
      trialId: trialId,
      includeEarned: includeEarned,
      seasonIds: seasonIds,
    ),
  );
}

class AvatarPickerSheet extends StatelessWidget {
  const AvatarPickerSheet({
    super.key,
    required this.selectedId,
    this.canUse = AvatarCatalog.isFree,
    this.storeAvailable = false,
    this.trialId,
    this.includeEarned = false,
    this.seasonIds = const [],
  });

  final String? selectedId;
  final bool Function(String id) canUse;
  final bool storeAvailable;
  final String? trialId;

  /// Also lists the avatar that is earned by playing. Only the account's own
  /// picture can use it, not a seat that is picked for someone else.
  final bool includeEarned;

  /// The season avatars this picture may wear. Only owned ones are listed,
  /// never a locked tile, and the section is hidden when there are none.
  final List<String> seasonIds;

  static const _columns = 4;

  bool _showSection(List<String> ids, {required bool paid}) {
    if (!paid) return true;
    return storeAvailable ||
        ids.any(canUse) ||
        (selectedId != null && ids.contains(selectedId));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    final colors = AppColors.of(context);

    final sections = [
      (l10n.avatarSectionFree, AvatarCatalog.freeIds, false),
      (l10n.avatarSectionDisguises, AvatarCatalog.disguiseIds, true),
      (l10n.avatarSectionAnimals, AvatarCatalog.animalIds, true),
      // Earned, never sold: locked until the player owns it.
      if (includeEarned)
        (l10n.framesFlameSection, AvatarCatalog.rewardIds, false),
      if (seasonIds.isNotEmpty) (l10n.seasonAvatarSection, seasonIds, false),
    ];

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              tokens.spacing.xl,
              0,
              tokens.spacing.xl,
              tokens.spacing.lg,
            ),
            child: Text(
              l10n.chooseAvatar,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(color: colors.textPrimary),
            ),
          ),
          Flexible(
            child: CustomScrollView(
              shrinkWrap: true,
              slivers: [
                for (final (title, ids, paid) in sections)
                  if (_showSection(ids, paid: paid)) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsetsDirectional.fromSTEB(
                          tokens.spacing.xl,
                          tokens.spacing.sm,
                          tokens.spacing.xl,
                          tokens.spacing.sm,
                        ),
                        child: Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: colors.textSecondary,
                                  fontSize: 14,
                                ),
                          ),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        tokens.spacing.xl,
                        0,
                        tokens.spacing.xl,
                        tokens.spacing.lg,
                      ),
                      sliver: SliverGrid.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: _columns,
                          mainAxisSpacing: tokens.spacing.md,
                          crossAxisSpacing: tokens.spacing.md,
                        ),
                        itemCount: ids.length,
                        itemBuilder: (context, index) {
                          final id = ids[index];
                          final usable = canUse(id);
                          final onTrial = usable && id == trialId;
                          final number = AvatarCatalog.allIds.indexOf(id) + 1;
                          return _AvatarTile(
                            key: Key('avatar-option-$id'),
                            id: id,
                            label: !usable
                                ? l10n.avatarLocked(number)
                                : onTrial
                                ? l10n.avatarTrialOption(number)
                                : l10n.avatarOption(number),
                            selected: id == selectedId,
                            locked: !usable,
                            trial: onTrial,
                            onTap: () =>
                                Navigator.of(context).pop<AvatarPickerResult>(
                                  usable
                                      ? AvatarPicked(id)
                                      : AvatarPickerLocked(id),
                                ),
                          );
                        },
                      ),
                    ),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarTile extends StatelessWidget {
  const _AvatarTile({
    super.key,
    required this.id,
    required this.label,
    required this.selected,
    required this.locked,
    required this.onTap,
    this.trial = false,
  });

  final String id;
  final String label;
  final bool selected;
  final bool locked;
  final bool trial;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final badge = constraints.maxWidth * 0.3;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? AppColors.primary
                            : Colors.transparent,
                        width: 4,
                      ),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        AvatarCatalog.assetFor(id),
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.medium,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                ),
                if (selected)
                  PositionedDirectional(
                    end: 0,
                    bottom: 0,
                    child: Container(
                      key: const Key('avatar-selected-badge'),
                      width: badge,
                      height: badge,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.of(context).surface,
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        Icons.check,
                        size: badge * 0.65,
                        color: Colors.white,
                      ),
                    ),
                  ),
                if (trial)
                  PositionedDirectional(
                    start: 0,
                    top: 0,
                    child: Container(
                      key: const Key('avatar-trial-badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: badge * 0.4,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            context.l10n.avatarTrialBadge,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: Colors.white,
                                  fontSize: badge * 0.36,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (locked)
                  PositionedDirectional(
                    end: 0,
                    top: 0,
                    child: Container(
                      key: const Key('avatar-lock-badge'),
                      width: badge,
                      height: badge,
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Icon(
                        Icons.lock_rounded,
                        size: badge * 0.6,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
