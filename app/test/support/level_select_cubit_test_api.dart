import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/levels/level_select_cubit.dart';

/// The presenter of the level selection as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets the levels and the progress
/// up, and returns this API so the calls chain; a single `when…` does what
/// the screen does (show the levels, select one); and `then…` checks the
/// last state the screen shows. This class builds the presenter, the real
/// `LoadLevelsUseCase` and `DownloadLevelsUseCase` with their doubles
/// (D-56) and the exception aspect, as the composition root does, so a
/// constructor that changes is fixed here and in no test (Martin, cap. 28,
/// p. 252). The server publishes nothing new unless a `given…` says so.
final class LevelSelectCubitTestApi {
  static const _game = GameKey(LevelMother.gameId, LevelMother.topology);

  List<LevelDefinition> _levels = const [];
  List<LevelDefinition> _downloaded = const [];
  List<LevelDefinition> _published = const [];
  final _saved = <(ProfileId, GameKey), VariantProgress>{};
  bool _readingFails = false;
  bool _offline = false;
  bool _dropsAfterAFullPage = false;
  FakeLevelRepository? _repository;
  FakeProgressRepository? _progress;
  Object? _loadError;

  LevelSelectCubit? _cubit;
  final _afterFirst = <LevelSelectState>[];
  FakeLevelGateway? _gateway;
  final _shown = <List<String>>[];

  /// The game has [levels].
  LevelSelectCubitTestApi givenTheLevels(List<LevelDefinition> levels) {
    _levels = levels;
    return this;
  }

  /// The device downloaded [levels] before (LVL-01).
  LevelSelectCubitTestApi givenTheDeviceDownloaded(
    List<LevelDefinition> levels,
  ) {
    _downloaded = levels;
    return this;
  }

  /// The server publishes [levels] that the device has not downloaded yet
  /// (RN-COM-77).
  LevelSelectCubitTestApi givenTheServerPublishes(
    List<LevelDefinition> levels,
  ) {
    _published = levels;
    return this;
  }

  /// The device has no connection: the download fails (LVL-01).
  LevelSelectCubitTestApi givenThereIsNoConnection() {
    _offline = true;
    return this;
  }

  /// The server publishes a full page of new levels and the connection
  /// drops when the device asks for the next one: the download keeps the
  /// first page and fails (D-201).
  LevelSelectCubitTestApi givenTheConnectionDropsAfterAFullPage() {
    _published = [
      for (var i = 1; i <= LevelPage.maxLevels; i++)
        LevelMother.level(id: 'new-$i', order: 100 + i),
    ];
    _dropsAfterAFullPage = true;
    return this;
  }

  /// The active profile completed the levels [ids].
  LevelSelectCubitTestApi givenTheActiveProfileCompleted(Set<String> ids) {
    _saved[(ProfileId.guest, _game)] = ProgressMother.levels({
      for (final id in ids) id: ProgressMother.attempt(),
    });
    return this;
  }

  /// The levels cannot be read: the repository fails.
  LevelSelectCubitTestApi givenTheLevelsCannotBeRead() {
    _readingFails = true;
    return this;
  }

  /// The screen opens and shows the levels (RF-02).
  Future<void> whenTheLevelsAreShown() => _build();

  /// The screen opens, and the player taps the level [id] while the new
  /// levels are being downloaded.
  Future<void> whenThePlayerSelectsDuringTheDownload(String id) async {
    final cubit = _create();
    _gateway?.hold();
    final loading = cubit.load();
    await cubit.stream.firstWhere((state) => state is LevelsShown);
    cubit.select(id);
    _gateway?.release();
    await loading;
  }

  /// The screen opens, and the player leaves it while the new levels are
  /// being downloaded.
  Future<void> whenThePlayerLeavesDuringTheDownload() async {
    final cubit = _create();
    _gateway?.hold();
    final loading = cubit.load();
    await cubit.stream.firstWhere((state) => state is LevelsShown);
    await cubit.close();
    _gateway?.release();
    await _catching(loading);
  }

  /// The screen opens, and the device can no longer be read while the new
  /// levels are being downloaded (RNF-35).
  Future<void> whenTheDeviceFailsDuringTheDownload() async {
    final cubit = _create();
    _gateway?.hold();
    final loading = cubit.load();
    await cubit.stream.firstWhere((state) => state is LevelsShown);
    _repository?.fails = true;
    _gateway?.release();
    await loading;
  }

  /// The screen asks for the levels twice while the first download is
  /// still running, as when the player comes back from a game.
  Future<void> whenTheLevelsAreLoadedTwiceAtOnce() async {
    final cubit = _create();
    _gateway?.hold();
    final first = cubit.load();
    final second = cubit.load();
    _gateway?.release();
    await Future.wait([first, second]);
  }

  /// The screen shows the levels, the player completes [id] while the
  /// download is still running, and the screen asks for the levels again.
  Future<void> whenThePlayerCompletesDuringTheDownload(String id) async {
    final cubit = _create();
    _gateway?.hold();
    final first = cubit.load();
    await cubit.stream.firstWhere((state) => state is LevelsShown);
    await _progress?.save(
      ProfileId.guest,
      _game,
      ProgressMother.levels({id: ProgressMother.attempt()}),
    );
    final second = cubit.load();
    _gateway?.release();
    await Future.wait([first, second]);
  }

  /// The player taps the level [id].
  Future<void> whenThePlayerSelects(String id) async {
    final cubit = await _build();
    cubit.select(id);
  }

  /// The player comes back from a game and the screen reads the levels
  /// again.
  Future<void> whenTheLevelsAreReadAgain() async {
    final cubit = await _build();
    final subscription = cubit.stream.listen(_afterFirst.add);
    await cubit.load();
    await pumpEventQueue();
    await subscription.cancel();
  }

  /// The screen shows the levels [ids], in this order.
  void thenTheScreenShowsTheLevels(List<String> ids) {
    expect([for (final summary in _ready.levels) summary.level.id], ids);
  }

  /// The level [id] is shown as [status].
  void thenTheLevelIsShownAs(String id, LevelStatus status) {
    expect(
      _ready.levels.firstWhere((summary) => summary.level.id == id).status,
      status,
    );
  }

  /// Before the download ended, the screen already showed the levels
  /// [ids], in this order (D-206).
  void thenTheScreenFirstShowed(List<String> ids) {
    expect(_shown, isNotEmpty, reason: 'the levels were never shown');
    expect(_shown.first, ids);
  }

  /// The device asked the server for [count] pages (RN-COM-77).
  void thenTheServerWasAskedFor(int count) {
    expect(_gateway?.requests, count);
  }

  /// The screen showed the levels only once: it did not read them again.
  Future<void> thenTheLevelsWereShownOnce() async {
    // The stream hands each state over later: let the last one arrive.
    await Future<void>.delayed(Duration.zero);
    expect(_shown, hasLength(1));
  }

  /// The screen shows [count] levels.
  void thenTheScreenShowsThisManyLevels(int count) {
    expect(_ready.levels, hasLength(count));
  }

  /// The screen showed the levels once, and nothing after the player left
  /// it: the presenter emitted nothing once closed.
  void thenNothingWasShownAfterLeaving() {
    expect(_loadError, isNull, reason: 'loading threw $_loadError');
    expect(_shown, hasLength(1));
  }

  /// The level to play is [id] ("Play level N").
  void thenTheLevelToPlayIs(String id) {
    expect(_ready.selected?.level.id, id);
  }

  /// There is no level to play.
  void thenThereIsNoLevelToPlay() {
    expect(_ready.selected, isNull);
  }

  /// The screen shows [completed] of [total] levels completed.
  void thenTheProgressIs({required int completed, required int total}) {
    expect((_ready.completed, _ready.levels.length), (completed, total));
  }

  /// Every level is completed only if [expected].
  void thenEveryLevelIsCompleted({required bool expected}) {
    expect(_ready.allCompleted, expected);
  }

  /// The screen says the levels could not be read from the device
  /// (RNF-35), with the text of a [PersistenceFailure].
  void thenTheLevelsCouldNotBeShown() {
    expect(
      _cubit?.state,
      isA<LevelsNotShown>().having(
        (state) => state.failure,
        'failure',
        const PersistenceFailure(),
      ),
    );
  }

  /// The levels stayed on the screen while they were read again: no
  /// loading state in between, so the path neither blinks nor loses its
  /// scroll.
  void thenTheLevelsWereNeverHidden() {
    expect(_afterFirst, everyElement(isA<LevelsShown>()));
    expect(_afterFirst, isNotEmpty);
  }

  LevelsShown get _ready => switch (_cubit?.state) {
    final LevelsShown shown => shown,
    final other => fail('the levels are not shown: $other'),
  };

  Future<LevelSelectCubit> _build() async {
    final cubit = _create();
    await cubit.load();
    return cubit;
  }

  Future<void> _catching(Future<void> loading) async {
    try {
      await loading;
    } on Object catch (error) {
      _loadError = error;
    }
  }

  LevelSelectCubit _create() {
    final repository = _repository = FakeLevelRepository(
      bundled: _levels,
      downloaded: _downloaded,
    )..fails = _readingFails;
    final gateway = _gateway = FakeLevelGateway({
      null: LevelPage(levels: _published, nextCursor: 'c1'),
    });
    if (_offline) gateway.dropsAfter.add(null);
    if (_dropsAfterAFullPage) gateway.dropsAfter.add('c1');
    final logger = FakeLogger();
    final cubit = LevelSelectCubit(
      game: _game,
      loadLevels: ExceptionAspect(
        LoadLevelsUseCase(
          repository,
          _progress = FakeProgressRepository(_saved),
          FakeProfileRepository(),
        ),
        logger,
        name: 'level-select-test',
      ),
      downloadLevels: ExceptionAspect(
        DownloadLevelsUseCase(gateway, repository, const FakeLevelValidator()),
        logger,
        name: 'level-download-test',
      ),
    );
    final shown = cubit.stream.listen((state) {
      if (state case LevelsShown(:final levels)) {
        _shown.add([for (final summary in levels) summary.level.id]);
      }
    });
    addTearDown(() async {
      await shown.cancel();
      await cubit.close();
    });
    _cubit = cubit;
    return cubit;
  }
}
