import 'package:profanity_filter/profanity_filter.dart';

import 'blocked_text.dart';

class Validators {
  static final _profanityFilter = ProfanityFilter();

  static String? username(String? value, {bool checkServerTerms = true}) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter a username';
    }

    final trimmed = value.trim();

    if (trimmed.length < 2) {
      return 'Username must be at least 2 characters';
    }

    if (trimmed.length > 20) {
      return 'Username must be less than 20 characters';
    }

    // Accept letters, combining marks, and numbers from every supported
    // language while keeping the original underscore-only separator rule.
    final usernameRegex = RegExp(r'^[\p{L}\p{M}\p{N}_]+$', unicode: true);
    if (!usernameRegex.hasMatch(trimmed)) {
      return 'Username can only contain letters, numbers and underscore';
    }

    final visibleUsernameRegex = RegExp(r'[\p{L}\p{N}]', unicode: true);
    if (!visibleUsernameRegex.hasMatch(trimmed)) {
      return 'Username must contain at least one letter or number';
    }

    if ((checkServerTerms && BlockedText.contains(trimmed)) ||
        _profanityFilter.hasProfanity(trimmed)) {
      return 'Username contains inappropriate content';
    }

    return null;
  }

  // Password Validator
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a password';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }
    if (value.length > 50) {
      return 'Password must be less than 50 characters';
    }
    return null;
  }

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Please enter your email';
    final emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    if (!emailPattern.hasMatch(email)) return 'Enter a valid email address';
    if (email.toLowerCase().endsWith('@guessparty.com')) {
      return 'Use Legacy Login for an existing username account';
    }
    return null;
  }
}
