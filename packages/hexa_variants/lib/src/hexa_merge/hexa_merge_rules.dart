import 'package:hexa_engine/hexa_engine.dart';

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
final class HexaMergeRules<C extends Coord>
    extends GameRules<C, Tile, Slide, MergeState<C>> {
  /// The rules of Hexa Merge, scored by [scoring], drawing the value of
  /// each new tile from [source] and won with a tile of at least [target]
  /// (D-100: the factory chooses them; RN-HM-50).
  ///
  /// Not `const`: the resolver is generic in `C`, which a constant cannot
  /// use.
  HexaMergeRules(this._scoring, this._source, {required this.target})
    : _resolver = SlideMergeResolver<C, Tile>();

  /// The value of the target tile (2048 by default, RN-HM-50).
  final int target;

  final IScoringPolicy<MergeState<C>, MergeEvent<C>> _scoring;

  final IPieceSource<Tile> _source;

  final SlideMergeResolver<C, Tile> _resolver;

  /// Every direction of the topology whose slide changes the board, in the
  /// topology's order (RN-HM-30, 31). Lazy, so asking whether there is one
  /// stops at the first.
  @override
  Iterable<Slide> validMoves(MergeState<C> state) sync* {
    for (final direction in state.board.topology.directions) {
      if (_resolver.slide(state.board, direction).changedTheBoard) {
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
    return _resolver.slide(board, move.direction).changedTheBoard
        ? null
        : const InvalidMove();
  }

  /// Slides and fuses (RN-HM-40 to 42), announces the slide and then each
  /// fusion (RN-HM §11) and adds their points (RN-HM-60).
  ///
  /// It also records whether the target was on the board before this
  /// slide: then its victory was announced at the end of an earlier turn,
  /// and it is not announced again (RN-HM-51).
  @override
  Step<C, MergeState<C>> apply(MergeState<C> state, Slide move) {
    final outcome = _resolver.slide(state.board, move.direction);
    final slid = state.copyWith(
      board: outcome.board,
      targetAlreadyReached:
          state.targetAlreadyReached || _hasTheTarget(state.board),
    );
    final events = <MergeEvent<C>>[
      TilesSlid<C>(move.direction, outcome.moves),
      for (final (cell, tile) in outcome.merges) TilesMerged<C>(cell, tile),
    ];
    return Step(
      slid.copyWith(score: slid.score + _scoring.pointsFor(slid, events)),
      events,
    );
  }

  /// A new tile on an empty cell, drawn from the game's generator: first
  /// the cell, then the value (RN-HM-20, 21). A valid slide always empties
  /// a cell, so there is always room.
  @override
  Step<C, MergeState<C>> afterResolve(MergeState<C> state) {
    final spawned = spawnTile(_source, state);
    if (spawned == null) return Step(state);
    final (next, event) = spawned;
    return Step(next, [event]);
  }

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
