import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/account/sign_out_cubit.dart';
import 'package:hexablock_app/adapters/presentation/account/sign_out_state.dart';

/// The presenter of «Cerrar sesión» in the settings (API-07), as a test sees
/// it (D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets what the device keeps and
/// returns this API so the calls chain; a single `when…` taps «Cerrar
/// sesión»; and `then…` checks the last state the settings show and what
/// the device keeps. This class builds the presenter over the real
/// `LogoutUseCase`, its doubles (D-56) and the exception aspect, as the
/// composition root does, so a constructor that changes is fixed here and
/// in no test.
final class SignOutCubitTestApi {
  final _sessions = InMemorySessionStore();
  final _profiles = FakeProfileRepository();

  SignOutCubit? _cubit;
  int _logouts = 0;

  /// The account of the tests is signed in: its profile is the active one
  /// and its session is kept.
  SignOutCubitTestApi givenTheAccountIsSignedIn() {
    _profiles.keep(ProfileMother.account());
    _sessions.session = SessionMother.of();
    return this;
  }

  /// The secure storage cannot forget the session.
  SignOutCubitTestApi givenTheSessionCannotBeForgotten() {
    _sessions.failure = const PersistenceException();
    return this;
  }

  /// The settings open and the player taps «Cerrar sesión».
  Future<void> whenThePlayerSignsOut() => _open().signOut();

  /// The settings open and the player taps «Cerrar sesión» twice, the
  /// second time before the first one ended.
  Future<void> whenThePlayerTapsSignOutTwice() async {
    final cubit = _open();
    await Future.wait([cubit.signOut(), cubit.signOut()]);
  }

  /// The settings open and nothing is tapped.
  void whenTheSettingsOpen() => _open();

  /// The settings heard that the player now plays as the guest, with its own
  /// progress (RN-COM-89).
  Future<void> thenThePlayerPlaysAsTheGuest() async {
    expect(_state.guest, ProfileMother.guest());
    expect(await _profiles.active(), ProfileMother.guest());
  }

  /// The device keeps no session (SEC-MOB-04).
  void thenNoSessionIsKept() => expect(_sessions.session, isNull);

  /// The account is still the active profile, with its session.
  Future<void> thenTheAccountIsStillSignedIn() async {
    expect(_state.guest, isNull);
    expect(await _profiles.active(), ProfileMother.account());
    expect(_sessions.session, SessionMother.of());
  }

  /// The settings show [failure] under «Cerrar sesión», or none.
  void thenTheFailureIs(AppFailure? failure) => expect(_state.failure, failure);

  /// The sign-out ran [times] times.
  void thenTheSignOutRan(int times) => expect(_logouts, times);

  /// The settings are signing out, or not.
  void thenItIsSigningOut({required bool signingOut}) =>
      expect(_state.signingOut, signingOut);

  SignOutState get _state => _cubit!.state;

  SignOutCubit _open() {
    final cubit = SignOutCubit(
      logout: _CountedLogout(
        ExceptionAspect(
          LogoutUseCase(_sessions, _profiles),
          FakeLogger(),
          name: 'logout-test',
        ),
        () => _logouts++,
      ),
    );
    addTearDown(cubit.close);
    return _cubit = cubit;
  }
}

/// [_logout], counting each time it runs.
final class _CountedLogout implements ICommandService<(), Profile> {
  _CountedLogout(this._logout, this._count);

  final ICommandService<(), Profile> _logout;
  final void Function() _count;

  @override
  Future<Either<AppFailure, Profile>> execute(() command) {
    _count();
    return _logout.execute(command);
  }
}
