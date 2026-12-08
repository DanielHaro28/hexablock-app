/// A sound of the app, named by its asset path.
///
/// An open value and not an `enum` (D-166): a fifth variant brings its own
/// sounds without changing the `AudioFacade` (RNF-03).
final class SoundId {
  /// The sound of the file at [asset].
  const SoundId(this.asset);

  /// The path of its file, as listed in `pubspec.yaml`.
  final String asset;

  @override
  bool operator ==(Object other) => other is SoundId && other.asset == asset;

  @override
  int get hashCode => asset.hashCode;

  @override
  String toString() => 'SoundId($asset)';
}
