import 'package:hexa_engine/hexa_engine.dart';

import 'lines_modifiers.dart';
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
    this._maxPowers, {
    this._modifiers,
  });

  final IScoringPolicy<LinesState<C>, LinesEvent<C>> _scoring;

  final IPieceSource<LinesPiece<C>> _source;

  final PieceColor _monoColor;
  final int _maxPowers;
  final LinesModifiers? _modifiers;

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
    return [
      if (state.board.contents.isNotEmpty || state.wax.isNotEmpty)
        LinesBomb.spec,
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
        board.contains(cell) && _blastArea(board, cell).any(state.isOccupied),
      LinesNewTray<C>() => _canReplaceTray(state),
      LinesDrop<C>() => _canAddDrop(state),
    };
    return valid ? null : const InvalidMove();
  }

  bool _canReplaceTray(LinesState<C> state) =>
      state.tray.nonNulls.isNotEmpty && state.emptyCells.isNotEmpty;

  bool _canAddDrop(LinesState<C> state) =>
      state.emptyCells.isNotEmpty &&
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
    final blast = _blastArea(board, cell).toSet();
    final event = LinesPowerApplied<C>(
      LinesBomb.spec,
      clearedCells: blast.where(state.isOccupied),
    );
    return Step(
      state.copyWith(
        board: board.withCells({
          for (final target in event.clearedCells) target: null,
        }),
        flowers: state.flowers.difference(blast),
        wax: state.wax.difference(blast),
        ice: state.ice.difference(blast),
      ),
      [event, ..._modifierRemovals(state, blast)],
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
    state.board.topology.normalizationOrigin(state.emptyCells.first),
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

  /// Resolves all complete lines together (RN-HL-40 to 43), including any
  /// completed by wax on the previous tray refill (RN-HL-102). Ice absorbs
  /// one clear per turn, including at a crossing (RN-HL-103).
  @override
  Step<C, LinesState<C>> resolve(LinesState<C> state) {
    if (state.isPowerTurn) return Step(state.copyWith(isPowerTurn: false));
    final board = state.board;
    final lines = [
      for (final line in board.lines())
        if (line.every(state.isOccupied)) line,
    ];
    if (lines.isEmpty) return Step(state.copyWith(streak: 0));
    final covered = {for (final line in lines) ...line};
    final cleared = covered.difference(state.ice);
    final streak = state.streak + 1;
    final line = LinesCleared(lines, cleared, streak: streak);
    final updated = state.copyWith(
      board: board.withCells({for (final cell in cleared) cell: null}),
      flowers: state.flowers.difference(covered),
      wax: state.wax.difference(covered),
      ice: state.ice.difference(covered),
      streak: streak,
    );
    return _scored(updated, [line, ..._modifierRemovals(state, covered)]);
  }

  Iterable<LinesModifierChanged<C>> _modifierRemovals(
    LinesState<C> state,
    Set<C> cells,
  ) sync* {
    for (final (modifier, marked) in [
      (LinesModifier.flower, state.flowers),
      (LinesModifier.wax, state.wax),
      (LinesModifier.ice, state.ice),
    ]) {
      for (final cell in marked.intersection(cells)) {
        yield LinesModifierChanged(modifier, cell, appeared: false);
      }
    }
  }

  /// Refills the tray and tries the eligible modifiers before defeat is
  /// evaluated (RN-HL-21, RN-HL-50, RN-HL-100).
  @override
  Step<C, LinesState<C>> afterResolve(LinesState<C> state) {
    if (state.tray.any((piece) => piece != null)) return Step(state);
    final (tray, random) = drawTray(_source, state.random, LinesState.traySize);
    var next = state.copyWith(tray: tray, random: random);
    final events = <GameEvent<C>>[TrayRefilled(tray)];
    if (_modifiers case final modifiers?) {
      for (final (modifier, spawn) in [
        (LinesModifier.flower, modifiers.flower),
        (LinesModifier.wax, modifiers.wax),
        (LinesModifier.ice, modifiers.ice),
      ]) {
        final marked = switch (modifier) {
          LinesModifier.flower => next.flowers,
          LinesModifier.wax => next.wax,
          LinesModifier.ice => next.ice,
        };
        if (next.score < spawn.fromScore || marked.length >= spawn.max) {
          continue;
        }
        final candidates = switch (modifier) {
          LinesModifier.flower => next.emptyCells.where(
            (cell) => !marked.contains(cell),
          ),
          LinesModifier.wax => next.emptyCells.where(
            (cell) => !next.flowers.contains(cell),
          ),
          LinesModifier.ice => next.board.contents.keys.where(
            (cell) => !marked.contains(cell),
          ),
        }.toList();
        if (candidates.isEmpty) continue;
        final (appears, afterRoll) = next.random.chance(spawn.chance);
        next = next.copyWith(random: afterRoll);
        if (!appears) continue;
        final (index, afterCell) = next.random.nextInt(candidates.length);
        final cell = candidates[index];
        final updated = {...marked, cell};
        next = switch (modifier) {
          LinesModifier.flower => next.copyWith(
            flowers: updated,
            random: afterCell,
          ),
          LinesModifier.wax => next.copyWith(wax: updated, random: afterCell),
          LinesModifier.ice => next.copyWith(ice: updated, random: afterCell),
        };
        events.add(LinesModifierChanged(modifier, cell, appeared: true));
      }
    }
    return Step(next, events);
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
      if (!board.contains(cell) || state.isOccupied(cell)) return null;
    }
    return (piece, cells);
  }
}
