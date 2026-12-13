import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/config/dependencies.dart';
import 'package:hexablock_app/config/hexa_sort_module.dart';
import 'package:hexablock_app/frameworks/persistence/asset_level_reader.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_level_bubble.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_star_row.dart';
import 'package:hexablock_app/frameworks/ui/game/game_page_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexa_sort/sort_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:hexablock_app/frameworks/ui/navigation/app_navigator.dart';
import 'package:hexablock_app/frameworks/ui/screens/home/home_keys.dart';
import 'package:hexablock_app/frameworks/ui/screens/levels/level_select_keys.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fake_server.dart';
import 'level_mapper_mother.dart';

/// The base size of the design system.
const _base = Size(390, 844);

/// The level selection of Hexa Sort as the player uses it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1; HS-01): the app wired as `main` does, with the
/// levels it ships, opened from its card on the home screen.
///
/// A test only says what happens: `given…` sets the device, the levels and
/// the progress up, or does what the player already did; a single `when…`
/// does one thing more; and `then…` checks what the screen shows. The driver
/// finds every part of the screen by its key (`LevelSelectKeys`,
/// `GamePageKeys`), and the player's levels by their number.
///
/// The app is built without `API_BASE_URL`, so it plays offline (D-207),
/// unless a test says what the server publishes: then the API is a
/// [FakeServer], so no test opens a connection (LVL-01).
///
/// The app opens on the first `when…`.
final class LevelSelectScreenDriver {
  /// A driver of the app on the screen of [_tester].
  LevelSelectScreenDriver(this._tester);

  final WidgetTester _tester;

  static const _game = GameKey(HexaSortModule.id, defaultTopology);

  Locale _locale = const Locale('es');
  Size _size = _base;
  int _completed = 0;
  List<int> _stars = const [];
  bool _readingFails = false;
  final _steps = <Future<void> Function()>[];
  FakeServer? _server;

  late final FakeLevelRepository _levels;
  late final GetIt _getIt;
  late final List<LevelDefinition> _shipped;
  bool _opened = false;

  /// The device is set to the language [code].
  LevelSelectScreenDriver givenTheDeviceLanguageIs(String code) {
    _locale = Locale(code);
    return this;
  }

  /// The screen is [size] dp.
  LevelSelectScreenDriver givenAScreenOf(Size size) {
    _size = size;
    return this;
  }

  /// The player completed the first [count] levels.
  LevelSelectScreenDriver givenTheFirstLevelsAreCompleted(int count) {
    _completed = count;
    return this;
  }

  /// The best attempt of the first levels has [stars] stars, one value per
  /// level, as an attempt of a game with stars keeps them.
  LevelSelectScreenDriver givenTheFirstLevelsWereWonWith(List<int> stars) {
    _completed = stars.length;
    _stars = stars;
    return this;
  }

  /// The server publishes the levels [levels], as the contract writes them,
  /// since the last download (LVL-01, RN-COM-77).
  LevelSelectScreenDriver givenTheServerPublishes(
    List<Map<String, Object?>> levels,
  ) {
    _server = FakeServer()
      ..answersJson(200, {'levels': levels, 'nextCursor': 'c1'});
    return this;
  }

  /// The levels cannot be read from the device (RNF-35).
  LevelSelectScreenDriver givenTheLevelsCannotBeRead() {
    _readingFails = true;
    return this;
  }

  /// With the level selection open, the levels can be read again.
  LevelSelectScreenDriver givenTheLevelsCanBeReadAgain() {
    _steps.add(() async => _levels.fails = false);
    return this;
  }

  /// With the level selection open, the level [number] is withdrawn
  /// (LVL-02).
  LevelSelectScreenDriver givenTheLevelIsWithdrawn(int number) {
    _steps.add(() async => _levels.withdraw(_idOf(number)));
    return this;
  }

  /// The player already tapped the level [number].
  LevelSelectScreenDriver givenThePlayerTappedTheLevel(int number) {
    _steps.add(() => _tapLevel(number));
    return this;
  }

  /// The player already tapped the play button.
  LevelSelectScreenDriver givenThePlayerTappedPlay() {
    _steps.add(() => _tap(LevelSelectKeys.play));
    return this;
  }

  /// With the level open, its completion was saved, as #222 will do (D-195).
  LevelSelectScreenDriver givenTheLevelWasCompletedMeanwhile(int number) {
    _steps.add(() => _tester.runAsync(() => _save(number)));
    return this;
  }

  /// The player opens Hexa Sort from the home screen.
  Future<void> whenThePlayerOpensHexaSort() => _open();

  /// The player taps the level [number].
  Future<void> whenThePlayerTapsTheLevel(int number) async {
    await _open();
    await _tapLevel(number);
  }

  /// The player taps the play button.
  Future<void> whenThePlayerTapsPlay() async {
    await _open();
    await _tap(LevelSelectKeys.play);
  }

  /// The player taps the play button twice, before the first tap's screen is
  /// on the display.
  Future<void> whenThePlayerTapsPlayTwiceInARow() async {
    await _open();
    final play = find.byKey(LevelSelectKeys.play);
    await _tester.tap(play);
    await _tester.tap(play, warnIfMissed: false);
    await _settle();
  }

  /// The player taps the button that reads the levels again.
  Future<void> whenThePlayerRetries() async {
    await _open();
    await _tap(LevelSelectKeys.retry);
  }

  /// The player taps «Back to the levels» on a game that did not start.
  Future<void> whenThePlayerGoesBackToTheLevels() async {
    await _open();
    await _tap(GamePageKeys.backToLevels);
  }

  /// The game screen closes, as when the player goes back from a game that
  /// ended; Back on a game in progress pauses it instead (D-217).
  Future<void> whenThePlayerLeavesTheGame() async {
    await _open();
    _tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await _settle();
  }

  /// The player taps the back button of the top bar.
  Future<void> whenThePlayerGoesBackHome() async {
    await _open();
    await _tap(ComponentKeys.topBarLeading);
  }

  /// [time] goes by.
  Future<void> whenTimeGoesBy(Duration time) async {
    await _open();
    await _tester.pump(time);
    await _tester.pump();
  }

  /// The screen shows its levels in order as [states], the first one being
  /// the level 1, at the bottom.
  void thenTheLevelsAre(List<HexaLevelBubbleState> states) {
    final bubbles = [for (final level in _shipped) _bubble(level.id)];
    expect([for (final bubble in bubbles) bubble.state], states);
    expect(
      [for (final bubble in bubbles) bubble.level],
      [for (var number = 1; number <= states.length; number++) number],
    );
    final heights = [
      for (final level in _shipped)
        _tester.getCenter(find.byKey(LevelSelectKeys.level(level.id))).dy,
    ];
    expect(heights, [...heights]..sort((a, b) => b.compareTo(a)));
  }

  /// The screen lists the level [id], which the app does not ship, as the
  /// level [number] in the state [state].
  void thenTheLevelIsListedAs(
    String id, {
    required int number,
    required HexaLevelBubbleState state,
  }) {
    final bubble = _bubble(id);
    expect(bubble.level, number);
    expect(bubble.state, state);
  }

  /// The screen does not list the level [id], which the app does not ship.
  void thenTheLevelIsNotThere(String id) {
    expect(find.byKey(LevelSelectKeys.path), findsOneWidget);
    expect(find.byKey(LevelSelectKeys.level(id)), findsNothing);
  }

  /// The levels are not on the display.
  void thenNoLevelIsShown() {
    expect(find.byKey(LevelSelectKeys.path), findsNothing);
  }

  /// The level [number] is no longer in the list.
  void thenTheLevelIsNotListed(int number) {
    expect(find.byKey(LevelSelectKeys.path), findsOneWidget);
    expect(find.byKey(LevelSelectKeys.level(_idOf(number))), findsNothing);
  }

  /// Under the level [number] there are [earned] filled stars and the rest
  /// empty, below its bubble.
  void thenTheStarsUnder(int number, List<bool> earned) {
    final stars = find.byKey(LevelSelectKeys.stars(_idOf(number)));
    expect(_tester.widget<HexaStarRow>(stars).earned, earned);
    expect(
      _tester.getTopLeft(stars).dy,
      greaterThan(
        _tester
            .getBottomLeft(find.byKey(LevelSelectKeys.level(_idOf(number))))
            .dy,
      ),
    );
    expect(_tester.takeException(), isNull);
  }

  /// There are no stars under the level [number].
  void thenThereAreNoStarsUnder(int number) {
    expect(find.byKey(LevelSelectKeys.stars(_idOf(number))), findsNothing);
  }

  /// Only the level [number] is marked as the one to play.
  void thenTheLevelToPlayIs(int number) {
    expect(
      [
        for (final level in _shipped)
          if (_bubble(level.id).selected) level.order,
      ],
      [number],
    );
  }

  /// The whole level [number] is in view, without scrolling.
  void thenTheLevelIsInView(int number) {
    final path = _tester.getRect(find.byKey(LevelSelectKeys.path));
    final bubble = _tester.getRect(
      find.byKey(LevelSelectKeys.level(_idOf(number))),
    );
    expect(path.expandToInclude(bubble), path);
  }

  /// The chips say [texts], in order.
  void thenTheChipsSay(List<String> texts) {
    expect([
      _textIn(LevelSelectKeys.progress),
      _textIn(LevelSelectKeys.gameChip),
    ], texts);
  }

  /// The play button says [text].
  void thenThePlayButtonSays(String text) {
    expect(_textIn(LevelSelectKeys.play), text);
  }

  /// The notice of a locked level says [text].
  void thenTheNoticeSays(String text) {
    expect(_textIn(LevelSelectKeys.lockedNotice), text);
  }

  /// There is no notice of a locked level.
  void thenThereIsNoNotice() {
    expect(find.byKey(LevelSelectKeys.lockedNotice), findsNothing);
  }

  /// Abi celebrates above the last level.
  void thenAbiCelebrates() {
    expect(find.byKey(LevelSelectKeys.abi), findsOneWidget);
  }

  /// Abi does not celebrate yet.
  void thenAbiDoesNotCelebrate() {
    expect(find.byKey(LevelSelectKeys.abi), findsNothing);
  }

  /// The message says [text] instead of the levels.
  void thenTheMessageSays(String text) {
    expect(_textIn(LevelSelectKeys.message), text);
  }

  /// One game is on the display, and its goals read [goals] (RN-HS-72).
  void thenAGameIsOpenWithGoals(String goals) {
    expect(find.byKey(GamePageKeys.board, skipOffstage: false), findsOneWidget);
    expect(_tester.widget<Text>(find.byKey(SortKeys.goals)).data, goals);
  }

  /// The game did not start, and its button says [text] (D-197).
  void thenTheGameDidNotStartAndOffers(String text) {
    expect(find.byKey(GamePageKeys.notStarted), findsOneWidget);
    expect(_textIn(GamePageKeys.backToLevels), text);
  }

  /// The home screen is on the display.
  void thenTheHomeIsShown() {
    expect(find.byKey(HomeKeys.title), findsOneWidget);
  }

  /// A screen reader hears the level [number] as [label].
  void thenTheLevelIsReadAs(int number, String label) {
    expect(_bubble(_idOf(number)).label, label);
  }

  /// Nothing overflows, and every level is inside the screen's width.
  void thenEveryLevelFitsTheWidth() {
    expect(_tester.takeException(), isNull);
    expect(
      [
        for (final level in _shipped)
          _tester.getRect(find.byKey(LevelSelectKeys.level(level.id))),
      ],
      everyElement(
        predicate<Rect>(
          (rect) => rect.left >= 0 && rect.right <= _size.width,
          'is inside the width',
        ),
      ),
    );
  }

  String _idOf(int number) =>
      _shipped.firstWhere((level) => level.order == number).id;

  HexaLevelBubble _bubble(String id) =>
      _tester.widget(find.byKey(LevelSelectKeys.level(id)));

  String? _textIn(Key key) => _tester
      .widget<Text>(
        find.descendant(
          of: find.byKey(key),
          matching: find.byWidgetPredicate((widget) => widget is Text),
          matchRoot: true,
        ),
      )
      .data;

  Future<void> _tapLevel(int number) =>
      _tap(LevelSelectKeys.level(_idOf(number)));

  Future<void> _tap(Key key) async {
    await _tester.ensureVisible(find.byKey(key));
    await _tester.pump();
    await _tester.tap(find.byKey(key));
    await _settle();
  }

  Future<void> _open() async {
    if (_opened) return;
    _opened = true;
    _getIt = GetIt.asNewInstance();
    addTearDown(_getIt.reset);
    await _tester.runAsync(() async {
      // A bundle of its own, since `rootBundle` keeps what an earlier test
      // read under its own fake clock.
      _shipped = await AssetLevelReader(
        PlatformAssetBundle(),
        LevelMapperMother.ofTheApp(),
      ).bundled(_game);
      _levels = FakeLevelRepository(bundled: _shipped);
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      await registerDependencies(
        _getIt,
        rootBundle,
        newSeed: () => 1,
        databaseExecutor: NativeDatabase.memory(),
        logger: FakeLogger(),
        levels: _levels,
        baseUrl: _server == null ? '' : 'https://api.test',
        httpAdapter: _server,
        // The retries of a failed download wait on a fake clock (D-162).
        delay: FakeDelay(FakeClock()),
      );
      for (var number = 1; number <= _completed; number++) {
        await _save(number);
      }
    });
    _levels.fails = _readingFails;
    _tester.platformDispatcher.localesTestValue = [_locale];
    addTearDown(_tester.platformDispatcher.clearLocalesTestValue);
    _tester.view
      ..physicalSize = _size
      ..devicePixelRatio = 1;
    addTearDown(_tester.view.reset);
    await _tester.pumpWidget(HexaBlockApp(home: _getIt<AppNavigator>().home));
    await _settle();
    await _tap(HomeKeys.card(HexaSortModule.id));
    for (final step in _steps) {
      await step();
    }
  }

  /// Saves that the player completed the levels up to [number].
  Future<void> _save(int number) => _getIt<IProgressRepository>().save(
    ProfileId.guest,
    _game,
    ProgressMother.levels({
      for (final (index, level) in _shipped.take(number).indexed)
        level.id: ProgressMother.attempt(
          stars: index < _stars.length ? _stars[index] : null,
        ),
    }),
  );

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
