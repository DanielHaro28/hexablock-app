import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/account/register_cubit.dart';
import 'package:hexablock_app/adapters/presentation/account/register_state.dart';

/// The presenter of the screen that creates an account as a test sees it
/// (D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets what the API answers and
/// the network of the device, and returns this API so the calls chain; a
/// single `when…` does what the screen does (open, send the form); and
/// `then…` checks the last state the screen shows and what the device
/// keeps. This class builds the presenter over the real `RegisterUseCase`,
/// its doubles (D-56) and the exception aspect, as the composition root
/// does, so a constructor that changes is fixed here and in no test.
final class RegisterCubitTestApi {
  final _auth = FakeAuthGateway();
  final _sessions = InMemorySessionStore();
  final _profiles = FakeProfileRepository();
  final _network = FakeConnectivity();

  RegisterCubit? _cubit;

  /// The API creates the account the player asks for, as
  /// [AccountMother.signedIn].
  RegisterCubitTestApi givenTheApiCreatesTheAccount() {
    _auth.answer = AccountMother.signedIn();
    return this;
  }

  /// The API answers 409 with [code]: `email-taken` or
  /// `display-name-taken` (RN-COM-109).
  RegisterCubitTestApi givenTheApiAnswersTaken(String code) {
    _auth.failure = ConflictException(code);
    return this;
  }

  /// The API answers 400 with the code of each field in [fields], by its
  /// JSON pointer (`/password`: `too-common`, SEC-API-02).
  RegisterCubitTestApi givenTheApiRefuses(Map<String, String> fields) {
    _auth.failure = ValidationException(fields);
    return this;
  }

  /// The device has no network when the screen opens.
  RegisterCubitTestApi givenThereIsNoConnection() {
    _network.goOffline();
    return this;
  }

  /// The device says it has a network, but the request does not get
  /// through.
  RegisterCubitTestApi givenTheRequestDoesNotGetThrough() {
    _auth.failure = const NetworkException();
    return this;
  }

  /// The API answers 429: too many attempts (D-183).
  RegisterCubitTestApi givenTheApiAsksToWait() {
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
  void thenNothingWasSent() => expect(_auth.registered, isEmpty);

  /// The screen shows exactly [errors] next to their fields.
  void thenTheFieldsSay(Map<AccountField, String> errors) =>
      expect(_state.fieldErrors, errors);

  /// The screen shows [failure], which belongs to no field.
  void thenTheFailureIs(AppFailure? failure) => expect(_state.failure, failure);

  /// The screen lets the player send the form, or not.
  void thenThePlayerCanSend({required bool can}) => expect(_state.canSend, can);

  RegisterState get _state => _cubit!.state;

  Future<RegisterCubit> _open() async {
    final cubit = _cubit = RegisterCubit(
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
      connectivity: _network,
    );
    addTearDown(cubit.close);
    await cubit.load();
    return cubit;
  }
}
