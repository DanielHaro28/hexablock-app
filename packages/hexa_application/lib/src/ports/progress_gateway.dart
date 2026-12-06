import '../sync.dart';

/// The progress of the account in the API (ARQ-03 §4, RN-COM-83 to 86).
abstract interface class IProgressGateway {
  /// Sends [update], the results of one game that changed, and gives the
  /// value the server consolidated for each of them: a section for each
  /// shape of [update], with the record or the same levels
  /// (`PUT /v1/me/progress/{gameId}`, RN-COM-86).
  ///
  /// Sending the same update again is safe (RN-COM-84). Throws a
  /// `NetworkException` if the API cannot be reached or answers what the
  /// contract does not allow, and a `SessionExpiredException` if it
  /// rejects the session (RN-COM-87).
  Future<GameProgress> push(GameProgress update);

  /// All the progress the account has in the API: one entry per game, with
  /// every shape it played (`GET /v1/me/progress`, RN-COM-90).
  ///
  /// Throws as [push] does.
  Future<List<GameProgress>> pullAll();
}
