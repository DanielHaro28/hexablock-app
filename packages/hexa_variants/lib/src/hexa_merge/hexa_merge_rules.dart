import 'package:hexa_engine/hexa_engine.dart';

import 'merge_modifiers.dart';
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
final class HexaMergeRules<C extends Coord>
    extends GameRules<C, Tile, Slide, MergeState<C>> {
  /// The rules of Hexa Merge, scored by [scoring], drawing the value of
  /// each new tile from [source] and won with a tile of at least [target]
  /// (D-100: the factory chooses them; RN-HM-50).
  ///
  /// Not `const`: the resolver is generic in `C`, which a constant cannot
  /// use.
  HexaMergeRules(
    this._scoring,
    this._source, {
    required this.target,
    this.modifiers,
  }) : _resolver = SlideMergeResolver<C, Tile>();

  /// The value of the target tile (2048 by default, RN-HM-50).
  final int target;

  /// The thresholds and chances of the modifiers, or `null` for a game
  /// without them (RN-MOD-03).
  final MergeModifiers? modifiers;

  final IScoringPolicy<MergeState<C>, MergeEvent<C>> _scoring;

  final IPieceSource<Tile> _source;

  final SlideMergeResolver<C, Tile> _resolver;

  /// Every direction of the topology whose slide changes the board, in the
  /// topology's order (RN-HM-30, 31). Lazy, so asking whether there is one
  /// stops at the first.
  @override
  Iterable<Slide> validMoves(MergeState<C> state) sync* {
    for (final direction in state.board.topology.directions) {
      if (_slide(state, direction).changedTheBoard) {
        yield Slide(direction);
      }
    }
  }

  /// [InvalidMove] if the direction is not one of the topology's
  /// (RN-HM-30) or the slide changes nothing (RN-HM-31); nothing changes
  /// then.
  @override
  RejectionReason? rejectionOf(MergeState<C> state, Slide move) {
    final board = state.board;
    if (!board.topology.directions.contains(move.direction)) {
      return const InvalidMove();
    }
    return _slide(state, move.direction).changedTheBoard
        ? null
        : const InvalidMove();
  }

  /// Slides and fuses (RN-HM-40 to 42), announces the slide and then each
  /// fusion (RN-HM §11) and adds their points (RN-HM-60), doubled on the
  /// flower, which then goes away (RN-HM-103). Each tile asleep has one
  /// slide less, and wakes up at 0 (RN-HM-102).
  ///
  /// It also records whether the target was on the board before this
  /// slide: then its victory was announced at the end of an earlier turn,
  /// and it is not announced again (RN-HM-51).
  @override
  Step<C, MergeState<C>> apply(MergeState<C> state, Slide move) {
    final outcome = _slide(state, move.direction);
    final slid = state.copyWith(
      board: outcome.board,
      targetAlreadyReached:
          state.targetAlreadyReached || _hasTheTarget(state.board),
    );
    final events = <MergeEvent<C>>[
      TilesSlid<C>(move.direction, outcome.moves),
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

  /// A new tile on an empty cell, drawn from the game's generator: first
  /// the cell, then the value (RN-HM-20, 21). A valid slide always empties
  /// a cell, so there is always room. Then, in this order and only once
  /// their thresholds are reached (RN-HM-100, §15): whether the new tile
  /// is born asleep (RN-HM-102), a stone (RN-HM-101) and the flower
  /// (RN-HM-103).
  @override
  Step<C, MergeState<C>> afterResolve(MergeState<C> state) {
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
