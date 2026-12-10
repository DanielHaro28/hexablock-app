import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/leaderboard/leaderboard_cubit.dart';
import 'package:hexablock_app/config/game_catalog.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:hexablock_app/frameworks/ui/screens/leaderboard/leaderboard_keys.dart';
import 'package:hexablock_app/frameworks/ui/screens/leaderboard/leaderboard_screen.dart';
import 'package:material_ui/material_ui.dart';

/// The leaderboard screen as the player sees and touches it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1; NAV-07): the real presenter, use case and cache
/// proxy over an API in memory, on the base size of the design, 390 by 844.
///
/// `given…` says who plays and what the API answers, and returns this driver
/// so the calls chain; `when…` opens the screen or does what the player
/// does; `then…` checks what the player sees. The device is in Spanish and
/// the player is signed in unless a `given…` says otherwise.
final class LeaderboardScreenDriver {
  /// A driver of the leaderboard on the display of [_tester].
  LeaderboardScreenDriver(this._tester) {
    _tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(_tester.view.reset);
    addTearDown(_tester.platformDispatcher.clearLocalesTestValue);
    givenTheDeviceLanguageIs('es');
  }

  static const _lines = 'hexa-lines';
  static const _shape = 'hex';

  final WidgetTester _tester;
  final _api = _Rankings();
  final _cache = FakeLeaderboardCache();
  bool _signedIn = true;
  int _signIns = 0;
  bool _changesOnSignIn = false;
  int _backs = 0;

  /// The device is set to the language [code].
  LeaderboardScreenDriver givenTheDeviceLanguageIs(String code) {
    _tester.platformDispatcher.localesTestValue = [Locale(code)];
    return this;
  }

  /// Nobody is signed in (RN-COM-107).
  LeaderboardScreenDriver givenAGuest() {
    _signedIn = false;
    _api.withMe = false;
    return this;
  }

  /// The ranking is not about the player: they have no result yet.
  LeaderboardScreenDriver givenThePlayerHasNoResult() {
    _api.withMe = false;
    return this;
  }

  /// Nobody is on any ranking.
  LeaderboardScreenDriver givenTheRankingIsEmpty() {
    _api.empty = true;
    return this;
  }

  /// The API never answers.
  LeaderboardScreenDriver givenTheRankingNeverArrives() {
    _api.never = true;
    return this;
  }

  /// The API cannot be reached.
  LeaderboardScreenDriver givenThereIsNoConnection() {
    _api.offline = true;
    return this;
  }

  /// The API refuses more requests for now (429, D-183).
  LeaderboardScreenDriver givenTheApiHasTooManyRequests() {
    _api.tooMany = true;
    return this;
  }

  /// While the player signs in, the ranking becomes empty, so a screen that
  /// reads it again shows it.
  LeaderboardScreenDriver givenTheRankingChangesWhileTheySignIn() {
    _changesOnSignIn = true;
    return this;
  }

  /// The device downloaded before the ranking the screen opens on.
  LeaderboardScreenDriver givenTheRankingWasDownloadedBefore() {
    final query = LeaderboardQuery(const GameKey(_lines, _shape));
    _cache.keep(query, _api.pageOf(query));
    return this;
  }

  /// The player opens the leaderboard.
  Future<void> whenTheScreenOpens() async {
    final logger = FakeLogger();
    final cubit = LeaderboardCubit(
      topologyId: _shape,
      initialGameId: _lines,
      gamesWithLevels: {
        for (final game in gameCatalog)
          if (game.byLevels) game.gameId,
      },
      getLeaderboard: LeaderboardCacheProxy(
        ExceptionAspect(
          GetLeaderboardUseCase(_api),
          logger,
          name: 'GetLeaderboard',
        ),
        _cache,
      ),
      loadLevels: ExceptionAspect(
        LoadLevelsUseCase(
          // The same two levels for every game: the fake repository does
          // not tell games apart.
          FakeLevelRepository(
            bundled: [
              for (var order = 1; order <= 2; order++)
                LevelMother.level(
                  id: 'lvl-$order',
                  order: order,
                  shape: _shape,
                ),
            ],
          ),
          FakeProgressRepository(),
          FakeProfileRepository(),
        ),
        logger,
        name: 'LoadLevels',
      ),
    );
    addTearDown(cubit.close);
    unawaited(cubit.load());
    await _tester.pumpWidget(
      HexaBlockApp(
        home: BlocProvider.value(
          value: cubit,
          child: LeaderboardScreen(
            games: gameCatalog,
            shapeName: (texts) => texts.shapeHexagons,
            signedIn: _signedIn,
            onBack: () => _backs++,
            onSignIn: () async {
              _signIns++;
              if (_changesOnSignIn) _api.empty = true;
            },
          ),
        ),
      ),
    );
    await _tester.pumpAndSettle();
  }

  /// The player opens the leaderboard and chooses the game [gameId].
  Future<void> whenThePlayerChoosesTheGame(String gameId) async {
    await whenTheScreenOpens();
    await _tap(find.byKey(LeaderboardKeys.game(gameId)));
  }

  /// The player opens the leaderboard, chooses the game [gameId] and its
  /// level [number].
  Future<void> whenThePlayerChoosesTheLevel(String gameId, int number) async {
    await whenThePlayerChoosesTheGame(gameId);
    await _tap(find.byKey(ComponentKeys.chip('lvl-$number')));
  }

  /// The player opens the leaderboard without a connection, it comes back
  /// and they tap «Retry».
  Future<void> whenThePlayerRetriesOnceTheConnectionIsBack() async {
    _api.offline = true;
    await whenTheScreenOpens();
    _api.offline = false;
    await _tap(find.byKey(LeaderboardKeys.retry));
  }

  /// The player opens the leaderboard and taps «Sign in».
  Future<void> whenThePlayerSignsIn() async {
    await whenTheScreenOpens();
    await _tap(find.byKey(LeaderboardKeys.signIn));
  }

  /// The player opens the leaderboard and goes back.
  Future<void> whenThePlayerGoesBack() async {
    await whenTheScreenOpens();
    await _tap(find.byKey(ComponentKeys.topBarLeading));
  }

  /// The title of the screen is [title].
  void thenTheTitleIs(String title) {
    expect(
      _tester.widget<Text>(find.byKey(ComponentKeys.topBarTitle)).data,
      title,
    );
  }

  /// The position [rank] is [name] with [result].
  void thenThePositionShows(int rank, String name, String result) {
    final position = find.byKey(LeaderboardKeys.position(rank));
    for (final text in ['$rank', name, result]) {
      expect(
        find.descendant(of: position, matching: find.text(text)),
        findsOneWidget,
        reason: 'position $rank does not show «$text»',
      );
    }
  }

  /// The player's own row says [name], [rank] and [result] (RN-COM-106).
  void thenTheOwnRowShows(String name, int rank, String result) {
    final row = find.byKey(LeaderboardKeys.me);
    for (final text in ['$rank', name, result]) {
      expect(
        find.descendant(of: row, matching: find.text(text)),
        findsOneWidget,
        reason: 'the own row does not show «$text»',
      );
    }
  }

  /// There is no row of the player's own.
  void thenThereIsNoOwnRow() {
    expect(find.byKey(LeaderboardKeys.me), findsNothing);
  }

  /// The level selector offers [labels], in this order from the left.
  void thenTheLevelSelectorOffers(List<String> labels) {
    final selector = find.byKey(LeaderboardKeys.levels);
    final lefts = [
      for (final label in labels)
        _tester
            .getTopLeft(
              find.descendant(of: selector, matching: find.text(label)),
            )
            .dx,
    ];
    expect(lefts, [...lefts]..sort());
  }

  /// There is no level selector.
  void thenThereIsNoLevelSelector() {
    expect(find.byKey(LeaderboardKeys.levels), findsNothing);
  }

  /// The screen shows that the ranking is loading, and no position.
  void thenItIsLoading() {
    expect(find.byKey(LeaderboardKeys.loading), findsOneWidget);
    expect(find.byKey(LeaderboardKeys.position(1)), findsNothing);
  }

  /// The screen warns that the ranking shown is the last one downloaded.
  void thenItWarnsThereIsNoConnection(String text) {
    expect(
      find.descendant(
        of: find.byKey(LeaderboardKeys.saved),
        matching: find.text(text),
      ),
      findsOneWidget,
    );
  }

  /// There is no warning about the connection.
  void thenThereIsNoWarning() {
    expect(find.byKey(LeaderboardKeys.saved), findsNothing);
  }

  /// Instead of a ranking the screen says [text] and offers to retry.
  void thenItSaysItCouldNotLoad(String text) {
    expect(find.text(text), findsOneWidget);
    expect(find.byKey(LeaderboardKeys.retry), findsOneWidget);
  }

  /// The screen says [text] instead of positions.
  void thenItSays(String text) {
    expect(find.text(text), findsOneWidget);
    expect(find.byKey(LeaderboardKeys.position(1)), findsNothing);
  }

  /// The screen invites the guest to sign in with [text].
  void thenItInvitesToSignIn(String text) {
    expect(
      find.descendant(
        of: find.byKey(LeaderboardKeys.invitation),
        matching: find.text(text),
      ),
      findsOneWidget,
    );
  }

  /// The screen does not invite to sign in.
  void thenItDoesNotInviteToSignIn() {
    expect(find.byKey(LeaderboardKeys.invitation), findsNothing);
  }

  /// The account screen was asked for once.
  void thenTheAccountScreenWasOpened() {
    expect(_signIns, 1);
  }

  /// The screen asked to go back once.
  void thenItWentBack() {
    expect(_backs, 1);
  }

  Future<void> _tap(Finder finder) async {
    await _tester.ensureVisible(finder);
    await _tester.pumpAndSettle();
    await _tester.tap(finder);
    await _tester.pumpAndSettle();
  }
}

/// An API with four players in each ranking, ordered the way the game asked
/// for is ordered (RN-COM-101 to 104), and the player in place 128.
final class _Rankings implements ILeaderboardGateway {
  bool offline = false;
  bool tooMany = false;
  bool never = false;
  bool empty = false;
  bool withMe = true;

  static const _names = ['luna_v', 'tomasito', 'abejorra', 'ana.r'];

  LeaderboardPage pageOf(LeaderboardQuery query) {
    final kind = switch ((query.game.gameId, query.levelId)) {
      ('hexa-fit', _?) => LeaderboardKind.levelByStars,
      ('hexa-sort', _?) => LeaderboardKind.levelByMoves,
      ('hexa-fit' || 'hexa-sort', null) => LeaderboardKind.completedLevels,
      _ => LeaderboardKind.highScore,
    };
    final stars = query.game.gameId == 'hexa-fit';
    LeaderboardEntry entry(int rank, String name) => switch (kind) {
      LeaderboardKind.highScore => LeaderboardEntry(
        rank: rank,
        displayName: name,
        score: rank == 128 ? 850 : 50000 - 1000 * rank,
      ),
      LeaderboardKind.levelByStars => LeaderboardEntry(
        rank: rank,
        displayName: name,
        stars: 3,
        time: Duration(seconds: 50 + rank),
        moves: 9,
      ),
      LeaderboardKind.levelByMoves => LeaderboardEntry(
        rank: rank,
        displayName: name,
        moves: 10 + rank,
        score: 2448,
      ),
      LeaderboardKind.completedLevels => LeaderboardEntry(
        rank: rank,
        displayName: name,
        completedLevels: rank == 128 ? 1 : 20 - rank,
        totalStars: stars ? 31 : null,
      ),
    };
    return LeaderboardPage(
      query: query,
      kind: kind,
      total: empty ? 0 : 200,
      entries: [
        if (!empty)
          for (var i = 0; i < _names.length; i++) entry(i + 1, _names[i]),
      ],
      me: withMe && !empty ? entry(128, 'Ana') : null,
    );
  }

  @override
  Future<LeaderboardPage> fetch(LeaderboardQuery query) async {
    if (never) return Completer<LeaderboardPage>().future;
    if (offline) throw const NetworkException();
    if (tooMany) {
      throw const NetworkException(retryAfter: Duration.zero);
    }
    return pageOf(query);
  }
}
