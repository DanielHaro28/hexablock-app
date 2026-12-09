import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexablock_app/config/dependencies.dart';
import 'package:hexablock_app/config/hexa_fit_module.dart';
import 'package:hexablock_app/frameworks/ui/board/board_view.dart';
import 'package:hexablock_app/frameworks/ui/board/shape_view.dart';
import 'package:hexablock_app/frameworks/ui/game/game_page_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexa_fit/fit_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:hexablock_app/frameworks/ui/navigation/app_navigator.dart';
import 'package:hexablock_app/frameworks/ui/screens/home/home_keys.dart';
import 'package:hexablock_app/frameworks/ui/screens/levels/level_select_keys.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Hexa Fit as the player opens it (D-176, ESTRATEGIA-PRUEBAS §5.1): the app
/// wired as `main` does, with the levels it ships, from its card on the home
/// screen.
///
/// `given…` set the device and the progress up, a single `when…` opens the
/// level selection or a level, and `then…` check what the screen shows,
/// found by its keys. The board and the tray are painted on a canvas, so
/// what they show is what the screen asks them to paint.
final class HexaFitScreenDriver {
  /// A driver of the app on the screen of [_tester].
  HexaFitScreenDriver(this._tester);

  final WidgetTester _tester;

  static const _game = GameKey(HexaFitModule.id, defaultTopology);

  Locale _locale = const Locale('es');
  Size _size = const Size(390, 844);
  List<int> _stars = const [];
  late final GetIt _getIt;

  /// The device is set to the language [code].
  HexaFitScreenDriver givenTheDeviceLanguageIs(String code) {
    _locale = Locale(code);
    return this;
  }

  /// The screen is [size] dp.
  HexaFitScreenDriver givenAScreenOf(Size size) {
    _size = size;
    return this;
  }

  /// The player completed the first levels with [stars], one value each.
  HexaFitScreenDriver givenTheFirstLevelsWereWonWith(List<int> stars) {
    _stars = stars;
    return this;
  }

  /// The player opens Hexa Fit from the home screen.
  Future<void> whenThePlayerOpensHexaFit() => _open();

  /// The player opens Hexa Fit and plays the level the selection offers.
  Future<void> whenThePlayerPlaysTheLevelOffered() async {
    await _open();
    await _tap(LevelSelectKeys.play);
  }

  /// The chips of the level selection say [texts].
  void thenTheSelectionChipsSay(List<String> texts) {
    expect([
      _textIn(LevelSelectKeys.progress),
      _textIn(LevelSelectKeys.gameChip),
    ], texts);
  }

  /// The game is titled [title].
  void thenTheTitleIs(String title) {
    expect(find.text(title), findsOneWidget);
  }

  /// The chips of the time, the moves and the two stars say [texts].
  void thenTheFiguresSay(List<String> texts) {
    expect([
      for (final key in [
        FitKeys.time,
        FitKeys.moves,
        FitKeys.starMoves,
        FitKeys.starTime,
      ])
        _textIn(key),
    ], texts);
  }

  /// The board is a figure of [cells] empty cells (RN-HF-20).
  void thenTheFigureIsEmptyWith(int cells) {
    final view = _tester.widget<BoardView<HexCoord, PieceId>>(
      find.byKey(GamePageKeys.board),
    );
    expect(view.board.cells, hasLength(cells));
    expect(view.board.contents, isEmpty);
  }

  /// The tray shows [pieces] pieces, every one of the level (DIS-14).
  void thenTheTrayShows(int pieces) {
    expect(
      find.descendant(
        of: find.byKey(FitKeys.tray),
        matching: find.byType(ShapeView<HexCoord, PieceId>),
        skipOffstage: false,
      ),
      findsNWidgets(pieces),
    );
  }

  /// There is no score, no record and no undo (DIS-02, RN-COM-60).
  void thenThereIsNoScoreNorUndo() {
    expect(find.byKey(GamePageKeys.score), findsNothing);
    expect(find.byKey(GamePageKeys.record), findsNothing);
    expect(find.byKey(GamePageKeys.undo), findsNothing);
  }

  /// Nothing overflows.
  void thenNothingOverflows() {
    expect(_tester.takeException(), isNull);
    expect(find.byKey(GamePageKeys.board), findsOneWidget);
  }

  String? _textIn(Key key) => _tester
      .widget<Text>(
        find.descendant(
          of: find.byKey(key),
          matching: find.byWidgetPredicate((widget) => widget is Text),
          matchRoot: true,
        ),
      )
      .data;

  Future<void> _tap(Key key) async {
    await _tester.ensureVisible(find.byKey(key));
    await _tester.pump();
    await _tester.tap(find.byKey(key));
    await _settle();
  }

  Future<void> _open() async {
    _getIt = GetIt.asNewInstance();
    addTearDown(_getIt.reset);
    // The bundle keeps what an earlier test was still reading.
    rootBundle.clear();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await _tester.runAsync(() async {
      await registerDependencies(
        _getIt,
        rootBundle,
        newSeed: () => 1,
        databaseExecutor: NativeDatabase.memory(),
        logger: FakeLogger(),
        baseUrl: '',
        delay: FakeDelay(FakeClock()),
      );
      if (_stars.isNotEmpty) {
        final levels = await _getIt<ILevelRepository>().bundled(_game);
        await _getIt<IProgressRepository>().save(
          ProfileId.guest,
          _game,
          ProgressMother.levels({
            for (final (index, stars) in _stars.indexed)
              levels[index].id: ProgressMother.attempt(stars: stars),
          }),
        );
      }
    });
    _tester.platformDispatcher.localesTestValue = [_locale];
    addTearDown(_tester.platformDispatcher.clearLocalesTestValue);
    _tester.view
      ..physicalSize = _size
      ..devicePixelRatio = 1;
    addTearDown(_tester.view.reset);
    await _tester.pumpWidget(HexaBlockApp(home: _getIt<AppNavigator>().home));
    await _settle();
    await _tap(HomeKeys.card(HexaFitModule.id));
  }

  /// Lets the real database answer and the screen animate, a few frames at
  /// a time: the in-memory database runs outside the test's fake clock.
  Future<void> _settle() async {
    for (var i = 0; i < 12; i++) {
      await _tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await _tester.pump(const Duration(milliseconds: 50));
    }
  }
}
