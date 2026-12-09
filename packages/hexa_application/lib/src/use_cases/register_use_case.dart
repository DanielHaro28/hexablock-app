import '../account.dart';
import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../ports/auth_gateway.dart';
import '../ports/clock.dart';
import '../ports/profile_repository.dart';
import '../ports/session_store.dart';
import '../profile.dart';

/// Creates an account and leaves it signed in on the device (API-01,
/// RF-70): its profile becomes the active one and its session is kept
/// (SEC-MOB-01). It returns that profile.
///
/// A password of the wrong length is a [ValidationFailure] in `/password`
/// before anything is sent, with the code the API would give (D-52). What
/// the API refuses comes out of the gateway as an exception, for
/// `ExceptionAspect` (D-161).
///
/// With an account signed in with a valid session, it gives a
/// [RuleFailure] of [SignInRule.signedIn] before checking the password and
/// changes nothing: that account signs out first; one whose session
/// expired or was not kept may create another (D-237). Then the order is
/// the one of `LogoutUseCase` (D-236): the gateway first, so a refusal
/// changes nothing; then any session left on the device is forgotten, so
/// no profile is ever active with another account's session (SEC-MOB-01);
/// then the profile is activated and its session kept. If activating or
/// keeping fails, the device is left without a session, and the app asks
/// to sign in before it syncs (D-174), as when a session expires.
final class RegisterUseCase implements ICommandService<NewAccount, Profile> {
  /// Creates accounts with [_auth], keeping their session in [_sessions]
  /// and their profile in [_profiles], created at the time of [_clock].
  RegisterUseCase(this._auth, this._sessions, this._profiles, this._clock);

  final IAuthGateway _auth;
  final ISessionStore _sessions;
  final IProfileRepository _profiles;
  final IClock _clock;

  @override
  Future<Either<AppFailure, Profile>> execute(NewAccount command) async {
    if (SignInRule.blocks(
      await _profiles.active(),
      await _sessions.read(),
      _clock.now(),
    )) {
      return const Left(RuleFailure(SignInRule.signedIn));
    }
    if (PasswordRule.violation(command.password) case final code?) {
      return Left(ValidationFailure({'/password': code}));
    }
    final signedIn = await _auth.register(command);
    final profile = Profile(
      id: signedIn.account,
      kind: ProfileKind.account,
      displayName: signedIn.displayName,
      createdAt: _clock.now(),
    );
    await _sessions.clear();
    await _profiles.activate(profile);
    await _sessions.write(signedIn.session);
    return Right(profile);
  }
}
