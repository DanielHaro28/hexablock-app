/// Writes the state of one variant as JSON values and reads it back, so the
/// game in progress can be kept on the device (D-156, ARQ-03 §4,
/// ARQ-04 §8). Each variant has its own in layer 3.
///
/// What it writes never leaves the device, and it holds the whole state,
/// the random generator included, so the game continues with the same next
/// pieces (RN-COM-42).
abstract interface class IGameStateCodec<TState> {
  /// The version of the format [encode] writes. It goes up when the format
  /// changes. Only codecs supporting older versions can read those saves.
  int get version;

  /// [state] as JSON values: maps, lists, texts, numbers, booleans and
  /// `null`.
  Map<String, Object?> encode(TState state);

  /// The state written in [json].
  ///
  /// Throws a [FormatException] if [json] does not hold a valid state; the
  /// message repeats nothing of it.
  TState decode(Map<String, Object?> json);
}

/// A codec that can also decode saved states written in an earlier format.
abstract interface class LegacyGameStateCodec<TState>
    implements IGameStateCodec<TState> {
  /// Reads an earlier version or throws a [FormatException] if unsupported.
  TState decodeLegacy(int version, Map<String, Object?> json);
}
