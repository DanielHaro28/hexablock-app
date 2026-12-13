import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/adapters/presentation/game/coord_key_codec.dart';
import 'package:hexablock_app/adapters/presentation/game/game_cubit.dart';
import 'package:hexablock_app/adapters/presentation/game/game_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/hexa_fit/fit_game_presenter.dart';
import 'package:hexablock_app/adapters/presentation/hexa_fit/fit_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/hexa_lines/lines_game_presenter.dart';
import 'package:hexablock_app/adapters/presentation/hexa_lines/lines_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/hexa_merge/merge_game_presenter.dart';
import 'package:hexablock_app/adapters/presentation/hexa_merge/merge_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/hexa_sort/sort_game_presenter.dart';
import 'package:hexablock_app/adapters/presentation/hexa_sort/sort_presentation_models.dart';

/// Testing API for Layer 3 variant presenters and [CoordKeyCodec] (T-35, D-176).
final class VariantPresentersTestApi {
  final CoordKeyCodec<HexCoord> _codec = CoordKeyCodec<HexCoord>(
    (cell) => HexCoord(cell[0], cell[1]),
    (coord) => [coord.q, coord.r],
  );

  LinesGamePresenter<HexCoord>? _lines;
  FitGamePresenter<HexCoord>? _fit;
  SortGamePresenter<HexCoord>? _sort;
  MergeGamePresenter<HexCoord>? _merge;

  String? _encodedKey;
  HexCoord? _decodedCoord;
  MoveDisposition? _mergeResult;

  Future<GameCubit<HexCoord, TCell, TMove, TState>> _buildCubit<
    TCell extends Object,
    TMove,
    TState extends GameState<HexCoord, TCell>
  >({
    required GameRules<HexCoord, TCell, TMove, TState> rules,
    required TState initialState,
    required String gameId,
    Duration? activeTime,
  }) async {
    final saved = FakeSavedGameRepository<TState>();
    final profiles = FakeProfileRepository();
    final owner = GameOwner(profiles, GameKey(gameId, const HexTopology().id));
    await owner.resolve();
    final session = ActiveGameSession<HexCoord, TCell, TMove, TState>();
    addTearDown(session.dispose);
    final cubit = GameCubit<HexCoord, TCell, TMove, TState>(
      checkOwner: CheckGameOwnerUseCase(owner),
      startGame: StubStartGame<HexCoord, TCell, TMove, TState>(
        rules,
        initialState,
        session,
      ),
      options: StartNew(NewGameOptions(seed: 1)),
      handlesCompletion: true,
      applyMove: ApplyMoveUseCase(session, saved, owner),
      checkMove: CheckMoveUseCase(session),
      pauseGame: PauseGameUseCase(session, saved, owner),
      resumeGame: ResumeGameUseCase(session),
      leaveGame: LeaveGameUseCase(session, saved, owner),
      endRescue: EndRescueUseCase(session, saved, owner),
      closeGame: CloseGameUseCase(session),
      readActiveTime: () => activeTime ?? session.activeTime,
      restartOptions: (_) => StartNew(NewGameOptions(seed: 1)),
    );
    addTearDown(cubit.close);
    await cubit.start();
    return cubit;
  }

  String encode(HexCoord coord) => _codec.encode(coord);

  Future<VariantPresentersTestApi> givenLinesGame(
    LinesState<HexCoord> state,
  ) async {
    final rules = HexaLinesFactory(
      LinesPieceMother.topology,
      LinesConfig(
        board: LinesStateMother.board,
        catalog: LinesPieceMother.catalog,
        scoring: LinesScoringConfig(
          pointsPerLineCell: 5,
          maxStreakMultiplier: 3,
        ),
      ),
    ).createRules();
    final cubit = await _buildCubit(
      rules: rules,
      initialState: state,
      gameId: 'hexa-lines',
    );
    _lines = LinesGamePresenter<HexCoord>(cubit: cubit, codec: _codec);
    return this;
  }

  Future<VariantPresentersTestApi> givenFitGame(
    FitState<HexCoord> state, {
    Duration activeTime = const Duration(seconds: 5),
  }) async {
    final rules = HexaFitFactory<HexCoord>({
      state.level.id: state.level,
    }, FakeClock()).createRules();
    final cubit = await _buildCubit(
      rules: rules,
      initialState: state,
      gameId: 'hexa-fit',
      activeTime: activeTime,
    );
    _fit = FitGamePresenter<HexCoord>(cubit: cubit, codec: _codec);
    return this;
  }

  Future<VariantPresentersTestApi> givenSortGame(
    SortState<HexCoord> state,
  ) async {
    final rules = HexaSortFactory<HexCoord>(
      {state.level.id: state.level},
      SortScoringConfig(pointsPerTile: 1, pointsPerGoal: 100),
      maxPowers: 0,
    ).createRules();
    final cubit = await _buildCubit(
      rules: rules,
      initialState: state,
      gameId: 'hexa-sort',
    );
    _sort = SortGamePresenter<HexCoord>(cubit: cubit, codec: _codec);
    return this;
  }

  Future<VariantPresentersTestApi> givenMergeGame(
    MergeState<HexCoord> state,
  ) async {
    final rules = HexaMergeFactory<HexCoord>(
      MergeStateMother.topology,
      MergeConfig(
        board: ShapeSpec(HexTopology.hexagon, const [2]),
        target: 2048,
        percentOfFours: 10,
      ),
    ).createRules();
    final cubit = await _buildCubit(
      rules: rules,
      initialState: state,
      gameId: 'hexa-merge',
    );
    _merge = MergeGamePresenter<HexCoord>(cubit: cubit, codec: _codec);
    return this;
  }

  void whenCoordRoundTrips(HexCoord coord) {
    _encodedKey = _codec.encode(coord);
    _decodedCoord = _codec.decode(_encodedKey!);
  }

  Future<void> whenLinesPreviews(int trayIndex, HexCoord anchor) =>
      _lines!.previewPiece(trayIndex: trayIndex, anchorKey: encode(anchor));

  Future<void> whenFitPreviewsPlace(int pieceId, HexCoord anchor) =>
      _fit!.previewPlace(pieceId: pieceId, anchorKey: encode(anchor));

  Future<void> whenFitRemovesPiece(int pieceId) => _fit!.removePiece(pieceId);

  Future<void> whenSortPlacesAt(HexCoord cell) =>
      _sort!.placeStack(encode(cell));

  Future<void> whenMergeSlides(String directionId) async {
    _mergeResult = await _merge!.slide(directionId);
  }

  void thenCoordRoundTripped(HexCoord expected) {
    expect(_encodedKey, isNotEmpty);
    expect(_decodedCoord, expected);
    expect(identical(_codec.decode(_encodedKey!), _decodedCoord), isTrue);
  }

  void thenLinesPreviewIs({
    required Set<HexCoord> expectedCells,
    required bool expectedValid,
  }) {
    final ready =
        _lines!.viewState
            as GameViewReady<
              LinesColorVisual,
              LinesPreviewVisual,
              LinesEventVisual,
              LinesExtraVisual
            >;
    expect(ready.preview, isNotNull);
    expect(ready.preview!.move.cells.toSet(), {
      for (final c in expectedCells) encode(c),
    });
    expect(ready.preview!.isValid, expectedValid);
  }

  void thenFitPreviewIs({
    required Set<HexCoord> expectedCells,
    required bool expectedValid,
  }) {
    final ready =
        _fit!.viewState
            as GameViewReady<
              int,
              FitPreviewVisual,
              FitEventVisual,
              FitExtraVisual
            >;
    expect(ready.preview, isNotNull);
    expect(ready.preview!.move.cells.toSet(), {
      for (final c in expectedCells) encode(c),
    });
    expect(ready.preview!.isValid, expectedValid);
  }

  void thenFitStarsAre({
    required int expectedCount,
    required bool forMoves,
    required bool forTime,
  }) {
    final ready =
        _fit!.viewState
            as GameViewReady<
              int,
              FitPreviewVisual,
              FitEventVisual,
              FitExtraVisual
            >;
    expect(ready.extra.stars.count, expectedCount);
    expect(ready.extra.stars.forMoves, forMoves);
    expect(ready.extra.stars.forTime, forTime);
  }

  void thenFitPieceIsInTray(int pieceId) {
    final ready =
        _fit!.viewState
            as GameViewReady<
              int,
              FitPreviewVisual,
              FitEventVisual,
              FitExtraVisual
            >;
    expect(ready.extra.pieceById(pieceId)?.isInTray, isTrue);
  }

  void thenSortEventsStartWithPlacementFollowedByTransfer() {
    final ready =
        _sort!.viewState
            as GameViewReady<
              SortStackVisual,
              SortPreviewVisual,
              SortEventVisual,
              SortExtraVisual
            >;
    final variantEvents = [
      for (final event in ready.events)
        if (event case VariantEventViewModel(:final visual)) visual,
    ];
    expect(variantEvents, isNotEmpty);
    expect(variantEvents.first, isA<SortStackPlacedVisual>());
    expect(variantEvents.whereType<SortStackTransferredVisual>(), isNotEmpty);
  }

  void thenMergeExposesSixDirections() {
    final ready =
        _merge!.viewState
            as GameViewReady<
              MergeTileVisual,
              MergePreviewVisual,
              MergeEventVisual,
              MergeExtraVisual
            >;
    expect(ready.extra.directions, hasLength(6));
  }

  Future<void> whenMergeSlidesTwice(String directionId) async {
    final first = _merge!.slide(directionId);
    _mergeResult = await _merge!.slide(directionId);
    await first;
  }

  void thenSecondSlideWasIgnored() {
    expect(_mergeResult, MoveDisposition.ignored);
  }

  void thenMergeSlideWasRejected() {
    expect(_mergeResult, MoveDisposition.rejected);
  }
}
