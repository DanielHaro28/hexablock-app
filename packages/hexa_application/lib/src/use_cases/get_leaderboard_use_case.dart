import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../leaderboard.dart';
import '../ports/leaderboard_gateway.dart';

/// Reads a page of a ranking (NAV-07, RF-74): of a variant and cell shape,
/// or of one of its levels (RN-COM-100 to 104).
///
/// The API orders it (RN-COM-105) and leaves guests out (RN-COM-107); the
/// app shows it as it comes. Without a connection the failure comes out of
/// the gateway, for `ExceptionAspect` (D-161).
final class GetLeaderboardUseCase
    implements ICommandService<LeaderboardQuery, LeaderboardPage> {
  /// Reads rankings from [_rankings].
  GetLeaderboardUseCase(this._rankings);

  final ILeaderboardGateway _rankings;

  @override
  Future<Either<AppFailure, LeaderboardPage>> execute(
    LeaderboardQuery command,
  ) async => Right(await _rankings.fetch(command));
}
