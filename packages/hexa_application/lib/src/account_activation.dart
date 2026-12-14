import 'account.dart';
import 'ports/clock.dart';
import 'ports/profile_repository.dart';
import 'ports/session_store.dart';
import 'profile.dart';

/// How an account comes to play on the device, the same for `LoginUseCase`
/// and `RegisterUseCase` (#371): each command keeps its own validation and
/// its own request to the API, and shares this change of identity.
///
/// [blocked] says whether an account with a valid session is signed in, so
/// no other may sign in (D-237). [activate] follows the order of
/// `LogoutUseCase` (D-236), once the API accepted the account: it forgets
/// any session left on the device, so no profile is ever active with
/// another account's session (SEC-MOB-01); it activates the profile of the
/// account; and only then keeps its session. If activating or keeping
/// fails, the error goes through and the device is left without a session,
/// so the app asks to sign in before it syncs (D-174).
final class AccountActivation {
  /// Changes who plays over [_sessions] and [_profiles], creating a profile
  /// new on the device at the time of [_clock].
  const AccountActivation(this._sessions, this._profiles, this._clock);

  final ISessionStore _sessions;
  final IProfileRepository _profiles;
  final IClock _clock;

  /// Whether an account is signed in with a session still valid, so
  /// another one must wait until it signs out (D-237).
  Future<bool> blocked() async => SignInRule.blocks(
    await _profiles.active(),
    await _sessions.read(),
    _clock.now(),
  );

  /// Makes [signedIn] the account that plays, and returns its profile as
  /// the device keeps it: one already on the device keeps the date it was
  /// created here and takes the display name the API gives.
  Future<Profile> activate(SignedIn signedIn) async {
    await _sessions.clear();
    await _profiles.activate(
      Profile(
        id: signedIn.account,
        kind: ProfileKind.account,
        displayName: signedIn.displayName,
        createdAt: _clock.now(),
      ),
    );
    await _sessions.write(signedIn.session);
    return _profiles.active();
  }
}
