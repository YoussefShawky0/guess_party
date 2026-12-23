/// Exposed by the test store so test purchases can be cleared from its screen.
abstract interface class ResettableStore {
  Future<void> reset();
}
