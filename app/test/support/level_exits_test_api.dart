import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/game/level_catalog_handoff.dart';
import 'package:hexablock_app/adapters/presentation/game/level_exits_cubit.dart';
import 'package:hexablock_app/adapters/presentation/game/level_exits_state.dart';

/// Exercises [LevelExitsCubit] as a test sees it (D-176, T-37).
final class LevelExitsTestApi {
  static const _game = GameKey('hexa-fit', 'hex');

  final _service = _StubResolveNextLevel();
  LevelExitsCubit? _cubit;
  final List<LevelExitsState> _emitted = [];
  StreamSubscription<LevelExitsState>? _subscription;

  /// Resolving the next level returns [nextId].
  LevelExitsTestApi givenNextLevelIs(String nextId) {
    _service.answer = Right(NextLevelAvailable(nextId));
    return this;
  }

  /// The current level is the last one in the catalog.
  LevelExitsTestApi givenCurrentLevelIsLast() {
    _service.answer = const Right(LastLevelReached());
    return this;
  }

  /// The current level is missing from the catalog.
  LevelExitsTestApi givenCurrentLevelIsMissing() {
    _service.answer = const Right(CurrentLevelMissing());
    return this;
  }

  /// Reading the catalog fails.
  LevelExitsTestApi givenCatalogFails() {
    _service.answer = const Left(PersistenceFailure());
    return this;
  }

  /// Resolution stays pending until [whenLateResultArrives] completes it.
  LevelExitsTestApi givenPendingResolution() {
    _service.pending = Completer<Either<AppFailure, NextLevelResolution>>();
    return this;
  }

  /// Creates the cubit without loading yet.
  void whenCreated({String levelId = 'fit-hex-001'}) {
    _cubit = LevelExitsCubit(
      resolveNextLevel: _service,
      game: _game,
      levelId: levelId,
    );
  }

  /// Loads the next level resolution.
  Future<void> whenLoaded({String levelId = 'fit-hex-001'}) async {
    _cubit ??= LevelExitsCubit(
      resolveNextLevel: _service,
      game: _game,
      levelId: levelId,
    );
    await _cubit!.load();
  }

  /// Starts loading, closes the cubit, and then completes the pending query.
  Future<void> whenClosedBeforeResolutionFinishes() async {
    _cubit = LevelExitsCubit(
      resolveNextLevel: _service,
      game: _game,
      levelId: 'fit-hex-001',
    );
    _subscription = _cubit!.stream.listen(_emitted.add);
    final loading = _cubit!.load();
    await _cubit!.close();
    _service.pending!.complete(const Right(LastLevelReached()));
    await loading;
    await _subscription?.cancel();
  }

  /// The cubit state is [expected].
  void thenStateIs(LevelExitsState expected) {
    expect(_cubit?.state, expected);
  }

  /// No state was emitted after closing.
  void thenNoStateWasEmitted() {
    expect(_emitted, isEmpty);
  }

  // --- Full flow with StartGameUseCase.forLevels + LevelCatalogHandoff ---

  final _flowRepo = _MutatingLevelRepository();
  final _flowHandoff = LevelCatalogHandoff();
  final _flowSavedGames = FakeSavedGameRepository<FakeState>();
  ActiveGameSession<FakeCoord, FakeCell, FakeMove, FakeState>? _flowSession;
  Either<AppFailure, GameSnapshot<FakeCoord, FakeState>>? _flowStartResult;

  /// Configures a two-level catalog where reads fail after the first start.
  LevelExitsTestApi givenCatalogMutatesOrFailsAfterFirstRead() {
    _flowRepo.levels = [
      LevelMother.level(id: 'fit-hex-001', order: 1, version: 1),
      LevelMother.level(id: 'fit-hex-002', order: 2, version: 1),
    ];
    _flowRepo.failAfterFirstRead = true;
    return this;
  }

  /// Configures a saved game and a failing level repository for `ContinueSaved`.
  LevelExitsTestApi givenSavedGameWithFailingCatalog() {
    _flowRepo.failAlways = true;
    _flowSavedGames.scheduleSave(
      const SavedGameKey(ProfileId.guest, _game),
      SavedGame(FakeLevelState(BoardMother.empty(), levelId: 'fit-hex-001')),
    );
    return this;
  }

  Future<void> _runFlow(StartOptions options) async {
    final profiles = FakeProfileRepository();
    final owner = GameOwner(profiles, _game);
    final session = _flowSession =
        ActiveGameSession<FakeCoord, FakeCell, FakeMove, FakeState>();
    final start =
        StartGameUseCase<FakeCoord, FakeCell, FakeMove, FakeState>.forLevels(
          (levels) => FakeVariantFamily(
            width: 3,
            levels: {for (final l in levels) l.id: 3},
            rules: FakeRules.new,
          ),
          _flowRepo,
          _flowSavedGames,
          owner,
          session,
          onCatalogLoaded: _flowHandoff.record,
        );
    _flowStartResult = await start.execute(options);
    _cubit = LevelExitsCubit(
      resolveNextLevel: ExceptionAspect(
        ResolveNextLevelUseCase(_flowRepo),
        FakeLogger(),
        name: 'ResolveNextLevel',
      ),
      game: _game,
      levelId: 'fit-hex-001',
      initialCatalog: options is ContinueSaved
          ? null
          : _flowHandoff.take(_game),
    );
    await _cubit!.load();
  }

  /// Starts a new level game and mounts `LevelExitsCubit` with the handoff.
  Future<void> whenOpeningNewGameFlow() =>
      _runFlow(StartNew(NewGameOptions(seed: 1, levelId: 'fit-hex-001')));

  /// Continues a saved game and mounts `LevelExitsCubit` independently.
  Future<void> whenContinuingSavedGameFlow() => _runFlow(const ContinueSaved());

  /// The level repository was read [times] times in total.
  void thenRepositoryReadCountIs(int times) {
    expect(_flowRepo.reads, times);
  }

  /// Starting or restoring the game succeeded.
  void thenGameStartSucceeded() {
    expect(
      _flowStartResult,
      isA<Right<AppFailure, GameSnapshot<FakeCoord, FakeState>>>(),
    );
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _cubit?.close();
    await _flowSession?.dispose();
  }
}

final class _MutatingLevelRepository implements ILevelRepository {
  List<LevelDefinition> levels = [];
  bool failAfterFirstRead = false;
  bool failAlways = false;
  int reads = 0;

  @override
  Future<List<LevelDefinition>> bundled(GameKey game) async {
    reads++;
    if (failAlways || (failAfterFirstRead && reads > 1)) {
      throw const PersistenceException();
    }
    return List.unmodifiable(levels);
  }

  @override
  Future<List<LevelDefinition>> downloaded(GameKey game) async {
    if (failAlways || (failAfterFirstRead && reads > 1)) {
      throw const PersistenceException();
    }
    return const [];
  }

  @override
  Future<String?> cursor(GameKey game) async => null;

  @override
  Future<void> store(
    GameKey game,
    List<LevelDefinition> levels, {
    required String cursor,
  }) async {}
}

final class _StubResolveNextLevel
    implements ICommandService<NextLevelQuery, NextLevelResolution> {
  Either<AppFailure, NextLevelResolution> answer = const Right(
    LastLevelReached(),
  );
  Completer<Either<AppFailure, NextLevelResolution>>? pending;

  @override
  Future<Either<AppFailure, NextLevelResolution>> execute(
    NextLevelQuery command,
  ) => pending?.future ?? Future.value(answer);
}
