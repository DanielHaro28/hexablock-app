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

/// What a level can do to one of its pieces (RN-HF-14, RN-MOD-02).
enum FitModifier {
  /// It starts placed where the reference solution puts it and cannot be
  /// taken back, moved or turned (RN-HF-100).
  anchored,

  /// It does not go in the figure, and the player does not know it
  /// (RN-HF-101).
  spare,

  /// It cannot be turned (RN-HF-102).
  noRotate,
}

/// A piece of a level (RN-HF-11): its [name] in the level, its [shape] in
/// the initial orientation, its [color] and its [modifiers].
///
/// The [shape] is normalized (RN-COM-15): its first cell in reading order
/// is the one that goes on the anchor of a move (D-92).
final class FitPiece<C extends Coord> {
  /// The piece [name] with [shape], [color] and [modifiers].
  FitPiece(
    this.name,
    this.shape,
    this.color, {
    Set<FitModifier> modifiers = const {},
  }) : modifiers = Set.unmodifiable(modifiers);

  /// The `id` of the piece in the level contract, such as `A`.
  final String name;

  /// The cells of the piece in its initial orientation, normalized.
  final Shape<C> shape;

  /// The color the piece is drawn with.
  final FitColor color;

  /// What the level does to this piece (RN-HF-14).
  final Set<FitModifier> modifiers;

  /// Whether it starts placed and stays there (RN-HF-100).
  bool get isAnchored => modifiers.contains(FitModifier.anchored);

  /// Whether it does not go in the figure (RN-HF-101).
  bool get isSpare => modifiers.contains(FitModifier.spare);

  /// Whether it can be turned (RN-HF-102). An anchored piece cannot either
  /// (RN-HF-100).
  bool get canRotate =>
      !isAnchored && !modifiers.contains(FitModifier.noRotate);

  @override
  bool operator ==(Object other) =>
      other is FitPiece<C> &&
      other.name == name &&
      other.shape == shape &&
      other.color == color &&
      other.modifiers.length == modifiers.length &&
      other.modifiers.containsAll(modifiers);

  @override
  int get hashCode =>
      Object.hash(name, shape, color, Object.hashAllUnordered(modifiers));

  @override
  String toString() => 'FitPiece($name, $shape, $color, $modifiers)';
}
