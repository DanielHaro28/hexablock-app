import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexablock_app/adapters/mappers/level_mapper.dart';
import 'package:hexablock_app/config/dependencies.dart';
import 'package:hexablock_app/config/hexa_sort_module.dart';
import 'package:hexablock_app/frameworks/l10n/app_localizations.dart';
import 'package:hexablock_app/frameworks/persistence/asset_level_reader.dart';
import 'package:hexablock_app/frameworks/theme/app_motion.dart';
import 'package:hexablock_app/frameworks/ui/board/board_geometry.dart';
import 'package:hexablock_app/frameworks/ui/board/board_view.dart';
import 'package:hexablock_app/frameworks/ui/board/shape_view.dart';
import 'package:hexablock_app/frameworks/ui/game/game_page_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexa_sort/sort_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

typedef _Board = BoardView<HexCoord, ColorStack>;
typedef _Tray = ShapeView<HexCoord, ColorStack>;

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
final class HexaSortScreenDriver {
  /// A driver of the screen of [_tester].
  HexaSortScreenDriver(this._tester);

  final WidgetTester _tester;

  final List<Map<String, Object?>> _downloadedLater = [];

  /// The app the player opened, with its device (the database in memory).
  GetIt? _app;

  /// The boards drawn while the player watched (RN-HS-45).
  final List<Board<HexCoord, ColorStack>> _drawn = [];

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

  /// The app starts and the player opens the Hexa Sort level [levelId], as
  /// the level selection does (HS-01).
  Future<void> whenThePlayerOpensTheLevel(String levelId) async {
    final levels = await _tester.runAsync(_shippedLevels);
    final getIt = _app = await _tester.runAsync(
      () => _appDependencies(levels!),
    );
    levels!.download([
      for (final json in _downloadedLater) const LevelMapper().fromJson(json),
    ]);
    await _tester.pumpWidget(
      HexaBlockApp(
        home: openGame(
          getIt ?? fail('The app did not start'),
          HexaSortModule.id,
          levelId: levelId,
        ),
      ),
    );
    await _tester.pumpAndSettle();
  }

  /// The player already opened the Hexa Sort level [levelId] (HS-01).
  Future<HexaSortScreenDriver> givenTheLevelIsOpen(String levelId) async {
    await whenThePlayerOpensTheLevel(levelId);
    return this;
  }

  /// The player taps the center of [cell] on the board (HS-02), and the
  /// screen plays what follows to its end.
  Future<void> whenThePlayerTaps(HexCoord cell) async {
    await _tapAt(cell);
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
    );
    await _tester.tapAt(_tester.getTopLeft(board) + geometry.centerOf(cell));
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
    final shown = <Map<HexCoord, ColorStack?>>[];
    for (final board in _drawn) {
      final frame = {for (final cell in cells) cell: board.cell(cell)};
      if (shown.isEmpty || !_sameFrame(shown.last, frame)) shown.add(frame);
    }
    expect(shown, frames);
  }

  /// [cell] of the board is empty.
  void thenTheCellIsEmpty(HexCoord cell) {
    expect(_board.cell(cell), isNull);
  }

  /// The tray offers [stack] (RN-HS-20).
  void thenTheTrayOffers(ColorStack stack) {
    expect(_tester.widget<_Tray>(find.byKey(SortKeys.tray)).content, stack);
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

  /// The level selection shows [levelId] completed, and the level after it
  /// in [order], [next], available (RN-COM-73, RN-HS-70): the device kept
  /// the won level with the moves and the score on screen (RN-HS-71).
  Future<void> thenTheLevelSelectionShowsItCompletedAndOpens(
    String levelId, {
    required String next,
  }) async {
    final app = _app ?? fail('The app did not start');
    const game = GameKey(HexaSortModule.id, defaultTopology);
    final (progress, levels) = (await _tester.runAsync(
      () async => (
        await app<IProgressRepository>().load(ProfileId.guest, game),
        await LoadLevelsUseCase(
          app<ILevelRepository>(),
          app<IProgressRepository>(),
          app<IProfileRepository>(),
        ).execute(game),
      ),
    ))!;
    expect(
      progress,
      isA<LevelsProgress>().having(
        (saved) => saved.levels[levelId],
        levelId,
        isA<LevelAttempt>()
            .having((attempt) => '${attempt.moves}', 'moves', _movesOnScreen)
            .having((attempt) => '${attempt.score}', 'score', _scoreOnScreen),
      ),
    );
    final statuses = switch (levels) {
      Right(value: final summaries) => {
        for (final summary in summaries) summary.level.id: summary.status,
      },
      Left(value: final failure) => fail('The levels were not read: $failure'),
    };
    expect(statuses[levelId], LevelStatus.completed);
    expect(statuses[next], LevelStatus.available);
  }

  String? get _movesOnScreen =>
      _tester.widget<Text>(find.byKey(GamePageKeys.moves)).data;

  String? get _scoreOnScreen =>
      _tester.widget<Text>(find.byKey(GamePageKeys.score)).data;

  /// The screen says that the game is over, in place of the tray (HS-05,
  /// D-141).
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
    expect(_board.emptyCells, hasLength(count));
  }

  /// The board shows [stack] on [cell].
  void thenTheCellHolds(HexCoord cell, ColorStack stack) {
    expect(_board.cell(cell), stack);
  }

  /// The tray offers one stack, every tile of a color of [palette]
  /// (RN-HS-20, 21).
  void thenTheTrayOffersAStackOf(List<TileColor> palette) {
    final stack = _tester.widget<_Tray>(find.byKey(SortKeys.tray)).content;
    expect(stack.tiles, isNotEmpty);
    expect(stack.tiles, everyElement(isIn(palette)));
  }

  /// The screen shows [text].
  void thenItShows(String text) {
    expect(find.text(text), findsOneWidget);
  }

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
    Map<HexCoord, ColorStack?> one,
    Map<HexCoord, ColorStack?> other,
  ) => one.keys.every((cell) => one[cell] == other[cell]);

  /// Shorter than any step of an animation, so the driver sees each one.
  static final _aFrame = AppMotion.tileInterval ~/ 4;

  /// More than any cascade needs, so a screen that never stops drawing
  /// fails the test instead of hanging it.
  static const _maxFrames = 2000;

  Board<HexCoord, ColorStack> get _board =>
      _tester.widget<_Board>(find.byKey(GamePageKeys.board)).board;

  /// The Hexa Sort levels the app ships on hexagons, read before the screen
  /// opens: reading the asset bundle is real work, which the test's fake
  /// clock would never finish. A bundle of its own, since `rootBundle`
  /// keeps what an earlier test read under its own fake clock.
  static Future<FakeLevelRepository> _shippedLevels() async =>
      FakeLevelRepository(
        bundled: await AssetLevelReader(PlatformAssetBundle())
            .bundled(const GameKey(HexaSortModule.id, defaultTopology)),
      );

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
      rootBundle,
      newSeed: () => 1,
      databaseExecutor: NativeDatabase.memory(),
      logger: FakeLogger(),
      levels: levels,
    );
    return getIt;
  }
}
