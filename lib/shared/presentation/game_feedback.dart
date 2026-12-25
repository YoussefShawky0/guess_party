import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/services/game_feedback.dart';

/// Reads the app-wide [GameFeedback]; falls back to a silent one when no
/// provider is above [context] (e.g. in isolated widget tests).
GameFeedback gameFeedbackOf(BuildContext context) {
  try {
    return RepositoryProvider.of<GameFeedback>(context, listen: false);
  } catch (_) {
    return _fallback;
  }
}

final GameFeedback _fallback = SilentGameFeedback();
