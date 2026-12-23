import 'package:flutter/foundation.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/services/store_service.dart';

enum StoreKind { disabled, test, play }

({StoreKind kind, bool adsEnabled}) selectStore({
  required TargetPlatform? platform,
  required AppEnvironment environment,
  required String? appFlavor,
  required bool adsEnabled,
}) {
  if (platform != TargetPlatform.android) {
    return (kind: StoreKind.disabled, adsEnabled: false);
  }
  final production = environment == AppEnvironment.production;
  if (production != (appFlavor == 'production')) {
    return (kind: StoreKind.disabled, adsEnabled: adsEnabled);
  }
  return (
    kind: production ? StoreKind.play : StoreKind.test,
    adsEnabled: adsEnabled,
  );
}

bool isStoreProductEnabled(StoreProduct product, {required bool adsEnabled}) =>
    adsEnabled ||
    (product != StoreProduct.removeAds && product != StoreProduct.partyPass);
