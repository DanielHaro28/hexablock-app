import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../application/fake_delay.dart';
import '../application/fake_logger.dart';
import '../application/fake_metrics.dart';
import '../application/fake_profile_repository.dart';
import '../application/fake_saved_game_repository.dart';
import '../engine/fake_cell.dart';
import '../engine/fake_clock.dart';
import '../engine/fake_coord.dart';
import '../engine/fake_rules.dart';
import '../engine/fake_variant_family.dart';
import '../mothers/board_mother.dart';

/// Exercises [StartGameUseCase.forLevels] as a test sees it (D-176, T-37).
final class LevelStartGameTestApi {
  static const _gameKey = GameKey('fake-game', 'fake-shape');

  final _profiles = FakeProfileRepository();
  final _savedGames = FakeSavedGameRepository<FakeState>();
  final _levels = _RecordingLevelSource();
  final _session =
      ActiveGameSession<FakeCoord, FakeCell, FakeMove, FakeState>();
  final _logger = FakeLogger();
  final _metrics = FakeMetrics();

  final List<List<LevelDefinition>> _familiesBuilt = [];
  Either<AppFailure, GameSnapshot<FakeCoord, FakeState>>? _result;
  List<LevelDefinition>? _handedOffCatalog;
  bool _catalogHandoffNotified = false;
  bool _withAspects = false;

  /// The app bundles [levels].
  LevelStartGameTestApi givenTheBundledLevels(List<LevelDefinition> levels) {
    _levels.bundledLevels.addAll(levels);
    return this;
  }

  /// The device downloaded [levels].
  LevelStartGameTestApi givenTheDownloadedLevels(List<LevelDefinition> levels) {
    _levels.downloadedLevels.addAll(levels);
    return this;
  }

  /// When [downloaded] is read, [mutatedLevels] are written right after,
  /// simulating a concurrent download between read and start.
  LevelStartGameTestApi givenAnUpdateAfterCatalogRead(
    List<LevelDefinition> mutatedLevels,
  ) {
    _levels.mutateAfterDownloaded = mutatedLevels;
    return this;
  }

  /// A game for [levelId] is already saved for the guest profile.
  LevelStartGameTestApi givenASavedGameForLevel(
    String levelId, {
    int width = 4,
  }) {
    _savedGames.scheduleSave(
      const SavedGameKey(ProfileId.guest, _gameKey),
      SavedGame(
        FakeLevelState(BoardMother.empty(width: width), levelId: levelId),
      ),
    );
    return this;
  }

  /// Reading the level repository fails.
  LevelStartGameTestApi givenTheCatalogFails() {
    _levels.fails = true;
    return this;
  }

  /// Wraps the use case with [AspectChain] to verify AOP preservation.
  LevelStartGameTestApi givenWrappedInAspects() {
    _withAspects = true;
    return this;
  }

  /// Starts a new game on [levelId].
  Future<void> whenStartingLevel(String levelId) =>
      _execute(StartNew(NewGameOptions(seed: 1, levelId: levelId)));

  /// Continues the saved game.
  Future<void> whenContinuingSavedGame() => _execute(const ContinueSaved());

  Future<void> _execute(StartOptions options) async {
    final owner = GameOwner(_profiles, _gameKey);
    final raw =
        StartGameUseCase<FakeCoord, FakeCell, FakeMove, FakeState>.forLevels(
          (levels) {
            _familiesBuilt.add(levels);
            return FakeVariantFamily(
              width: 3,
              levels: {for (final l in levels) l.id: 3},
              rules: FakeRules.new,
            );
          },
          _levels,
          _savedGames,
          owner,
          _session,
          onCatalogLoaded: (_, catalog) {
            _catalogHandoffNotified = true;
            _handedOffCatalog = catalog;
          },
        );
    final clock = FakeClock();
    final ICommandService<StartOptions, GameSnapshot<FakeCoord, FakeState>>
    service = _withAspects
        ? AspectChain(
            _logger,
            _metrics,
            clock,
            verbose: true,
            delay: FakeDelay(clock),
          ).wrap(raw, name: 'StartGame', measured: true)
        : raw;
    _result = await service.execute(options);
  }

  /// Both sources were read [times] times.
  void thenEachSourceWasRead(int times) {
    expect(_levels.bundledReads, times);
    expect(_levels.downloadedReads, times);
  }

  /// The family received [levelId] at [version].
  void thenTheFamilyReceivedLevel(String levelId, {required int version}) {
    expect(_familiesBuilt, hasLength(1));
    final level = _familiesBuilt.single.firstWhere((l) => l.id == levelId);
    expect(level.version, version);
  }

  /// The family was built once, with exactly the levels [levelIds].
  void thenTheFamilyReceivedOnly(Set<String> levelIds) {
    expect(_familiesBuilt, hasLength(1));
    expect({for (final level in _familiesBuilt.single) level.id}, levelIds);
  }

  /// The game started successfully on [levelId].
  void thenTheGameStartedOn(String levelId) {
    expect(
      _result,
      isA<Right<AppFailure, GameSnapshot<FakeCoord, FakeState>>>(),
    );
    final snapshot =
        (_result! as Right<AppFailure, GameSnapshot<FakeCoord, FakeState>>)
            .value;
    expect(snapshot.state, isA<FakeLevelState>());
    expect((snapshot.state as FakeLevelState).levelId, levelId);
  }

  /// The started game kept [width] cells on its board (e.g. saved version).
  void thenTheBoardWidthIs(int width) {
    final snapshot =
        (_result! as Right<AppFailure, GameSnapshot<FakeCoord, FakeState>>)
            .value;
    expect(snapshot.state.board.cells, hasLength(width));
  }

  /// The catalog snapshot of [count] levels was handed off for exits.
  void thenCatalogWasHandedOffWithCount(int count) {
    expect(_handedOffCatalog, hasLength(count));
  }

  /// Continuing a saved game cleared any previous catalog handoff.
  void thenCatalogHandoffWasCleared() {
    expect(_catalogHandoffNotified, isTrue);
    expect(_handedOffCatalog, isNull);
  }

  /// Starting failed with persistence failure and AOP recorded log & metric.
  void thenStartingFailedUnderAspects() {
    expect(
      _result,
      isA<Left<AppFailure, GameSnapshot<FakeCoord, FakeState>>>().having(
        (l) => l.value,
        'failure',
        isA<PersistenceFailure>(),
      ),
    );
    expect(_logger.entries, isNotEmpty);
    expect(_metrics.records, isNotEmpty);
  }

  /// AOP recorded a successful start metric.
  void thenMetricsRecordedStart() {
    expect(_metrics.records, isNotEmpty);
  }

  /// Disposes the active session.
  Future<void> dispose() => _session.dispose();
}

/// Reads the levels it was given the way [ILevelSource] says: only the
/// ones of the key and of any shape (RN-COM-75).
final class _RecordingLevelSource implements ILevelSource {
  final List<LevelDefinition> bundledLevels = [];
  final List<LevelDefinition> downloadedLevels = [];
  List<LevelDefinition>? mutateAfterDownloaded;
  bool fails = false;
  int bundledReads = 0;
  int downloadedReads = 0;

  @override
  Future<List<LevelDefinition>> bundled(GameKey game) async {
    bundledReads++;
    if (fails) throw const PersistenceException();
    return List.unmodifiable(bundledLevels.where((level) => level.isFor(game)));
  }

  @override
  Future<List<LevelDefinition>> downloaded(GameKey game) async {
    downloadedReads++;
    if (fails) throw const PersistenceException();
    final snapshot = List<LevelDefinition>.unmodifiable(
      downloadedLevels.where((level) => level.isFor(game)),
    );
    final update = mutateAfterDownloaded;
    if (update != null) {
      downloadedLevels
        ..clear()
        ..addAll(update);
      mutateAfterDownloaded = null;
    }
    return snapshot;
  }
}
