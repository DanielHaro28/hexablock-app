import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../application/fake_logger.dart';
import '../application/fake_metrics.dart';
import '../application/fake_saved_game_repository.dart';
import '../application/in_memory_session_store.dart';
import '../engine/fake_clock.dart';
import '../engine/fake_coord.dart';
import '../engine/fake_rules.dart';
import '../engine/fake_variant_family.dart';

/// What a sign-in sends: the command of the use case of this API, with the
/// fields a log must never show (SEC-WEB-06).
typedef _SignIn = ({String email, String password});

/// A use case wrapped with its aspects, as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1): what it returns, what it logs, what it measures
/// and whether it runs without a session (D-40, D-160, D-161, D-173, D-175,
/// RNF-10, RNF-31, SEC-MOB-05).
///
/// A test only says what happens: `given…` chooses what the use case does
/// and which aspects it gets, and returns this API so the calls chain; a
/// single `when…` wraps it, and runs it or plays a move; and `then…` checks
/// what is visible from outside: the result, the lines of the log, the
/// measures and whether the wrap was refused. Never the aspects or their
/// order, which are its structure (Khorikov, listings 4.2 to 4.4, p. 72-75):
/// the order of D-173 shows in what is logged and measured.
///
/// This class wraps the use case with `AspectChain`, as the composition root
/// does, over a [FakeLogger], [FakeMetrics], a [FakeClock] that only moves
/// when a test says so and an [InMemorySessionStore]; so no test waits for
/// real time, and a constructor that changes is fixed here and in no test
/// (Martin, cap. 28, p. 252).
///
/// The use case is `Login` unless a `given…` says otherwise: it signs in
/// `player@example.test` with a password and returns a token, so a test can
/// show that the log hides them. With [givenTheUseCaseAppliesTheMovesOfAGame]
/// it is `ApplyMove`, the generic use case of every game, over a row of
/// cells where a move puts a piece on an empty one.
///
/// An error of the wrap is kept for [thenTheWrapIsRefused]; if no `then…`
/// expected it, the test fails when it ends.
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

  // What the `given…` set before the use case is wrapped.
  Duration _takes = Duration.zero;
  Either<AppFailure, String>? _returns;
  Object? _throws;
  bool _logged = true;
  bool _measured = false;
  Duration? _budget;
  bool _requiresSession = false;
  bool _hasSessionStore = true;
  Session? _session;
  bool _verbose = false;
  bool _described = false;
  Duration _describingTakes = Duration.zero;
  bool _alreadyWrapped = false;
  bool _playsAGame = false;

  bool _acted = false;
  Either<AppFailure, Object?>? _result;
  Object? _error;
  bool _errorExpected = false;

  /// The use case takes [duration] on the clock each time it runs.
  AspectsTestApi givenTheUseCaseTakes(Duration duration) {
    _beforeTheWhen('givenTheUseCaseTakes');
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

  /// The use case is not logged, as `CheckMove` (D-162).
  AspectsTestApi givenTheUseCaseIsNotLogged() {
    _beforeTheWhen('givenTheUseCaseIsNotLogged');
    if (_described) {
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
    _beforeTheWhen('givenTheUseCaseIsMeasured');
    _measured = true;
    return this;
  }

  /// The use case has the budget of one frame, 16 ms (RNF-31).
  AspectsTestApi givenTheUseCaseHasTheFrameBudget() {
    _beforeTheWhen('givenTheUseCaseHasTheFrameBudget');
    _budget = AspectChain.frameBudget;
    return this;
  }

  /// The use case only runs with a valid account session (D-40).
  AspectsTestApi givenTheUseCaseRequiresASession() {
    _beforeTheWhen('givenTheUseCaseRequiresASession');
    _requiresSession = true;
    return this;
  }

  /// The chain has no session store, as before API-01 (D-174).
  AspectsTestApi givenTheChainHasNoSessionStore() {
    _beforeTheWhen('givenTheChainHasNoSessionStore');
    if (_session != null) {
      throw StateError(
        'givenTheChainHasNoSessionStore: a signed-in player needs a store',
      );
    }
    _hasSessionStore = false;
    return this;
  }

  /// The player is signed in, with a session that is valid for an hour.
  AspectsTestApi givenThePlayerIsSignedIn() {
    _beforeTheWhen('givenThePlayerIsSignedIn');
    if (!_hasSessionStore) {
      throw StateError(
        'givenThePlayerIsSignedIn: the chain has no session store',
      );
    }
    _session = Session(
      accessToken: _token,
      expiresAt: _clock.now().add(const Duration(hours: 1)),
    );
    return this;
  }

  /// The chain logs the details of the commands and results, as in a
  /// development build (SEC-MOB-05).
  AspectsTestApi givenTheChainIsVerbose() {
    _beforeTheWhen('givenTheChainIsVerbose');
    _verbose = true;
    return this;
  }

  /// The use case describes its whole command and result for the log: the
  /// e-mail, the password, a note with the e-mail and the token, so only
  /// the redaction keeps them out (SEC-WEB-06).
  AspectsTestApi givenTheUseCaseIsDescribed() {
    _beforeTheWhen('givenTheUseCaseIsDescribed');
    _onlySignIn('givenTheUseCaseIsDescribed');
    if (!_logged) {
      throw StateError(
        'givenTheUseCaseIsDescribed: a use case that is not logged is not '
        'described',
      );
    }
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

  /// The use case the `when…` gets is already wrapped with the aspects that
  /// the other `given…` choose.
  AspectsTestApi givenTheUseCaseIsAlreadyWrapped() {
    _beforeTheWhen('givenTheUseCaseIsAlreadyWrapped');
    _onlySignIn('givenTheUseCaseIsAlreadyWrapped');
    _alreadyWrapped = true;
    return this;
  }

  /// The use case is `ApplyMove`, the generic use case of every game, on a
  /// new game: a row of cells where a move puts a piece on an empty one.
  AspectsTestApi givenTheUseCaseAppliesTheMovesOfAGame() {
    _beforeTheWhen('givenTheUseCaseAppliesTheMovesOfAGame');
    if (_returns != null ||
        _throws != null ||
        _takes != Duration.zero ||
        _described ||
        _alreadyWrapped) {
      throw StateError(
        'givenTheUseCaseAppliesTheMovesOfAGame: the game use case does what '
        'the game says, not what a given… chose',
      );
    }
    _playsAGame = true;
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
    _result = await wrapped.execute(_signIn);
  });

  /// The player puts a piece on [cell] through `ApplyMove`, wrapped with its
  /// aspects.
  Future<void> whenThePlayerPlays(
    int cell,
  ) => _when('whenThePlayerPlays', () async {
    if (!_playsAGame) {
      throw StateError('whenThePlayerPlays: no given… chose the game use case');
    }
    final session = FakeVariantFamily().createSession(NewGameOptions(seed: 1));
    addTearDown(session.engine.close);
    const key = SavedGameKey(
      ProfileId.guest,
      GameKey('fake-game', 'fake-shape'),
    );
    final applyMove = _wrap<FakeMove, MoveResult<FakeCoord, FakeState>>(
      _chain(),
      ApplyMoveUseCase(session, FakeSavedGameRepository<FakeState>(), key),
    );
    _result = await applyMove.execute(FakeMove(FakeCoord(cell, 0)));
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

  /// The game accepted the move (RN-COM-21).
  void thenTheMoveIsAccepted() {
    _expectNoError();
    expect(
      _theResult,
      isA<Right<AppFailure, Object?>>().having(
        (right) => right.value,
        'value',
        isA<AcceptedMove<FakeCoord, FakeState>>(),
      ),
    );
  }

  /// The log has exactly [messages], in order (RNF-10).
  void thenTheLogShows(List<String> messages) {
    expect(_logger.messages, messages);
  }

  /// Nothing was logged.
  void thenNothingIsLogged() => thenTheLogShows(const []);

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

  /// One run of the use case was measured, under its name (RNF-31).
  void thenItIsMeasuredOnce() {
    expect(_metrics.records.map((record) => record.$1), [_name]);
  }

  /// One run of the use case was measured, under its name, as [duration]
  /// (RNF-31, D-173).
  void thenItIsMeasuredAs(Duration duration) {
    expect(_metrics.records, [(_name, duration)]);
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
        ? _SignInDescriber(_clock, _describingTakes)
        : null;
    ICommandService<_SignIn, String> service = _SignInUseCase(
      _clock,
      takes: _takes,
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

  AspectChain _chain() => AspectChain(
    _logger,
    _metrics,
    _clock,
    verbose: _verbose,
    sessions: _hasSessionStore ? InMemorySessionStore(_session) : null,
  );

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
    describe: describe,
  );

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

  void _beforeTheWhen(String name) {
    if (_acted) {
      throw StateError('$name: a test has a single when… (Khorikov, p. 43-44)');
    }
  }

  void _oneOutcome(String name) {
    _beforeTheWhen(name);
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

  void _expectNoError() {
    expect(_error, isNull, reason: 'the wrap was refused: $_error');
  }

  String get _name => _playsAGame ? _applyMove : _login;

  Either<AppFailure, Object?> get _theResult =>
      _result ?? fail('No when… ran the use case');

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
}

/// A sign-in that takes [takes] on [_clock] and then returns [returns], or
/// throws [throws].
final class _SignInUseCase implements ICommandService<_SignIn, String> {
  _SignInUseCase(
    this._clock, {
    required this.takes,
    required this.returns,
    this.throws,
  });

  final FakeClock _clock;
  final Duration takes;
  final Either<AppFailure, String> returns;
  final Object? throws;

  @override
  Future<Either<AppFailure, String>> execute(_SignIn command) async {
    _clock.advance(takes);
    if (throws case final error?) throw error;
    return returns;
  }
}

/// Describes the whole sign-in, so only the redaction keeps the secrets out
/// of the log; each description takes [_takes] on [_clock].
final class _SignInDescriber implements CommandDescriber<_SignIn, String> {
  _SignInDescriber(this._clock, this._takes);

  final FakeClock _clock;
  final Duration _takes;

  @override
  Map<String, Object?> command(_SignIn command) {
    _clock.advance(_takes);
    return {
      'email': command.email,
      'password': command.password,
      'note': 'sent by ${command.email}',
    };
  }

  @override
  Map<String, Object?> result(String result) {
    _clock.advance(_takes);
    return {'token': result};
  }
}
