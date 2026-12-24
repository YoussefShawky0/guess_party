import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';

UserInfo _user({
  bool isAnonymous = false,
  bool isLegacyAccount = false,
  bool needsPassword = false,
}) => UserInfo(
  id: 'u1',
  username: 'Sam',
  isAnonymous: isAnonymous,
  email: 'sam@example.com',
  isLegacyAccount: isLegacyAccount,
  needsPassword: needsPassword,
);

void main() {
  group('UserInfo.canSecure', () {
    test('is true for a guest, a legacy account or a missing password', () {
      expect(_user(isAnonymous: true).canSecure, isTrue);
      expect(_user(isLegacyAccount: true).canSecure, isTrue);
      expect(_user(needsPassword: true).canSecure, isTrue);
    });

    test('is false for a fully secured account', () {
      expect(_user().canSecure, isFalse);
    });

    test('needsPassword counts for equality and survives withAvatar', () {
      expect(_user(needsPassword: true), isNot(_user()));
      expect(_user(needsPassword: true).withAvatar('a02').needsPassword, true);
    });
  });
}
