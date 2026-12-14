import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../application/fake_auth_gateway.dart';
import '../application/fake_profile_repository.dart';
import '../application/in_memory_session_store.dart';
import '../engine/fake_clock.dart';
import '../mothers/account_mother.dart';
import '../mothers/profile_mother.dart';
import '../mothers/session_mother.dart';

/// Creating an account, signing in and signing out, as a test sees it
/// (D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets what the API answers and
/// what the device already has, and returns this API so the calls chain;
/// `when…` sends what the player wrote, signs out, or opens the app and
/// reads which account is signed in (D-238); `then…` checks what the player
/// gets, the profile and the session left on the device, and what reached
/// the API. This class builds the use case over
/// doubles in memory (D-56); the clock reads [ProfileMother.createdAt], so a
/// new profile is [ProfileMother.account].
final class AccountTestApi {
  final _auth = FakeAuthGateway();
  final _sessions = InMemorySessionStore();
  final _profiles = FakeProfileRepository();
  final _clock = FakeClock(startDate: ProfileMother.createdAt);

  Either<AppFailure, Profile>? _result;
  Either<AppFailure, Profile?>? _signedIn;
  Object? _error;

  /// The API creates the account the player asks for, as
  /// [AccountMother.signedIn].
  AccountTestApi givenTheApiCreatesTheAccount() {
    _auth.answer = AccountMother.signedIn();
    return this;
  }

  /// The API accepts the credentials of the account of the tests and
  /// gives it [displayName] ([AccountMother.displayName] by default).
  AccountTestApi givenTheApiSignsTheAccountIn({
    String displayName = AccountMother.displayName,
  }) {
    _auth.answer = AccountMother.signedIn(displayName: displayName);
    return this;
  }

  /// The device already has [profile], as when the account signed in here
  /// before and then signed out: the guest is the active profile again.
  AccountTestApi givenTheDeviceHas(Profile profile) {
    _profiles
      ..keep(profile)
      ..activateTheGuest();
    return this;
  }

  /// The account of the tests is signed in on the device: its profile is
  /// the active one and its session is kept.
  AccountTestApi givenTheAccountIsSignedIn() {
    _profiles.keep(ProfileMother.account());
    _sessions.session = SessionMother.of();
    return this;
  }

  /// Another account, `user-2`, is signed in on the device: its profile is
  /// the active one and its session, [previousToken], is kept (D-237).
  AccountTestApi givenAnotherAccountIsSignedIn() {
    _profiles.keep(ProfileMother.account(id: 'user-2', displayName: 'Beto'));
    _sessions.session = SessionMother.of(accessToken: previousToken);
    return this;
  }

  /// The account of the tests is the active profile, but its session
  /// expired (RN-COM-87): the app asks it to sign in again.
  AccountTestApi givenTheSessionOfTheAccountExpired() {
    _profiles.keep(ProfileMother.account());
    _sessions.session = SessionMother.of(at: ProfileMother.createdAt);
    return this;
  }

  /// The account of the tests is the active profile without a session, as
  /// when keeping it failed (D-174): the app asks it to sign in again.
  AccountTestApi givenTheAccountHasNoSession() {
    _profiles.keep(ProfileMother.account());
    return this;
  }

  /// The guest is the active profile, but a session of another account,
  /// [previousToken], was left on the device (D-236): what signing in must
  /// never pair with the new profile.
  AccountTestApi givenASessionIsLeftOnTheDevice() {
    _sessions.session = SessionMother.of(accessToken: previousToken);
    return this;
  }

  /// The token of [givenAnotherAccountIsSignedIn] and
  /// [givenASessionIsLeftOnTheDevice].
  static const previousToken = 'test-previous-token';

  /// The device cannot change the active profile: the database fails.
  AccountTestApi givenTheProfileCannotBeActivated() {
    _profiles.activateFailure = const PersistenceException();
    return this;
  }

  /// The device cannot change the session: the secure storage fails.
  AccountTestApi givenTheSessionCannotChange() {
    _sessions.failure = const PersistenceException();
    return this;
  }

  /// The device forgets the session left, but cannot keep the new one: the
  /// secure storage fails to write (D-174).
  AccountTestApi givenTheSessionCannotBeKept() {
    _sessions.writeFailure = const PersistenceException();
    return this;
  }

  /// The API refuses the account: the gateway throws [refusal].
  AccountTestApi givenTheApiRefuses(AppException refusal) {
    _auth.failure = refusal;
    return this;
  }

  /// The player asks for [account] ([AccountMother.newAccount] by default).
  Future<void> whenThePlayerRegisters([NewAccount? account]) async {
    final register = RegisterUseCase(_auth, _sessions, _profiles, _clock);
    try {
      _result = await register.execute(account ?? AccountMother.newAccount());
    } on Object catch (error) {
      _error = error;
    }
  }

  /// The player signs in with [credentials] ([AccountMother.credentials]
  /// by default).
  Future<void> whenThePlayerSignsIn([Credentials? credentials]) async {
    final login = LoginUseCase(_auth, _sessions, _profiles, _clock);
    try {
      _result = await login.execute(credentials ?? AccountMother.credentials());
    } on Object catch (error) {
      _error = error;
    }
  }

  /// The player signs out.
  Future<void> whenThePlayerSignsOut() async {
    final logout = LogoutUseCase(_sessions, _profiles);
    try {
      _result = await logout.execute(());
    } on Object catch (error) {
      _error = error;
    }
  }

  /// The app opens and reads which account is signed in on the device
  /// (D-238).
  Future<void> whenTheAppOpens() async {
    final read = GetSignedInAccountUseCase(_sessions, _profiles, _clock);
    try {
      _signedIn = await read.execute(());
    } on Object catch (error) {
      _error = error;
    }
  }

  /// The app shows [profile] as the account signed in (D-238).
  void thenTheAccountShownIs(Profile profile) {
    _expectNoError();
    expect(_signedIn, Right<AppFailure, Profile?>(profile));
  }

  /// The app shows no account signed in, so it offers to sign in (D-238).
  void thenNoAccountIsShown() {
    _expectNoError();
    expect(_signedIn, const Right<AppFailure, Profile?>(null));
  }

  /// The player now plays as [profile].
  void thenThePlayerPlaysAs(Profile profile) {
    _expectNoError();
    expect(_result, Right<AppFailure, Profile>(profile));
  }

  /// The device still has [profile] (and so its progress), even if it is
  /// not the active one.
  void thenTheDeviceStillHas(Profile profile) {
    expect(_profiles.stored[profile.id], profile);
  }

  /// The player is signed in as [profile].
  void thenThePlayerIsSignedInAs(Profile profile) {
    _expectNoError();
    expect(_result, Right<AppFailure, Profile>(profile));
  }

  /// The use case answered [failure].
  void thenItFailsWith(AppFailure failure) {
    _expectNoError();
    expect(_result, Left<AppFailure, Profile>(failure));
  }

  /// What the gateway threw came out of the use case, for the exception
  /// aspect to turn into a failure (D-161).
  void thenTheRefusalComesThrough(AppException refusal) {
    expect(_error, same(refusal));
  }

  /// The active profile on the device is [profile].
  Future<void> thenTheActiveProfileIs(Profile profile) async {
    expect(await _profiles.active(), profile);
  }

  /// The device keeps [session].
  void thenTheSessionKeptIs(Session session) {
    expect(_sessions.session, session);
  }

  /// The device keeps no session.
  void thenNoSessionIsKept() {
    expect(_sessions.session, isNull);
  }

  /// The API was asked to create [account], and nothing else.
  void thenTheApiWasAskedFor(NewAccount account) {
    expect(_auth.registered, [account]);
  }

  /// The API was asked to sign in with [credentials], and nothing else.
  void thenTheApiWasAskedToSignInWith(Credentials credentials) {
    expect(_auth.signedIn, [credentials]);
    expect(_auth.registered, isEmpty);
  }

  /// Nothing reached the API.
  void thenNothingReachedTheApi() {
    expect(_auth.registered, isEmpty);
    expect(_auth.signedIn, isEmpty);
  }

  void _expectNoError() {
    expect(_error, isNull, reason: 'the use case threw $_error');
  }
}
