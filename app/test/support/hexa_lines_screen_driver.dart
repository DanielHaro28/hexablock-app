import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart' show kTouchSlop;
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
import 'package:hexablock_app/adapters/presentation/game/coord_key_codec.dart';
import 'package:hexablock_app/adapters/presentation/game/game_cubit.dart';
import 'package:hexablock_app/adapters/presentation/game/game_screen_state.dart';
import 'package:hexablock_app/adapters/presentation/hexa_lines/lines_game_presenter.dart';
import 'package:hexablock_app/adapters/presentation/hexa_lines/lines_presentation_models.dart';
import 'package:hexablock_app/config/dependencies.dart';
import 'package:hexablock_app/config/hexa_lines_module.dart';
import 'package:hexablock_app/frameworks/ui/board/board_geometry.dart';
import 'package:hexablock_app/frameworks/ui/board/board_surface.dart';
import 'package:hexablock_app/frameworks/ui/board/board_view.dart';
import 'package:hexablock_app/frameworks/ui/board/piece_drag.dart';
import 'package:hexablock_app/frameworks/ui/board/shape_view.dart';
import 'package:hexablock_app/frameworks/ui/board/tile_symbol_scope.dart';
import 'package:hexablock_app/frameworks/ui/game/game_page_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexa_lines/lines_cell_painter.dart';
import 'package:hexablock_app/frameworks/ui/hexa_lines/lines_event_sounds.dart';
import 'package:hexablock_app/frameworks/ui/hexa_lines/lines_game_screen.dart';
import 'package:hexablock_app/frameworks/ui/hexa_lines/lines_how_to_play.dart';
import 'package:hexablock_app/frameworks/ui/hexa_lines/lines_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:hexablock_app/frameworks/ui/topologies/hex_layout.dart';
import 'package:hexablock_app/frameworks/ui/topologies/keyed_topology_layout.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'defeat_sheet_steps.dart';

typedef _Cubit =
    GameCubit<HexCoord, PieceColor, LinesMove<HexCoord>, LinesState<HexCoord>>;
typedef _Board = BoardView<String, LinesColorVisual>;

/// What the screen shows: a given game, or the app as `main` opens it.
enum _Mode { game, app }

/// The Hexa Lines screen as the player uses it (D-176, ESTRATEGIA-PRUEBAS
/// §5.1; #174, H6).
///
/// A test only says what happens: `given…` sets the game up and returns this
/// driver, `when…` opens the screen or does what the player does (drag a
/// piece of the tray and drop it on a cell), and `then…` checks what the
/// screen shows. The driver finds every part of the screen by its key
/// (`GamePageKeys`, `LinesKeys`), and it is the only place that knows how
/// the board is drawn and where a cell is on the screen (Martin, cap. 28,
/// p. 251-252): a change of the layout is fixed here and in no test.
///
/// The board is painted on a canvas, so what it shows is what the screen
/// asks it to paint: the board and the preview of the move (D-138). The
/// screen opens on the first `when…`. It shows either a given game, built
/// with the rules of the configuration (D-132) and the doubles of
/// `hexa_test_support` (D-56), or the app itself, wired as `main` does.
final class HexaLinesScreenDriver with DefeatSheetSteps {
  bool _symbolsHidden = false;

  /// The player chose to hide the symbols on the tiles (RN-COM-117).
  HexaLinesScreenDriver givenTheSymbolsAreHidden() {
    _symbolsHidden = true;
    return this;
  }

  /// Every board and tray piece on screen is painted without symbols.
  void thenNoTileShowsASymbol() {
    final painters = [
      for (final widget in _tester.widgetList(
        find.byWidgetPredicate(
          (widget) =>
              widget is BoardView<String, LinesColorVisual> ||
              widget is ShapeView<String, LinesColorVisual>,
        ),
      ))
        switch (widget) {
          BoardView<String, LinesColorVisual>(:final painter) => painter,
          ShapeView<String, LinesColorVisual>(:final painter) => painter,
          _ => null,
        },
    ];
    expect(painters, hasLength(greaterThan(1)));
    for (final painter in painters) {
      expect((painter! as LinesCellPainter).symbols.visible, isFalse);
    }
  }

  /// [app] under what the player chose about the symbols.
  Widget _withSymbols(Widget app) =>
      _symbolsHidden ? TileSymbolScope(visible: false, child: app) : app;

  /// A driver of the screen of [_tester].
  HexaLinesScreenDriver(this._tester);

  final WidgetTester _tester;

  @override
  WidgetTester get sheetTester => _tester;

  static const _layout = HexLayout();
  static final _codec = CoordKeyCodec<HexCoord>(
    (cell) => HexCoord(cell[0], cell[1]),
    (coord) => [coord.q, coord.r],
  );
  static final _keyedLayout = KeyedTopologyLayout<HexCoord>(_layout, _codec);
  static const _key = SavedGameKey(
    ProfileId.guest,
    GameKey(HexaLinesModule.id, defaultTopology),
  );

  /// Enough of a move for a drag to start: past the slop of a drag.
  static const _dragStart = Offset(0, -2 * kTouchSlop);

  /// The scoring values of the configuration: 5 points per cell of a
  /// cleared line (RN-HL-61) and a streak multiplier of 3 at most
  /// (RN-HL-63), as D-09 fixes them.
  static const _pointsPerLineCell = 5;
  static const _maxStreakMultiplier = 3;

  LinesState<HexCoord> _game = LinesStateMother.state();
  FakeProgressRepository _progress = FakeProgressRepository();
  int? _appRecord;
  int? _recordBeforeClosing;

  _Cubit? _cubit;
  bool _open = false;
  _Mode? _mode;
  TestGesture? _gesture;

  /// The game on screen is [state] (one of `LinesStateMother`).
  HexaLinesScreenDriver givenTheGame(LinesState<HexCoord> state) {
    _beforeTheScreenOpens('givenTheGame');
    _use(_Mode.game, 'givenTheGame');
    _game = state;
    return this;
  }

  /// The player's record is [score] (RN-HL-71).
  HexaLinesScreenDriver givenTheRecord(int score) {
    _beforeTheScreenOpens('givenTheRecord');
    _use(_Mode.game, 'givenTheRecord');
    _progress = FakeProgressRepository({
      (ProfileId.guest, _key.game): HighScoreProgress(
        score,
        ProgressMother.earlier,
      ),
    });
    return this;
  }

  /// The device is in [language] (`es` or `en`, RNF-50).
  HexaLinesScreenDriver givenTheLanguage(String language) {
    _beforeTheScreenOpens('givenTheLanguage');
    _tester.platformDispatcher.localesTestValue = [Locale(language)];
    addTearDown(_tester.platformDispatcher.clearLocalesTestValue);
    return this;
  }

  /// The app already saved a record of [score] for Hexa Lines (D-142).
  HexaLinesScreenDriver givenTheAppHasTheRecord(int score) {
    _beforeTheScreenOpens('givenTheAppHasTheRecord');
    _use(_Mode.app, 'givenTheAppHasTheRecord');
    _appRecord = score;
    return this;
  }

  /// The app saved a record of [score] and was then closed completely, so
  /// the next one starts from the file on the device (PRG-03).
  HexaLinesScreenDriver givenTheAppWasClosedWithTheRecord(int score) {
    _beforeTheScreenOpens('givenTheAppWasClosedWithTheRecord');
    _use(_Mode.app, 'givenTheAppWasClosedWithTheRecord');
    _recordBeforeClosing = score;
    return this;
  }

  /// The player is dragging the piece of [slot] with its first cell over
  /// [over], and has not let it go.
  Future<HexaLinesScreenDriver> givenThePlayerIsDragging(
    int slot, {
    required HexCoord over,
  }) async {
    await whenThePlayerDrags(slot, over: over);
    return this;
  }

  /// The player already placed the piece of [slot] on [at].
  Future<HexaLinesScreenDriver> givenThePlayerPlaced(
    int slot, {
    required HexCoord at,
  }) async {
    await whenThePlayerPlaces(slot, at: at);
    return this;
  }

  /// The player taps the main button of the defeat sheet (PRG-02).
  Future<void> whenThePlayerRetries() async {
    await _tester.ensureVisible(find.byKey(GamePageKeys.retry));
    await _tester.tap(find.byKey(GamePageKeys.retry));
    await _tester.pumpAndSettle();
  }

  /// The screen opens on the given game.
  Future<void> whenTheScreenOpens() => _openTheScreen();

  /// The app opens Hexa Lines, as `main` does.
  Future<void> whenTheAppOpensHexaLines() async {
    _beforeTheScreenOpens('whenTheAppOpensHexaLines');
    _use(_Mode.app, 'whenTheAppOpensHexaLines');
    final getIt = await _tester.runAsync(_appDependencies);
    await _tester.pumpWidget(
      HexaBlockApp(
        home: openGame(
          getIt ?? fail('The app did not start'),
          HexaLinesModule.id,
        ),
      ),
    );
    // The power bar reads the wallet from the real database and the assets.
    for (var i = 0; i < 12; i++) {
      await _tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await _tester.pump(const Duration(milliseconds: 100));
    }
    await _tester.pumpAndSettle();
    _open = true;
  }

  /// The player drags the piece of [slot] until its first cell is over
  /// [over], and keeps it there.
  Future<void> whenThePlayerDrags(int slot, {required HexCoord over}) async {
    _use(_Mode.game, 'whenThePlayerDrags');
    await _openTheScreen();
    final board = find.byKey(GamePageKeys.board);
    final geometry = BoardGeometry.fit(
      _keyedLayout,
      _boardView.board.cells,
      _tester.getSize(board),
    );
    final piece = _shown.tray[slot] ?? fail('Slot $slot has no piece');
    final pieceCells = [
      for (final cell in piece.shape.cells) _codec.encode(cell),
    ];
    final drag = PieceDrag(
      _keyedLayout,
      pieceCells,
      _codec.encode(
        LinesPieceMother.topology.inReadingOrder(piece.shape.cells).first,
      ),
      geometry.scale,
    );
    final target =
        _tester.getTopLeft(board) +
        geometry.centerOf(_codec.encode(over)) -
        drag.anchorCenter +
        drag.grip;
    final gesture = await _tester.startGesture(
      _tester.getCenter(find.byKey(LinesKeys.piece(slot))),
    );
    _gesture = gesture;
    addTearDown(() => _gesture?.up());
    await gesture.moveBy(_dragStart);
    await _tester.pump();
    await gesture.moveTo(target);
    await _tester.pump();
    await _tester.pump();
  }

  /// The player drags the piece of [slot] over [at] and lets it go there.
  Future<void> whenThePlayerPlaces(int slot, {required HexCoord at}) async {
    await whenThePlayerDrags(slot, over: at);
    await _letGo();
  }

  /// The piece being dragged moves off the board, over the score.
  Future<void> whenThePieceLeavesTheBoard() async {
    final gesture = _gesture ?? fail('No piece is being dragged');
    await gesture.moveTo(_tester.getCenter(find.byKey(GamePageKeys.score)));
    await _tester.pump();
  }

  void thenTheModifierIsVisible(LinesModifier modifier, HexCoord cell) {
    expect(
      find.byKey(ValueKey((_modifierVisual(modifier), _codec.encode(cell)))),
      findsOneWidget,
    );
  }

  void thenTheModifierIsGone(LinesModifier modifier, HexCoord cell) {
    expect(
      find.byKey(ValueKey((_modifierVisual(modifier), _codec.encode(cell)))),
      findsNothing,
    );
  }

  static LinesModifierVisual _modifierVisual(LinesModifier modifier) =>
      switch (modifier) {
        LinesModifier.flower => LinesModifierVisual.flower,
        LinesModifier.wax => LinesModifierVisual.wax,
        LinesModifier.ice => LinesModifierVisual.ice,
      };

  /// The board has [count] cells in all.
  void thenTheBoardHasCells(int count) {
    expect(_boardView.board.cells, hasLength(count));
  }

  /// [count] cells of the board are empty.
  void thenTheNumberOfEmptyCellsIs(int count) {
    expect(
      _boardView.board.cells.where((c) => _boardView.board.cell(c) == null),
      hasLength(count),
    );
  }

  /// The board shows [color] on [cell].
  void thenTheCellShows(HexCoord cell, PieceColor color) {
    expect(
      _boardView.board.cell(_codec.encode(cell)),
      LinesColorVisual(color.name),
    );
  }

  /// The board shows the given game, unchanged.
  void thenTheBoardIsUnchanged() {
    expect(
      _boardView.board,
      BoardSurface<String, LinesColorVisual>.fromEntries(
        [for (final cell in _game.board.cells) _codec.encode(cell)],
        (key) {
          final color = _game.board.cell(_codec.decode(key));
          return color == null ? null : LinesColorVisual(color.name);
        },
      ),
    );
  }

  /// The board previews [cells] in [color], as a move that fits (HL-02).
  void thenThePreviewFits(Set<HexCoord> cells, PieceColor color) {
    final preview = _boardView.preview;
    expect(preview?.cells.toSet(), {for (final c in cells) _codec.encode(c)});
    expect(preview?.content, LinesColorVisual(color.name));
    expect(preview?.valid, isTrue);
  }

  /// The board previews [cells] as a move that does not fit (HL-02).
  void thenThePreviewDoesNotFit(Set<HexCoord> cells) {
    final preview = _boardView.preview;
    expect(preview?.cells.toSet(), {for (final c in cells) _codec.encode(c)});
    expect(preview?.valid, isFalse);
  }

  /// The board previews no move.
  void thenThereIsNoPreview() {
    expect(_boardView.preview, isNull);
  }

  /// The tray shows [count] pieces the player can drag.
  void thenTheTrayHasPieces(int count) {
    final shown = [
      for (var slot = 0; slot < LinesState.traySize; slot++)
        if (find.byKey(LinesKeys.piece(slot)).evaluate().isNotEmpty) slot,
    ];
    expect(shown, hasLength(count));
  }

  /// The score marker reads [score].
  void thenTheScoreReads(String score) {
    expect(_textOf(GamePageKeys.score), score);
  }

  /// The record marker reads [record].
  void thenTheRecordReads(String record) {
    expect(_textOf(GamePageKeys.record), record);
  }

  /// The score is no longer 0.
  void thenTheScoreIsNotZero() {
    expect(_textOf(GamePageKeys.score), isNot('0'));
  }

  /// The record marker reads the same as the score (RN-HL-71).
  void thenTheRecordReadsTheScore() {
    expect(_textOf(GamePageKeys.record), _textOf(GamePageKeys.score));
  }

  /// The record saved is the score on screen (RN-HL-71).
  void thenTheSavedRecordIsTheScore() {
    _use(_Mode.game, 'thenTheSavedRecordIsTheScore');
    expect(
      _progress.savedAt(ProfileId.guest, _key.game),
      isA<HighScoreProgress>().having(
        (record) => '${record.score}',
        'score',
        _textOf(GamePageKeys.score),
      ),
    );
  }

  /// The screen shows [text].
  void thenItShows(String text) {
    expect(find.text(text), findsOneWidget);
  }

  /// The screen does not show [text].
  void thenItDoesNotShow(String text) {
    expect(find.text(text), findsNothing);
  }

  /// The screen says that the game is over (HL-05, D-141).
  void thenTheGameIsOver() {
    expect(find.byKey(GamePageKeys.gameOver), findsOneWidget);
  }

  /// What the board is asked to paint.
  _Board get _boardView =>
      _tester.widget<_Board>(find.byKey(GamePageKeys.board));

  /// The text of the widget with [key].
  String? _textOf(Key key) => _tester.widget<Text>(find.byKey(key)).data;

  /// The game the screen shows now.
  LinesState<HexCoord> get _shown => switch (_cubit?.state) {
    GameReady(:final state) => state,
    _ => _game,
  };

  Future<void> _letGo() async {
    final gesture = _gesture ?? fail('No piece is being dragged');
    _gesture = null;
    await gesture.up();
    await _tester.pumpAndSettle();
  }

  /// Fails if [step] belongs to the other way of opening the screen, so
  /// a `given…` that would change nothing does not let a test pass by
  /// mistake.
  void _use(_Mode mode, String step) {
    if (_mode case final other? when other != mode) {
      throw StateError(
        '$step opens the ${mode.name}, but this driver uses the ${other.name}',
      );
    }
    _mode = mode;
  }

  void _beforeTheScreenOpens(String step) {
    if (_open) throw StateError('Call $step before the screen opens');
  }

  /// Opens the screen on the given game the first time, as the Hexa Lines
  /// module does.
  Future<void> _openTheScreen() async {
    if (_open) return;
    _use(_Mode.game, 'whenTheScreenOpens');
    _open = true;
    final saved = FakeSavedGameRepository<LinesState<HexCoord>>();
    // The stub start reads no profile: the guest owns the game (D-243).
    final profiles = FakeProfileRepository();
    final owner = GameOwner(profiles, _key.game);
    await owner.resolve();
    final activeSession =
        ActiveGameSession<
          HexCoord,
          PieceColor,
          LinesMove<HexCoord>,
          LinesState<HexCoord>
        >();
    addTearDown(activeSession.dispose);
    final cubit = _Cubit(
      checkOwner: CheckGameOwnerUseCase(owner),
      startGame: StubStartGame(_rules, _game, activeSession),
      options: StartNew(NewGameOptions(seed: LinesStateMother.seed)),
      applyMove: ExceptionAspect(
        ApplyMoveUseCase(activeSession, saved, owner),
        FakeLogger(),
        name: 'test',
      ),
      checkMove: ExceptionAspect(
        CheckMoveUseCase(activeSession),
        FakeLogger(),
        name: 'test',
      ),
      pauseGame: ExceptionAspect(
        PauseGameUseCase(activeSession, saved, owner),
        FakeLogger(),
        name: 'test',
      ),
      resumeGame: ExceptionAspect(
        ResumeGameUseCase(activeSession),
        FakeLogger(),
        name: 'test',
      ),
      leaveGame: ExceptionAspect(
        LeaveGameUseCase(activeSession, saved, owner),
        FakeLogger(),
        name: 'test',
      ),
      endRescue: ExceptionAspect(
        EndRescueUseCase(activeSession, saved, owner),
        FakeLogger(),
        name: 'test',
      ),
      closeGame: CloseGameUseCase(activeSession),
      readActiveTime: () => activeSession.activeTime,
      restartOptions: (_) => StartNew(NewGameOptions(seed: 2)),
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
    _cubit = cubit;
    addTearDown(cubit.close);
    await cubit.start();
    final presenter = LinesGamePresenter<HexCoord>(cubit: cubit, codec: _codec);
    await _tester.pumpWidget(
      _withSymbols(
        HexaBlockApp(
          home: LinesGameScreen(
            presenter: presenter,
            layout: _keyedLayout,
            sounds: const LinesEventSounds(),
            howToPlay: linesHowToPlay,
          ),
        ),
      ),
    );
    await _tester.pumpAndSettle();
  }

  /// The rules of the configuration of Hexa Lines on hexagons (D-132).
  static HexaLinesRules<HexCoord> get _rules => HexaLinesFactory(
    LinesPieceMother.topology,
    LinesConfig(
      board: LinesStateMother.board,
      catalog: LinesPieceMother.catalog,
      scoring: LinesScoringConfig(
        pointsPerLineCell: _pointsPerLineCell,
        maxStreakMultiplier: _maxStreakMultiplier,
      ),
    ),
  ).createRules();

  /// The dependencies of the app, as `main` registers them, with the record
  /// of the `given…` already saved. Closed when the test ends, before the
  /// file they use is deleted (tear-downs run last first).
  Future<GetIt> _appDependencies() async {
    final getIt = GetIt.asNewInstance();
    final closed = _recordBeforeClosing;
    if (closed == null) {
      addTearDown(getIt.reset);
      await _register(getIt, NativeDatabase.memory());
      if (_appRecord case final record?) await _saveRecord(getIt, record);
      return getIt;
    }
    // Two apps on the same file: one saves and closes, the next one opens.
    final warned = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    addTearDown(
      () => driftRuntimeOptions.dontWarnAboutMultipleDatabases = warned,
    );
    final folder = Directory.systemTemp.createTempSync('hexa_lines_app_');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/hexablock.sqlite');
    final before = GetIt.asNewInstance();
    // Closed even if saving fails, so the file can be deleted.
    addTearDown(before.reset);
    await _register(before, NativeDatabase(file));
    await _saveRecord(before, closed);
    await before.reset();
    addTearDown(getIt.reset);
    await _register(getIt, NativeDatabase(file));
    return getIt;
  }

  static Future<void> _register(GetIt getIt, NativeDatabase database) {
    // The settings are not what these tests look at: the preferences of the
    // plugin, in memory.
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    return registerDependencies(
      getIt,
      rootBundle,
      newSeed: () => 1,
      databaseExecutor: database,
      logger: FakeLogger(),
    );
  }

  static Future<void> _saveRecord(GetIt getIt, int score) =>
      getIt<IProgressRepository>().save(
        ProfileId.guest,
        _key.game,
        HighScoreProgress(score, ProgressMother.earlier),
      );
}
