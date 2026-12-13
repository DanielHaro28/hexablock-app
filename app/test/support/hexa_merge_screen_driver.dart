import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/adapters/mappers/merge_config_mapper.dart';
import 'package:hexablock_app/adapters/presentation/game/coord_key_codec.dart';
import 'package:hexablock_app/adapters/presentation/game/game_cubit.dart';
import 'package:hexablock_app/adapters/presentation/hexa_merge/merge_game_presenter.dart';
import 'package:hexablock_app/adapters/presentation/hexa_merge/merge_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/settings/settings_cubit.dart';
import 'package:hexablock_app/config/dependencies.dart';
import 'package:hexablock_app/config/hexa_merge_module.dart';
import 'package:hexablock_app/frameworks/audio/audio_facade.dart';
import 'package:hexablock_app/frameworks/audio/sound_id.dart';
import 'package:hexablock_app/frameworks/l10n/app_localizations.dart';
import 'package:hexablock_app/frameworks/ui/board/board_surface.dart';
import 'package:hexablock_app/frameworks/ui/board/board_view.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_pill_button.dart';
import 'package:hexablock_app/frameworks/ui/game/game_page_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexa_merge/merge_event_sounds.dart';
import 'package:hexablock_app/frameworks/ui/hexa_merge/merge_game_screen.dart';
import 'package:hexablock_app/frameworks/ui/hexa_merge/merge_how_to_play.dart';
import 'package:hexablock_app/frameworks/ui/hexa_merge/merge_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:hexablock_app/frameworks/ui/topologies/hex_layout.dart';
import 'package:hexablock_app/frameworks/ui/topologies/keyed_topology_layout.dart';

import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'defeat_sheet_steps.dart';
import 'fake_audio_device.dart';
import 'merge_config_json_mother.dart';
import 'screen_over_menu.dart';

typedef _Cubit =
    GameCubit<HexCoord, Tile, MergeMove<HexCoord>, MergeState<HexCoord>>;
typedef _Board = BoardView<String, MergeTileVisual>;

/// The Hexa Merge screen as the player uses it (D-176, ESTRATEGIA-PRUEBAS
/// §5.1).
///
/// A test only says what happens: `given…` sets the game up and returns this
/// driver, `when…` opens the screen or swipes the board, and `then…` checks
/// what the screen shows. The driver is the only place that knows where the
/// board is and how long a swipe is (Martin, cap. 28, p. 251-252).
///
/// The board is painted on a canvas, so what it shows is what the screen
/// asks it to paint. The screen opens on the first `when…`, either on a
/// given game, played with the rules of the shipped configuration and the
/// doubles of `hexa_test_support` (D-56), or as the app opens it.
final class HexaMergeScreenDriver with DefeatSheetSteps {
  /// A driver of the screen of [_tester].
  HexaMergeScreenDriver(this._tester);

  final WidgetTester _tester;

  @override
  WidgetTester get sheetTester => _tester;

  static const _layout = HexLayout();
  static const _key = SavedGameKey(
    ProfileId.guest,
    GameKey(HexaMergeModule.id, defaultTopology),
  );

  /// How long a swipe is: far past the slop of a drag, inside the board.
  static const _swipeLength = 120.0;

  MergeState<HexCoord> _game = MergeStateMother.state();

  /// The modifiers the screen is told the game plays with: those of the
  /// shipped configuration (RN-HM-100).
  MergeModifiers? _modifiers = const MergeConfigMapper().modifiersOf(
    MergeConfigJsonMother.shipped(),
  );

  /// The board as the player's first swipe left it, new tile included.
  static final _codec = CoordKeyCodec<HexCoord>(
    (cell) => HexCoord(cell[0], cell[1]),
    (coord) => [coord.q, coord.r],
  );
  static final _keyedLayout = KeyedTopologyLayout<HexCoord>(_layout, _codec);

  BoardSurface<String, MergeTileVisual>? _afterTheFirstSwipe;
  FakeProgressRepository _progress = FakeProgressRepository();
  bool _newGamesFail = false;
  bool _open = false;
  final _saved = FakeSavedGameRepository<MergeState<HexCoord>>();
  final _device = FakeAudioDevice();
  InMemorySettingsRepository? _settings;

  /// The game on screen is [state] (one of `MergeStateMother`).
  HexaMergeScreenDriver givenTheGame(MergeState<HexCoord> state) {
    _beforeTheScreenOpens('givenTheGame');
    _game = state;
    return this;
  }

  /// The configuration of Hexa Merge has no modifiers (RN-HM-100).
  HexaMergeScreenDriver givenAConfigurationWithoutModifiers() {
    _beforeTheScreenOpens('givenAConfigurationWithoutModifiers');
    _modifiers = null;
    return this;
  }

  /// The player's record is [score] (RN-HM-70).
  HexaMergeScreenDriver givenTheRecord(int score) {
    _beforeTheScreenOpens('givenTheRecord');
    _progress = FakeProgressRepository({
      (ProfileId.guest, _key.game): HighScoreProgress(
        score,
        ProgressMother.earlier,
      ),
    });
    return this;
  }

  /// The record of the player cannot be saved: the device refuses it.
  HexaMergeScreenDriver givenTheRecordCannotBeSaved() {
    _beforeTheScreenOpens('givenTheRecordCannotBeSaved');
    _progress.failSaves();
    return this;
  }

  /// The record of the player cannot be read: the device refuses it
  /// (RNF-35). Call it after [givenTheRecord].
  HexaMergeScreenDriver givenTheRecordCannotBeRead() {
    _beforeTheScreenOpens('givenTheRecordCannotBeRead');
    _progress.failLoads();
    return this;
  }

  /// Only the first game starts: a new game, or restarting, fails (RNF-35).
  HexaMergeScreenDriver givenNewGamesCannotStart() {
    _beforeTheScreenOpens('givenNewGamesCannotStart');
    _newGamesFail = true;
    return this;
  }

  /// The device keeps the given game, as after the turn that led to it
  /// (RN-COM-33).
  HexaMergeScreenDriver givenTheGameIsSaved() {
    _beforeTheScreenOpens('givenTheGameIsSaved');
    _saved.scheduleSave(_key, SavedGame(_game));
    return this;
  }

  /// The player already chose which sounds to hear (RN-COM-111).
  HexaMergeScreenDriver givenTheSounds({
    required bool effectsOn,
    required bool musicOn,
  }) {
    _beforeTheScreenOpens('givenTheSounds');
    _settings = InMemorySettingsRepository(
      saved: Settings(soundEffectsOn: effectsOn, musicOn: musicOn),
    );
    return this;
  }

  /// From now on the device cannot keep the settings.
  void givenTheSettingsCannotBeSaved() {
    _settingsGiven.failing = true;
  }

  /// The device keeps these sounds.
  void thenTheKeptSoundsAre({required bool effectsOn, required bool musicOn}) {
    final saved = _settingsGiven.saved;
    expect((saved.soundEffectsOn, saved.musicOn), (effectsOn, musicOn));
  }

  InMemorySettingsRepository get _settingsGiven =>
      _settings ?? fail('givenTheSounds was not called');

  /// The settings of the app over the given repository, already read.
  Future<SettingsCubit?> _settingsCubit() async {
    final repository = _settings;
    if (repository == null) return null;
    final cubit = SettingsCubit(
      getSettings: ExceptionAspect(
        GetSettingsUseCase(repository),
        FakeLogger(),
        name: 'test',
      ),
      updateSettings: ExceptionAspect(
        UpdateSettingsUseCase(
          repository,
          FakeSavedGameRepository<Object>(),
          FakeProfileRepository(),
        ),
        FakeLogger(),
        name: 'test',
      ),
    );
    addTearDown(cubit.close);
    await cubit.load();
    return cubit;
  }

  /// The screen is already open, over the menu.
  Future<HexaMergeScreenDriver> givenTheScreenIsOpen() async {
    await _openTheScreen();
    return this;
  }

  /// The saved game is still the given one.
  void thenTheGameIsStillSaved() {
    expect(_saved.savedAt(_key)?.state, _game);
  }

  /// The device keeps [score] as the record.
  void thenTheSavedRecordIs(int score) {
    expect(
      _progress.savedAt(ProfileId.guest, _key.game),
      isA<HighScoreProgress>().having((saved) => saved.score, 'score', score),
    );
  }

  /// The device is in [language] (`es` or `en`, RNF-50).
  HexaMergeScreenDriver givenTheLanguage(String language) {
    _beforeTheScreenOpens('givenTheLanguage');
    _tester.platformDispatcher.localesTestValue = [Locale(language)];
    addTearDown(_tester.platformDispatcher.clearLocalesTestValue);
    return this;
  }

  /// The effects heard were exactly [sounds].
  void thenTheEffectsHeardAre(List<SoundId> sounds) =>
      expect(_device.effects, sounds);

  /// The screen opens on the given game.
  Future<void> whenTheScreenOpens() => _openTheScreen();

  /// The app opens Hexa Merge on a new game, as the home screen will
  /// (`openGame`).
  Future<void> whenTheAppOpensHexaMerge() async {
    _beforeTheScreenOpens('whenTheAppOpensHexaMerge');
    _open = true;
    final getIt = await _tester.runAsync(_appDependencies);
    await _tester.pumpWidget(
      HexaBlockApp(
        home: openGame(
          getIt ?? fail('The app did not start'),
          HexaMergeModule.id,
        ),
      ),
    );
    // The power bar reads the wallet from the real database and the assets.
    for (var i = 0; i < 12; i++) {
      await _tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await _tester.pump(const Duration(milliseconds: 50));
    }
    await _tester.pumpAndSettle();
  }

  /// The player swipes the board at [degrees], clockwise from east as the
  /// screen shows it (0 is east, 90 is down).
  Future<void> whenThePlayerSwipes({required double degrees}) async {
    await _openTheScreen();
    final angle = degrees * math.pi / 180;
    await _tester.drag(
      find.byKey(GamePageKeys.board),
      Offset(math.cos(angle), math.sin(angle)) * _swipeLength,
    );
    await _tester.pumpAndSettle();
  }

  /// The player only taps the board.
  Future<void> whenThePlayerTapsTheBoard() async {
    await _openTheScreen();
    await _tester.tap(find.byKey(GamePageKeys.board));
    await _tester.pumpAndSettle();
  }

  /// The player already swiped the board at [degrees].
  Future<HexaMergeScreenDriver> givenThePlayerSwiped({
    required double degrees,
  }) async {
    await whenThePlayerSwipes(degrees: degrees);
    _afterTheFirstSwipe = _boardView.board;
    return this;
  }

  /// The player taps "keep playing" on the victory notice.
  Future<void> whenThePlayerTapsKeepPlaying() =>
      _tapAndSettle(GamePageKeys.keepPlaying);

  /// The player taps "new game" on the victory notice.
  Future<void> whenThePlayerTapsNewGame() =>
      _tapAndSettle(GamePageKeys.newGame);

  /// The player taps the main button of the defeat sheet (PRG-02).
  Future<void> whenThePlayerRetries() async {
    await _tester.ensureVisible(find.byKey(GamePageKeys.retry));
    await _tapAndSettle(GamePageKeys.retry);
  }

  /// There is no undo button: a lost game is not undone (RN-HM-83).
  /// The board shows a stone on each of [cells], and on no other cell
  /// (RN-HM-101).
  void thenTheStonesShownAre(Set<HexCoord> cells) {
    _thenTheMarksAre(MergeKeys.stone, cells);
  }

  /// The board marks the tiles of [cells] as asleep, and no other
  /// (RN-HM-102).
  void thenTheTilesShownAsleepAre(Set<HexCoord> cells) {
    _thenTheMarksAre(MergeKeys.asleep, cells);
  }

  /// The board shows the flower on [cell], or none if it is `null`
  /// (RN-HM-103).
  void thenTheFlowerShownIs(HexCoord? cell) {
    _thenTheMarksAre(MergeKeys.flower, {?cell});
  }

  /// The line under the markers reads [label] (RN-MOD-04).
  void thenTheModifiersLineReads(String label) {
    expect(
      _tester.getSemantics(find.byKey(MergeKeys.modifiers)),
      matchesSemantics(label: label),
    );
  }

  /// There is no line about the modifiers under the markers.
  void thenThereIsNoModifiersLine() {
    expect(find.byKey(MergeKeys.modifiers), findsNothing);
  }

  void _thenTheMarksAre(
    ValueKey<String> Function(String cellKey) keyOf,
    Set<HexCoord> cells,
  ) {
    for (final cell in _game.board.cells) {
      expect(
        find.byKey(keyOf(_codec.encode(cell))),
        cells.contains(cell) ? findsOneWidget : findsNothing,
        reason: '$cell',
      );
    }
  }

  void thenThereIsNoUndoButton() {
    expect(find.byKey(GamePageKeys.undo), findsNothing);
  }

  /// The player taps undo and swipes the board at [degrees] again.
  Future<void> whenThePlayerUndoesAndSwipesAgain({
    required double degrees,
  }) async {
    await whenThePlayerTapsUndo();
    await whenThePlayerSwipes(degrees: degrees);
  }

  /// The player taps the undo button.
  Future<void> whenThePlayerTapsUndo() async {
    await _openTheScreen();
    await _tester.tap(find.byKey(GamePageKeys.undo));
    await _tester.pumpAndSettle();
  }

  /// The screen says that the player won (RN-HM-50).
  void thenTheVictoryIsShown() {
    expect(find.byKey(GamePageKeys.victory), findsOneWidget);
  }

  /// The victory sheet says «¡Nuevo récord!» under the score and the
  /// record (D-235).
  void thenTheVictorySaysNewRecord() {
    final victory = find.byKey(GamePageKeys.victory);
    final chip = find.descendant(
      of: victory,
      matching: find.byKey(GamePageKeys.newRecord),
    );
    expect(chip, findsOneWidget);
    final texts = AppLocalizations.of(_tester.element(victory));
    expect(
      find.descendant(of: chip, matching: find.text(texts.newRecordChip)),
      findsOneWidget,
    );
  }

  /// The victory sheet is shown without the chip «¡Nuevo récord!»
  /// (D-235).
  void thenTheVictoryDoesNotSayNewRecord() {
    expect(find.byKey(GamePageKeys.victory), findsOneWidget);
    expect(find.byKey(GamePageKeys.newRecord), findsNothing);
  }

  /// The screen does not say that the player won.
  void thenNoVictoryIsShown() {
    expect(find.byKey(GamePageKeys.victory), findsNothing);
  }

  /// The victory sheet shows the score and the record, each under its
  /// label, as the markers read them (PRG-01, SheetDialog).
  void thenTheVictoryShowsTheScoreAndTheRecord() {
    final victory = find.byKey(GamePageKeys.victory);
    final texts = AppLocalizations.of(_tester.element(victory));
    for (final (label, marker) in [
      (texts.scoreLabel, GamePageKeys.score),
      (texts.recordLabel, GamePageKeys.record),
    ]) {
      final value = _tester.widget<Text>(find.byKey(marker)).data!;
      for (final text in [label, value]) {
        expect(
          find.descendant(of: victory, matching: find.text(text)),
          findsWidgets,
        );
      }
    }
  }

  /// The victory notice offers to keep playing and a new game (RN-HM-51).
  void thenThePlayerCanKeepPlayingOrStartANewGame() {
    expect(find.byKey(GamePageKeys.keepPlaying), findsOneWidget);
    expect(find.byKey(GamePageKeys.newGame), findsOneWidget);
  }

  /// A screen reader reads the victory and not the board behind it, as with
  /// a modal sheet (PRG-01, RNF-51).
  void thenAScreenReaderHearsOnlyTheVictory() {
    final texts = AppLocalizations.of(
      _tester.element(find.byKey(GamePageKeys.victory)),
    );
    expect(find.semantics.byLabel(texts.victoryAbiLabel), findsOne);
    expect(find.semantics.byLabel(texts.boardLabel), findsNothing);
  }

  /// The victory offers no way to keep playing, and a new game is its main
  /// action (D-180).
  void thenANewGameIsTheOnlyWayForward() {
    expect(find.byKey(GamePageKeys.keepPlaying), findsNothing);
    final newGame = _tester.widget<HexaPillButton>(
      find.byKey(GamePageKeys.newGame),
    );
    expect(newGame.variant, HexaPillVariant.primary);
  }

  /// The undo button is shown and can be tapped (RN-HM-80).
  void thenUndoIsEnabled() {
    expect(_undoButton.enabled, isTrue);
  }

  /// The undo button is shown but cannot be tapped (RN-HM-81).
  void thenUndoIsDisabled() {
    expect(_undoButton.enabled, isFalse);
  }

  /// The board shows a tile of [value] on [cell].
  void thenTheCellShows(HexCoord cell, int value) {
    expect(_boardView.board.cell(_codec.encode(cell)), MergeTileVisual(value));
  }

  /// The board has [count] tiles.
  void thenTheNumberOfTilesIs(int count) {
    expect(
      _boardView.board.cells.where((c) => _boardView.board.cell(c) != null),
      hasLength(count),
    );
  }

  /// The board has [count] cells in all.
  void thenTheBoardHasCells(int count) {
    expect(_boardView.board.cells, hasLength(count));
  }

  /// The board is the one the first swipe left, with the same new tile
  /// on the same cell (RN-HM-82).
  void thenTheBoardIsAsAfterTheFirstSwipe() {
    expect(
      _boardView.board,
      _afterTheFirstSwipe ?? fail('Call givenThePlayerSwiped first'),
    );
  }

  /// The board shows the given game, unchanged.
  void thenTheBoardIsUnchanged() {
    expect(
      _boardView.board,
      BoardSurface<String, MergeTileVisual>.fromEntries(
        [for (final cell in _game.board.cells) _codec.encode(cell)],
        (key) {
          final tile = _game.board.cell(_codec.decode(key));
          return tile == null ? null : MergeTileVisual(tile.value);
        },
      ),
    );
  }

  /// The score marker reads [score].
  void thenTheScoreReads(String score) {
    expect(_textOf(GamePageKeys.score), score);
  }

  /// The record marker reads [record].
  void thenTheRecordReads(String record) {
    expect(_textOf(GamePageKeys.record), record);
  }

  /// The screen shows no record marker (D-258).
  void thenThereIsNoRecordMarker() {
    expect(find.byKey(GamePageKeys.record), findsNothing);
  }

  /// The screen shows [text].
  void thenItShows(String text) {
    expect(find.text(text), findsOneWidget);
  }

  Future<void> _tapAndSettle(Key key) async {
    await _openTheScreen();
    await _tester.tap(find.byKey(key));
    await _tester.pumpAndSettle();
  }

  /// What the undo button tells a screen reader: whether it is enabled.
  SemanticsProperties get _undoButton => _tester
      .widget<Semantics>(
        find.descendant(
          of: find.byKey(GamePageKeys.undo),
          matching: find.byWidgetPredicate(
            (widget) => widget is Semantics && widget.properties.button == true,
          ),
        ),
      )
      .properties;

  /// What the board is asked to paint.
  _Board get _boardView =>
      _tester.widget<_Board>(find.byKey(GamePageKeys.board));

  /// The text of the widget with [key].
  String? _textOf(Key key) => _tester.widget<Text>(find.byKey(key)).data;

  void _beforeTheScreenOpens(String step) {
    if (_open) throw StateError('Call $step before the screen opens');
  }

  /// Opens the screen on the given game the first time, as the Hexa Merge
  /// module does.
  Future<void> _openTheScreen() async {
    if (_open) return;
    _open = true;
    // The stub start reads no profile: the guest owns the game (D-243).
    final profiles = FakeProfileRepository();
    final owner = GameOwner(profiles, _key.game);
    await owner.resolve();
    final activeSession =
        ActiveGameSession<
          HexCoord,
          Tile,
          MergeMove<HexCoord>,
          MergeState<HexCoord>
        >();
    addTearDown(activeSession.dispose);
    final cubit = _Cubit(
      // One undo, as the factory of Hexa Merge composes it (RN-HM-80).
      checkOwner: CheckGameOwnerUseCase(owner),
      startGame: _OnlyTheFirstStart(
        StubStartGame(_rules, _game, activeSession, undoLimit: 1),
        othersFail: _newGamesFail,
      ),
      options: StartNew(NewGameOptions(seed: MergeStateMother.seed)),
      applyMove: ExceptionAspect(
        ApplyMoveUseCase(activeSession, _saved, owner),
        FakeLogger(),
        name: 'test',
      ),
      checkMove: ExceptionAspect(
        CheckMoveUseCase(activeSession),
        FakeLogger(),
        name: 'test',
      ),
      pauseGame: ExceptionAspect(
        PauseGameUseCase(activeSession, _saved, owner),
        FakeLogger(),
        name: 'test',
      ),
      resumeGame: ExceptionAspect(
        ResumeGameUseCase(activeSession),
        FakeLogger(),
        name: 'test',
      ),
      leaveGame: ExceptionAspect(
        LeaveGameUseCase(activeSession, _saved, owner),
        FakeLogger(),
        name: 'test',
      ),
      endRescue: ExceptionAspect(
        EndRescueUseCase(activeSession, _saved, owner),
        FakeLogger(),
        name: 'test',
      ),
      closeGame: CloseGameUseCase(activeSession),
      readActiveTime: () => activeSession.activeTime,
      restartOptions: (_) => StartNew(NewGameOptions(seed: 2)),
      undoMove: ExceptionAspect(
        UndoMoveUseCase(activeSession, _saved, owner),
        FakeLogger(),
        name: 'test',
      ),
      continuePlaying: ExceptionAspect(
        ContinuePlayingUseCase(activeSession, _saved, owner),
        FakeLogger(),
        name: 'test',
      ),
      // The stub starts every game, the new one too, on the given game.
      newGameOptions: () =>
          StartNew(NewGameOptions(seed: MergeStateMother.seed)),
      record: RecordUseCases(
        game: _key.game,
        getProgress: ExceptionAspect(
          GetProgressUseCase(_progress, profiles, owner: owner),
          FakeLogger(),
          name: 'test',
        ),
        saveProgress: ExceptionAspect(
          SaveProgressUseCase(_progress, owner, FakeClock(), FakeUnitOfWork()),
          FakeLogger(),
          name: 'test',
        ),
      ),
    );
    addTearDown(cubit.close);
    await cubit.start();
    final audio = AudioFacade(_device, FakeLogger());
    await audio.apply(soundEffectsOn: true, musicOn: false);
    final presenter = MergeGamePresenter<HexCoord>(cubit: cubit, codec: _codec);
    await openOverTheMenu(
      _tester,
      audio: audio,
      settings: await _settingsCubit(),
      MergeGameScreen(
        presenter: presenter,
        layout: _keyedLayout,
        sounds: const MergeEventSounds(),
        howToPlay: mergeHowToPlay(target: 2048),
        flowerMultiplier: _modifiers?.flowerMultiplier,
      ),
    );
  }

  /// The rules of Hexa Merge on hexagons as the shipped configuration sets
  /// them (D-132): a 4 one time in ten and the 2048 to win (D-13,
  /// RN-HM-50).
  static HexaMergeRules<HexCoord> get _rules => HexaMergeFactory(
    MergeStateMother.topology,
    const MergeConfigMapper().fromJson(
      MergeConfigJsonMother.shipped(),
      defaultTopology,
    ),
  ).createRules();

  /// The dependencies of the app, as `main` registers them.
  static Future<GetIt> _appDependencies() async {
    final getIt = GetIt.asNewInstance();
    addTearDown(getIt.reset);
    // The settings are not what these tests look at: the preferences of the
    // plugin, in memory.
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await registerDependencies(
      getIt,
      rootBundle,
      newSeed: () => 1,
      databaseExecutor: NativeDatabase.memory(),
      logger: FakeLogger(),
    );
    return getIt;
  }
}

/// A start that opens the first game with [_start], and fails every new
/// game after it when [othersFail] (RNF-35).
final class _OnlyTheFirstStart
    implements
        ICommandService<
          StartOptions,
          GameSnapshot<HexCoord, MergeState<HexCoord>>
        > {
  _OnlyTheFirstStart(this._start, {required this.othersFail});

  final ICommandService<
    StartOptions,
    GameSnapshot<HexCoord, MergeState<HexCoord>>
  >
  _start;

  final bool othersFail;
  int _started = 0;

  @override
  Future<Either<AppFailure, GameSnapshot<HexCoord, MergeState<HexCoord>>>>
  execute(StartOptions command) async {
    if (command is StartNew && othersFail && _started++ > 0) {
      return const Left(PersistenceFailure());
    }
    return _start.execute(command);
  }
}
