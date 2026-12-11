import 'package:hexa_engine/hexa_engine.dart';

import 'merge_modifiers.dart';
import 'merge_moves.dart';
import 'merge_powers.dart';
import 'merge_state.dart';
import 'merge_tile_source.dart';
import 'slide_merge_resolver.dart';
import 'tile.dart';

/// The rules of Hexa Merge: only the steps of the turn (D-36).
///
/// A turn slides every tile towards the chosen direction and fuses the
/// equal ones (`apply`, RN-HM-40 to 42), scored by the injected policy
/// (RN-HM-60, D-98). A slide that changes nothing is
/// not a move (RN-HM-31). After a valid slide a new tile appears on an
/// empty cell (`afterResolve`, RN-HM-20, 21). Then `evaluate` checks the
/// victory and, after it, the default defeat (RN-HM-43): the first time a
/// tile reaches the target the player wins and may keep playing
/// (RN-HM-50, 51), and when no direction changes the board the game is lost
/// (RN-HM-52).
///
/// Sliding and merging is one step, not `apply` and then `resolve`:
/// `resolve` does not get the move, so it would need the direction stored
/// in the state (D-179, open). A turn slides the board in `rejectionOf`,
/// again in `apply` and up to once per direction in `evaluate`; on the
/// boards of RN-TOP-12 that is a few dozen cells, so nothing is cached.
///
/// With [modifiers], the stones and the tiles asleep do not move and split
/// the lines (RN-HM-101, 102), and after the new tile come a stone and the
/// flower once their thresholds are reached (RN-HM-100, §15). Before any
/// threshold nothing more is drawn from the generator, so the game is the
/// same as one without modifiers (RN-MOD-03).
///
/// The three powers are moves too (RN-HM-90 to 94, D-266): the Hammer,
/// the Swap and the Broom only empty cells or swap two tiles, so none
/// slides, merges, scores or brings a new tile, and none brings the end
/// nearer (RN-POD-02). A power with no effect, or one past the [powerLimit]
/// of the game, is not a move (RN-POD-04, 10). All three are rescue
/// powers, so a game lost with one of them still possible goes to rescue
/// instead (RN-POD-20).
final class HexaMergeRules<C extends Coord>
    extends GameRules<C, Tile, MergeMove<C>, MergeState<C>>
    implements IPowerCapable<MergeState<C>, MergeMove<C>> {
  /// The rules of Hexa Merge, scored by [scoring], drawing the value of
  /// each new tile from [source] and won with a tile of at least [target]
  /// (D-100: the factory chooses them; RN-HM-50), with up to [powerLimit]
  /// powers a game (RN-POD-10; 0 for a game without them).
  ///
  /// Not `const`: the resolver is generic in `C`, which a constant cannot
  /// use.
  HexaMergeRules(
    this._scoring,
    this._source, {
    required this.target,
    this.modifiers,
    this.powerLimit = 0,
  }) : _resolver = SlideMergeResolver<C, Tile>();

  /// The value of the target tile (2048 by default, RN-HM-50).
  final int target;

  /// The thresholds and chances of the modifiers, or `null` for a game
  /// without them (RN-MOD-03).
  final MergeModifiers? modifiers;

  /// The most powers a game uses, adding up the three (RN-POD-10). It comes
  /// from the configuration of the economy (RN-COM-04).
  final int powerLimit;

  final IScoringPolicy<MergeState<C>, MergeEvent<C>> _scoring;

  final IPieceSource<Tile> _source;

  final SlideMergeResolver<C, Tile> _resolver;

  /// Every direction of the topology whose slide changes the board, in the
  /// topology's order (RN-HM-30, 31). Lazy, so asking whether there is one
  /// stops at the first. The powers are not here: without a slide the game
  /// is lost (RN-HM-52), and a power can only rescue it (RN-POD-20).
  @override
  Iterable<MergeMove<C>> validMoves(MergeState<C> state) sync* {
    for (final direction in state.board.topology.directions) {
      if (_slide(state, direction).changedTheBoard) {
        yield Slide(direction);
      }
    }
  }

  /// [InvalidMove] if the direction is not one of the topology's
  /// (RN-HM-30) or the slide changes nothing (RN-HM-31); also if the game
  /// used all its powers (RN-POD-10) or the power would change nothing
  /// (RN-POD-04, RN-HM-91 to 93). Nothing changes then.
  @override
  RejectionReason? rejectionOf(MergeState<C> state, MergeMove<C> move) {
    final valid = switch (move) {
      Slide(:final direction) =>
        state.board.topology.directions.contains(direction) &&
            _slide(state, direction).changedTheBoard,
      MergeHammerMove(:final cell) =>
        _hasPowersLeft(state) && _canHammer(state, cell),
      MergeSwapMove(:final first, :final second) =>
        _hasPowersLeft(state) && _canSwap(state, first, second),
      MergeBroomMove() => _hasPowersLeft(state) && _twos(state).isNotEmpty,
    };
    return valid ? null : const InvalidMove();
  }

  /// Slides and fuses (RN-HM-40 to 42), announces the slide and then each
  /// fusion (RN-HM §11) and adds their points (RN-HM-60), doubled on the
  /// flower, which then goes away (RN-HM-103). Each tile asleep has one
  /// slide less, and wakes up at 0 (RN-HM-102).
  ///
  /// A power uses one more of the game and does what its rule says
  /// (RN-HM-91 to 93); it scores nothing and asks for no new tile
  /// (RN-HM-90).
  ///
  /// Any move also records whether the target was on the board before it:
  /// then its victory was announced at the end of an earlier turn, and it
  /// is not announced again (RN-HM-51).
  @override
  Step<C, MergeState<C>> apply(MergeState<C> state, MergeMove<C> move) {
    final before = state.copyWith(
      targetAlreadyReached:
          state.targetAlreadyReached || _hasTheTarget(state.board),
    );
    return switch (move) {
      Slide(:final direction) => _applySlide(before, direction),
      MergeHammerMove(:final cell) => _hammer(_usedAPower(before), cell),
      MergeSwapMove(:final first, :final second) => _swap(
        _usedAPower(before),
        first,
        second,
      ),
      MergeBroomMove() => _sweep(_usedAPower(before)),
    };
  }

  /// The slide towards [direction] of [state]; its new tile comes in
  /// [afterResolve] (D-279).
  Step<C, MergeState<C>> _applySlide(MergeState<C> state, Direction direction) {
    final outcome = _slide(state, direction);
    final slid = state.copyWith(board: outcome.board, newTileDue: true);
    final events = <MergeEvent<C>>[
      TilesSlid<C>(direction, outcome.moves),
      for (final (cell, tile) in outcome.merges) TilesMerged<C>(cell, tile),
    ];
    final points = _scoring.pointsFor(slid, events);
    final flower = state.flower;
    final flowerUsed =
        flower != null && outcome.merges.any((merge) => merge.$1 == flower);
    final asleep = <C, int>{};
    for (final MapEntry(key: cell, value: slides) in state.asleep.entries) {
      if (slides > 1) {
        asleep[cell] = slides - 1;
      } else {
        events.add(TileWokeUp<C>(cell));
      }
    }
    if (flowerUsed) events.add(FlowerUsed<C>(flower));
    return Step(
      slid.copyWith(
        score: slid.score + points,
        asleep: asleep,
        withoutFlower: flowerUsed,
      ),
      events,
    );
  }

  /// [state] with one more power used (RN-POD-16).
  MergeState<C> _usedAPower(MergeState<C> state) =>
      state.copyWith(powersUsed: state.powersUsed + 1);

  /// The Hammer on [cell]: its tile, asleep or not, or its stone goes
  /// away (RN-HM-91). The flower stays where it is.
  Step<C, MergeState<C>> _hammer(MergeState<C> state, C cell) => Step(
    state.copyWith(
      board: state.board.withCells({cell: null}),
      stones: {...state.stones}..remove(cell),
      asleep: {...state.asleep}..remove(cell),
    ),
    [CellHammered<C>(cell)],
  );

  /// The Swap of the tiles on [first] and [second] (RN-HM-92). Neither is
  /// asleep, so nothing else moves with them.
  Step<C, MergeState<C>> _swap(MergeState<C> state, C first, C second) {
    final board = state.board;
    return Step(
      state.copyWith(
        board: board.withCells({
          first: board.cell(second),
          second: board.cell(first),
        }),
      ),
      [TilesSwapped<C>(first, second)],
    );
  }

  /// The Broom: every tile of value 2 goes away, asleep or not
  /// (RN-HM-93, E-HM-8).
  Step<C, MergeState<C>> _sweep(MergeState<C> state) {
    final twos = _twos(state);
    final asleep = {...state.asleep}
      ..removeWhere((cell, _) => twos.contains(cell));
    return Step(
      state.copyWith(
        board: state.board.withCells({for (final cell in twos) cell: null}),
        asleep: asleep,
      ),
      [TilesSwept<C>(twos)],
    );
  }

  /// Whether [state] may still use a power (RN-POD-10).
  bool _hasPowersLeft(MergeState<C> state) => state.powersUsed < powerLimit;

  /// Whether the Hammer on [cell] would empty it: it holds a tile or a
  /// stone (RN-HM-91).
  bool _canHammer(MergeState<C> state, C cell) =>
      state.board.contains(cell) &&
      (state.board.cell(cell) != null || state.stones.contains(cell));

  /// Whether the Swap of [first] and [second] would change the board: two
  /// tiles of different value, neither asleep (RN-HM-92).
  bool _canSwap(MergeState<C> state, C first, C second) {
    final board = state.board;
    if (!board.contains(first) || !board.contains(second)) return false;
    final (a, b) = (board.cell(first), board.cell(second));
    return a != null &&
        b != null &&
        a != b &&
        !state.asleep.containsKey(first) &&
        !state.asleep.containsKey(second);
  }

  /// The cells of the tiles the Broom takes away, in reading order
  /// (RN-HM-93).
  List<C> _twos(MergeState<C> state) => [
    for (final MapEntry(key: cell, value: tile) in state.board.contents.entries)
      if (tile.value == MergePowers.broomTileValue) cell,
  ];

  /// The three powers of Hexa Merge (RN-HM-90, RN-POD-40).
  @override
  List<PowerSpec> availablePowers(MergeState<C> state) => MergePowers.all;

  @override
  int maxPowers(MergeState<C> state) => powerLimit;

  @override
  int powersUsed(MergeState<C> state) => state.powersUsed;

  /// The powers that can still rescue [state]: some use is left and the
  /// power has some cell where it would change the board (RN-POD-20). The
  /// Hammer needs a tile or a stone, the Swap two tiles awake of different
  /// value and the Broom a 2.
  @override
  List<PowerSpec> rescuePowers(MergeState<C> state) {
    if (!_hasPowersLeft(state)) return const [];
    final awake = [
      for (final MapEntry(key: cell, value: tile)
          in state.board.contents.entries)
        if (!state.asleep.containsKey(cell)) tile,
    ];
    return [
      if (state.board.contents.isNotEmpty || state.stones.isNotEmpty)
        MergePowers.hammer,
      if (awake.toSet().length > 1) MergePowers.swap,
      if (_twos(state).isNotEmpty) MergePowers.broom,
    ];
  }

  /// The power [move] uses, or `null` for a slide.
  @override
  PowerSpec? powerOf(MergeMove<C> move) => switch (move) {
    Slide() => null,
    MergeHammerMove() => MergePowers.hammer,
    MergeSwapMove() => MergePowers.swap,
    MergeBroomMove() => MergePowers.broom,
  };

  /// A new tile on an empty cell, drawn from the game's generator: first
  /// the cell, then the value (RN-HM-20, 21), only after a slide: a power
  /// asks for none (RN-HM-90, D-279). A valid slide always empties a cell,
  /// so there is always room. Then, in this order and only once their
  /// thresholds are reached (RN-HM-100, §15): whether the new tile is born
  /// asleep (RN-HM-102), a stone (RN-HM-101) and the flower (RN-HM-103).
  @override
  Step<C, MergeState<C>> afterResolve(MergeState<C> due) {
    if (!due.newTileDue) return Step(due);
    final state = due.copyWith(newTileDue: false);
    final spawned = spawnTile(_source, state);
    if (spawned == null) return Step(state);
    final (withTile, spawn) = spawned;
    final modifiers = this.modifiers;
    if (modifiers == null) return Step(withTile, [spawn]);
    final events = <MergeEvent<C>>[spawn];
    var next = _maybeAsleep(withTile, spawn.cell, modifiers, events);
    next = _maybeStone(next, modifiers, events);
    next = _maybeFlower(next, modifiers, events);
    return Step(next, events);
  }

  /// [state] with the new tile on [cell] asleep if the chance says so
  /// (RN-HM-102). Before its threshold nothing is drawn.
  MergeState<C> _maybeAsleep(
    MergeState<C> state,
    C cell,
    MergeModifiers modifiers,
    List<MergeEvent<C>> events,
  ) {
    if (state.reachedTile < modifiers.sleepFromTile) return state;
    final (asleep, after) = state.random.chance(modifiers.sleepChance);
    if (!asleep) return state.copyWith(random: after);
    events.add(TileFellAsleep<C>(cell, modifiers.sleepSlides));
    return state.copyWith(
      random: after,
      asleep: {...state.asleep, cell: modifiers.sleepSlides},
    );
  }

  /// [state] with a stone if the chance says so, on a free cell drawn
  /// next (RN-HM-101). Before its threshold, at its maximum or with no free
  /// cell nothing is drawn (RN-HM-100, D-276).
  MergeState<C> _maybeStone(
    MergeState<C> state,
    MergeModifiers modifiers,
    List<MergeEvent<C>> events,
  ) {
    final free = _freeCells(state);
    if (state.reachedTile < modifiers.stoneFromTile ||
        state.stones.length >= modifiers.maxStones ||
        free.isEmpty) {
      return state;
    }
    final (appears, afterChance) = state.random.chance(modifiers.stoneChance);
    if (!appears) return state.copyWith(random: afterChance);
    final (index, after) = afterChance.nextInt(free.length);
    events.add(StonePlaced<C>(free[index]));
    return state.copyWith(
      random: after,
      stones: {...state.stones, free[index]},
    );
  }

  /// [state] with the flower on a free cell if it has none (RN-HM-103).
  /// Before its threshold or with no free cell nothing is drawn (RN-HM-100,
  /// D-276).
  MergeState<C> _maybeFlower(
    MergeState<C> state,
    MergeModifiers modifiers,
    List<MergeEvent<C>> events,
  ) {
    final free = _freeCells(state);
    if (state.score < modifiers.flowerFromScore ||
        state.flower != null ||
        free.isEmpty) {
      return state;
    }
    final (index, after) = state.random.nextInt(free.length);
    events.add(FlowerPlaced<C>(free[index]));
    return state.copyWith(random: after, flower: free[index]);
  }

  /// The cells where a stone or the flower may appear, in reading order:
  /// no tile, no stone and no flower (D-276).
  List<C> _freeCells(MergeState<C> state) => [
    for (final cell in state.board.emptyCells)
      if (!state.stones.contains(cell) && cell != state.flower) cell,
  ];

  /// Sliding [state] towards [direction], with its stones and tiles asleep
  /// fixed (RN-HM-101, 102).
  SlideOutcome<C, Tile> _slide(MergeState<C> state, Direction direction) =>
      _resolver.slide(state.board, direction, fixed: state.fixedCells);

  /// The victory the first time a tile reaches the target (RN-HM-50, 51),
  /// checked before the defeat (RN-HM-43); otherwise the default: a defeat
  /// when no direction changes the board (RN-HM-52).
  ///
  /// The player may keep playing after the victory, unless no slide is
  /// left: then there is nothing to keep playing.
  @override
  GameOutcome evaluate(MergeState<C> state) {
    if (!state.targetAlreadyReached && _hasTheTarget(state.board)) {
      return Victory(canContinue: validMoves(state).isNotEmpty);
    }
    return super.evaluate(state);
  }

  /// Whether some tile of [board] is worth at least [target] (RN-HM-50).
  bool _hasTheTarget(Board<C, Tile> board) =>
      board.contents.values.any((tile) => tile.value >= target);
}
