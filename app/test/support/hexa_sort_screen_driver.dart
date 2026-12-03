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
/// level or taps a cell, and `then…`
/// checks what the screen shows. The driver finds every part of the screen
/// by its key (`GamePageKeys`, `SortKeys`), and it is the only place that
/// knows how the board and the tray are drawn (Martin, cap. 28, p.
/// 251-252). The board and the tray are painted on a canvas, so what they
/// show is what the screen asks them to paint.
final class HexaSortScreenDriver {
  /// A driver of the screen of [_tester].
  HexaSortScreenDriver(this._tester);

  final WidgetTester _tester;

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
    final levels = await _tester.runAsync(_shippedLevels);
    final getIt = await _tester.runAsync(() => _appDependencies(levels!));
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

  /// The player taps the center of [cell] on the board (HS-02).
  Future<void> whenThePlayerTaps(HexCoord cell) async {
    final board = find.byKey(GamePageKeys.board);
    final view = _tester.widget<_Board>(board);
    final geometry = BoardGeometry.fit(
      view.layout,
      view.board.cells,
      _tester.getSize(board),
    );
    await _tester.tapAt(_tester.getTopLeft(board) + geometry.centerOf(cell));
    await _tester.pumpAndSettle();
  }

  /// The tray offers [stack] (RN-HS-20).
  void thenTheTrayOffers(ColorStack stack) {
    expect(_tester.widget<_Tray>(find.byKey(SortKeys.tray)).content, stack);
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

  /// The Hexa Sort levels the app ships on hexagons, read before the screen
  /// opens: reading the asset bundle is real work, which the test's fake
  /// clock would never finish. A bundle of its own, since `rootBundle`
  /// keeps what an earlier test read under its own fake clock.
  static Future<FakeLevelRepository> _shippedLevels() async =>
      FakeLevelRepository(
        bundled: await AssetLevelRepository(PlatformAssetBundle())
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
