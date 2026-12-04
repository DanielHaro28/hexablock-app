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
/// `LoadLevelsUseCase` with its doubles (D-56) and the exception aspect, as
/// the composition root does, so a constructor that changes is fixed here
/// and in no test (Martin, cap. 28, p. 252).
final class LevelSelectCubitTestApi {
  static const _game = GameKey(LevelMother.gameId, LevelMother.topology);

  List<LevelDefinition> _levels = const [];
  final _saved = <(ProfileId, GameKey), VariantProgress>{};
  bool _readingFails = false;

  LevelSelectCubit? _cubit;
  final _afterFirst = <LevelSelectState>[];

  /// The game has [levels].
  LevelSelectCubitTestApi givenTheLevels(List<LevelDefinition> levels) {
    _levels = levels;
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
    final repository = _readingFails
        ? _FailingLevelRepository()
        : FakeLevelRepository(bundled: _levels);
    final cubit = LevelSelectCubit(
      game: _game,
      loadLevels: ExceptionAspect(
        LoadLevelsUseCase(
          repository,
          FakeProgressRepository(_saved),
          FakeProfileRepository(),
        ),
        FakeLogger(),
        name: 'level-select-test',
      ),
    );
    addTearDown(cubit.close);
    _cubit = cubit;
    await cubit.load();
    return cubit;
  }
}

/// A repository that cannot read the device (RNF-35).
final class _FailingLevelRepository implements ILevelRepository {
  @override
  Future<List<LevelDefinition>> bundled(GameKey game) =>
      Future.error(const PersistenceException());

  @override
  Future<List<LevelDefinition>> downloaded(GameKey game) async => const [];
}
