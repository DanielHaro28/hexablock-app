import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/account/account_cubit.dart';
import 'package:hexablock_app/adapters/presentation/account/account_state.dart';

/// The presenter of the account screen, which signs in (API-02) and creates
/// an account (API-01), as a test sees it (D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets what the API answers, the
/// network and what the device keeps, and returns this API so the calls
/// chain; a single `when…` does what the screen does (open, send the form,
/// sign in, change the tab); and `then…` checks the last state the screen
/// shows and what the device keeps. This class builds the presenter over
/// the real `RegisterUseCase` and `LoginUseCase`, their doubles (D-56) and the exception aspect, as the composition root
/// does, so a constructor that changes is fixed here and in no test.
final class AccountCubitTestApi {
  final _auth = FakeAuthGateway();
  final _sessions = InMemorySessionStore();
  final _profiles = FakeProfileRepository();
  final _network = FakeConnectivity();

  AccountCubit? _cubit;

  /// The API creates the account the player asks for, as
  /// [AccountMother.signedIn].
  AccountCubitTestApi givenTheApiCreatesTheAccount() {
    _auth.answer = AccountMother.signedIn();
    return this;
  }

  /// The API answers 409 with [code]: `email-taken` or
  /// `display-name-taken` (RN-COM-109).
  AccountCubitTestApi givenTheApiAnswersTaken(String code) {
    _auth.failure = ConflictException(code);
    return this;
  }

  /// The API answers 400 with the code of each field in [fields], by its
  /// JSON pointer (`/password`: `too-common`, SEC-API-02).
  AccountCubitTestApi givenTheApiRefuses(Map<String, String> fields) {
    _auth.failure = ValidationException(fields);
    return this;
  }

  /// The API signs in the account of the tests, as
  /// [AccountMother.signedIn].
  AccountCubitTestApi givenTheApiSignsTheAccountIn() {
    _auth.answer = AccountMother.signedIn();
    return this;
  }

  /// The API answers 401 `invalid-credentials`: the email is unknown or the
  /// password is wrong, and it does not say which (D-210).
  AccountCubitTestApi givenTheApiRefusesTheCredentials() {
    _auth.failure = const ValidationException({'': 'invalid-credentials'});
    return this;
  }

  /// Another account is the active profile, with a valid session (D-237).
  AccountCubitTestApi givenAnotherAccountIsSignedIn() {
    _profiles.keep(ProfileMother.account(id: 'user-2', displayName: 'Bea'));
    _sessions.session = SessionMother.of();
    return this;
  }

  /// The account of the tests is the active profile, but the API answered
  /// 401 to a request with its session, so the device forgot it
  /// (SEC-MOB-04, as `DioApiClient` does).
  AccountCubitTestApi givenTheApiRejectedTheSessionOfTheAccount() {
    _profiles.keep(ProfileMother.account());
    _sessions.session = null;
    return this;
  }

  /// The account of the tests is the active profile, and its session
  /// expired while the device was offline (RN-COM-87).
  AccountCubitTestApi givenTheSessionOfTheAccountExpired() {
    _profiles.keep(ProfileMother.account());
    _sessions.session = SessionMother.of(at: ProfileMother.createdAt);
    return this;
  }

  /// The device has no network when the screen opens.
  AccountCubitTestApi givenThereIsNoConnection() {
    _network.goOffline();
    return this;
  }

  /// The device says it has a network, but the request does not get
  /// through.
  AccountCubitTestApi givenTheRequestDoesNotGetThrough() {
    _auth.failure = const NetworkException();
    return this;
  }

  /// The API answers 429: too many attempts (D-183).
  AccountCubitTestApi givenTheApiAsksToWait() {
    _auth.failure = const NetworkException(retryAfter: Duration(seconds: 30));
    return this;
  }

  /// The screen opens.
  Future<void> whenTheScreenOpens() async {
    await _open();
  }

  /// The screen opens without a network, and then the network comes back.
  Future<void> whenTheConnectionComesBack() async {
    await _open();
    _network.goOnline();
    await pumpEventQueue();
  }

  /// The screen opens and the player sends the account of the tests, with
  /// [password] if the test says so.
  Future<void> whenThePlayerSends({
    String password = AccountMother.password,
  }) async {
    final cubit = await _open();
    await cubit.send(
      displayName: AccountMother.displayName,
      email: AccountMother.email,
      password: password,
    );
  }

  /// The screen opens, the player sends a form the API refuses, the API
  /// creates the account, and the player sends it again.
  Future<void> whenThePlayerSendsAgainAfterARefusal() async {
    final cubit = await _open();
    await cubit.send(
      displayName: AccountMother.displayName,
      email: AccountMother.email,
      password: AccountMother.passwordOf(3),
    );
    _auth
      ..failure = null
      ..answer = AccountMother.signedIn();
    await cubit.send(
      displayName: AccountMother.displayName,
      email: AccountMother.email,
      password: AccountMother.password,
    );
  }

  /// The screen opens and the player signs in with the credentials of the
  /// tests.
  Future<void> whenThePlayerSignsIn() async {
    final cubit = await _open();
    await _signIn(cubit);
  }

  /// The screen opens and the player taps «Entrar» twice before the first
  /// answer arrives (D-237).
  Future<void> whenThePlayerSignsInTwiceAtOnce() async {
    final cubit = await _open();
    await Future.wait([_signIn(cubit), _signIn(cubit)]);
  }

  /// The screen opens, the API refuses the credentials, and the player
  /// changes to the tab that creates an account.
  Future<void> whenThePlayerChangesTabAfterARefusal() async {
    final cubit = await _open();
    _auth.failure = const ValidationException({'': 'invalid-credentials'});
    await _signIn(cubit);
    cubit.choose(AccountMode.create);
  }

  /// The account named [displayName] was created and is the active profile.
  Future<void> thenTheAccountIsActive([
    String displayName = AccountMother.displayName,
  ]) async {
    final active = await _profiles.active();
    expect(_state.account?.displayName, displayName);
    expect(active.kind, ProfileKind.account);
    expect(active.displayName, displayName);
  }

  /// The session of the account is kept on the device (SEC-MOB-01).
  void thenTheSessionIsKept() =>
      expect(_sessions.session, AccountMother.signedIn().session);

  /// No account was created: the guest is still the active profile and no
  /// session is kept.
  Future<void> thenThePlayerIsStillTheGuest() async {
    expect(_state.account, isNull);
    expect((await _profiles.active()).isGuest, isTrue);
    expect(_sessions.session, isNull);
  }

  /// Nothing reached the API.
  void thenNothingWasSent() {
    expect(_auth.registered, isEmpty);
    expect(_auth.signedIn, isEmpty);
  }

  /// The API was asked to sign in exactly [times] times.
  void thenTheApiWasAskedToSignIn({required int times}) =>
      expect(_auth.signedIn, hasLength(times));

  /// The screen shows the tab [mode].
  void thenTheTabIs(AccountMode mode) => expect(_state.mode, mode);

  /// The screen shows exactly [errors] next to their fields.
  void thenTheFieldsSay(Map<AccountField, String> errors) =>
      expect(_state.fieldErrors, errors);

  /// The screen shows [failure], which belongs to no field.
  void thenTheFailureIs(AppFailure? failure) => expect(_state.failure, failure);

  /// The screen lets the player send the form, or not.
  void thenThePlayerCanSend({required bool can}) => expect(_state.canSend, can);

  AccountState get _state => _cubit!.state;

  Future<AccountCubit> _open() async {
    final cubit = _cubit = AccountCubit(
      register: ExceptionAspect(
        RegisterUseCase(
          _auth,
          _sessions,
          _profiles,
          FakeClock(startDate: ProfileMother.createdAt),
        ),
        FakeLogger(),
        name: 'register-test',
      ),
      login: ExceptionAspect(
        LoginUseCase(
          _auth,
          _sessions,
          _profiles,
          FakeClock(startDate: ProfileMother.createdAt),
        ),
        FakeLogger(),
        name: 'login-test',
      ),
      connectivity: _network,
    );
    addTearDown(cubit.close);
    await cubit.load();
    return cubit;
  }

  Future<void> _signIn(AccountCubit cubit) => cubit.signIn(
    email: AccountMother.email,
    password: AccountMother.password,
  );
}
