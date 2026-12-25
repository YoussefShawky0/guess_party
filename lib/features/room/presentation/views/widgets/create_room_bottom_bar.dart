import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:guess_party/l10n/l10n.dart';

import 'category_picker.dart';
import 'setup_bottom_bar.dart';

/// The pinned bar of step 1: "Create Room", or "Next" for a Shared-Device
/// table. It says why it is blocked while the setup or categories load.
class CreateRoomBottomBar extends StatelessWidget {
  const CreateRoomBottomBar({
    super.key,
    required this.isShared,
    required this.setupReady,
    required this.categoriesStatus,
    required this.loading,
    required this.onNext,
    required this.onCreate,
  });

  final bool isShared;
  final bool setupReady;
  final CategoriesStatus categoriesStatus;
  final bool loading;
  final VoidCallback onNext;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final blocked = !setupReady
        ? l10n.createBlockedSetup
        : categoriesStatus != CategoriesStatus.ready
        ? l10n.createBlockedCategories
        : null;
    final canGo = blocked == null && !loading;
    if (isShared) {
      return SetupBottomBar(
        label: l10n.createNextWhoPlays,
        onPressed: canGo ? onNext : null,
        disabledReason: blocked,
      );
    }
    return SetupBottomBar(
      label: l10n.createRoom,
      icon: const FaIcon(FontAwesomeIcons.plus),
      onPressed: canGo ? onCreate : null,
      disabledReason: blocked,
      isLoading: loading,
    );
  }
}
