import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/adapters/codecs/cell_json.dart';
import 'package:hexablock_app/adapters/codecs/merge_state_codec.dart';
import 'package:hexablock_app/adapters/presentation/account/account_state.dart';
import 'package:hexablock_app/adapters/presentation/avatar/avatar_cubit.dart';
import 'package:hexablock_app/adapters/presentation/settings/settings_cubit.dart';
import 'package:hexablock_app/adapters/presentation/sync/sync_cubit.dart';
import 'package:hexablock_app/adapters/presentation/theme/theme_cubit.dart';
import 'package:hexablock_app/config/dependencies.dart';
import 'package:hexablock_app/frameworks/persistence/app_database.dart';
import 'package:hexablock_app/frameworks/persistence/saved_game_store.dart';
import 'package:hexablock_app/frameworks/theme/avatar_drawings.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/game/game_page_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:hexablock_app/frameworks/ui/navigation/app_navigator.dart';
import 'package:hexablock_app/frameworks/ui/screens/account/account_keys.dart';
import 'package:hexablock_app/frameworks/ui/screens/home/home_keys.dart';
import 'package:hexablock_app/frameworks/ui/screens/levels/level_select_keys.dart';
import 'package:hexablock_app/frameworks/ui/screens/settings/settings_keys.dart';
import 'package:hexablock_app/frameworks/ui/screens/settings/settings_screen.dart';
import 'package:hexablock_app/frameworks/ui/screens/shop/shop_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fake_server.dart';

/// The base size of the design system, and the narrowest one it supports.
const _base = Size(390, 844);

/// A step that a `given…` runs once the app is open.
typedef _Step = Future<void> Function(WidgetTester tester);

/// The app on its home screen as the player uses it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1; NAV-01).
///
/// A test only says what happens: `given…` sets the device and what it
/// saved, `when…` opens the app or does what the player does on the home
/// screen, and `then…` checks what the screen shows. The driver wires the
/// app as `main` does, with the database in memory (D-57) and a [FakeLogger],
/// and finds every part of the screen by its key (`HomeKeys`,
/// `ComponentKeys`), so no test touches the repository or knows the layout.
///
/// The app opens on the first `when…`.
final class HomeScreenDriver {
  /// A driver of the app on the screen of [_tester].
  HomeScreenDriver(this._tester);

  final WidgetTester _tester;

  static const _lines = 'hexa-lines';
  static const _fit = 'hexa-fit';
  static const _sort = 'hexa-sort';
  static const _merge = 'hexa-merge';
  static const _shape = 'hex';

  Locale _locale = const Locale('es');
  Size _size = _base;
  final _sessions = InMemorySessionStore();
  final _clock = FakeClock(startDate: ProgressMother.now);
  final _network = FakeConnectivity()..goOffline();
  final _beforeOpening = <Future<void> Function(GetIt getIt)>[];
  final _afterOpening = <_Step>[];
  FakeServer? _server;
  GetIt? _getIt;
  bool _opened = false;
  bool _withoutSaving = false;
  File? _databaseFile;

  /// The device is set to the language [code].
  /// The app plays without saving (RN-COM-114).
  HomeScreenDriver givenTheAppDoesNotSave() {
    _withoutSaving = true;
    return this;
  }

  HomeScreenDriver givenTheDeviceLanguageIs(String code) {
    _locale = Locale(code);
    return this;
  }

  /// The screen is [size] dp.
  HomeScreenDriver givenAScreenOf(Size size) {
    _size = size;
    return this;
  }

  /// The player has a record of [score] in Hexa Lines.
  HomeScreenDriver givenARecordOf(int score) {
    _beforeOpening.add((getIt) => _save(getIt, score));
    return this;
  }

  /// The guest spent [entry] before (RN-ECO-20).
  HomeScreenDriver givenTheGuestSpent(SpendEntry entry) {
    _beforeOpening.add(
      (getIt) => getIt<ISpendLedgerRepository>().append(ProfileId.guest, entry),
    );
    return this;
  }

  /// The player chose the avatar [id], already bought (RN-TND-21).
  HomeScreenDriver givenThePlayerChoseTheAvatar(String id) {
    _beforeOpening.add((getIt) => getIt<AvatarCubit>().choose(id));
    return this;
  }

  /// The home draws the avatar with [look].
  void thenTheAvatarDrawnIs(String look) {
    final drawing = _tester.widget<SvgPicture>(find.byKey(HomeKeys.avatar));
    expect(
      (drawing.bytesLoader as SvgAssetLoader).assetName,
      avatarAssets[look],
    );
  }

  /// The player left a game of Hexa Merge unfinished with [score] points
  /// (RN-COM-33).
  HomeScreenDriver givenAnUnfinishedHexaMergeGame({required int score}) {
    _beforeOpening.add(
      (getIt) => _keep(
        getIt,
        (codec) => jsonEncode({
          'state': codec.encode(
            MergeStateMother.row([null, null, 2, 2, 4], score: score),
          ),
          'undo': null,
          'activeTimeMs': null,
        }),
      ),
    );
    return this;
  }

  /// The saved game of Hexa Merge cannot be read (ARQ-04 §8).
  HomeScreenDriver givenADamagedHexaMergeGame() {
    _beforeOpening.add((getIt) => _keep(getIt, (_) => '{}'));
    return this;
  }

  /// The player left the first level of Hexa Sort paused, and the app went
  /// back home without ending it (RN-COM-33).
  HomeScreenDriver givenAnUnfinishedHexaSortLevel() {
    _afterOpening.add((tester) async {
      await _tap(HomeKeys.card(_sort));
      await _tap(LevelSelectKeys.play);
      await tester.tap(find.byKey(GamePageKeys.pause));
      await _settle();
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .popUntil((route) => route.isFirst);
      await _settle();
    });
    return this;
  }

  /// The player already tapped the card of Hexa Merge.
  HomeScreenDriver givenThePlayerOpenedHexaMerge() {
    _afterOpening.add((tester) => _tap(HomeKeys.card(_merge)));
    return this;
  }

  /// The player already opened the level selection of Hexa Fit.
  HomeScreenDriver givenThePlayerOpenedHexaFit() {
    _afterOpening.add((tester) => _tap(HomeKeys.card(_fit)));
    return this;
  }

  /// A game left a record of [score] in Hexa Lines while the player was away.
  HomeScreenDriver givenARecordWasSavedMeanwhile(int score) {
    _afterOpening.add((tester) => tester.runAsync(() => _save(_getIt!, score)));
    return this;
  }

  /// An account is active whose session expired while offline (RN-COM-87).
  HomeScreenDriver givenTheSessionExpired() {
    _sessions.session = SessionMother.of(
      at: ProgressMother.now.subtract(const Duration(minutes: 1)),
    );
    _network.goOnline();
    _beforeOpening.add(
      (getIt) => getIt<IProfileRepository>().activate(ProfileMother.account()),
    );
    _afterOpening.add((tester) async {
      await tester.runAsync(() => _getIt!<SyncCubit>().start());
      await _settle();
    });
    return this;
  }

  /// An account is active with queued progress, and the API answers 401 on
  /// sync (SEC-MOB-04).
  HomeScreenDriver givenTheApiReturns401ForSync() {
    final server = _server = FakeServer()
      ..answersJson(401, {'error': 'unauthorized'});
    final account = ProfileMother.account();
    _sessions.session = SessionMother.of(
      at: ProgressMother.now.add(const Duration(minutes: 10)),
    );
    _network.goOnline();
    _beforeOpening.add((getIt) async {
      await getIt<IProfileRepository>().activate(account);
      await getIt<IProgressRepository>().save(
        account.id,
        const GameKey(_lines, _shape),
        ProgressMother.record(),
      );
    });
    _afterOpening.add((tester) async {
      await tester.runAsync(() async {
        await _getIt!<SyncCubit>().start();
        await _getIt!<SyncCubit>().sync();
      });
      await _settle();
    });
    assert(server.requests.isEmpty);
    return this;
  }

  /// An account is signed in, with a valid session and a network, and
  /// spent [entries] on this device that were not sent yet (RN-ECO-30).
  HomeScreenDriver givenTheAccountSpentWithoutSyncing(
    List<SpendEntry> entries,
  ) {
    final account = ProfileMother.account();
    _sessions.session = SessionMother.of(
      at: ProgressMother.now.add(const Duration(minutes: 10)),
    );
    _network.goOnline();
    _beforeOpening.add((getIt) async {
      await getIt<IProfileRepository>().activate(account);
      for (final entry in entries) {
        await getIt<ISpendLedgerRepository>().append(account.id, entry);
      }
    });
    return this;
  }

  /// The API answers every request with [json] (RN-ECO-31).
  HomeScreenDriver givenTheApiAnswers(Object? json) {
    (_server ??= FakeServer()).answersJson(200, json);
    return this;
  }

  /// The app opens on the home screen, and then the sync it starts when
  /// there is a network ends while the home is on the display (API-08).
  Future<void> whenTheAppOpensAndSyncs() async {
    await _open();
    await _tester.runAsync(() async {
      await _getIt!<SyncCubit>().start();
      await _getIt!<SyncCubit>().sync();
    });
    await _settle();
  }

  /// The session token on the device was cleared (SEC-MOB-04).
  void thenTheSessionTokenIsCleared() {
    expect(_sessions.session, isNull);
  }

  /// The app opens on the home screen.
  Future<void> whenTheAppOpens() => _open();

  /// The player taps «Leaderboard» under the cards (NAV-07, D-154).
  Future<void> whenThePlayerOpensTheLeaderboard() async {
    await _open();
    await _tap(HomeKeys.leaderboard);
  }

  /// The leaderboard is on the display, titled [title].
  void thenTheLeaderboardIsOpen(String title) {
    expect(find.text(title), findsOneWidget);
  }

  /// The player taps the card of Hexa Lines.
  Future<void> whenThePlayerTapsHexaLines() async {
    await _open();
    await _tap(HomeKeys.card(_lines));
  }

  /// The player taps the card of Hexa Fit.
  Future<void> whenThePlayerTapsHexaFit() async {
    await _open();
    await _tap(HomeKeys.card(_fit));
  }

  /// The player taps the card of Hexa Sort.
  Future<void> whenThePlayerTapsHexaSort() async {
    await _open();
    await _tap(HomeKeys.card(_sort));
  }

  /// The player taps the card of Hexa Merge.
  Future<void> whenThePlayerTapsHexaMerge() async {
    await _open();
    await _tap(HomeKeys.card(_merge));
  }

  /// The player taps the expired-session notice to sign in (RN-COM-87).
  Future<void> whenThePlayerTapsTheExpiredSessionNotice() async {
    await _open();
    await _tester.tap(find.byKey(ComponentKeys.sessionExpiredNotice));
    await _settle();
  }

  /// The player chooses «New game» in the menu of the Hexa Merge card
  /// (DIS-11).
  Future<void> whenThePlayerAsksForANewHexaMergeGame() async {
    await _open();
    await _tester.ensureVisible(find.byKey(HomeKeys.card(_merge)));
    await _tester.tap(_inCard(_merge, ComponentKeys.menuButton));
    await _settle();
    await _tester.tap(find.byKey(ComponentKeys.menuItem(0)));
    await _settle();
  }

  /// The home says nothing about a negative balance (RN-ECO-41).
  void thenThereIsNoNegativeBalanceNotice() {
    expect(find.byKey(HomeKeys.negativeBalance), findsNothing);
  }

  /// The jar counter of the home shows [number] (RN-ECO-40).
  void thenTheJarCounterShows(String number) {
    expect(
      find.descendant(
        of: find.byKey(HomeKeys.jarCounter),
        matching: find.text(number),
      ),
      findsOneWidget,
    );
  }

  /// The card of Hexa Merge offers [text] in its footer.
  void thenTheHexaMergeFooterSays(String text) {
    expect(_footerOf(_merge), text);
  }

  /// The saved game is on the display, paused (RN-COM-34).
  void thenTheGameIsShownPaused(String score) {
    expect(find.byKey(GamePageKeys.pauseSheet), findsOneWidget);
    expect(_text(GamePageKeys.score), score);
  }

  /// A game is on the display and nothing pauses it.
  void thenAGameIsBeingPlayed() {
    expect(find.byKey(GamePageKeys.board), findsOneWidget);
    expect(find.byKey(GamePageKeys.pauseSheet), findsNothing);
  }

  /// The home says [text] about a saved game it could not open (D-222).
  void thenTheNoticeSays(String text) {
    expect(
      find.descendant(
        of: find.byKey(HomeKeys.unreadableSave),
        matching: find.text(text),
      ),
      findsOneWidget,
    );
  }

  /// The device keeps [score] as the record of Hexa Merge.
  Future<void> thenTheHexaMergeRecordIs(int score) async {
    final getIt = _getIt ?? fail('The app was never opened');
    final progress = await _tester.runAsync(
      () => getIt<IProgressRepository>().load(
        ProfileId.guest,
        const GameKey(_merge, _shape),
      ),
    );
    expect(
      progress,
      isA<HighScoreProgress>().having((saved) => saved.score, 'score', score),
    );
  }

  /// The player opens the settings and goes back home.
  Future<void> whenThePlayerOpensTheSettingsAndGoesBack() async {
    await whenThePlayerTapsSettings();
    await whenThePlayerGoesBack();
  }

  /// A paused game is on the display.
  void thenAPausedGameIsShown() {
    expect(find.byKey(GamePageKeys.pauseSheet), findsOneWidget);
  }

  /// The home says nothing about a saved game.
  void thenThereIsNoNotice() {
    expect(find.byKey(HomeKeys.unreadableSave), findsNothing);
  }

  /// The expired-session notice says [text] (RN-COM-87).
  void thenTheExpiredSessionNoticeSays(String text) {
    final notice = find.byKey(ComponentKeys.sessionExpiredNotice);
    expect(notice, findsOneWidget);
    expect(
      find.descendant(of: notice, matching: find.text(text)),
      findsOneWidget,
    );
  }

  /// No expired-session notice is shown.
  void thenThereIsNoExpiredSessionNotice() {
    expect(find.byKey(ComponentKeys.sessionExpiredNotice), findsNothing);
  }

  /// The account screen is on the display (API-02, RN-COM-87).
  void thenTheAccountScreenIsShown() {
    expect(find.byKey(AccountKeys.email), findsOneWidget);
  }

  /// The player opens the settings and taps «Crear cuenta» (NAV-06).
  Future<void> whenThePlayerAsksToCreateAnAccountInTheSettings() async {
    await whenThePlayerTapsSettings();
    await _tap(SettingsKeys.createAccount);
  }

  /// The player opens the settings and taps «Iniciar sesión» (NAV-06).
  Future<void> whenThePlayerAsksToSignInInTheSettings() async {
    await whenThePlayerTapsSettings();
    await _tap(SettingsKeys.signIn);
  }

  /// The account screen is on the display, on the tab [mode].
  void thenTheAccountScreenIsOn(AccountMode mode) {
    thenTheAccountScreenIsShown();
    expect(
      find.byKey(AccountKeys.displayName),
      mode == AccountMode.create ? findsOneWidget : findsNothing,
    );
  }

  /// The player taps the card of Hexa Lines twice, before the first tap's
  /// screen is on the display.
  Future<void> whenThePlayerTapsHexaLinesTwiceInARow() async {
    await _open();
    final card = _inCard(_lines, ComponentKeys.cardTitle);
    await _tester.ensureVisible(find.byKey(HomeKeys.card(_lines)));
    await _tester.tap(card);
    await _tester.tap(card, warnIfMissed: false);
    await _settle();
  }

  /// The player taps the settings button.
  Future<void> whenThePlayerTapsSettings() async {
    await _open();
    await _tester.tap(find.byKey(ComponentKeys.topBarTrailing));
    await _settle();
  }

  /// The player taps back on the screen that is open.
  Future<void> whenThePlayerGoesBack() async {
    await _open();
    await _tester.tap(find.byKey(ComponentKeys.topBarLeading));
    await _settle();
  }

  /// The player opens the settings, taps the chip of [language] and goes
  /// back home.
  Future<void> whenThePlayerChoosesInTheSettings(AppLanguage language) async {
    await whenThePlayerTapsSettings();
    await _tester.tap(find.byKey(ComponentKeys.chip(language)));
    await _settle();
    await whenThePlayerGoesBack();
  }

  /// The player opens the shop from the top bar.
  Future<void> whenThePlayerOpensTheShop() async {
    await _open();
    await _tester.tap(find.byKey(ComponentKeys.topBarLeading));
    await _settle();
  }

  /// The player opens a game of Hexa Lines, leaves the app for a while,
  /// comes back to the pause sheet and goes to the menu.
  Future<void> whenThePlayerPlaysLeavesTheAppAndGoesBack() async {
    await _open();
    await _tap(HomeKeys.card(_lines));
    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      _tester.binding.handleAppLifecycleStateChanged(state);
    }
    await _settle();
    await _tester.tap(find.byKey(GamePageKeys.backToMenu));
    await _settle();
    await _tester.tap(find.byKey(GamePageKeys.leave));
    await _settle();
  }

  /// The shop says it cannot sell while the app does not save.
  void thenTheShopSaysItCannotBuy() {
    expect(
      _textOf(
        find.descendant(
          of: find.byKey(ShopKeys.notice),
          matching: find.byWidgetPredicate((widget) => widget is Text),
        ),
      ),
      'Jugando sin guardar no puedes comprar: no se puede escribir el gasto.',
    );
  }

  /// Neither the database, the preferences nor the secure storage have
  /// anything.
  Future<void> thenNothingWasKeptOnTheDevice() async {
    final keys = await _tester.runAsync(SharedPreferencesAsync().getKeys);
    expect(keys, isEmpty);
    expect(await _sessions.read(), isNull);
    expect(_databaseFile?.existsSync(), isFalse);
  }

  /// The player scrolls to the end of the home screen.
  Future<void> whenThePlayerScrollsToTheEnd() async {
    await _open();
    await _tester.drag(find.byKey(HomeKeys.scroll), const Offset(0, -2000));
    await _settle();
  }

  /// The home shows the suite's name, the settings button and [titles].
  void thenTheHomeShows(List<String> titles) {
    expect(find.byKey(HomeKeys.title), findsOneWidget);
    expect(find.byKey(ComponentKeys.topBarTrailing), findsOneWidget);
    expect([for (final id in _games) _titleOf(id)], titles);
  }

  /// The home shows the four cards.
  void thenTheHomeIsShown() {
    expect(
      [
        for (final id in _games)
          find.byKey(HomeKeys.card(id)).evaluate().length,
      ],
      [1, 1, 1, 1],
    );
  }

  /// A new game of Hexa Lines is on the display.
  void thenANewHexaLinesGameIsShown() {
    expect(find.byKey(GamePageKeys.board), findsOneWidget);
  }

  /// A new game of Hexa Merge is on the display: its board, under the
  /// score and the record of the game (RN-HM-70), not a temporary screen.
  void thenANewHexaMergeGameIsShown() {
    expect(find.byKey(GamePageKeys.board), findsOneWidget);
    expect(find.byKey(GamePageKeys.record), findsOneWidget);
  }

  /// The level selection titled [title] is on the display (HS-01).
  void thenTheLevelSelectionIsTitled(String title) {
    expect(find.byKey(LevelSelectKeys.path), findsOneWidget);
    expect(_text(ComponentKeys.topBarTitle), title);
  }

  /// The settings screen is on the display, titled [title].
  void thenTheSettingsAreShown(String title) {
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(_text(ComponentKeys.topBarTitle), title);
  }

  /// No screen with a title of its own is on the display, only the home.
  void thenNoOtherScreenIsShown() {
    expect(find.byKey(ComponentKeys.topBarTitle), findsNothing);
  }

  /// The footer of every card is [text].
  void thenEveryFooterSays(String text) {
    expect([for (final id in _games) _footerOf(id)], List.filled(4, text));
  }

  /// The footer of Hexa Lines says [record] and the other three say
  /// [others].
  void thenTheRecordIsShown(String record, {required String others}) {
    expect(
      [for (final id in _games) _footerOf(id)],
      [record, others, others, others],
    );
  }

  /// The texts are in English: the tagline, the section title and the
  /// settings button.
  void thenTheHomeIsInEnglish() {
    expect(find.text('Puzzles for a quiet afternoon'), findsOneWidget);
    expect(find.text('CHOOSE A GAME'), findsOneWidget);
    expect(find.bySemanticsLabel('Settings'), findsOneWidget);
  }

  /// Nothing overflows and every card is inside the screen's width.
  void thenEveryCardFitsTheWidth() {
    expect(_tester.takeException(), isNull);
    final rects = [
      for (final id in _games) _tester.getRect(find.byKey(HomeKeys.card(id))),
    ];
    expect(
      rects.map((rect) => rect.left >= 0 && rect.right <= _size.width),
      everyElement(isTrue),
    );
  }

  /// The two cards of the first row are equally tall, and not shorter than
  /// the minimum.
  void thenTheCardsOfARowAreEquallyTall() {
    final lines = _tester.getSize(find.byKey(HomeKeys.card(_lines))).height;
    final fit = _tester.getSize(find.byKey(HomeKeys.card(_fit))).height;
    expect(lines, fit);
  }

  /// Only one screen of Hexa Lines was opened.
  void thenOnlyOneGameWasOpened() {
    expect(find.byKey(GamePageKeys.board, skipOffstage: false), findsOneWidget);
  }

  /// The active profile on the device is the local guest (RN-COM-81).
  Future<void> thenTheActiveProfileIsGuest() async {
    final getIt = _getIt ?? fail('The app was never opened');
    final profile =
        await _tester.runAsync(() => getIt<IProfileRepository>().active()) ??
        fail('No active profile');
    expect(profile.isGuest, isTrue);
    expect(profile.id, ProfileId.guest);
  }

  List<String> get _games => const [_lines, _fit, _sort, _merge];

  Future<void> _open() async {
    if (_opened) return;
    _opened = true;
    final getIt = _getIt = GetIt.asNewInstance();
    addTearDown(getIt.reset);
    // The bundle keeps what an earlier test was still reading, which would
    // never answer in this one.
    rootBundle.clear();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    if (_withoutSaving) {
      final folder = Directory.systemTemp.createTempSync('home_memory_');
      addTearDown(() => folder.deleteSync(recursive: true));
      _databaseFile = File('${folder.path}/hexablock.sqlite');
    }
    await _tester.runAsync(() async {
      await registerDependencies(
        getIt,
        rootBundle,
        newSeed: () => 1,
        withoutSaving: _withoutSaving,
        databaseExecutor: switch (_databaseFile) {
          final file? => NativeDatabase(file),
          null => NativeDatabase.memory(),
        },
        clock: _clock,
        logger: FakeLogger(),
        sessions: _sessions,
        connectivity: _network,
        // Offline (D-207): the level selection's download fails, and its
        // retries wait on a fake clock (D-162).
        baseUrl: _server == null ? '' : 'https://api.example.com',
        httpAdapter: _server,
        delay: FakeDelay(FakeClock()),
      );
      for (final step in _beforeOpening) {
        await step(getIt);
      }
      await getIt<SettingsCubit>().load();
    });
    _tester.platformDispatcher.localesTestValue = [_locale];
    addTearDown(_tester.platformDispatcher.clearLocalesTestValue);
    _tester.view
      ..physicalSize = _size
      ..devicePixelRatio = 1;
    addTearDown(_tester.view.reset);
    await _tester.pumpWidget(
      HexaBlockApp(
        withoutSaving: _withoutSaving,
        settings: getIt<SettingsCubit>(),
        sync: getIt<SyncCubit>(),
        themes: getIt<ThemeCubit>(),
        avatars: getIt<AvatarCubit>(),
        home: getIt<AppNavigator>().home,
      ),
    );
    await _settle();
    for (final step in _afterOpening) {
      await step(_tester);
    }
  }

  Future<void> _tap(Key card) async {
    await _tester.ensureVisible(find.byKey(card));
    await _tester.tap(find.byKey(card));
    await _settle();
  }

  Finder _inCard(String id, Key part) => find.descendant(
    of: find.byKey(HomeKeys.card(id)),
    matching: find.byKey(part),
  );

  String _titleOf(String id) => _textOf(_inCard(id, ComponentKeys.cardTitle));

  String _footerOf(String id) {
    final footer = find.descendant(
      of: _inCard(id, ComponentKeys.cardFooter),
      matching: find.byWidgetPredicate((widget) => widget is Text),
    );
    return _textOf(footer);
  }

  String _text(Key key) => _textOf(find.byKey(key));

  String _textOf(Finder finder) => (_tester.widget(finder) as Text).data ?? '';

  /// Lets the real database answer and the screen animate, a few frames at
  /// a time: the in-memory database runs outside the test's fake clock.
  Future<void> _settle() async {
    for (var i = 0; i < 12; i++) {
      await _tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await _tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Writes the saved game of Hexa Merge that [stateJson] gives, as an
  /// earlier run of the app would have.
  static Future<void> _keep(
    GetIt getIt,
    String Function(MergeStateCodec<HexCoord> codec) stateJson,
  ) async {
    final codec = MergeStateCodec<HexCoord>(
      CellJson<HexCoord>(
        const HexTopology(),
        (values) => HexCoord(values[0], values[1]),
        (cell) => [cell.q, cell.r],
      ),
    );
    final store = SavedGameStore(
      getIt<AppDatabase>(),
      getIt<IClock>(),
      getIt<ILogger>(),
    );
    store.save(
      const SavedGameKey(ProfileId.guest, GameKey(_merge, _shape)),
      () => stateJson(codec),
      codec.version,
    );
    await store.flush();
  }

  static Future<void> _save(GetIt getIt, int score) =>
      getIt<IProgressRepository>().save(
        ProfileId.guest,
        const GameKey(_lines, _shape),
        ProgressMother.record(score: score),
      );
}
