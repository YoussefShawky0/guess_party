enum BadgeId {
  firstGame,
  regular,
  veteran,
  champion,
  masterOfDisguise,
  detective;

  /// Counted from Online games only (wins, escapes, spotted imposters).
  bool get isOnlineOnly => switch (this) {
    BadgeId.champion || BadgeId.masterOfDisguise || BadgeId.detective => true,
    BadgeId.firstGame || BadgeId.regular || BadgeId.veteran => false,
  };
}
