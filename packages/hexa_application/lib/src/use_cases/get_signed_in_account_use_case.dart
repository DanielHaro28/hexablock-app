import '../account.dart';
import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../ports/clock.dart';
import '../ports/profile_repository.dart';
import '../ports/session_store.dart';
import '../profile.dart';

/// Reads which account is signed in on the device when the app opens
/// (API-07, D-238): the active profile if it is an account with a session
/// still valid, or `null`.
///
/// It is the same condition that refuses another sign-in
/// ([SignInRule.blocks], D-237), so the settings offer «Cerrar sesión»
/// exactly when signing in would be refused. An account whose session
/// expired (RN-COM-87) or was not kept (D-174) shows as no account: the
/// settings offer to sign in again. It changes nothing.
final class GetSignedInAccountUseCase implements ICommandService<(), Profile?> {
  /// Reads the session of [_sessions] and the active profile of
  /// [_profiles] at the time of [_clock].
  GetSignedInAccountUseCase(this._sessions, this._profiles, this._clock);

  final ISessionStore _sessions;
  final IProfileRepository _profiles;
  final IClock _clock;

  @override
  Future<Either<AppFailure, Profile?>> execute(() command) async {
    final active = await _profiles.active();
    final signedIn = SignInRule.blocks(
      active,
      await _sessions.read(),
      _clock.now(),
    );
    return Right(signedIn ? active : null);
  }
}
