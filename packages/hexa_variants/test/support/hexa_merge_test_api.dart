import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

/// Hexa Merge as a test sees it (D-176, ESTRATEGIA-PRUEBAS §5.1): its rules
/// and the turns played with them.
///
/// A test only says what happens: `given…` sets the game up and returns this
/// API so the calls chain, `when…` plays or checks a slide, and `then…`
/// checks what is visible afterwards: the tiles, the events and the
/// outcome. This class builds the rules, so a constructor that changes is
/// fixed here and in no test (Martin, cap. 28, p. 252).
///
/// The tiles are read and written by their values, cell by cell, as the
/// examples of 02-RN-HEXA-MERGE write them.
final class HexaMergeTestApi<C extends Coord> {
  HexaMergeTestApi._();

  /// Hexa Merge on hexagons, the cell shape of every example of
  /// 02-RN-HEXA-MERGE.
  static HexaMergeTestApi<HexCoord> onHexagons() => HexaMergeTestApi._();

  /// Hexa Merge on squares, another cell shape (RNF-04, D-25).
  static HexaMergeTestApi<FakeCoord> onSquares() => HexaMergeTestApi._();

  MergeState<C>? _given;
  TurnResult<C, MergeState<C>>? _turn;
  RejectionReason? _reason;
  List<Slide>? _validMoves;

  /// The game is [state] (one of `MergeStateMother`).
  HexaMergeTestApi<C> givenTheGame(MergeState<C> state) {
    _given = state;
    return this;
  }

  /// The rules play the turn of sliding towards [direction].
  void whenThePlayerSlides(Direction direction) {
    _turn = _rules.playTurn(_game, Slide(direction));
  }

  /// The screen asks whether sliding towards [direction] is a move, without
  /// playing it.
  void whenThePlayerChecks(Direction direction) {
    _reason = _rules.rejectionOf(_game, Slide(direction));
  }

  /// The rules list every slide that changes the board.
  void whenTheValidMovesAreListed() {
    _validMoves = _rules.validMoves(_game).toList();
  }

  /// The tiles are exactly [tiles], each cell with the value of its tile;
  /// every other cell is empty.
  void thenTheTilesAre(Map<C, int> tiles) {
    expect({
      for (final MapEntry(:key, :value) in _after.board.contents.entries)
        key: value.value,
    }, tiles);
  }

  /// The slide is a move (RN-HM-31).
  void thenTheSlideIsAMove() {
    expect(_reason, isNull);
  }

  /// The slide is not a move (RN-HM-30, 31).
  void thenTheSlideIsNotAMove() {
    expect(_reason, const InvalidMove());
  }

  /// The rules rejected the slide.
  void thenTheSlideIsRejected() {
    expect(_turn, isA<RejectedTurn<C, MergeState<C>>>());
  }

  /// The game is exactly the one before the slide (RN-HM-31).
  void thenNothingChanged() {
    expect(_turn?.state, same(_given));
  }

  /// The generator and the seed are those before the turn: a slide draws
  /// nothing.
  void thenTheGeneratorIsKept() {
    expect(_after.random, _game.random);
    expect(_after.seed, _game.seed);
  }

  /// The score is [score] (RN-HM-60, 61).
  void thenTheScoreIs(int score) {
    expect(_after.score, score);
  }

  /// The turn published exactly [events], in order (RN-HM §11).
  void thenTheEventsAre(List<GameEvent<C>> events) {
    expect(_events, events);
  }

  /// The turn fused tiles into exactly [merges], each a cell and the value
  /// produced, in order.
  void thenTheMergesAre(List<(C, int)> merges) {
    expect([
      for (final TilesMerged(:cell, :tile)
          in _events.whereType<TilesMerged<C>>())
        (cell, tile.value),
    ], merges);
  }

  /// The rules list exactly the slides towards [directions], in order.
  void thenTheValidSlidesAre(List<Direction> directions) {
    expect(_validMoves, [for (final direction in directions) Slide(direction)]);
  }

  /// The game goes on.
  void thenTheGameGoesOn() {
    expect(_outcome, const Ongoing());
  }

  MergeState<C> get _game =>
      _given ?? (throw StateError('Call givenTheGame first'));

  /// The rules with the scoring of RN-HM-60.
  HexaMergeRules<C> get _rules => HexaMergeRules<C>(MergeScoring<C>());

  /// The game after the `when…`; fails the test if the slide was rejected.
  MergeState<C> get _after => switch (_turn) {
    PlayedTurn(:final state) => state,
    RejectedTurn(:final reason) => fail('The slide was rejected: $reason'),
    null => fail('No turn was played'),
  };

  List<GameEvent<C>> get _events => switch (_turn) {
    PlayedTurn(:final events) => events,
    _ => fail('No turn was played'),
  };

  GameOutcome get _outcome => switch (_turn) {
    PlayedTurn(:final outcome) => outcome,
    _ => fail('No turn was played'),
  };
}
