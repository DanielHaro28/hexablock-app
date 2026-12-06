import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../ports/profile_repository.dart';
import '../ports/session_store.dart';
import '../profile.dart';

/// Signs the account out of the device (API-07, RF-71): the session is
/// forgotten (SEC-MOB-04) and the guest profile becomes the active one,
/// with its own progress (RN-COM-89, D-06). It returns the guest profile.
///
/// The profile of the account and its progress stay on the device, so the
/// account finds them when it signs in again. The API keeps no session
/// (the token is a JWT, D-44), so nothing is sent.
///
/// The session is forgotten before the guest is activated: if forgetting it
/// fails, nothing changes and the failure comes out for `ExceptionAspect`
/// (D-161), so a token is never left on a device that shows the guest.
final class LogoutUseCase implements ICommandService<(), Profile> {
  /// Signs out by forgetting the session of [_sessions] and activating the
  /// guest of [_profiles].
  LogoutUseCase(this._sessions, this._profiles);

  final ISessionStore _sessions;
  final IProfileRepository _profiles;

  @override
  Future<Either<AppFailure, Profile>> execute(() command) async {
    await _sessions.clear();
    final guest = await _profiles.guest();
    await _profiles.activate(guest);
    return Right(guest);
  }
}
