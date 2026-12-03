import 'package:hexa_engine/hexa_engine.dart';

/// A Hexa Merge tile: a power of two (RN-HM-01), the content of a cell
/// (`TCell`, D-30).
///
/// It is a class and not an `int` because an `int` cannot implement
/// [Mergeable] (ARQ-02 §4): two equal tiles fuse into one of double value
/// (RN-HM-41), and producing it is worth that value (RN-HM-60).
final class Tile implements Mergeable<Tile> {
  /// A tile of [value].
  ///
  /// Throws an [ArgumentError] if [value] is not a power of two of at
  /// least 2 (RN-HM-01).
  Tile(this.value) {
    if (value < 2 || value & (value - 1) != 0) {
      throw ArgumentError.value(value, 'value', 'must be a power of 2, ≥ 2');
    }
  }

  /// The value shown on the tile.
  final int value;

  /// Only tiles of the same value fuse (RN-HM-41).
  @override
  bool canMergeWith(Tile other) => other.value == value;

  /// A tile of double value (RN-HM-41).
  @override
  Tile mergedWith(Tile other) => Tile(value + other.value);

  /// Producing this tile by a merge scores its value (RN-HM-60).
  @override
  int get mergePoints => value;

  @override
  bool operator ==(Object other) => other is Tile && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'Tile($value)';
}
