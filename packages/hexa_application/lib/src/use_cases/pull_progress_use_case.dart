import 'package:hexa_engine/hexa_engine.dart';

import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_keys.dart';
import '../ports/clock.dart';
import '../ports/profile_repository.dart';
import '../ports/progress_gateway.dart';
import '../ports/progress_models.dart';
import '../ports/progress_repository.dart';
import '../ports/spend_ledger_repository.dart';
import '../ports/sync_outbox.dart';
import '../ports/unit_of_work.dart';
import '../ports/wallet_gateway.dart';
import '../ports/wallet_snapshot_repository.dart';
import '../progress.dart';
import '../progress_consolidation.dart';

/// Downloads all the progress of the active account and consolidates it
/// with what the device has (RN-COM-90, ARQ-04 §4), and gives how many
/// results the device took from the server.
///
/// Each game and shape is consolidated with [ProgressConsolidation], the
/// same consolidation as the server's (RN-COM-83, D-213), comparing the
/// levels by the rule of [IProgressModels]. Consolidated results that the
/// server already has are kept through [ISyncOutbox.keepConfirmed].
/// A result that combines improvements from both devices stays pending
/// until the next sync. Reading and writing run as one [IUnitOfWork], so a
/// game saved meanwhile is not lost (D-158).
///
/// A section the device cannot consolidate (another shape than its own, or
/// levels of a game without a rule of the best attempt) is skipped, and the
/// rest is kept (D-224). If the API fails, what it throws comes out of the
/// use case and the device does not change (D-161). It runs only with a
/// session (`SessionAspect`, D-174), and a guest downloads nothing
/// (RN-COM-81). If the active profile changed while the download
/// travelled, it keeps nothing.
///
/// After the progress it downloads the wallet of the account (RN-ECO-34):
/// in the same unit of work, the history the server keeps is joined by id
/// with the device's, without marking it pending (RN-ECO-32), and the
/// server's wallet is kept as the account's (RN-ECO-31). The entries the
/// device has and the server lacks stay pending for the next sync. The
/// balance may then be negative: `Wallet` pays nothing until it is ≥ 0
/// again (RN-ECO-22, 32).
final class PullProgressUseCase implements ICommandService<(), int> {
  /// Downloads through [_gateway] the progress of the active profile of
  /// [_profiles], compares it with [_progress] by the rules of [_models]
  /// and keeps it through [_outbox]; then downloads its wallet through
  /// [_wallets] and keeps it in [_spends] and [_snapshots], received at
  /// [_clock]'s time; all inside a unit of [_unitOfWork].
  PullProgressUseCase(
    this._gateway,
    this._progress,
    this._outbox,
    this._models,
    this._profiles,
    this._unitOfWork,
    this._wallets,
    this._spends,
    this._snapshots,
    this._clock,
  );

  final IProgressGateway _gateway;
  final IProgressRepository _progress;
  final ISyncOutbox _outbox;
  final IProgressModels _models;
  final IProfileRepository _profiles;
  final IUnitOfWork _unitOfWork;
  final IWalletGateway _wallets;
  final ISpendLedgerRepository _spends;
  final IWalletSnapshotRepository _snapshots;
  final IClock _clock;

  @override
  Future<Either<AppFailure, int>> execute(() command) async {
    final profile = (await _profiles.active()).id;
    if (profile == ProfileId.guest) return const Right(0);
    final all = await _gateway.pullAll();
    final wallet = await _wallets.fetch();
    return Right(
      await _unitOfWork.run(() async {
        // Another account may have signed in while the download travelled:
        // what it brought belongs to the account before (SEC-MOB-01).
        if ((await _profiles.active()).id != profile) return 0;
        var taken = 0;
        for (final game in all) {
          final model = _models.of(game.gameId);
          for (final MapEntry(key: topologyId, value: server)
              in game.sections.entries) {
            final key = GameKey(game.gameId, topologyId);
            final local = await _progress.load(profile, key);
            taken += await _keepDownloaded(profile, key, local, server, model);
          }
        }
        await _spends.merge(profile, wallet.history);
        await _snapshots.write(profile, wallet.snapshotAt(_clock.now()));
        return taken;
      }),
    );
  }

  Future<int> _keepDownloaded(
    ProfileId profile,
    GameKey game,
    VariantProgress? local,
    VariantProgress server,
    IProgressModel<LevelAttempt>? model,
  ) async {
    switch ((local, server, model)) {
      case (_, LevelsProgress(), null):
      case (_, LevelsProgress(levels: Map(isEmpty: true)), _):
        return 0;
      case (null, _, _):
        return _outbox.keepConfirmed(profile, game, server);
      case (final HighScoreProgress local, final HighScoreProgress server, _):
        final best = ProgressConsolidation.bestRecord(local, server);
        if (best == local) return 0;
        if (best == server) return _outbox.keepConfirmed(profile, game, best);
        await _progress.save(profile, game, best);
        return 1;
      case (
        final LevelsProgress local,
        final LevelsProgress server,
        final model?,
      ):
        final best = ProgressConsolidation.bestLevels(local, server, model);
        final confirmed = <String, LevelAttempt>{};
        final pending = <String, LevelAttempt>{};
        for (final MapEntry(key: id, value: attempt) in best.levels.entries) {
          final ranked = best.ranked[id];
          if (local.levels[id] == attempt && local.ranked[id] == ranked) {
            continue;
          }
          final bothOnServer =
              server.levels[id] == attempt && server.ranked[id] == ranked;
          (bothOnServer ? confirmed : pending)[id] = attempt;
        }
        if (confirmed.isNotEmpty) {
          await _outbox.keepConfirmed(
            profile,
            game,
            _selectedLevels(best, confirmed),
          );
        }
        if (pending.isNotEmpty) {
          await _progress.save(profile, game, _selectedLevels(best, pending));
        }
        return confirmed.length + pending.length;
      case _:
        // Another shape than the device's, or levels without a rule.
        return 0;
    }
  }

  static LevelsProgress _selectedLevels(
    LevelsProgress source,
    Map<String, LevelAttempt> levels,
  ) => LevelsProgress(
    levels,
    ranked: {
      for (final id in levels.keys)
        if (source.ranked[id] case final attempt?) id: attempt,
    },
  );
}
