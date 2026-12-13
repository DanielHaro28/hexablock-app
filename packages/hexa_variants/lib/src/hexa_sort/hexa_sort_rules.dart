import 'dart:collection';

import 'package:hexa_engine/hexa_engine.dart';

import 'color_stack.dart';
import 'sort_level.dart';
import 'sort_move.dart';
import 'sort_state.dart';

/// The source of the stacks of a level: the strategy that draws the stack
/// the tray offers (RN-HS-21, D-186).
typedef StackSourceOf<C extends Coord> = IPieceSource<ColorStack> Function(
  SortLevel<C> level,
);

/// The rules of Hexa Sort (ARQ-02 §4.2): the steps of the turn that
/// [GameRules.playTurn] runs in order (D-36).
///
/// A turn places the stack of the tray on an empty cell (`apply`,
/// RN-HS-30, 31), transfers the blocks in cascade from that cell
/// (`resolve`, RN-HS-40 to 45) and then draws the next stack with the
/// game's generator (`afterResolve`, RN-HS-20, 21). The cascade also meets
/// the goals (RN-HS-50, 51). Each step adds the points of its own events
/// with the injected scoring (RN-HS-60, D-98). After the turn, the level is
/// won when the goals met reach those of the level, even on a full board;
/// otherwise the default `evaluate` loses it when no cell is empty
/// (`evaluate`, RN-HS-52 to 54).
final class HexaSortRules<C extends Coord>
    extends GameRules<C, ColorStack, SortMove<C>, SortState<C>>
    implements IPowerCapable<SortState<C>, SortMove<C>> {
  /// The rules of Hexa Sort, drawing the stacks of a level from the source
  /// that [stacksOf] gives for it and scored by [scoring] (D-100, D-186:
  /// the factory chooses both).
  const HexaSortRules(this._stacksOf, this._scoring, this._maxPowers);

  final StackSourceOf<C> _stacksOf;

  final IScoringPolicy<SortState<C>, SortEvent<C>> _scoring;

  final int _maxPowers;

  @override
  List<PowerSpec> availablePowers(SortState<C> state) => const [
    SortHammer.spec,
    SortSwap.spec,
    SortReroll.spec,
  ];

  @override
  int maxPowers(SortState<C> state) => _maxPowers;

  @override
  int powersUsed(SortState<C> state) => state.powersUsed;

  @override
  List<PowerSpec> rescuePowers(SortState<C> state) =>
      state.powersUsed < _maxPowers &&
          state.board.contents.keys.any(
            (cell) => !state.wasps.containsKey(cell),
          )
      ? const [SortHammer.spec]
      : const [];

  @override
  PowerSpec? powerOf(SortMove<C> move) => switch (move) {
    PlaceStack<C>() => null,
    SortHammer<C>() => SortHammer.spec,
    SortSwap<C>() => SortSwap.spec,
    SortReroll<C>() => SortReroll.spec,
  };

  /// A stack on every empty cell, in reading order (RN-HS-30). Lazy, so
  /// asking whether there is one stops at the first.
  @override
  Iterable<PlaceStack<C>> validMoves(SortState<C> state) => state
      .board
      .emptyCells
      .where((cell) => !state.covered.containsKey(cell))
      .map(PlaceStack.new);

  /// A placement needs a free cell. A power needs remaining uses and
  /// an applicable target (RN-HS-31, RN-HS-91, RN-HS-92, RN-POD-10).
  @override
  RejectionReason? rejectionOf(SortState<C> state, SortMove<C> move) {
    if (powerOf(move) != null && state.powersUsed >= _maxPowers) {
      return const InvalidMove();
    }
    final board = state.board;
    final valid = switch (move) {
      PlaceStack(:final cell) =>
        board.contains(cell) &&
            board.cell(cell) == null &&
            !state.covered.containsKey(cell),
      SortHammer(:final cell) => _targetableStackAt(state, cell) != null,
      SortSwap(:final first, :final second) => switch ((
        _targetableStackAt(state, first),
        _targetableStackAt(state, second),
      )) {
        (final firstStack?, final secondStack?) => firstStack != secondStack,
        _ => false,
      },
      SortReroll() => true,
    };
    return valid ? null : const InvalidMove();
  }

  ColorStack? _targetableStackAt(SortState<C> state, C cell) =>
      state.board.contains(cell) && !state.wasps.containsKey(cell)
      ? state.board.cell(cell)
      : null;

  @override
  Step<C, SortState<C>> apply(SortState<C> state, SortMove<C> move) {
    final used = powerOf(move) == null
        ? state
        : state.copyWith(powersUsed: state.powersUsed + 1);
    return switch (move) {
      SortHammer(:final cell) => Step(
        used.copyWith(board: used.board.withCells({cell: null})),
        [StackRemoved(cell)],
      ),
      final SortSwap<C> swap => _swap(used, swap),
      SortReroll() => _offerStack(used, after: const [StackDiscarded()]),
      final PlaceStack<C> placement => _place(state, placement),
    };
  }

  /// Puts the stack of the tray on the cell (RN-HS-30), records it as the
  /// cell where the cascade starts (D-189) and counts one move (RN-HS-61).
  /// It is scored like every step, though placing scores nothing with the
  /// formula of RN-HS-60.
  Step<C, SortState<C>> _place(SortState<C> state, PlaceStack<C> move) =>
      _scored(
        state.copyWith(
          board: state.board.withCells({move.cell: state.tray}),
          lastPlaced: move.cell,
          moves: state.moves + 1,
          turnMove: move,
        ),
        [StackPlaced(move.cell, state.tray)],
      );

  Step<C, SortState<C>> _swap(SortState<C> state, SortSwap<C> move) {
    final SortSwap(:first, :second) = move;
    final board = state.board;
    return Step(
      state.copyWith(
        board: board.withCells({
          first: board.cell(second),
          second: board.cell(first),
        }),
        turnMove: move,
      ),
      [StacksSwapped(first, second)],
    );
  }

  /// The cascade of RN-HS-42, from the placed cell or both swapped cells
  /// in selection order (RN-HS-92). The swap itself awards no points.
  /// Each cell `c` with neighbors of its top color
  /// forms a group with them; the stack of the group with the biggest top
  /// block (RN-HS-41, ties as RN-HS-43) receives the top block of every
  /// other one, first `c` and then the neighbors in the canonical order of
  /// the topology (RN-COM-17), with one [StackTransferred] each, in order
  /// (RN-HS-45). An origin that keeps tiles and, at the end, the
  /// destination go back to the queue.
  ///
  /// After each transfer, a top block of 10 or more tiles on the destination
  /// leaves the board and meets a goal, with a [GoalCompleted] right after
  /// that transfer (RN-HS-42 step 6, RN-HS-50). The destination then has
  /// another top, so the origins that did not transfer yet go back to the
  /// queue instead, and the destination after them (RN-HS-51).
  ///
  /// It always ends: each transfer joins two blocks and each goal removes
  /// one, so the board has one block less (RN-HS-44). The transferred tiles
  /// and the goals are scored at the end, with the events of the whole
  /// cascade (RN-HS-60).
  @override
  Step<C, SortState<C>> resolve(SortState<C> state) {
    final move = state.turnMove;
    final queue = Queue<C>.of(switch (move) {
      PlaceStack(:final cell) => [cell],
      SortSwap(:final first, :final second) => [first, second],
      _ => const [],
    });
    if (queue.isEmpty) return Step(state);
    var board = state.board;
    final wasps = Map<C, int>.of(state.wasps);
    final covered = Map<C, int>.of(state.covered);
    final events = <SortEvent<C>>[];
    var goals = 0;
    while (queue.isNotEmpty) {
      final cell = queue.removeFirst();
      final stack = board.cell(cell);
      if (stack == null || wasps.containsKey(cell)) continue;
      final color = stack.topColor;
      final group = [
        (cell, stack),
        for (final neighbor in board.neighbors(cell))
          if (board.cell(neighbor) case final other?
              when other.topColor == color && !wasps.containsKey(neighbor))
            (neighbor, other),
      ];
      if (group.length == 1) continue;
      final (destination, received) = _destinationOf(group);
      final origins = [
        for (final member in group)
          if (member.$1 != destination) member,
      ];
      var receiving = received;
      for (final (index, (origin, moved)) in origins.indexed) {
        final count = moved.topBlockSize;
        final rest = moved.withoutTopBlock;
        receiving = receiving.withBlockOnTop(color, count);
        board = board.withCells({origin: rest, destination: receiving});
        events.add(StackTransferred(origin, destination, color, count));
        if (rest != null) queue.add(origin);
        final block = receiving.topBlockSize;
        if (block >= ColorStack.goalBlockSize) {
          board = board.withCells({destination: receiving.withoutTopBlock});
          events.add(GoalCompleted(destination, color, block));
          goals++;
          queue.addAll(origins.skip(index + 1).map((member) => member.$1));
          for (final neighbor in board.neighbors(destination)) {
            final kind = wasps.containsKey(neighbor)
                ? SortCountdownKind.wasp
                : SortCountdownKind.coveredComb;
            final countdowns = kind == SortCountdownKind.wasp ? wasps : covered;
            final previous = countdowns[neighbor];
            if (previous == null) continue;
            final remaining = previous - 1;
            if (remaining == 0) {
              countdowns.remove(neighbor);
              if (kind == SortCountdownKind.wasp) queue.add(neighbor);
            } else {
              countdowns[neighbor] = remaining;
            }
            events.add(SortCountdownChanged(neighbor, kind, remaining));
          }
          break;
        }
      }
      queue.add(destination);
    }
    return _scored(
      state.copyWith(
        board: board,
        goalsMet: state.goalsMet + goals,
        wasps: wasps,
        covered: covered,
        turnMove: move is PlaceStack<C> ? move : null,
      ),
      events,
    );
  }

  /// The cell and stack of [group] with the biggest top block (RN-HS-41).
  /// [group] starts with the evaluated cell and goes on with its neighbors
  /// in canonical order, so on a tie the first one wins: the evaluated
  /// cell if it is tied and otherwise the first tied neighbor (RN-HS-43).
  (C, ColorStack) _destinationOf(List<(C, ColorStack)> group) {
    var destination = group.first;
    for (final candidate in group.skip(1)) {
      if (candidate.$2.topBlockSize > destination.$2.topBlockSize) {
        destination = candidate;
      }
    }
    return destination;
  }

  /// Draws the next stack of the tray from the game's generator, with the
  /// source of the level, and keeps the generator after the draw
  /// (RN-HS-20, 21, RN-COM-42).
  @override
  Step<C, SortState<C>> afterResolve(SortState<C> state) =>
      state.turnMove is PlaceStack<C> ? _offerStack(state) : Step(state);

  Step<C, SortState<C>> _offerStack(
    SortState<C> state, {
    List<SortEvent<C>> after = const [],
  }) {
    final (stack, random) = _stacksOf(state.level).next(state.random);
    return _scored(state.copyWith(tray: stack, random: random), [
      ...after,
      StackOffered(stack),
    ]);
  }

  /// A victory when the goals met reach those of the level (RN-HS-52), even
  /// if no cell is empty: the victory wins (RN-HS-54, RN-COM-23). Otherwise
  /// the default: a defeat when no cell is empty, the only move being to
  /// place on one (RN-HS-53). A level is over once won (RN-COM-31).
  @override
  GameOutcome evaluate(SortState<C> state) =>
      state.goalsMet >= state.goals ? const Victory() : super.evaluate(state);

  /// A step that leaves [state] with [events] and their points added.
  Step<C, SortState<C>> _scored(
    SortState<C> state,
    List<SortEvent<C>> events,
  ) => Step(
    state.copyWith(
      score: state.score + _scoring.pointsFor(state, events),
      turnMove: state.turnMove,
    ),
    events,
  );
}
