import 'package:hexa_engine/hexa_engine.dart';

import 'lines_piece.dart';
import 'lines_piece_source.dart';
import 'lines_state.dart';

/// The rules of Hexa Lines: only the steps of the turn (D-36).
///
/// A turn places a piece (`apply`, RN-HL-30 to 32) and clears the complete
/// lines (`resolve`, RN-HL-40 to 43); each step adds the points of its own
/// events with the injected scoring (RN-HL-60 to 64, D-98). Once the three
/// pieces are placed, a new tray is drawn (`afterResolve`, RN-HL-21). The
/// end of the game is the default `evaluate`, on that new tray: a defeat
/// when no piece of the tray fits (RN-HL-50, 51).
final class HexaLinesRules<C extends Coord>
    extends GameRules<C, PieceColor, LinesMove<C>, LinesState<C>>
    implements IPowerCapable<LinesState<C>, LinesMove<C>> {
  /// The rules of Hexa Lines, scored by [scoring] and drawing the new trays
  /// from [source] (D-100: the factory chooses both).
  const HexaLinesRules(
    this._scoring,
    this._source,
    this._monoColor,
    this._maxPowers,
  );

  final IScoringPolicy<LinesState<C>, LinesEvent<C>> _scoring;

  final IPieceSource<LinesPiece<C>> _source;

  final PieceColor _monoColor;
  final int _maxPowers;

  @override
  List<PowerSpec> availablePowers(LinesState<C> state) => const [
    LinesBomb.spec,
    LinesNewTray.spec,
    LinesDrop.spec,
  ];

  @override
  int maxPowers(LinesState<C> state) => _maxPowers;

  @override
  int powersUsed(LinesState<C> state) => state.powersUsed;

  @override
  List<PowerSpec> rescuePowers(LinesState<C> state) {
    if (state.powersUsed >= _maxPowers) return const [];
    final board = state.board;
    return [
      if (board.contents.isNotEmpty) LinesBomb.spec,
      if (_canReplaceTray(state)) LinesNewTray.spec,
      if (_canAddDrop(state)) LinesDrop.spec,
    ];
  }

  @override
  PowerSpec? powerOf(LinesMove<C> move) => switch (move) {
    PlacePiece<C>() => null,
    LinesBomb<C>() => LinesBomb.spec,
    LinesNewTray<C>() => LinesNewTray.spec,
    LinesDrop<C>() => LinesDrop.spec,
  };

  /// Every slot and anchor where a tray piece fits, slot by slot and the
  /// anchors in reading order. Lazy, so asking whether there is one stops at
  /// the first.
  @override
  Iterable<PlacePiece<C>> validMoves(LinesState<C> state) sync* {
    for (var index = 0; index < state.tray.length; index++) {
      for (final anchor in state.board.cells) {
        final move = PlacePiece(index, anchor);
        if (_placement(state, move) != null) yield move;
      }
    }
  }

  @override
  RejectionReason? rejectionOf(LinesState<C> state, LinesMove<C> move) {
    if (powerOf(move) != null && state.powersUsed >= _maxPowers) {
      return const InvalidMove();
    }
    final board = state.board;
    final valid = switch (move) {
      final PlacePiece<C> placement => _placement(state, placement) != null,
      LinesBomb(:final cell) =>
        board.contains(cell) &&
            _blastArea(board, cell).any((target) => board.cell(target) != null),
      LinesNewTray<C>() => _canReplaceTray(state),
      LinesDrop<C>() => _canAddDrop(state),
    };
    return valid ? null : const InvalidMove();
  }

  bool _canReplaceTray(LinesState<C> state) =>
      state.tray.nonNulls.isNotEmpty && state.board.emptyCells.isNotEmpty;

  bool _canAddDrop(LinesState<C> state) =>
      state.board.emptyCells.isNotEmpty &&
      !state.tray.nonNulls.any((piece) => piece.isDrop);

  Iterable<C> _blastArea(Board<C, PieceColor> board, C center) sync* {
    yield center;
    yield* board.neighbors(center);
  }

  @override
  Step<C, LinesState<C>> apply(LinesState<C> state, LinesMove<C> move) {
    late final used = state.copyWith(
      powersUsed: state.powersUsed + 1,
      isPowerTurn: true,
    );
    return switch (move) {
      final PlacePiece<C> placement => _place(state, placement),
      LinesBomb(:final cell) => _bomb(used, cell),
      LinesNewTray<C>() => Step(_replaceTray(used), [
        LinesPowerApplied<C>(LinesNewTray.spec),
      ]),
      LinesDrop<C>() => Step(_addDrop(used), [
        LinesPowerApplied<C>(LinesDrop.spec),
      ]),
    };
  }

  Step<C, LinesState<C>> _bomb(LinesState<C> state, C cell) {
    final board = state.board;
    final cleared = _blastArea(
      board,
      cell,
    ).where((target) => board.cell(target) != null);
    final event = LinesPowerApplied<C>(LinesBomb.spec, clearedCells: cleared);
    return Step(
      state.copyWith(
        board: board.withCells({
          for (final target in event.clearedCells) target: null,
        }),
      ),
      [event],
    );
  }

  LinesState<C> _replaceTray(LinesState<C> state) {
    final slots = [
      for (final (index, piece) in state.tray.indexed)
        if (piece != null) index,
    ];
    final tray = [...state.tray];
    var random = state.random;
    const maxDraws = 10; // RN-HL-92.
    for (var draw = 0; draw < maxDraws; draw++) {
      final (pieces, after) = drawTray(_source, random, slots.length);
      random = after;
      for (final (index, slot) in slots.indexed) {
        tray[slot] = pieces[index];
      }
      final candidate = state.copyWith(tray: tray, random: random);
      if (validMoves(candidate).isNotEmpty) return candidate;
    }
    tray[slots.last] = LinesPiece(_monoShape(state), _monoColor);
    return state.copyWith(tray: tray, random: random);
  }

  LinesState<C> _addDrop(LinesState<C> state) {
    final drop = LinesPiece.drop(_monoShape(state), _monoColor);
    final tray = [...state.tray];
    final extraSlot = tray.indexOf(null, LinesState.traySize);
    if (extraSlot == -1) {
      tray.add(drop);
    } else {
      tray[extraSlot] = drop;
    }
    return state.copyWith(tray: tray);
  }

  CellShape<C> _monoShape(LinesState<C> state) => CellShape(
    state.board.topology.normalizationOrigin(state.board.emptyCells.first),
  );

  /// Fills the cells and leaves the placed piece's slot empty (RN-HL-32).
  Step<C, LinesState<C>> _place(LinesState<C> state, PlacePiece<C> move) {
    final (piece, cells) =
        _placement(state, move) ??
        (throw StateError('apply called with a rejected move: $move'));
    final tray = [...state.tray]..[move.trayIndex] = null;
    return _scored(
      state.copyWith(
        board: state.board.withCells({for (final c in cells) c: piece.color}),
        tray: tray,
      ),
      [PiecePlaced(move.trayIndex, cells)],
    );
  }

  /// Empties every complete line of every axis at once (RN-HL-40, 41), each
  /// shared cell once (RN-HL-42), updates the streak and scores the bonus
  /// (RN-HL-61 to 64).
  ///
  /// One pass is enough: emptying cells never completes a line
  /// (RN-HL-43). It checks every line of the board instead of only those
  /// through the placed piece (RN-HL-44), which gives the same lines and
  /// needs nothing from the move.
  @override
  Step<C, LinesState<C>> resolve(LinesState<C> state) {
    if (state.isPowerTurn) return Step(state.copyWith(isPowerTurn: false));
    final board = state.board;
    final lines = [
      for (final line in board.lines())
        if (line.every((cell) => board.cell(cell) != null)) line,
    ];
    if (lines.isEmpty) return Step(state.copyWith(streak: 0));
    final cleared = {for (final line in lines) ...line};
    final streak = state.streak + 1;
    return _scored(
      state.copyWith(
        board: board.withCells({for (final cell in cleared) cell: null}),
        streak: streak,
      ),
      [LinesCleared(lines, cleared, streak: streak)],
    );
  }

  /// Draws a new tray from the game's generator when the three slots are
  /// empty (RN-HL-21), as it comes out (RN-HL-25), and keeps the generator
  /// after the last draw (RN-COM-42). With a piece left, nothing happens.
  @override
  Step<C, LinesState<C>> afterResolve(LinesState<C> state) {
    if (state.tray.any((piece) => piece != null)) return Step(state);
    final (tray, random) = drawTray(_source, state.random, LinesState.traySize);
    return Step(state.copyWith(tray: tray, random: random), [
      TrayRefilled(tray),
    ]);
  }

  /// A step that leaves [state] with [events] and their points added.
  Step<C, LinesState<C>> _scored(
    LinesState<C> state,
    List<LinesEvent<C>> events,
  ) => Step(
    state.copyWith(score: state.score + _scoring.pointsFor(state, events)),
    events,
  );

  /// The piece and the cells it would fill, or `null` if it does not fit.
  (LinesPiece<C>, Set<C>)? _placement(LinesState<C> state, PlacePiece<C> move) {
    final index = move.trayIndex;
    if (index < 0 || index >= state.tray.length) return null;
    final piece = state.tray[index];
    if (piece == null) return null;
    final board = state.board;
    final cells = piece.cellsAt(board.topology, move.anchor);
    if (cells == null) return null;
    for (final cell in cells) {
      if (!board.contains(cell) || board.cell(cell) != null) return null;
    }
    return (piece, cells);
  }
}
