import 'package:equatable/equatable.dart';

class UserInfo extends Equatable {
  final String id;
  final String username;
  final bool isAnonymous;
  final String? email;
  final bool isLegacyAccount;

  /// Email confirmed, but the password was never chosen.
  final bool needsPassword;

  /// Catalog id of the avatar the user picked; null until they pick one.
  final String? avatarId;

  const UserInfo({
    required this.id,
    required this.username,
    required this.isAnonymous,
    required this.email,
    required this.isLegacyAccount,
    this.needsPassword = false,
    this.avatarId,
  });

  /// True while the account still has a step left in the secure-account flow.
  bool get canSecure => isAnonymous || isLegacyAccount || needsPassword;

  UserInfo withAvatar(String? avatarId) => UserInfo(
    id: id,
    username: username,
    isAnonymous: isAnonymous,
    email: email,
    isLegacyAccount: isLegacyAccount,
    needsPassword: needsPassword,
    avatarId: avatarId,
  );

  @override
  List<Object?> get props => [
    id,
    username,
    isAnonymous,
    email,
    isLegacyAccount,
    needsPassword,
    avatarId,
  ];
}
