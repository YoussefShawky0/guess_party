import 'package:flutter/widgets.dart';

/// Runs [action] after the next frame. A post-frame callback does not ask for
/// a frame, so an idle app would never run it.
void afterNextFrame(VoidCallback action) {
  final binding = WidgetsBinding.instance;
  binding.addPostFrameCallback((_) => action());
  binding.ensureVisualUpdate();
}
