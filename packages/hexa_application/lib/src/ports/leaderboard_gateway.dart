import '../leaderboard.dart';

/// The rankings the API publishes (ARQ-03 §4, NAV-07, RN-COM-100 to 107).
///
/// It throws a `NetworkException` when the API cannot be reached or
/// answers with an error, or an answer that does not follow the contract
/// (D-161, D-204): the use case never catches it.
abstract interface class ILeaderboardGateway {
  /// The page of the ranking that [query] asks for. It carries the
  /// player's own position when the player is signed in (RN-COM-106).
  Future<LeaderboardPage> fetch(LeaderboardQuery query);
}
