import '../session.dart';

/// Where the device keeps the account [Session] (ARQ-03 §4).
///
/// Its adapter is secure storage (SEC-MOB-01). Logging in writes the
/// session, and logging out or a 401 clears it (SEC-MOB-04).
/// `SessionAspect` only reads it.
abstract interface class ISessionStore {
  /// The stored session, or `null` if nobody is logged in or it cannot be
  /// read.
  ///
  /// Never throws (D-174): `SessionAspect` calls it outside
  /// `ExceptionAspect`, so a session that cannot be read must be no session
  /// and the player is asked to log in again. A stored value that can never
  /// be read again (it does not decode) is cleared; a failure of the
  /// platform that may pass, such as a locked keychain, returns `null`
  /// without clearing.
  Future<Session?> read();

  /// Stores [session], replacing the one there was.
  Future<void> write(Session session);

  /// Removes the stored session.
  Future<void> clear();
}
