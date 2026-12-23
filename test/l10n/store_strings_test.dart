import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/app_localizations_ar.dart';
import 'package:guess_party/l10n/app_localizations_en.dart';

Map<String, String> _strings(AppLocalizations l) => {
  'storeTitle': l.storeTitle,
  'storeTileSubtitle': l.storeTileSubtitle,
  'adPrivacyChoices': l.adPrivacyChoices,
  'adPrivacyChoicesSubtitle': l.adPrivacyChoicesSubtitle,
  'storePassTitle': l.storePassTitle,
  'storePassBody': l.storePassBody,
  'storePassOnePayment': l.storePassOnePayment,
  'storePassFaces': l.storePassFaces(24),
  'storeSaving': l.storeSaving(23),
  'storeRemoveAdsTitle': l.storeRemoveAdsTitle,
  'storeRemoveAdsBody': l.storeRemoveAdsBody,
  'storeDisguisesTitle': l.storeDisguisesTitle,
  'storeDisguisesBody': l.storeDisguisesBody,
  'storeAnimalsTitle': l.storeAnimalsTitle,
  'storeAnimalsBody': l.storeAnimalsBody,
  'storeOwned': l.storeOwned,
  'storePending': l.storePending,
  'storePendingBody': l.storePendingBody,
  'storeRestore': l.storeRestore,
  'storeRestoreFound': l.storeRestoreFound,
  'storeRestoreNothing': l.storeRestoreNothing,
  'storeRestoreUnreachable': l.storeRestoreUnreachable,
  'storePurchased': l.storePurchased,
  'storePurchasePending': l.storePurchasePending,
  'storePurchaseFailed': l.storePurchaseFailed,
  'storeTestBanner': l.storeTestBanner,
  'storeResetTest': l.storeResetTest,
  'storeUnavailable': l.storeUnavailable,
  'storeTryAgain': l.storeTryAgain,
  'storeAllOwned': l.storeAllOwned,
  'avatarSectionFree': l.avatarSectionFree,
  'avatarSectionDisguises': l.avatarSectionDisguises,
  'avatarSectionAnimals': l.avatarSectionAnimals,
  'avatarLocked': l.avatarLocked(30),
  'avatarTrialOption': l.avatarTrialOption(30),
  'avatarTrialBadge': l.avatarTrialBadge,
  'lockedAvatarPreview': l.lockedAvatarPreview(30, 'PACK'),
  'lockedAvatarBuyHint': l.lockedAvatarBuyHint('PACK'),
  'lockedAvatarSeeStore': l.lockedAvatarSeeStore,
  'lockedAvatarWatchAd': l.lockedAvatarWatchAd,
  'lockedAvatarAdUnavailable': l.lockedAvatarAdUnavailable,
  'lockedAvatarClose': l.lockedAvatarClose,
  'avatarTrialOver': l.avatarTrialOver,
  'avatarTrialOverAction': l.avatarTrialOverAction,
  'removeAdsLine': l.removeAdsLine,
  'removeAdsLineHide': l.removeAdsLineHide,
};

void main() {
  final en = _strings(AppLocalizationsEn());
  final ar = _strings(AppLocalizationsAr());

  test('every store string exists in both languages and Arabic is its own', () {
    for (final key in en.keys) {
      expect(en[key], isNotEmpty, reason: 'en $key');
      expect(ar[key], isNotEmpty, reason: 'ar $key');
      expect(ar[key], isNot(en[key]), reason: 'ar $key is not translated');
    }
  });

  test('numbers reach the sentence in both languages', () {
    expect(en['storeSaving'], contains('23'));
    expect(ar['storeSaving'], contains('23'));
    expect(en['storePassFaces'], contains('24'));
    expect(ar['storePassFaces'], contains('24'));
    expect(en['avatarLocked'], contains('30'));
    expect(ar['avatarLocked'], contains('30'));
  });

  test('values reach the new sentences in both languages', () {
    for (final strings in [en, ar]) {
      expect(strings['avatarTrialOption'], contains('30'));
      expect(
        strings['lockedAvatarPreview'],
        allOf(contains('30'), contains('PACK')),
      );
      expect(strings['lockedAvatarBuyHint'], contains('PACK'));
      expect(strings['lockedAvatarWatchAd'], contains('24'));
      expect(strings['avatarTrialBadge'], contains('24'));
    }
    expect(en['lockedAvatarWatchAd'], contains('ad'));
  });

  test('Arabic uses the avatar word the store already uses', () {
    for (final key in [
      'avatarLocked',
      'avatarTrialOption',
      'lockedAvatarPreview',
      'lockedAvatarWatchAd',
      'avatarTrialOver',
    ]) {
      expect(ar[key], contains('أفاتار'), reason: key);
    }
  });

  test('"Remove ads" and the pass say it is the ad after a game', () {
    // The optional ad for an avatar must not contradict them.
    expect(en['storeRemoveAdsBody'], startsWith('No ad after a game'));
    expect(en['storePassBody'], contains('after a game'));
    expect(en['storeTileSubtitle'], contains('after a game'));
    for (final key in [
      'storeRemoveAdsBody',
      'storePassBody',
      'storeTileSubtitle',
    ]) {
      expect(ar[key], contains('بعد الجيم'), reason: key);
      expect(en[key]!.toLowerCase(), isNot(contains('no ads')), reason: key);
      expect(ar[key], isNot(contains('إعلانات')), reason: key);
    }
    expect(en['storeRemoveAdsBody'], contains('optional'));
    expect(ar['storeRemoveAdsBody'], contains('اختياري'));
  });

  test('the pass says what it is, in plain words', () {
    expect(en['storePassOnePayment'], 'One payment, no subscription');
  });

  test('no pressure words in the store copy', () {
    const banned = [
      'limited',
      'hurry',
      'last chance',
      'best offer',
      'best deal',
      'only today',
      'ends soon',
      'exclusive',
    ];
    for (final entry in en.entries) {
      for (final word in banned) {
        expect(
          entry.value.toLowerCase(),
          isNot(contains(word)),
          reason: '${entry.key} has "$word"',
        );
      }
    }
  });
}
