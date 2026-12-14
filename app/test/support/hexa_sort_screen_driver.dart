import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexablock_app/adapters/presentation/game/coord_key_codec.dart';
import 'package:hexablock_app/adapters/presentation/hexa_sort/sort_presentation_models.dart';
import 'package:hexablock_app/config/dependencies.dart';
import 'package:hexablock_app/config/hexa_sort_module.dart';
import 'package:hexablock_app/frameworks/l10n/app_localizations.dart';
import 'package:hexablock_app/frameworks/theme/app_motion.dart';
import 'package:hexablock_app/frameworks/theme/app_sizes.dart';
import 'package:hexablock_app/frameworks/ui/board/board_geometry.dart';
import 'package:hexablock_app/frameworks/ui/board/board_surface.dart';
import 'package:hexablock_app/frameworks/ui/board/board_view.dart';
import 'package:hexablock_app/frameworks/ui/board/shape_view.dart';
import 'package:hexablock_app/frameworks/ui/board/tile_symbol_scope.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_level_bubble.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_pill_button.dart';
import 'package:hexablock_app/frameworks/ui/game/game_page_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexa_sort/sort_cell_painter.dart';
import 'package:hexablock_app/frameworks/ui/hexa_sort/sort_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:hexablock_app/frameworks/ui/navigation/app_navigator.dart';
import 'package:hexablock_app/frameworks/ui/screens/home/home_keys.dart';
import 'package:hexablock_app/frameworks/ui/screens/levels/level_select_keys.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'bundled_level_test_helper.dart';
import 'defeat_sheet_steps.dart';
import 'level_mapper_mother.dart';
import 'screen_over_menu.dart';

typedef _Board = BoardView<String, SortStackVisual>;
typedef _Tray = ShapeView<String, SortStackVisual>;

/// The Hexa Sort screen as the player opens it (D-176, ESTRATEGIA-PRUEBAS
/// §5.1): the app wired as `main` does, with the levels it ships.
///
/// A test only says what happens: `given…` sets the device and the levels
/// up, or opens a level, and returns this driver, a single `when…` opens a
/// level or taps a cell (and may watch the cascade that follows), and
/// `then…` checks what the screen shows. The driver finds every part of the screen
/// by its key (`GamePageKeys`, `SortKeys`), and it is the only place that
/// knows how the board and the tray are drawn (Martin, cap. 28, p.
/// 251-252). The board and the tray are painted on a canvas, so what they
/// show is what the screen asks them to paint.
final class HexaSortScreenDriver with DefeatSheetSteps {
  bool _symbolsHidden = false;

  /// The player chose to hide the symbols on the tiles (RN-COM-117).
  HexaSortScreenDriver givenTheSymbolsAreHidden() {
    _symbolsHidden = true;
    return this;
  }

  /// Every board and tray piece on screen is painted without symbols.
  void thenNoTileShowsASymbol() {
    final painters = [
      for (final widget in _tester.widgetList(
        find.byWidgetPredicate(
          (widget) =>
              widget is BoardView<String, SortStackVisual> ||
              widget is ShapeView<String, SortStackVisual>,
        ),
      ))
        switch (widget) {
          BoardView<String, SortStackVisual>(:final painter) => painter,
          ShapeView<String, SortStackVisual>(:final painter) => painter,
          _ => null,
        },
    ];
    expect(painters, hasLength(greaterThan(1)));
    for (final painter in painters) {
      expect((painter! as SortCellPainter).symbols.visible, isFalse);
    }
  }

  /// [app] under what the player chose about the symbols.
  Widget _withSymbols(Widget app) =>
      _symbolsHidden ? TileSymbolScope(visible: false, child: app) : app;

  /// A driver of the screen of [_tester].
  HexaSortScreenDriver(this._tester);

  final WidgetTester _tester;

  @override
  WidgetTester get sheetTester => _tester;

  final List<Map<String, Object?>> _downloadedLater = [];

  /// Whether the progress of the levels cannot be read, so neither can
  /// the levels with their status ([givenTheLevelsCannotBeRead]).
  bool _levelsUnreadable = false;

  /// How many of the first shipped levels the player completed before.
  int _completedBefore = 0;
  final _bestBefore = <String, LevelAttempt>{};

  static final _codec = CoordKeyCodec<HexCoord>(
    (cell) => HexCoord(cell[0], cell[1]),
    (coord) => [coord.q, coord.r],
  );

  static SortStackVisual _stackVisual(ColorStack stack) => SortStackVisual([
    for (final tile in stack.tiles) SortTileColorVisual(tile.name),
  ]);

  /// The boards drawn while the player watched (RN-HS-45).
  final List<BoardSurface<String, SortStackVisual>> _drawn = [];

  bool _reduceAnimations = false;

  /// The device has `MediaQuery.disableAnimations` turned on.
  HexaSortScreenDriver givenReducedAnimations() {
    _reduceAnimations = true;
    return this;
  }

  /// The device is in [language] (`es` or `en`, RNF-50).
  HexaSortScreenDriver givenTheLanguage(String language) {
    _tester.platformDispatcher.localesTestValue = [Locale(language)];
    addTearDown(_tester.platformDispatcher.clearLocalesTestValue);
    return this;
  }

  /// The level [json] of the contract is downloaded after the app started,
  /// as LVL-01 will do (D-188).
  HexaSortScreenDriver givenALevelDownloadedAfterTheAppStarted(
    Map<String, Object?> json,
  ) {
    _downloadedLater.add(json);
    return this;
  }

  /// The levels with their status cannot be read when the level opens from
  /// the level selection: the database loses the table of the results of
  /// the levels just before, so the game starts but the level after it is
  /// unknown (D-228).
  HexaSortScreenDriver givenTheLevelsCannotBeRead() {
    _levelsUnreadable = true;
    return this;
  }

  /// The player already completed the first [count] levels the app ships,
  /// in order (RN-COM-73).
  HexaSortScreenDriver givenTheFirstLevelsAreCompleted(int count) {
    _completedBefore = count;
    return this;
  }

  /// The player already completed the level [levelId] in [moves] moves
  /// with [score] points: its best attempt (RN-HS-71).
  HexaSortScreenDriver givenTheLevelWasCompletedIn(
    String levelId, {
    required int moves,
    required int score,
  }) {
    _bestBefore[levelId] = ProgressMother.attempt(moves: moves, score: score);
    return this;
  }

  /// The app starts and the player opens the Hexa Sort level [levelId], as
  /// the level selection does (HS-01).
  Future<void> whenThePlayerOpensTheLevel(String levelId) async {
    final getIt = await _startTheApp();
    final route = openGame(getIt, HexaSortModule.id, levelId: levelId);
    await openOverTheMenu(
      _tester,
      _reduceAnimations
          ? MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: route,
            )
          : _withSymbols(route),
    );
    // The power bar reads the wallet from the database.
    await _settleWithTheDatabase();
  }

  /// The player already opened the Hexa Sort level [levelId] from the level
  /// selection: the app's menu, the game's card, the level and «Play».
  Future<HexaSortScreenDriver> givenTheLevelIsOpenFromTheSelection(
    String levelId,
  ) async {
    final getIt = await _startTheApp();
    final home = getIt<AppNavigator>().home;
    await _tester.pumpWidget(
      _reduceAnimations
          ? MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: HexaBlockApp(home: home),
            )
          : HexaBlockApp(home: home),
    );
    await _settleWithTheDevice();
    await _tap(HomeKeys.card(HexaSortModule.id));
    await _tap(LevelSelectKeys.level(levelId));
    await _tap(LevelSelectKeys.play);
    return this;
  }

  /// The player goes back, with the system's Back, from the game to the
  /// level selection under it.
  Future<void> whenThePlayerGoesBackToTheLevels() async {
    await _tester.binding.handlePopRoute();
    await _settleWithTheDevice();
  }

  /// The player already opened the Hexa Sort level [levelId] (HS-01).
  Future<HexaSortScreenDriver> givenTheLevelIsOpen(String levelId) async {
    await whenThePlayerOpensTheLevel(levelId);
    return this;
  }

  /// The app starts on the home screen, and the player opens the level
  /// selection of Hexa Sort and, from it, the level [levelId], as they do
  /// (HS-01): every level before it is already completed, so it can be
  /// played (RN-COM-73). The victory can then go on to another level or
  /// back (PRG-01, D-228).
  Future<HexaSortScreenDriver> givenTheLevelIsOpenFromTheLevelSelection(
    String levelId, {
    bool continueFromHome = false,
  }) async {
    final levels = await _tester.runAsync(() async {
      final shipped = await readBundledLevels(
        PlatformAssetBundle(),
        LevelMapperMother.ofTheApp(),
        _game,
      );
      return FakeLevelRepository(bundled: shipped);
    });
    levels!.download([
      for (final json in _downloadedLater)
        LevelMapperMother.ofTheApp().fromJson(json),
    ]);
    final switchedLevels = _ArmableFailingLevelRepository(levels);
    final getIt = await _tester.runAsync(() async {
      final getIt = await _appDependencies(switchedLevels);
      final all = joinLevels(
        await levels.bundled(_game),
        await levels.downloaded(_game),
      );
      await getIt<IProgressRepository>().save(
        ProfileId.guest,
        _game,
        ProgressMother.levels({
          for (final level in all.takeWhile((level) => level.id != levelId))
            level.id: ProgressMother.attempt(),
        }),
      );
      return getIt;
    });
    await _tester.pumpWidget(HexaBlockApp(home: getIt!<AppNavigator>().home));
    await _settleWithTheDatabase();
    for (final key in [
      HomeKeys.card(HexaSortModule.id),
      LevelSelectKeys.level(levelId),
      LevelSelectKeys.play,
    ]) {
      await _tester.ensureVisible(find.byKey(key));
      await _tester.pump();
      await _tester.tap(find.byKey(key));
      await _settleWithTheDatabase();
    }
    if (continueFromHome) {
      await _tapAndSettle(GamePageKeys.pause);
      await _tester.pumpWidget(const SizedBox.shrink());
      await _tester.pumpWidget(HexaBlockApp(home: getIt<AppNavigator>().home));
      await _settleWithTheDatabase();
      if (_levelsUnreadable) {
        switchedLevels.failAfterReads(0);
      }
      await _tapAndSettle(HomeKeys.card(HexaSortModule.id));
      await _tapAndSettle(GamePageKeys.resume);
    }
    return this;
  }

  /// The player taps «Next level» on the victory (PRG-01).
  Future<void> whenThePlayerTapsNextLevel() =>
      _tapAndSettle(GamePageKeys.nextLevel);

  /// The player already tapped «Next level» on the victory (PRG-01).
  Future<HexaSortScreenDriver> givenThePlayerTappedNextLevel() async {
    await whenThePlayerTapsNextLevel();
    return this;
  }

  /// The player taps «See all levels» on the victory of the last level.
  Future<void> whenThePlayerTapsAllTheLevels() =>
      _tapAndSettle(GamePageKeys.allLevels);

  /// The player has opened the selection from the victory sheet.
  Future<void> givenThePlayerOpenedAllLevels() =>
      whenThePlayerTapsAllTheLevels();

  /// The player presses system Back on the level selection.
  Future<void> whenThePlayerGoesBackFromSelection() async {
    await _tester.binding.handlePopRoute();
    await _settleWithTheDatabase();
  }

  /// The player taps «Replay level» on the victory.
  Future<void> whenThePlayerRepeatsTheLevel() =>
      _tapAndSettle(GamePageKeys.repeatLevel);

  /// The player taps «Try again» on the defeat sheet (PRG-02).
  Future<void> whenThePlayerRetries() => _tapAndSettle(GamePageKeys.retry);

  /// The player taps «Back to menu» on the victory or the defeat.
  Future<void> whenThePlayerGoesBackToTheMenu() =>
      _tapAndSettle(GamePageKeys.backToMenu);

  Future<void> _tapAndSettle(Key key) async {
    await _tester.ensureVisible(find.byKey(key));
    await _tester.tap(find.byKey(key));
    await _settleWithTheDatabase();
  }

  /// Lets the in-memory database answer, which runs outside the test's
  /// fake clock, and the screen animate, a few frames at a time.
  Future<void> _settleWithTheDatabase() async {
    for (var i = 0; i < 12; i++) {
      await _tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await _tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// The player taps the center of [cell] on the board (HS-02), and the
  /// screen plays what follows to its end.
  Future<void> whenThePlayerTaps(HexCoord cell) async {
    await _tapAt(cell);
    // A turn that ends the game reads the wallet for the rescue.
    await _settleWithTheDatabase();
    await _tester.pumpAndSettle();
  }

  /// The player declines the rescue offered before the defeat (RN-POD-22).
  Future<void> whenThePlayerDeclinesTheRescue() async {
    final finish = find.byKey(GamePageKeys.finishRescue);
    await _tester.ensureVisible(finish);
    await _tester.tap(finish);
    await _settleWithTheDatabase();
    await _tester.pumpAndSettle();
  }

  /// The player already placed the stack of the tray on [cell] (HS-02).
  Future<HexaSortScreenDriver> givenThePlayerPlacedOn(HexCoord cell) async {
    await whenThePlayerTaps(cell);
    return this;
  }

  Future<void> _tapAt(HexCoord cell) async {
    final board = find.byKey(GamePageKeys.board);
    final view = _tester.widget<_Board>(board);
    final geometry = BoardGeometry.fit(
      view.layout,
      view.board.cells,
      _tester.getSize(board),
      verticalScale: view.verticalScale,
    );
    await _tester.tapAt(
      _tester.getTopLeft(board) + geometry.centerOf(_codec.encode(cell)),
    );
  }

  /// The player taps [cell] and watches the cascade play to its end
  /// (RN-HS-45): every board the screen draws on the way is kept.
  Future<void> whenThePlayerTapsAndWatchesTheCascade(HexCoord cell) async {
    _drawn
      ..clear()
      ..add(_board);
    await _tapAt(cell);
    await _watchTheBoard();
  }

  /// The player taps [first] and, while its cascade still plays, taps
  /// [second] (ARQ-02 §6).
  Future<void> whenThePlayerTapsAgainDuringTheCascade(
    HexCoord first,
    HexCoord second,
  ) async {
    await _tapAt(first);
    await _tester.pump(_aFrame);
    await _tapAt(second);
    await _tester.pumpAndSettle();
  }

  /// The player taps [cell] and advances the animation clock by [elapsed].
  Future<void> whenThePlayerTapsAndAdvances(
    HexCoord cell,
    Duration elapsed,
  ) async {
    await _tapAt(cell);
    await _tester.pump();
    await _tester.pump(elapsed);
  }

  /// The player taps [cell] and looks at the screen while its cascade still
  /// plays (D-194).
  Future<void> whenThePlayerTapsAndTheCascadeStillPlays(HexCoord cell) async {
    await _tapAt(cell);
    await _tester.pump();
    await _tester.pump(_aFrame);
  }

  /// While the cascade played, the board showed [frames] in this order: each
  /// one says what some cells held (`null` for an empty cell), and boards
  /// that change none of them are not counted.
  void thenTheBoardShowedInOrder(List<Map<HexCoord, ColorStack?>> frames) {
    final cells = frames.first.keys;
    final expected = [
      for (final frame in frames)
        {
          for (final cell in cells)
            cell: switch (frame[cell]) {
              final stack? => _stackVisual(stack),
              null => null,
            },
        },
    ];
    final shown = <Map<HexCoord, SortStackVisual?>>[];
    for (final board in _drawn) {
      final frame = {
        for (final cell in cells) cell: board.cell(_codec.encode(cell)),
      };
      if (shown.isEmpty || !_sameFrame(shown.last, frame)) shown.add(frame);
    }
    expect(shown, expected);
  }

  /// [cell] of the board is empty.
  void thenTheCellIsEmpty(HexCoord cell) {
    expect(_board.cell(_codec.encode(cell)), isNull);
  }

  /// The tray offers [stack] (RN-HS-20).
  void thenTheTrayOffers(ColorStack stack) {
    expect(
      _tester.widget<_Tray>(find.byKey(SortKeys.tray)).content,
      _stackVisual(stack),
    );
  }

  /// The goals chip reads [text] (RN-HS-52).
  void thenTheGoalsRead(String text) {
    expect(_tester.widget<Text>(find.byKey(SortKeys.goals)).data, text);
  }

  /// The score marker reads [score] (RN-HS-60).
  void thenTheScoreReads(int score) {
    expect(_tester.widget<Text>(find.byKey(GamePageKeys.score)).data, '$score');
  }

  /// The moves marker reads [moves]: the stacks placed (RN-HS-61, DIS-09).
  void thenTheMovesRead(int moves) {
    expect(_tester.widget<Text>(find.byKey(GamePageKeys.moves)).data, '$moves');
  }

  /// The screen says that the level is cleared, in place of the tray
  /// (HS-05).
  void thenTheLevelIsCleared() {
    final notice = find.byKey(GamePageKeys.victory);
    expect(notice, findsOneWidget);
    final texts = AppLocalizations.of(_tester.element(notice));
    expect(
      find.descendant(of: notice, matching: find.text(texts.levelClearedTitle)),
      findsOneWidget,
    );
    expect(find.byKey(SortKeys.tray), findsNothing);
  }

  /// The victory sheet shows [text] (PRG-01).
  void thenTheVictoryShows(String text) {
    expect(
      find.descendant(
        of: find.byKey(GamePageKeys.victory),
        matching: find.text(text),
      ),
      findsOneWidget,
    );
  }

  /// The victory sheet shows the moves and the score of the game, each
  /// under its label, as the markers read them (RN-HS-61, DIS-09).
  void thenTheVictoryShowsTheMovesAndTheScoreOfTheGame() {
    final texts = AppLocalizations.of(
      _tester.element(find.byKey(GamePageKeys.victory)),
    );
    for (final (label, marker) in [
      (texts.movesLabel, GamePageKeys.moves),
      (texts.scoreLabel, GamePageKeys.score),
    ]) {
      thenTheVictoryShows(label);
      thenTheVictoryShows(_tester.widget<Text>(find.byKey(marker)).data!);
    }
  }

  /// The victory sheet offers the buttons [actions], in this order.
  void thenTheVictoryOffers(List<String> actions) {
    expect([
      for (final button in _tester.widgetList<HexaPillButton>(
        find.descendant(
          of: find.byKey(GamePageKeys.victory),
          matching: find.byType(HexaPillButton),
        ),
      ))
        button.text,
    ], actions);
  }

  /// No victory is shown: the game goes on.
  void thenNoVictoryIsShown() {
    expect(find.byKey(GamePageKeys.victory), findsNothing);
    expect(find.byKey(SortKeys.tray), findsOneWidget);
  }

  /// The level selection is on the display, with no game over it.
  void thenTheLevelSelectionIsShown() {
    expect(find.byKey(LevelSelectKeys.path), findsOneWidget);
    expect(find.byKey(GamePageKeys.board), findsNothing);
  }

  /// The level selection shows [levelId] as completed (RN-COM-74).
  void thenTheLevelIsListedAsCompleted(String levelId) =>
      thenTheLevelIsShownAs(levelId, HexaLevelBubbleState.done);

  /// The level selection shows the bubble of the level [levelId] as
  /// [state] (RN-COM-73, RN-HS-70).
  void thenTheLevelIsShownAs(String levelId, HexaLevelBubbleState state) {
    expect(
      _tester
          .widget<HexaLevelBubble>(find.byKey(LevelSelectKeys.level(levelId)))
          .state,
      state,
    );
  }

  /// The home screen is on the display, alone (D-149).
  void thenTheHomeIsShown() {
    expect(find.byKey(HomeKeys.title), findsOneWidget);
    expect(find.byKey(LevelSelectKeys.path), findsNothing);
    expect(find.byKey(GamePageKeys.board), findsNothing);
  }

  /// The defeat sheet says that the game is over, and the tray is gone
  /// (HS-05, PRG-02).
  void thenTheGameIsOver() {
    expect(find.byKey(GamePageKeys.gameOver), findsOneWidget);
    expect(find.byKey(SortKeys.tray), findsNothing);
  }

  /// The screen does not say yet how the game ended: the tray is still there
  /// (D-194).
  void thenTheEndIsNotShownYet() {
    expect(find.byKey(GamePageKeys.victory), findsNothing);
    expect(find.byKey(GamePageKeys.gameOver), findsNothing);
    expect(find.byKey(SortKeys.tray), findsOneWidget);
  }

  /// The board uses the inclined 2.5D vertical foreshortening (T-27).
  void thenTheBoardIsInclined() {
    final view = _tester.widget<_Board>(find.byKey(GamePageKeys.board));
    expect(view.verticalScale, AppSizes.sortVerticalScale);
  }

  /// An animated overlay painter is currently active on the board.
  void thenAnOverlayAnimationIsActive() {
    final view = _tester.widget<_Board>(find.byKey(GamePageKeys.board));
    expect(view.overlayPainter, isNotNull);
  }

  /// No animated overlay painter is active on the board.
  void thenNoOverlayAnimationIsActive() {
    final view = _tester.widget<_Board>(find.byKey(GamePageKeys.board));
    expect(view.overlayPainter, isNull);
  }

  /// The board takes no taps on its cells: the screen cut them off, not
  /// only the engine (HS-05, D-194).
  void thenTheBoardIgnoresTaps() {
    expect(
      _tester.widget<_Board>(find.byKey(GamePageKeys.board)).onCellTap,
      isNull,
    );
  }

  /// The board has [count] cells in all.
  void thenTheBoardHasCells(int count) {
    expect(_board.cells, hasLength(count));
  }

  /// [count] cells of the board are empty.
  void thenTheNumberOfEmptyCellsIs(int count) {
    expect(_board.cells.where((c) => _board.cell(c) == null), hasLength(count));
  }

  /// The board shows [stack] on [cell].
  void thenTheCellHolds(HexCoord cell, ColorStack stack) {
    expect(_board.cell(_codec.encode(cell)), _stackVisual(stack));
  }

  /// The tray offers one stack, every tile of a color of [palette]
  /// (RN-HS-20, 21).
  void thenTheTrayOffersAStackOf(List<TileColor> palette) {
    final stack = _tester.widget<_Tray>(find.byKey(SortKeys.tray)).content;
    final names = {for (final color in palette) color.name};
    expect(stack.tiles, isNotEmpty);
    expect(stack.tiles.map((t) => t.name), everyElement(isIn(names)));
  }

  /// The screen shows [text].
  void thenItShows(String text) {
    expect(find.text(text), findsOneWidget);
  }

  void thenItDoesNotShow(String text) => expect(find.text(text), findsNothing);

  /// The game did not start and the screen says why, with no board.
  void thenTheGameDidNotStart() {
    expect(find.byKey(GamePageKeys.notStarted), findsOneWidget);
    expect(find.byKey(GamePageKeys.board), findsNothing);
  }

  /// Pumps one short frame at a time until the screen stops drawing, and
  /// keeps every board it draws.
  Future<void> _watchTheBoard() async {
    var frames = 0;
    do {
      await _tester.pump(_aFrame);
      _drawn.add(_board);
    } while (_tester.binding.hasScheduledFrame && ++frames < _maxFrames);
  }

  static bool _sameFrame(
    Map<HexCoord, SortStackVisual?> one,
    Map<HexCoord, SortStackVisual?> other,
  ) => one.keys.every((cell) => one[cell] == other[cell]);

  /// Shorter than any step of an animation, so the driver sees each one.
  static final _aFrame = AppMotion.tileInterval ~/ 4;

  /// More than any cascade needs, so a screen that never stops drawing
  /// fails the test instead of hanging it.
  static const _maxFrames = 2000;

  BoardSurface<String, SortStackVisual> get _board =>
      _tester.widget<_Board>(find.byKey(GamePageKeys.board)).board;

  /// The Hexa Sort levels the app ships on hexagons, read before the screen
  /// opens: reading the asset bundle is real work, which the test's fake
  /// clock would never finish. A bundle of its own, since `rootBundle`
  /// keeps what an earlier test read under its own fake clock.
  static const _game = GameKey(HexaSortModule.id, defaultTopology);

  /// Starts the app's dependencies with the shipped levels, the ones
  /// downloaded later and the levels completed before.
  Future<GetIt> _startTheApp() async {
    return (await _tester.runAsync(() async {
      final shipped = await readBundledLevels(
        PlatformAssetBundle(),
        LevelMapperMother.ofTheApp(),
        _game,
      );
      final levels = FakeLevelRepository(bundled: shipped);
      final getIt = await _appDependencies(levels);
      levels.download([
        for (final json in _downloadedLater)
          LevelMapperMother.ofTheApp().fromJson(json),
      ]);
      if (_completedBefore > 0 || _bestBefore.isNotEmpty) {
        final inOrder = [...shipped]
          ..sort((a, b) => a.order.compareTo(b.order));
        await getIt<IProgressRepository>().save(
          ProfileId.guest,
          _game,
          ProgressMother.levels({
            for (final level in inOrder.take(_completedBefore))
              level.id: ProgressMother.attempt(),
            ..._bestBefore,
          }),
        );
      }
      return getIt;
    }))!;
  }

  Future<void> _tap(Key key) async {
    await _tester.ensureVisible(find.byKey(key));
    await _tester.pump();
    await _tester.tap(find.byKey(key));
    await _settleWithTheDevice();
  }

  /// Lets the database in memory answer and the screen animate, a few
  /// frames at a time: the database runs outside the test's fake clock.
  Future<void> _settleWithTheDevice() async {
    for (var i = 0; i < 12; i++) {
      await _tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await _tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// The dependencies of the app, as `main` registers them, with [levels].
  Future<GetIt> _appDependencies(ILevelRepository levels) async {
    final getIt = GetIt.asNewInstance();
    addTearDown(getIt.reset);
    // The settings are not what these tests look at: the preferences of the
    // plugin, in memory.
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await registerDependencies(
      getIt,
      // Its own cache: a read started by an earlier test would never end.
      PlatformAssetBundle(),
      newSeed: () => 1,
      databaseExecutor: NativeDatabase.memory(),
      logger: FakeLogger(),
      levels: levels,
      // The retries of a failed download wait on a fake clock (D-162).
      delay: FakeDelay(FakeClock()),
    );
    return getIt;
  }
}

final class _ArmableFailingLevelRepository implements ILevelRepository {
  _ArmableFailingLevelRepository(this._inner);

  final ILevelRepository _inner;
  int? _remainingBundled;
  int? _remainingDownloaded;

  void failAfterReads(int reads) {
    _remainingBundled = reads;
    _remainingDownloaded = reads;
  }

  @override
  Future<List<LevelDefinition>> bundled(GameKey game) {
    final remaining = _remainingBundled;
    if (remaining != null) {
      if (remaining <= 0) throw const PersistenceException();
      _remainingBundled = remaining - 1;
    }
    return _inner.bundled(game);
  }

  @override
  Future<List<LevelDefinition>> downloaded(GameKey game) {
    final remaining = _remainingDownloaded;
    if (remaining != null) {
      if (remaining <= 0) throw const PersistenceException();
      _remainingDownloaded = remaining - 1;
    }
    return _inner.downloaded(game);
  }

  @override
  Future<String?> cursor(GameKey game) => _inner.cursor(game);

  @override
  Future<void> store(
    GameKey game,
    List<LevelDefinition> levels, {
    required String cursor,
  }) => _inner.store(game, levels, cursor: cursor);
}
