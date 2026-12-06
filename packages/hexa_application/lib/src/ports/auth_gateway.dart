import '../account.dart';

/// The accounts of the API (ARQ-03 §4). Its adapter throws an
/// `AppException` when the API refuses, and `ExceptionAspect` turns it into
/// the failure of the use case (D-39).
abstract interface class IAuthGateway {
  /// Creates [account] and signs it in (`POST /v1/auth/register`, API-01).
  ///
  /// Throws a `ConflictException` if the email or the display name is
  /// taken, and a `ValidationException` if a field is not valid.
  Future<SignedIn> register(NewAccount account);

  /// Signs in the account of [credentials] (`POST /v1/auth/login`, API-02).
  ///
  /// Throws a `ValidationException` of the whole form, with the empty
  /// pointer, if the email or the password is wrong, without saying which
  /// (D-210, SEC-API-02).
  Future<SignedIn> login(Credentials credentials);
}
