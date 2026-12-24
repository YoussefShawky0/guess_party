import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/services/auth_session_service.dart';

abstract class HomeRemoteDataSource {
  Future<UserInfo> getCurrentUser();
  Future<void> updateAvatar(String avatarId);
  Future<void> signOut();
  Future<void> deleteAccount();
}

class HomeRemoteDataSourceImpl implements HomeRemoteDataSource {
  final SupabaseClient supabaseClient;
  final AuthSessionService authSessionService;

  HomeRemoteDataSourceImpl({
    required this.supabaseClient,
    required this.authSessionService,
  });

  @override
  Future<UserInfo> getCurrentUser() async {
    try {
      final user = supabaseClient.auth.currentUser;

      if (user == null) {
        throw Exception('No user logged in');
      }

      final username =
          user.userMetadata?['display_name'] ??
          user.userMetadata?['username'] ??
          'Guest';
      final email = user.email;
      final avatarId = user.userMetadata?['avatar_id'];
      final isLegacy =
          !user.isAnonymous &&
          (email?.toLowerCase().endsWith('@guessparty.com') ?? false);

      return UserInfo(
        avatarId: avatarId is String && AvatarCatalog.isValid(avatarId)
            ? avatarId
            : null,
        id: user.id,
        username: username,
        isAnonymous: user.isAnonymous,
        email: email,
        isLegacyAccount: isLegacy,
        needsPassword:
            !user.isAnonymous &&
            !isLegacy &&
            user.userMetadata?[needsPasswordKey] == true,
      );
    } catch (e) {
      throw Exception('Failed to get current user: $e');
    }
  }

  @override
  Future<void> updateAvatar(String avatarId) async {
    try {
      // The auth server merges `data` into user_metadata key by key; the
      // current values are sent along anyway so a replace-style server could
      // never drop the username.
      final current = supabaseClient.auth.currentUser?.userMetadata;
      // Saves go out one at a time: one that hangs must not block the next.
      await supabaseClient.auth
          .updateUser(
            UserAttributes(data: {...?current, 'avatar_id': avatarId}),
          )
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      throw Exception('Failed to update avatar: $e');
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await authSessionService.signOut();
    } catch (e) {
      throw Exception('Failed to sign out: $e');
    }
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await supabaseClient.rpc('delete_current_account');
      await authSessionService.signOut();
    } catch (e) {
      throw Exception('Failed to delete account: $e');
    }
  }
}
