import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/store_service.dart';

void main() {
  test('every step has its own name and carries the product id only', () {
    final names = <String>{};
    for (final step in AvatarSheetStep.values) {
      final event = AvatarSheetEvent(
        step: step,
        product: StoreProduct.avatarPack02,
      );
      expect(event.params, {'product': 'avatar_pack_02'});
      expect(event.name, startsWith('avatar_'));
      names.add(event.name);
    }
    expect(names, hasLength(AvatarSheetStep.values.length));
    expect(names, {
      'avatar_sheet_opened',
      'avatar_sheet_checkout_started',
      'avatar_trial_started',
      'avatar_trial_earned',
      'avatar_trial_dismissed',
      'avatar_trial_unavailable',
      'avatar_trial_ended',
      'avatar_pack_bought_after_trial',
    });
  });
}
