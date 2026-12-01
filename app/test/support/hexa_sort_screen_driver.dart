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
import 'package:hexablock_app/frameworks/persistence/asset_level_repository.dart';
import 'package:hexablock_app/frameworks/ui/board/board_view.dart';
import 'package:hexablock_app/frameworks/ui/board/shape_view.dart';
import 'package:hexablock_app/frameworks/ui/game/game_page_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexa_sort/sort_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';

typedef _Board = BoardView<HexCoord, ColorStack>;
typedef _Tray = ShapeView<HexCoord, ColorStack>;

/// The Hexa Sort screen as the player opens it (D-176, ESTRATEGIA-PRUEBAS
/// §5.1): the app wired as `main` does, with the levels it ships.
///
/// A test only says what happens: `given…` sets the device and the levels
/// up and returns this driver, a single `when…` opens a level, and `then…`
/// checks what the screen shows. The driver finds every part of the screen
/// by its key (`GamePageKeys`, `SortKeys`), and it is the only place that
/// knows how the board and the tray are drawn (Martin, cap. 28, p.
/// 251-252). The board and the tray are painted on a canvas, so what they
/// show is what the screen asks them to paint.
final class HexaSortScreenDriver {
  /// A driver of the screen of [_tester].
  HexaSortScreenDriver(this._tester);

  final WidgetTester _tester;

  /// How long to wait for the levels each time, and how many times.
  static const _wait = Duration(milliseconds: 20);
  static const _maxWaits = 250;
  final List<Map<String, Object?>> _downloadedLater = [];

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
  /// the level selection will (HS-01).
  Future<void> whenThePlayerOpensTheLevel(String levelId) async {
    // A bundle of its own: `rootBundle` caches what an earlier test read in
    // its own fake clock, which never completes here.
    final levels = _DownloadingLevels(
      AssetLevelRepository(PlatformAssetBundle()),
    );
    final getIt = await _tester.runAsync(() => _appDependencies(levels));
    levels.download([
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
    await _untilTheGameShows();
  }

  /// Waits until the screen shows the game or why it did not start: the
  /// levels are read from the asset bundle, real work outside the test's
  /// fake clock.
  Future<void> _untilTheGameShows() async {
    bool shown() =>
        find.byKey(GamePageKeys.board).evaluate().isNotEmpty ||
        find.byKey(GamePageKeys.notStarted).evaluate().isNotEmpty;
    for (var tries = 0; tries < _maxWaits && !shown(); tries++) {
      await _tester.runAsync(() => Future<void>.delayed(_wait));
      await _tester.pump();
    }
    await _tester.pumpAndSettle();
  }

  /// The goals chip reads [text] (RN-HS-52).
  void thenTheGoalsRead(String text) {
    expect(_tester.widget<Text>(find.byKey(SortKeys.goals)).data, text);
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

  Board<HexCoord, ColorStack> get _board =>
      _tester.widget<_Board>(find.byKey(GamePageKeys.board)).board;

  /// The dependencies of the app, as `main` registers them, with [levels].
  Future<GetIt> _appDependencies(ILevelRepository levels) async {
    final getIt = GetIt.asNewInstance();
    addTearDown(getIt.reset);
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

/// The levels the app ships, and the ones a test downloads once the app
/// started (D-188).
final class _DownloadingLevels implements ILevelRepository {
  _DownloadingLevels(this._shipped);

  final ILevelRepository _shipped;
  final List<LevelDefinition> _downloaded = [];

  void download(Iterable<LevelDefinition> levels) => _downloaded.addAll(levels);

  @override
  Future<List<LevelDefinition>> bundled(GameKey game) => _shipped.bundled(game);

  @override
  Future<List<LevelDefinition>> downloaded(GameKey game) async =>
      List.unmodifiable(_downloaded);
}
