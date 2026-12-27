/// The frames that can be drawn around an avatar (`assets/frames/`). The name
/// is the id that gets stored, never the asset path.
enum FrameId {
  /// No overlay: the avatar looks as it always did.
  plain,
  laurel,
  moon,
  crown,
  ice,
  flowers,

  /// Step 20 of a season's month road.
  royal;

  /// Null, or an id this build does not know, becomes [plain].
  static FrameId fromId(String? id) =>
      values.firstWhere((frame) => frame.name == id, orElse: () => plain);

  /// The overlay picture, or null for [plain].
  String? get asset => this == plain ? null : 'assets/frames/$name.png';
}
