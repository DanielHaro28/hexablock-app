import 'package:hexa_engine/hexa_engine.dart';

/// Which piece of a level covers a cell of the figure (RN-HF-01): its
/// place, from 0, in the level's list of pieces.
extension type const PieceId(int value) implements Object {}

/// The color of a Hexa Fit piece: only visual, no rule reads it.
///
/// [name] is the color token of the level contract (for example `teal`);
/// the screen turns it into a color of the theme.
final class FitColor {
  /// A color named [name].
  const FitColor(this.name);

  /// The color token of the contract.
  final String name;

  @override
  bool operator ==(Object other) => other is FitColor && other.name == name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => 'FitColor($name)';
}

/// A piece of a level (RN-HF-11): its [name] in the level, its [shape] in
/// the initial orientation and its [color].
///
/// The [shape] is normalized (RN-COM-15): its first cell in reading order
/// is the one that goes on the anchor of a move (D-92).
final class FitPiece<C extends Coord> {
  /// The piece [name] with [shape] and [color].
  const FitPiece(this.name, this.shape, this.color);

  /// The `id` of the piece in the level contract, such as `A`.
  final String name;

  /// The cells of the piece in its initial orientation, normalized.
  final Shape<C> shape;

  /// The color the piece is drawn with.
  final FitColor color;

  @override
  bool operator ==(Object other) =>
      other is FitPiece<C> &&
      other.name == name &&
      other.shape == shape &&
      other.color == color;

  @override
  int get hashCode => Object.hash(name, shape, color);

  @override
  String toString() => 'FitPiece($name, $shape, $color)';
}
