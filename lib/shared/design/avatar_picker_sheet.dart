import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';

/// Bottom sheet with every catalog avatar. Pops with the tapped id, or null
/// when dismissed.
Future<String?> showAvatarPicker(
  BuildContext context, {
  required String? selectedId,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: AppColors.of(context).surface,
    builder: (_) => AvatarPickerSheet(selectedId: selectedId),
  );
}

class AvatarPickerSheet extends StatelessWidget {
  const AvatarPickerSheet({super.key, required this.selectedId});

  final String? selectedId;

  static const _columns = 4;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    final colors = AppColors.of(context);
    final ids = AvatarCatalog.freeIds;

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
            child: GridView.builder(
              shrinkWrap: true,
              padding: EdgeInsetsDirectional.fromSTEB(
                tokens.spacing.xl,
                0,
                tokens.spacing.xl,
                tokens.spacing.lg,
              ),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: _columns,
                mainAxisSpacing: tokens.spacing.md,
                crossAxisSpacing: tokens.spacing.md,
              ),
              itemCount: ids.length,
              itemBuilder: (context, index) => _AvatarTile(
                key: Key('avatar-option-${ids[index]}'),
                id: ids[index],
                label: l10n.avatarOption(index + 1),
                selected: ids[index] == selectedId,
                onTap: () => Navigator.of(context).pop(ids[index]),
              ),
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
    required this.onTap,
  });

  final String id;
  final String label;
  final bool selected;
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
              ],
            );
          },
        ),
      ),
    );
  }
}
