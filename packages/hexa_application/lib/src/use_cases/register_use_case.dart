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
/// expired or was not kept may create another (D-237). Then the API is
/// asked first, so a refusal changes nothing, and [AccountActivation] makes
/// the account the one that plays, the same way as `LoginUseCase` (D-236,
/// #371).
final class RegisterUseCase implements ICommandService<NewAccount, Profile> {
  /// Creates accounts with [_auth], keeping their session in `sessions`
  /// and their profile in `profiles`, created at the time of `clock`.
  RegisterUseCase(
    this._auth,
    ISessionStore sessions,
    IProfileRepository profiles,
    IClock clock,
  ) : _account = AccountActivation(sessions, profiles, clock);

  final IAuthGateway _auth;
  final AccountActivation _account;

  @override
  Future<Either<AppFailure, Profile>> execute(NewAccount command) async {
    if (await _account.blocked()) {
      return const Left(RuleFailure(SignInRule.signedIn));
    }
    if (PasswordRule.violation(command.password) case final code?) {
      return Left(ValidationFailure({'/password': code}));
    }
    return Right(await _account.activate(await _auth.register(command)));
  }
}
