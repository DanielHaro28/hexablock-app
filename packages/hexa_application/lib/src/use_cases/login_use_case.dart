import '../account.dart';
import '../account_activation.dart';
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
/// (D-174) signs in again (D-237). Then the API is asked first, so a
/// refusal changes nothing, and [AccountActivation] makes the account the
/// one that plays, the same way as `RegisterUseCase` (D-236, #371).
final class LoginUseCase implements ICommandService<Credentials, Profile> {
  /// Signs accounts in with [_auth], keeping their session in `sessions`
  /// and their profile in `profiles`, created at the time of `clock` if it
  /// is new on the device.
  LoginUseCase(
    this._auth,
    ISessionStore sessions,
    IProfileRepository profiles,
    IClock clock,
  ) : _account = AccountActivation(sessions, profiles, clock);

  final IAuthGateway _auth;
  final AccountActivation _account;

  @override
  Future<Either<AppFailure, Profile>> execute(Credentials command) async {
    if (await _account.blocked()) {
      return const Left(RuleFailure(SignInRule.signedIn));
    }
    // An empty field is refused with the code the API would give, without
    // spending one of the 5 sign-ins a minute (D-241, SEC-API-04).
    final missing = {
      if (command.email.isEmpty) '/email': 'too-short',
      if (command.password.isEmpty) '/password': 'too-short',
    };
    if (missing.isNotEmpty) return Left(ValidationFailure(missing));
    return Right(await _account.activate(await _auth.login(command)));
  }
}
