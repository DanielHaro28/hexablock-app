import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/config/signed_in_account.dart';

/// `SignedInAccount`, the account the settings show, as a test sees it
/// (D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets what the device keeps and
/// returns this API so the calls chain; `whenTheAppOpens` reads the account
/// signed in, as `main` does before the first frame (D-238); and `then…`
/// checks the account the settings show. This class builds it over the
/// real `GetSignedInAccountUseCase`, its doubles (D-56) and the exception
/// aspect, as the composition root does.
final class SignedInAccountTestApi {
  final _sessions = InMemorySessionStore();
  final _profiles = FakeProfileRepository();
  SignedInAccount? _account;

  /// The account of the tests signed in before the app closed: its profile
  /// is the active one and its session is still valid.
  SignedInAccountTestApi givenTheAccountSignedInBefore() {
    _profiles.keep(ProfileMother.account());
    _sessions.session = SessionMother.of();
    return this;
  }

  /// The active profile cannot be read from the database.
  SignedInAccountTestApi givenTheProfileCannotBeRead() {
    _profiles.activeFailure = const PersistenceException();
    return this;
  }

  /// The app opens and reads the account signed in.
  Future<void> whenTheAppOpens() => _open().load();

  SignedInAccount _open() {
    final account = SignedInAccount(
      ExceptionAspect(
        GetSignedInAccountUseCase(
          _sessions,
          _profiles,
          FakeClock(startDate: ProfileMother.createdAt),
        ),
        FakeLogger(),
        name: 'GetSignedInAccount',
      ),
    );
    addTearDown(account.dispose);
    return _account = account;
  }

  /// The app opens and starts reading the account signed in, and the
  /// player signs out before the reading ends, as `ForgetAccountAfterLogout`
  /// clears it.
  Future<void> whenThePlayerSignsOutWhileItIsRead() async {
    final account = _open();
    final reading = account.load();
    account.value = null;
    await reading;
  }

  /// The settings show [profile] as the account signed in.
  void thenTheSettingsShow(Profile profile) => expect(_account!.value, profile);

  /// The settings show the guest, and offer to sign in.
  void thenTheSettingsShowTheGuest() => expect(_account!.value, isNull);
}
