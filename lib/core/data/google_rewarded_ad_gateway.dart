import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:guess_party/core/data/google_avatar_trial_service.dart';

class GoogleRewardedAdGateway implements RewardedAdGateway {
  @override
  Future<LoadedRewardedAd> load(String adUnitId) async {
    final result = Completer<LoadedRewardedAd>();
    final request = RewardedAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          if (result.isCompleted) {
            unawaited(ad.dispose().catchError((Object _) {}));
          } else {
            result.complete(_GoogleLoadedRewardedAd(ad));
          }
        },
        onAdFailedToLoad: (error) {
          if (!result.isCompleted) result.completeError(error);
        },
      ),
    );
    unawaited(
      request.catchError((Object error, StackTrace stack) {
        if (!result.isCompleted) result.completeError(error, stack);
      }),
    );
    return result.future;
  }
}

class _GoogleLoadedRewardedAd implements LoadedRewardedAd {
  _GoogleLoadedRewardedAd(this._ad);

  final RewardedAd _ad;

  @override
  Future<void> show({
    required VoidCallback onEarned,
    required VoidCallback onClosed,
    required VoidCallback onFailed,
  }) {
    _ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (_) => onClosed(),
      onAdFailedToShowFullScreenContent: (_, _) => onFailed(),
    );
    return _ad.show(onUserEarnedReward: (_, _) => onEarned());
  }

  @override
  Future<void> dispose() => _ad.dispose();
}
