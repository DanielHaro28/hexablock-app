import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_keys.dart';
import '../ports/profile_repository.dart';
import '../ports/progress_gateway.dart';
import '../ports/sync_outbox.dart';
import '../sync.dart';

/// Sends the results of the active account that the server has not
/// confirmed and keeps what it consolidates (RF-72, RN-COM-86, ARQ-04 §4).
///
/// It sends one request per game, with a section for each shape that has
/// pending results and, in each one, only those results. Then it keeps the
/// value the server consolidated for each one through [ISyncOutbox], which
/// only clears the pending mark of a result that did not change while the
/// request travelled (D-49).
///
/// If the API fails, what it throws comes out of the use case, for the
/// exception aspect to turn into a failure (D-161). The results of that
/// game and of the ones after it stay pending, and syncing again is safe
/// (RN-COM-84). It runs only with a session: `SessionAspect` stops it
/// before without one (D-174). A guest has nothing pending (D-209), and
/// even so the use case never sends what belongs to the guest (RN-COM-81).
///
/// The API takes each request with the session it finds when it goes out,
/// so before each one, and before keeping its answer, the use case checks
/// that the account is still the active one: if another signed in
/// meanwhile, it stops and leaves the rest pending (D-237). As an account
/// only signs in once the one before signed out or lost its session
/// (`SignInRule`), that one's requests go out with its own token, an
/// expired one or none, unless a whole sign-out and sign-in fit between
/// the check and the request leaving.
final class SyncProgressUseCase implements ICommandService<(), SyncReport> {
  /// Sends the pending results of the active profile of [_profiles], read
  /// from [_outbox], through [_progress].
  SyncProgressUseCase(this._progress, this._outbox, this._profiles);

  final IProgressGateway _progress;
  final ISyncOutbox _outbox;
  final IProfileRepository _profiles;

  @override
  Future<Either<AppFailure, SyncReport>> execute(() command) async {
    final profile = (await _profiles.active()).id;
    if (profile == ProfileId.guest) {
      return const Right(SyncReport.nothingToSend);
    }
    final pending = await _outbox.pending(profile);
    var sent = 0;
    var confirmed = 0;
    for (final entry in _byGame(pending).entries) {
      // Each request is sent with the session of the moment: once another
      // account is active, nothing more of this one is sent (D-237).
      if (!await _stillActive(profile)) break;
      final answer = await _progress.push(
        GameProgress(entry.key, {
          for (final results in entry.value)
            results.game.topologyId: results.progress,
        }),
      );
      // The answer may belong to the account that signed in meanwhile:
      // its results stay pending, and sending them again is safe
      // (RN-COM-84).
      if (!await _stillActive(profile)) break;
      for (final results in entry.value) {
        sent += results.revisions.length;
        final consolidated = answer.sections[results.game.topologyId];
        if (consolidated == null) continue;
        confirmed += await _outbox.markSent(profile, results, consolidated);
      }
    }
    return Right(SyncReport(sent: sent, confirmed: confirmed));
  }

  /// Whether [profile] is still the active profile.
  Future<bool> _stillActive(ProfileId profile) async =>
      (await _profiles.active()).id == profile;

  /// [pending] grouped by `gameId`, in the order it came.
  static Map<String, List<PendingProgress>> _byGame(
    List<PendingProgress> pending,
  ) {
    final byGame = <String, List<PendingProgress>>{};
    for (final results in pending) {
      (byGame[results.game.gameId] ??= []).add(results);
    }
    return byGame;
  }
}
