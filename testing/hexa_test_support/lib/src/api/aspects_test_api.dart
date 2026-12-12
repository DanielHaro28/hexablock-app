import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../application/fake_delay.dart';
import '../application/fake_logger.dart';
import '../application/fake_metrics.dart';
import '../application/fake_profile_repository.dart';
import '../application/fake_saved_game_repository.dart';
import '../application/in_memory_session_store.dart';
import '../engine/fake_cell.dart';
import '../engine/fake_clock.dart';
import '../engine/fake_coord.dart';
import '../engine/fake_rules.dart';
import '../engine/fake_variant_family.dart';

/// What a sign-in sends: the command of the use case of this API, with the
/// fields a log must never show (SEC-WEB-06).
typedef _SignIn = ({String email, String password});

typedef _ActiveGame =
    ActiveGameSession<FakeCoord, FakeCell, FakeMove, FakeState>;

typedef _TurnResult = GameTurnOutcome<FakeCoord, FakeState>;
typedef _MoveResult = MoveResult<FakeCoord, FakeState>;

/// A use case wrapped with its aspects, as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1): what it returns, what it logs, what it measures
/// whether it runs without a session and how it is retried (D-40, D-160,
/// D-161, D-162, D-173 to D-175, D-182 to D-184, RNF-10, RNF-31, SEC-MOB-05,
/// SEC-WEB-06).
///
/// A test only says what happens: `given…` chooses what the use case does
/// and which aspects it gets, and returns this API so the calls chain; a
/// single `when…` wraps it, and runs it or plays a move; and `then…` checks
/// what is visible from outside: the result, what the use case did, the
/// lines of the log, the measures, the stored session, how many times it
/// ran, what it waited between the runs and whether the wrap was refused.
/// Never the aspects or their order, which are its structure (Khorikov,
/// listings 4.2 to 4.4, p. 72-75): the order of D-173 shows in what is
/// logged and measured.
///
/// This class wraps the use case with `AspectChain`, as the composition root
/// does, over a [FakeLogger], [FakeMetrics], a [FakeClock] that only moves
/// when a test says so, an [InMemorySessionStore] and a [FakeDelay] that
/// moves the clock instead of waiting; so no test waits for real time, and a
/// constructor that changes is fixed here and in no test (Martin, cap. 28,
/// p. 252).
///
/// The use case is `Login` unless a `given…` says otherwise: it signs in
/// `player@example.test` with a password and returns a token, so a test can
/// show that the log hides them. Whether it ran is read from the sign-ins
/// it keeps, the state of this double: an aspect that rejects a run must
/// not call the use case (D-40, D-174). With
/// [givenTheUseCaseAppliesTheMovesOfAGame] it is `ApplyMove`, the generic
/// use case of every game, over a row of cells where a move puts a piece on
/// an empty one.
///
/// The `given…` that choose the use case and its aspects go before the moves
/// the player already played. An error of the wrap is kept for
/// [thenTheWrapIsRefused]; if no `then…` expected it, the test fails when it
/// ends.
final class AspectsTestApi {
  /// The name of the sign-in use case in the log.
  static const _login = 'Login';

  /// The name of the game use case in the log.
  static const _applyMove = 'ApplyMove';

  static const _email = 'player@example.test';
  static const _password = 'secret-1';
  static const _token = 'token-1';
  static const _signIn = (email: _email, password: _password);

  final _logger = FakeLogger();
  final _metrics = FakeMetrics();

  /// The clock does not start at zero, so a measure that took the clock's
  /// reading for the duration would fail.
  final _clock = FakeClock(startMillis: 1000);

  late final _delay = FakeDelay(_clock);

  // What the `given…` set before the use case is wrapped.
  Duration _takes = Duration.zero;
  final _firstReturns = <AppFailure>[];
  Either<AppFailure, String>? _returns;
  RetryPolicy? _retry;
  Object? _throws;
  bool _logged = true;
  bool _measured = false;
  Duration? _budget;
  bool _requiresSession = false;
  bool _hasSessionStore = true;
  Session? _session;
  bool _signsInLater = false;
  bool _verbose = false;
  bool _described = false;
  bool _descriptionFails = false;
  Duration _describingTakes = Duration.zero;
  bool _alreadyWrapped = false;
  bool _playsAGame = false;
  bool _movesDescribed = false;
  int _pointsPerMove = 0;

  // The moves the player played before the `when…`, in order.
  final _played = <int>[];

  bool _acted = false;
  InMemorySessionStore? _store;
  _SignInUseCase? _useCase;
  FakeMove? _move;
  Either<AppFailure, _MoveResult>? _moveResult;
  Either<AppFailure, Object?>? _result;
  Object? _error;
  bool _errorExpected = false;

  /// The use case takes [duration] on the clock each time it runs.
  AspectsTestApi givenTheUseCaseTakes(Duration duration) {
    _beforeTheMoves('givenTheUseCaseTakes');
    _onlySignIn('givenTheUseCaseTakes');
    _takes = duration;
    return this;
  }

  /// The use case returns [failure], as a rule of its own does (D-161).
  AspectsTestApi givenTheUseCaseFailsWith(AppFailure failure) {
    _oneOutcome('givenTheUseCaseFailsWith');
    _returns = Left(failure);
    return this;
  }

  /// The use case throws [error], as an adapter does with an `AppException`
  /// and a bug with anything else (D-161).
  AspectsTestApi givenTheUseCaseThrows(Object error) {
    _oneOutcome('givenTheUseCaseThrows');
    _throws = error;
    return this;
  }

  /// The first runs of the use case return [failures], one per run and in
  /// order; the runs after them do what the other `given…` say, by default
  /// returning the token.
  AspectsTestApi givenTheUseCaseFailsFirstWith(List<AppFailure> failures) {
    _beforeTheMoves('givenTheUseCaseFailsFirstWith');
    _onlySignIn('givenTheUseCaseFailsFirstWith');
    if (_firstReturns.isNotEmpty) {
      throw StateError('givenTheUseCaseFailsFirstWith: say it once');
    }
    _firstReturns.addAll(failures);
    return this;
  }

  /// The use case uses the network and is retried with the usual policy
  /// (D-162).
  AspectsTestApi givenTheUseCaseIsRetried() {
    _retried('givenTheUseCaseIsRetried', const NetworkRetryPolicy());
    return this;
  }

  /// The use case uses the network with a request that must not be
  /// repeated after a timeout, as `Register` and `Login`: it is retried,
  /// but never after a timeout (D-184).
  AspectsTestApi givenTheUseCaseIsRetriedButNotAfterATimeout() {
    _retried(
      'givenTheUseCaseIsRetriedButNotAfterATimeout',
      NetworkRetryPolicy.connectionOnly,
    );
    return this;
  }

  /// The use case is not logged, as `CheckMove` (D-162).
  AspectsTestApi givenTheUseCaseIsNotLogged() {
    _beforeTheMoves('givenTheUseCaseIsNotLogged');
    if (_described || _movesDescribed) {
      throw StateError(
        'givenTheUseCaseIsNotLogged: a use case that is not logged is not '
        'described',
      );
    }
    _logged = false;
    return this;
  }

  /// The use case is measured, without a budget.
  AspectsTestApi givenTheUseCaseIsMeasured() {
    _beforeTheMoves('givenTheUseCaseIsMeasured');
    _measured = true;
    return this;
  }

  /// The use case has the budget of one frame, 16 ms (RNF-31).
  AspectsTestApi givenTheUseCaseHasTheFrameBudget() {
    _beforeTheMoves('givenTheUseCaseHasTheFrameBudget');
    _budget = AspectChain.frameBudget;
    return this;
  }

  /// The use case only runs with a valid account session (D-40).
  AspectsTestApi givenTheUseCaseRequiresASession() {
    _beforeTheMoves('givenTheUseCaseRequiresASession');
    if (_playsAGame) {
      throw StateError(
        'givenTheUseCaseRequiresASession: playing never needs a session '
        '(D-40)',
      );
    }
    _requiresSession = true;
    return this;
  }

  /// The chain has no session store, as before API-01 (D-174).
  AspectsTestApi givenTheChainHasNoSessionStore() {
    _beforeTheMoves('givenTheChainHasNoSessionStore');
    if (_session != null) {
      throw StateError(
        'givenTheChainHasNoSessionStore: a signed-in player needs a store',
      );
    }
    _hasSessionStore = false;
    return this;
  }

  /// The player is signed in, with a session that is valid for [validFor]
  /// from now.
  AspectsTestApi givenThePlayerIsSignedIn({
    Duration validFor = const Duration(hours: 1),
  }) {
    _signedIn('givenThePlayerIsSignedIn', validFor);
    return this;
  }

  /// The player signs in, with a session valid for [validFor] from now,
  /// only once the use case is wrapped: the session must be read when it
  /// runs (D-174).
  AspectsTestApi givenThePlayerSignsInAfterTheUseCaseIsWrapped({
    Duration validFor = const Duration(hours: 1),
  }) {
    _signedIn('givenThePlayerSignsInAfterTheUseCaseIsWrapped', validFor);
    _onlySignIn('givenThePlayerSignsInAfterTheUseCaseIsWrapped');
    _signsInLater = true;
    return this;
  }

  /// [duration] passed on the clock.
  AspectsTestApi givenTimePassed(Duration duration) {
    _beforeTheMoves('givenTimePassed');
    _clock.advance(duration);
    return this;
  }

  /// The chain logs the details of the commands and results, as in a
  /// development build (SEC-MOB-05).
  AspectsTestApi givenTheChainIsVerbose() {
    _beforeTheMoves('givenTheChainIsVerbose');
    _verbose = true;
    return this;
  }

  /// The use case describes its whole command and result for the log: the
  /// e-mail, the password, a note with the e-mail and the token, so only
  /// the redaction keeps them out (SEC-WEB-06).
  AspectsTestApi givenTheUseCaseIsDescribed() {
    _beforeTheMoves('givenTheUseCaseIsDescribed');
    _onlySignIn('givenTheUseCaseIsDescribed');
    _onlyLogged('givenTheUseCaseIsDescribed');
    _described = true;
    return this;
  }

  /// The use case is described, and describing its command and its result
  /// takes [duration] each, as a description of a whole board can (D-173).
  AspectsTestApi givenDescribingTakes(Duration duration) {
    givenTheUseCaseIsDescribed();
    _describingTakes = duration;
    return this;
  }

  /// The use case is described, and its description throws a [StateError],
  /// as a broken `toString` would.
  AspectsTestApi givenTheDescriptionFails() {
    givenTheUseCaseIsDescribed();
    _descriptionFails = true;
    return this;
  }

  /// The use case the `when…` gets is already wrapped with the aspects that
  /// the other `given…` choose.
  AspectsTestApi givenTheUseCaseIsAlreadyWrapped() {
    _beforeTheMoves('givenTheUseCaseIsAlreadyWrapped');
    _onlySignIn('givenTheUseCaseIsAlreadyWrapped');
    _alreadyWrapped = true;
    return this;
  }

  /// The use case is `ApplyMove`, the generic use case of every game, on a
  /// new game: a row of cells where a move puts a piece on an empty one.
  AspectsTestApi givenTheUseCaseAppliesTheMovesOfAGame() {
    _beforeTheMoves('givenTheUseCaseAppliesTheMovesOfAGame');
    if (_returns != null ||
        _throws != null ||
        _firstReturns.isNotEmpty ||
        _takes != Duration.zero ||
        _described ||
        _alreadyWrapped ||
        _signsInLater ||
        _requiresSession) {
      throw StateError(
        'givenTheUseCaseAppliesTheMovesOfAGame: the game use case does what '
        'the game says, not what a given… chose',
      );
    }
    _playsAGame = true;
    return this;
  }

  /// The moves are described for the log with `MoveDescriber`, as the
  /// composition root does in development (D-40).
  AspectsTestApi givenTheMovesAreDescribed() {
    _beforeTheMoves('givenTheMovesAreDescribed');
    _onlyTheGame('givenTheMovesAreDescribed');
    _onlyLogged('givenTheMovesAreDescribed');
    _movesDescribed = true;
    return this;
  }

  /// Each move of the game scores [points].
  AspectsTestApi givenEachMoveScores(int points) {
    _beforeTheMoves('givenEachMoveScores');
    _onlyTheGame('givenEachMoveScores');
    _pointsPerMove = points;
    return this;
  }

  /// The player put a piece on [cell], before the use case is wrapped.
  AspectsTestApi givenThePlayerPlayed(int cell) {
    _beforeTheWhen('givenThePlayerPlayed');
    _onlyTheGame('givenThePlayerPlayed');
    _played.add(cell);
    return this;
  }

  /// The use case is wrapped with its aspects.
  Future<void> whenTheUseCaseIsWrapped() =>
      _when('whenTheUseCaseIsWrapped', () async {
        _onlySignIn('whenTheUseCaseIsWrapped');
        _wrapTheUseCase();
      });

  /// The use case is wrapped with its aspects as a service with a wider
  /// result, which Dart's covariance allows.
  Future<void> whenTheUseCaseIsWrappedAsAWiderService() =>
      _when('whenTheUseCaseIsWrappedAsAWiderService', () async {
        _onlySignIn('whenTheUseCaseIsWrappedAsAWiderService');
        _wrapTheUseCase(wider: true);
      });

  /// The use case runs, wrapped with its aspects.
  Future<void> whenTheUseCaseRuns() => _when('whenTheUseCaseRuns', () async {
    _onlySignIn('whenTheUseCaseRuns');
    final wrapped = _wrapTheUseCase();
    if (_signsInLater) await _theStore.write(_theSession);
    _result = await wrapped.execute(_signIn);
  });

  /// The player puts a piece on [cell] through `ApplyMove`, wrapped with its
  /// aspects.
  Future<void> whenThePlayerPlays(int cell) =>
      _when('whenThePlayerPlays', () async {
        _onlyTheGame('whenThePlayerPlays');
        final game = await _newGame();
        final owner = GameOwner(
          FakeProfileRepository(),
          const GameKey('fake-game', 'fake-shape'),
        );
        await owner.resolve();
        final applyMove = _wrap<FakeMove, _TurnResult>(
          _chain(),
          ApplyMoveUseCase(game, FakeSavedGameRepository<FakeState>(), owner),
          _movesDescribed ? MoveDescriber(game) : null,
        );
        final move = _move = _on(cell);
        final result = await applyMove.execute(move);
        _moveResult = result.map((turn) => turn.move);
        _result = result;
      });

  /// The use case returned the token: it ran and succeeded.
  void thenItSucceeds() {
    _expectNoError();
    expect(_theResult, const Right<AppFailure, Object?>(_token));
  }

  /// The use case came back with [failure], as a [Left].
  void thenItFailsWith(AppFailure failure) {
    _expectNoError();
    expect(_theResult, Left<AppFailure, Object?>(failure));
  }

  /// The use case did not do its work (D-40).
  void thenTheUseCaseDidNotRun() {
    expect(_theUseCase.signedIn, isEmpty);
  }

  /// The use case ran [times] times: once, and once per retry (D-162).
  void thenTheUseCaseRan(int times) {
    expect(_theUseCase.signedIn, hasLength(times));
  }

  /// Between the runs it waited exactly [waits], in order (D-162, D-182).
  void thenItWaited(List<Duration> waits) {
    expect(_delay.waits, waits);
  }

  /// It never waited.
  void thenItDidNotWait() => thenItWaited(const []);

  /// The game accepted the move (RN-COM-21).
  void thenTheMoveIsAccepted() {
    _expectNoError();
    expect(_accepted, isA<AcceptedMove<FakeCoord, FakeState>>());
  }

  /// The game rejected the move, which is not a failure (RN-COM-21).
  void thenTheMoveIsRejected() {
    _expectNoError();
    expect(_rejected, isA<RejectedMove<FakeCoord, FakeState>>());
  }

  /// The session the player signed in with is still stored (D-174).
  void thenTheSessionIsKept() {
    expect(_theStore.session, same(_theSession));
  }

  /// The log has exactly [messages], in order (RNF-10).
  void thenTheLogShows(List<String> messages) {
    expect(_logger.messages, messages);
  }

  /// The lines of the log have [levels], in order (RNF-10).
  void thenTheLogLevelsAre(List<LogLevel> levels) {
    expect([for (final entry in _logger.entries) entry.level], levels);
  }

  /// Nothing was logged.
  void thenNothingIsLogged() => thenTheLogShows(const []);

  /// The end of the use case, finished or failed, was logged with
  /// [duration] as its `ms` (RNF-10, D-173).
  void thenTheLoggedDurationIs(Duration duration) {
    expect(_endEntry.data['ms'], duration.inMilliseconds);
  }

  /// The failure was logged as a warning with exactly [data] (RNF-10).
  void thenTheFailureIsLoggedAsAWarningWith(Map<String, Object?> data) {
    _expectAWarning(_entry('failed'), data);
  }

  /// The fields of the validation failure were logged as [fields], each as
  /// `pointer: code` (RNF-10).
  void thenTheFieldsOfTheFailureAreLogged(List<String> fields) {
    expect(_entry('failed').data['fields'], fields);
  }

  /// The unexpected error was logged once, as an error with its [type], the
  /// very error and its stack (D-161).
  void thenTheUnexpectedErrorIsLoggedWithItsTypeAndStack(String type) {
    final entry = _entry('unexpected error');
    expect(entry.level, LogLevel.error);
    expect(entry.data, {'error': type});
    expect(entry.error, same(_throws));
    expect(entry.stackTrace, isNotNull);
  }

  /// The run over the budget was logged as a warning with exactly [data]
  /// (RNF-31).
  void thenTheBudgetWarningIs(Map<String, Object?> data) {
    _expectAWarning(_entry('over budget'), data);
  }

  /// The one retry was logged as a debug line with exactly [data] (D-162).
  void thenTheRetryIsLoggedAsADebugLineWith(Map<String, Object?> data) {
    final entry = _entry('retrying');
    expect(entry.level, LogLevel.debug);
    expect(entry.data, data);
  }

  /// What the session rejected was logged as a warning with exactly [data]
  /// (D-175).
  void thenTheSkipIsLoggedAsAWarningWith(Map<String, Object?> data) {
    _expectAWarning(_entry('skipped'), data);
  }

  /// The start of the use case was logged with no details (SEC-MOB-05).
  void thenTheStartIsLoggedWithoutDetails() {
    expect(_entry('started').data, isEmpty);
  }

  /// The start of the use case was logged with the description of its
  /// command, redacted: the e-mail and the password are masked, also inside
  /// the note (SEC-MOB-05, SEC-WEB-06).
  void thenTheStartIsLoggedWithTheRedactedCommand() {
    expect(_entry('started').data, {
      'email': Redactor.mask,
      'password': Redactor.mask,
      'note': 'sent by ${Redactor.mask}',
    });
  }

  /// The start of the use case was logged with the [type] of the error of
  /// its description, instead of the description.
  void thenTheStartIsLoggedWithTheDescriptionError(String type) {
    expect(_entry('started').data, {'describeError': type});
  }

  /// The end of the use case was logged with only its duration
  /// (SEC-MOB-05).
  void thenTheEndIsLoggedWithoutDetails() {
    expect(_entry('finished').data.keys, ['ms']);
  }

  /// The end of the use case was logged with its duration and the
  /// description of its result, redacted: the token is masked (SEC-MOB-05,
  /// SEC-WEB-06).
  void thenTheEndIsLoggedWithTheRedactedResult() {
    expect(_entry('finished').data, {'ms': isA<int>(), 'token': Redactor.mask});
  }

  /// Something was logged, and no line of it shows the e-mail, the
  /// password or the token (SEC-WEB-06).
  void thenNoSecretIsLogged() {
    final logged = [
      for (final entry in _logger.entries) '${entry.message} ${entry.data}',
    ];
    expect(logged, isNotEmpty);
    expect(
      logged,
      everyElement(
        allOf(
          isNot(contains(_email)),
          isNot(contains(_password)),
          isNot(contains(_token)),
        ),
      ),
    );
  }

  /// The start of the move was logged with the move, as its own text, and
  /// the board before it: the cells the player had played, and not the one
  /// of the move (D-40).
  void thenTheStartLogsTheMoveAndTheBoardBeforeIt() {
    final move = _move ?? fail('No when… played a move');
    final data = _entry('started').data;
    expect(data.keys, unorderedEquals(['move', 'board']));
    expect(data['move'], '$move');
    expect(
      data['board'],
      allOf([
        for (final cell in _played) contains('${_on(cell).cell}'),
        isNot(contains('${move.cell}')),
      ]),
    );
  }

  /// The end of the accepted move was logged with its outcome, the board
  /// after it, the [score] and the text of each of its events (D-40).
  void thenTheEndLogsTheAcceptedMoveWithTheScore(int score) {
    final accepted = _accepted;
    expect(accepted.events, isNotEmpty, reason: 'the move has no events');
    expect(_entry('finished').data, {
      'ms': isA<int>(),
      'outcome': 'accepted ${accepted.outcome}',
      'board': '${accepted.state.board.contents}',
      'score': score,
      'events': [for (final event in accepted.events) '$event'],
    });
  }

  /// The end of the rejected move was logged with the text of the reason
  /// (D-40).
  void thenTheEndLogsTheReasonOfTheRejection() {
    expect(_entry('finished').data, {
      'ms': isA<int>(),
      'outcome': 'rejected',
      'reason': '${_rejected.reason}',
    });
  }

  /// One run of the use case was measured, under its name (RNF-31).
  void thenItIsMeasuredOnce() {
    expect(_metrics.records.map((record) => record.$1), [_name]);
  }

  /// One run of the use case was measured, under its name, as [duration]
  /// (RNF-31, D-173).
  void thenItIsMeasuredAs(Duration duration) {
    expect(_metrics.records, [(_name, duration)]);
  }

  /// Each run of the use case was measured under its name, with exactly
  /// [durations], in order (RNF-31, D-162).
  void thenTheRunsAreMeasuredAs(List<Duration> durations) {
    expect(_metrics.records, [
      for (final duration in durations) (_name, duration),
    ]);
  }

  /// Nothing was measured.
  void thenNothingIsMeasured() {
    expect(_metrics.records, isEmpty);
  }

  /// The wrap was refused with an [ArgumentError] (D-160, D-174).
  void thenTheWrapIsRefused() {
    _errorExpected = true;
    expect(_error, isA<ArgumentError>());
  }

  /// Wraps the use case of the `given…`, after wrapping it once more if it
  /// is already wrapped; with [wider], as a service with a wider result. A
  /// refused first wrap fails the test, since the use case would not be the
  /// one the test describes.
  ICommandService<_SignIn, Object?> _wrapTheUseCase({bool wider = false}) {
    final chain = _chain();
    final describe = _described
        ? _SignInDescriber(_clock, _describingTakes, fails: _descriptionFails)
        : null;
    ICommandService<_SignIn, String> service = _useCase = _SignInUseCase(
      _clock,
      takes: _takes,
      firstReturns: [for (final failure in _firstReturns) Left(failure)],
      returns: _returns ?? const Right(_token),
      throws: _throws,
    );
    if (_alreadyWrapped) {
      try {
        service = _wrap<_SignIn, String>(chain, service, describe);
      } on ArgumentError catch (error) {
        fail('givenTheUseCaseIsAlreadyWrapped: the wrap was refused: $error');
      }
    }
    return wider
        ? _wrap<_SignIn, Object?>(chain, service, describe)
        : _wrap<_SignIn, String>(chain, service, describe);
  }

  AspectChain _chain() {
    final store = _hasSessionStore
        ? _store = InMemorySessionStore(_signsInLater ? null : _session)
        : null;
    return AspectChain(
      _logger,
      _metrics,
      _clock,
      verbose: _verbose,
      delay: _delay,
      sessions: store,
    );
  }

  ICommandService<TCommand, TResult> _wrap<TCommand, TResult>(
    AspectChain chain,
    ICommandService<TCommand, TResult> service, [
    CommandDescriber<TCommand, TResult>? describe,
  ]) => chain.wrap<TCommand, TResult>(
    service,
    name: _name,
    logged: _logged,
    measured: _measured,
    budget: _budget,
    requiresSession: _requiresSession,
    retry: _retry,
    describe: describe,
  );

  /// A new game, closed when the test ends, with the moves of the `given…`
  /// already played. A rejected move fails the test, since the game would
  /// not be the one the test describes.
  Future<_ActiveGame> _newGame() async {
    final active = _ActiveGame();
    addTearDown(active.dispose);
    final game = FakeVariantFamily(
      rules: () => FakeRules(pointsPerTurn: _pointsPerMove),
    ).createSession(NewGameOptions(seed: 1));
    await active.install(game);
    for (final cell in _played) {
      if (game.engine.submit(_on(cell)) case RejectedMove(:final reason)) {
        fail('givenThePlayerPlayed: the move on $cell was rejected: $reason');
      }
    }
    return active;
  }

  Future<void> _when(String name, Future<void> Function() action) async {
    _beforeTheWhen(name);
    _acted = true;
    addTearDown(_end);
    try {
      await action();
    } on ArgumentError catch (error) {
      _error = error;
    }
  }

  void _end() {
    if (_error != null && !_errorExpected) {
      fail('The when… failed and no then… expected it: $_error');
    }
  }

  void _signedIn(String name, Duration validFor) {
    _beforeTheMoves(name);
    if (!_hasSessionStore) {
      throw StateError('$name: the chain has no session store');
    }
    if (_session != null) {
      throw StateError('$name: the player signs in once');
    }
    _session = Session(
      accessToken: _token,
      expiresAt: _clock.now().add(validFor),
    );
  }

  void _retried(String name, RetryPolicy policy) {
    _beforeTheMoves(name);
    _onlySignIn(name);
    if (_retry != null) {
      throw StateError('$name: the use case has one retry policy');
    }
    _retry = policy;
  }

  void _beforeTheMoves(String name) {
    _beforeTheWhen(name);
    if (_played.isNotEmpty) {
      throw StateError('$name: it goes before what the player did');
    }
  }

  void _beforeTheWhen(String name) {
    if (_acted) {
      throw StateError('$name: a test has a single when… (Khorikov, p. 43-44)');
    }
  }

  void _oneOutcome(String name) {
    _beforeTheMoves(name);
    _onlySignIn(name);
    if (_returns != null || _throws != null) {
      throw StateError('$name: the use case does one thing');
    }
  }

  void _onlySignIn(String name) {
    if (_playsAGame) {
      throw StateError(
        '$name: the game use case does what the game says, not what a '
        'given… chose',
      );
    }
  }

  void _onlyTheGame(String name) {
    if (!_playsAGame) {
      throw StateError('$name: no given… chose the game use case');
    }
  }

  void _onlyLogged(String name) {
    if (!_logged) {
      throw StateError('$name: a use case that is not logged is not described');
    }
  }

  void _expectNoError() {
    expect(_error, isNull, reason: 'the wrap was refused: $_error');
  }

  static void _expectAWarning(LogEntry entry, Map<String, Object?> data) {
    expect(entry.level, LogLevel.warning);
    expect(entry.data, data);
  }

  static FakeMove _on(int cell) => FakeMove(FakeCoord(cell, 0));

  String get _name => _playsAGame ? _applyMove : _login;

  Either<AppFailure, Object?> get _theResult =>
      _result ?? fail('No when… ran the use case');

  _SignInUseCase get _theUseCase =>
      _useCase ?? fail('No when… wrapped the use case');

  InMemorySessionStore get _theStore =>
      _store ?? fail('The chain has no session store');

  Session get _theSession => _session ?? fail('The player never signed in');

  Either<AppFailure, _MoveResult> get _theMoveResult =>
      _moveResult ?? fail('No when… played a move');

  AcceptedMove<FakeCoord, FakeState> get _accepted => switch (_theMoveResult) {
    Right(value: AcceptedMove() && final accepted) => accepted,
    final other => fail('The move was not accepted: $other'),
  };

  RejectedMove<FakeCoord, FakeState> get _rejected => switch (_theMoveResult) {
    Right(value: RejectedMove() && final rejected) => rejected,
    final other => fail('The move was not rejected: $other'),
  };

  /// The one line of the log that says the use case [what], such as
  /// `started`.
  LogEntry _entry(String what) {
    final message = '$_name $what';
    final entries = [
      for (final entry in _logger.entries)
        if (entry.message == message) entry,
    ];
    if (entries.length != 1) {
      fail(
        'The log has ${entries.length} lines "$message": ${_logger.messages}',
      );
    }
    return entries.single;
  }

  /// The one line of the log that ends the use case: finished or failed.
  LogEntry get _endEntry {
    final ends = {'$_name finished', '$_name failed'};
    final entries = [
      for (final entry in _logger.entries)
        if (ends.contains(entry.message)) entry,
    ];
    if (entries.length != 1) {
      fail('The log has ${entries.length} ends: ${_logger.messages}');
    }
    return entries.single;
  }
}

/// A sign-in that takes [takes] on [_clock] each time it runs; its first
/// runs return [firstReturns], one each, and the rest return [returns], or
/// throw [throws]. It keeps what it signed in, so a test can tell whether
/// and how many times it ran.
final class _SignInUseCase implements ICommandService<_SignIn, String> {
  _SignInUseCase(
    this._clock, {
    required this.takes,
    required this.firstReturns,
    required this.returns,
    this.throws,
  });

  final FakeClock _clock;
  final Duration takes;
  final List<Either<AppFailure, String>> firstReturns;
  final Either<AppFailure, String> returns;
  final Object? throws;

  /// What it signed in, oldest first.
  final signedIn = <_SignIn>[];

  @override
  Future<Either<AppFailure, String>> execute(_SignIn command) async {
    final run = signedIn.length;
    signedIn.add(command);
    _clock.advance(takes);
    if (run < firstReturns.length) return firstReturns[run];
    if (throws case final error?) throw error;
    return returns;
  }
}

/// Describes the whole sign-in, so only the redaction keeps the secrets out
/// of the log; each description takes [_takes] on [_clock], and throws a
/// [StateError] if it [fails].
final class _SignInDescriber implements CommandDescriber<_SignIn, String> {
  _SignInDescriber(this._clock, this._takes, {required this.fails});

  final FakeClock _clock;
  final Duration _takes;
  final bool fails;

  @override
  Map<String, Object?> command(_SignIn command) {
    _clock.advance(_takes);
    if (fails) throw StateError('broken description');
    return {
      'email': command.email,
      'password': command.password,
      'note': 'sent by ${command.email}',
    };
  }

  @override
  Map<String, Object?> result(String result) {
    _clock.advance(_takes);
    if (fails) throw StateError('broken description');
    return {'token': result};
  }
}
