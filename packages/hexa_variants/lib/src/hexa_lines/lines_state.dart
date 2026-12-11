import 'package:hexa_engine/hexa_engine.dart';

import 'lines_modifiers.dart';
import 'lines_piece.dart';

/// The state of a Hexa Lines game (ARQ-02 §4.2): immutable, so a turn
/// returns a new one.
///
/// The tray has [traySize] fixed slots (D-133): placing a piece leaves its
/// slot `null`, so the other pieces keep their index. The generator is part
/// of the state (RN-COM-42), and [seed] is the one the game started with
/// (RN-COM-45). The [streak] lives here too, because it spans turns
/// (RN-HL-63).
final class LinesState<C extends Coord>
    implements GameState<C, PieceColor>, IRandomSeeded {
  /// A state with [board], [tray], the generator [random], the [seed] the
  /// game started with, [score] and [streak].
  ///
  /// Throws an [ArgumentError] if [tray] does not have [traySize] slots or
  /// [streak] is negative.
  LinesState({
    required this.board,
    required List<LinesPiece<C>?> tray,
    required this.random,
    required this.seed,
    this.score = 0,
    this.streak = 0,
    this.powersUsed = 0,
    this.isPowerTurn = false,
    Set<C> flowers = const {},
    Set<C> wax = const {},
    Set<C> ice = const {},
  }) : tray = List.unmodifiable(tray),
       flowers = Set.unmodifiable(flowers),
       wax = Set.unmodifiable(wax),
       ice = Set.unmodifiable(ice) {
    if (!flowers.every(board.contains) ||
        !wax.every(
          (cell) => board.contains(cell) && board.cell(cell) == null,
        ) ||
        wax.any(flowers.contains) ||
        !ice.every(board.contents.containsKey)) {
      throw ArgumentError('Modifiers do not match the board cells');
    }
    if (powersUsed < 0) {
      throw ArgumentError.value(
        powersUsed,
        'powersUsed',
        'must not be negative',
      );
    }
    if (tray.length < traySize || tray.length > traySize + powersUsed) {
      throw ArgumentError.value(tray.length, 'tray', 'invalid slot count');
    }
    if (tray.nonNulls.where((piece) => piece.isDrop).length > 1 ||
        tray.take(traySize).nonNulls.any((piece) => piece.isDrop)) {
      throw ArgumentError.value(tray, 'tray', 'invalid drop slot');
    }
    if (streak < 0) {
      throw ArgumentError.value(streak, 'streak', 'must not be negative');
    }
  }

  /// How many pieces the tray holds (RN-HL-20).
  static const int traySize = 3;

  @override
  final Board<C, PieceColor> board;

  /// The tray slots, in order; `null` where a piece was already placed.
  final List<LinesPiece<C>?> tray;

  /// The game's generator, after the last draw.
  final Xorshift32 random;

  @override
  final int seed;

  @override
  final int score;

  /// The streak `k`: how many turns in a row, up to the last one, cleared
  /// at least one line; 0 after a turn that cleared none (RN-HL-63).
  final int streak;

  /// The number of successful powers in the entire game (RN-POD-16).
  final int powersUsed;

  /// Set only between applying a power and the resolution step.
  final bool isPowerTurn;

  /// Flowers may be covered by a piece and persist until removed.
  final Set<C> flowers;

  /// Occupied cells without a piece color.
  final Set<C> wax;

  /// Frozen cells with a piece color.
  final Set<C> ice;

  /// Whether a piece or wax occupies [cell] (RN-HL-102).
  bool isOccupied(C cell) =>
      board.contents.containsKey(cell) || wax.contains(cell);

  /// Cells where a piece or wax fits, in reading order.
  Iterable<C> get emptyCells =>
      board.emptyCells.where((cell) => !wax.contains(cell));

  /// This state with the given changes.
  LinesState<C> copyWith({
    Board<C, PieceColor>? board,
    List<LinesPiece<C>?>? tray,
    Xorshift32? random,
    int? score,
    int? streak,
    int? powersUsed,
    bool? isPowerTurn,
    Set<C>? flowers,
    Set<C>? wax,
    Set<C>? ice,
  }) => LinesState(
    board: board ?? this.board,
    tray: tray ?? this.tray,
    random: random ?? this.random,
    seed: seed,
    score: score ?? this.score,
    streak: streak ?? this.streak,
    powersUsed: powersUsed ?? this.powersUsed,
    isPowerTurn: isPowerTurn ?? this.isPowerTurn,
    flowers: flowers ?? this.flowers,
    wax: wax ?? this.wax,
    ice: ice ?? this.ice,
  );

  @override
  bool operator ==(Object other) =>
      other is LinesState<C> &&
      other.board == board &&
      other.random == random &&
      other.seed == seed &&
      other.score == score &&
      other.streak == streak &&
      other.powersUsed == powersUsed &&
      other.isPowerTurn == isPowerTurn &&
      flowers.length == other.flowers.length &&
      flowers.containsAll(other.flowers) &&
      wax.length == other.wax.length &&
      wax.containsAll(other.wax) &&
      ice.length == other.ice.length &&
      ice.containsAll(other.ice) &&
      _sameTray(other.tray);

  bool _sameTray(List<LinesPiece<C>?> others) {
    if (others.length != tray.length) return false;
    for (var i = 0; i < tray.length; i++) {
      if (others[i] != tray[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    board,
    Object.hashAll(tray),
    random,
    seed,
    score,
    streak,
    powersUsed,
    isPowerTurn,
    Object.hashAllUnordered(flowers),
    Object.hashAllUnordered(wax),
    Object.hashAllUnordered(ice),
  );

  @override
  String toString() =>
      'LinesState(score: $score, streak: $streak, seed: $seed, powersUsed: $powersUsed, tray: $tray, '
      '$board)';
}

/// A placement or a power in Hexa Lines.
sealed class LinesMove<C extends Coord> {
  const LinesMove();
}

/// Empties the target cell and its neighbors (RN-HL-91).
final class LinesBomb<C extends Coord> extends LinesMove<C> {
  const LinesBomb(this.cell);

  static const spec = PowerSpec(
    'lines-bomb',
    target: PowerTarget.cell,
    isRescue: true,
  );

  final C cell;

  @override
  bool operator ==(Object other) => other is LinesBomb<C> && other.cell == cell;

  @override
  int get hashCode => cell.hashCode;

  @override
  String toString() => 'LinesBomb($cell)';
}

/// Replaces the pieces left in the tray (RN-HL-92).
final class LinesNewTray<C extends Coord> extends LinesMove<C> {
  const LinesNewTray();

  static const spec = PowerSpec('lines-tray', isRescue: true);

  @override
  bool operator ==(Object other) => other is LinesNewTray<C>;

  @override
  int get hashCode => (LinesNewTray).hashCode;

  @override
  String toString() => 'LinesNewTray()';
}

/// Adds a one-cell piece to the tray (RN-HL-93).
final class LinesDrop<C extends Coord> extends LinesMove<C> {
  const LinesDrop();

  static const spec = PowerSpec('lines-drop', isRescue: true);

  @override
  bool operator ==(Object other) => other is LinesDrop<C>;

  @override
  int get hashCode => (LinesDrop).hashCode;

  @override
  String toString() => 'LinesDrop()';
}

/// Maps the selection from the power UI to a typed turn.
LinesMove<C>? linesPowerMoveOf<C extends Coord>(String id, Object? target) =>
    switch ((id, target)) {
      ('lines-bomb', final C cell) => LinesBomb(cell),
      ('lines-tray', null) => LinesNewTray<C>(),
      ('lines-drop', null) => LinesDrop<C>(),
      _ => null,
    };

/// The regular Hexa Lines move: put the piece of tray slot [trayIndex] with
/// its first cell on [anchor] (RN-HL-30, D-92).
final class PlacePiece<C extends Coord> extends LinesMove<C> {
  /// A move that places the piece of slot [trayIndex] on [anchor].
  const PlacePiece(this.trayIndex, this.anchor);

  /// The tray slot, from 0.
  final int trayIndex;

  /// Where the first cell of the piece goes.
  final C anchor;

  @override
  bool operator ==(Object other) =>
      other is PlacePiece<C> &&
      other.trayIndex == trayIndex &&
      other.anchor == anchor;

  @override
  int get hashCode => Object.hash(trayIndex, anchor);

  @override
  String toString() => 'PlacePiece($trayIndex, $anchor)';
}

/// What a Hexa Lines turn did, for the screen, the sound and the analytics,
/// in the order of RN-HL §11 (RN-COM-25).
sealed class LinesEvent<C extends Coord> extends GameEvent<C> {
  const LinesEvent();
}

/// A modifier appeared or was removed during a turn (RN-MOD-04).
final class LinesModifierChanged<C extends Coord> extends LinesEvent<C> {
  const LinesModifierChanged(
    this.modifier,
    this.cell, {
    required this.appeared,
  });

  final LinesModifier modifier;
  final C cell;
  final bool appeared;
}

/// A successful power turn, with any cells the bomb cleared (RN-COM-25).
final class LinesPowerApplied<C extends Coord> extends LinesEvent<C> {
  LinesPowerApplied(this.power, {Iterable<C> clearedCells = const []})
    : clearedCells = Set.unmodifiable(clearedCells);

  final PowerSpec power;
  final Set<C> clearedCells;

  @override
  bool operator ==(Object other) =>
      other is LinesPowerApplied<C> &&
      other.power == power &&
      other.clearedCells.length == clearedCells.length &&
      other.clearedCells.containsAll(clearedCells);

  @override
  int get hashCode => Object.hash(power, Object.hashAllUnordered(clearedCells));

  @override
  String toString() => 'LinesPowerApplied($power, clearedCells: $clearedCells)';
}

/// The piece of slot [trayIndex] now fills [cells] (RN-HL-32).
final class PiecePlaced<C extends Coord> extends LinesEvent<C> {
  /// The piece of slot [trayIndex] was placed on [cells].
  const PiecePlaced(this.trayIndex, this.cells);

  /// The tray slot the piece came from.
  final int trayIndex;

  /// The cells it occupies.
  final Set<C> cells;

  @override
  bool operator ==(Object other) =>
      other is PiecePlaced<C> &&
      other.trayIndex == trayIndex &&
      other.cells.length == cells.length &&
      other.cells.containsAll(cells);

  @override
  int get hashCode => Object.hash(trayIndex, Object.hashAllUnordered(cells));

  @override
  String toString() => 'PiecePlaced($trayIndex, $cells)';
}

/// The complete [lines] of a turn were emptied at once (RN-HL-40 to 42):
/// what the screen animates and the line bonus scores.
///
/// A cell on several lines appears in each of them, because it counts for
/// each one (RN-HL-42), but only once in [clearedCells], because it is
/// emptied once. The combo is the number of [lines] (RN-HL-62), and
/// [streak] is the `k` of the state after the turn (RN-HL-63), so a
/// listener of the asynchronous stream does not read a later state
/// (RN-HL §11).
final class LinesCleared<C extends Coord> extends LinesEvent<C> {
  /// The [lines] were cleared, emptying [clearedCells], with streak
  /// [streak].
  LinesCleared(List<List<C>> lines, Set<C> clearedCells, {required this.streak})
    : lines = List.unmodifiable([
        for (final line in lines) List<C>.unmodifiable(line),
      ]),
      clearedCells = Set.unmodifiable(clearedCells);

  /// Each cleared line, in the board's order (RN-COM-12).
  final List<List<C>> lines;

  /// The cells emptied, each one once.
  final Set<C> clearedCells;

  /// The streak `k` after this turn.
  final int streak;

  @override
  bool operator ==(Object other) =>
      other is LinesCleared<C> &&
      other.streak == streak &&
      other.clearedCells.length == clearedCells.length &&
      other.clearedCells.containsAll(clearedCells) &&
      _sameLines(other.lines);

  bool _sameLines(List<List<C>> others) {
    if (others.length != lines.length) return false;
    for (var i = 0; i < lines.length; i++) {
      final (a, b) = (lines[i], others[i]);
      if (a.length != b.length) return false;
      for (var j = 0; j < a.length; j++) {
        if (a[j] != b[j]) return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    streak,
    Object.hashAllUnordered(clearedCells),
    Object.hashAll(lines.map(Object.hashAll)),
  );

  @override
  String toString() => 'LinesCleared($lines, streak: $streak)';
}

/// The three slots were empty, so a new tray of [pieces] was drawn
/// (RN-HL-21): what the screen animates before the end of the game is
/// checked on it (RN-HL-50).
final class TrayRefilled<C extends Coord> extends LinesEvent<C> {
  /// A new tray of [pieces], in slot order.
  TrayRefilled(List<LinesPiece<C>> pieces) : pieces = List.unmodifiable(pieces);

  /// The new pieces, slot by slot.
  final List<LinesPiece<C>> pieces;

  @override
  bool operator ==(Object other) =>
      other is TrayRefilled<C> && _samePieces(other.pieces);

  bool _samePieces(List<LinesPiece<C>> others) {
    if (others.length != pieces.length) return false;
    for (var i = 0; i < pieces.length; i++) {
      if (others[i] != pieces[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(pieces);

  @override
  String toString() => 'TrayRefilled($pieces)';
}
