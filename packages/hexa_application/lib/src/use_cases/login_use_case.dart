import '../account.dart';
import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../ports/auth_gateway.dart';
import '../ports/clock.dart';
import '../ports/profile_repository.dart';
import '../ports/session_store.dart';
import '../profile.dart';

/// Signs an account in on the device (API-02, RF-71): its profile becomes
/// the active one and its session is kept (SEC-MOB-01). It returns that
/// profile, as the device keeps it.
///
/// The profile of the account is the `sub` of its token (ARQ-04 §2). If it
/// was already on the device, it keeps the date it was created here and
/// takes the display name the API gives; if not, it is created at the time
/// of the clock. A wrong email or password comes out of the gateway as an
/// error of the whole form (D-210), for `ExceptionAspect` (D-161).
///
/// With an account signed in with a valid session, it gives a
/// [RuleFailure] of [SignInRule.signedIn] and changes nothing: that account
/// signs out first. One whose session expired (RN-COM-87) or was not kept
/// (D-174) signs in again (D-237). Then the order is the one of
/// `LogoutUseCase` (D-236): the gateway first, so a refusal changes
/// nothing; then any session left on the device is forgotten, so no
/// profile is ever active with another account's session (SEC-MOB-01);
/// then the profile is activated and its session kept. If activating or
/// keeping fails, the device is left without a session and the app asks
/// to sign in before it syncs (D-174).
final class LoginUseCase implements ICommandService<Credentials, Profile> {
  /// Signs accounts in with [_auth], keeping their session in [_sessions]
  /// and their profile in [_profiles], created at the time of [_clock] if
  /// it is new on the device.
  LoginUseCase(this._auth, this._sessions, this._profiles, this._clock);

  final IAuthGateway _auth;
  final ISessionStore _sessions;
  final IProfileRepository _profiles;
  final IClock _clock;

  @override
  Future<Either<AppFailure, Profile>> execute(Credentials command) async {
    if (SignInRule.blocks(
      await _profiles.active(),
      await _sessions.read(),
      _clock.now(),
    )) {
      return const Left(RuleFailure(SignInRule.signedIn));
    }
    // An empty field is refused with the code the API would give, without
    // spending one of the 5 sign-ins a minute (D-241, SEC-API-04).
    final missing = {
      if (command.email.isEmpty) '/email': 'too-short',
      if (command.password.isEmpty) '/password': 'too-short',
    };
    if (missing.isNotEmpty) return Left(ValidationFailure(missing));
    final signedIn = await _auth.login(command);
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
    return Right(await _profiles.active());
  }
}
