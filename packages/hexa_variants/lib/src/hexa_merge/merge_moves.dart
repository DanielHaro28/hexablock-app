import 'package:hexa_engine/hexa_engine.dart';

/// A Hexa Merge move: a [Slide] or one of its three powers (RN-HM-30,
/// RN-HM-90, RN-POD-03). Each power is one more move of this family, so
/// it goes through `playTurn` like a slide (D-36, D-266).
///
/// The moves that name no cell ([Slide], [MergeBroomMove]) are
/// `MergeMove<Never>`: Dart generics are covariant, so one of them is a
/// move of any cell shape, and a test or the screen writes `Slide(east)`
/// without a type argument.
sealed class MergeMove<C extends Coord> {
  const MergeMove();
}

/// Slide every tile towards [direction], one of the directions of the
/// board's topology (RN-HM-30).
final class Slide extends MergeMove<Never> {
  /// A slide towards [direction].
  const Slide(this.direction);

  /// Where the tiles go.
  final Direction direction;

  @override
  bool operator ==(Object other) =>
      other is Slide && other.direction == direction;

  @override
  int get hashCode => direction.hashCode;

  @override
  String toString() => 'Slide(${direction.id})';
}

/// The **Hammer** (`merge-hammer`) on [cell]: the tile or the stone there
/// goes away (RN-HM-91).
final class MergeHammerMove<C extends Coord> extends MergeMove<C> {
  /// The Hammer on [cell].
  const MergeHammerMove(this.cell);

  /// The cell emptied.
  final C cell;

  @override
  bool operator ==(Object other) =>
      other is MergeHammerMove<C> && other.cell == cell;

  @override
  int get hashCode => Object.hash(MergeHammerMove, cell);

  @override
  String toString() => 'MergeHammerMove($cell)';
}

/// The **Swap** (`merge-swap`) of the tiles on [first] and [second]: they
/// change places (RN-HM-92).
final class MergeSwapMove<C extends Coord> extends MergeMove<C> {
  /// The Swap of the tiles on [first] and [second].
  const MergeSwapMove(this.first, this.second);

  /// The cell of one tile.
  final C first;

  /// The cell of the other tile.
  final C second;

  @override
  bool operator ==(Object other) =>
      other is MergeSwapMove<C> &&
      other.first == first &&
      other.second == second;

  @override
  int get hashCode => Object.hash(MergeSwapMove, first, second);

  @override
  String toString() => 'MergeSwapMove($first, $second)';
}

/// The **Broom** (`merge-broom`): every tile of value 2 goes away
/// (RN-HM-93).
final class MergeBroomMove extends MergeMove<Never> {
  /// The Broom.
  const MergeBroomMove();

  @override
  bool operator ==(Object other) => other is MergeBroomMove;

  @override
  int get hashCode => (MergeBroomMove).hashCode;

  @override
  String toString() => 'MergeBroomMove()';
}
