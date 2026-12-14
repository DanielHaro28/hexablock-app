import 'dart:math';

import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_keys.dart';
import '../ports/clock.dart';
import '../ports/profile_repository.dart';
import '../ports/progress_gateway.dart';
import '../ports/spend_ledger_repository.dart';
import '../ports/sync_outbox.dart';
import '../ports/unit_of_work.dart';
import '../ports/wallet_gateway.dart';
import '../ports/wallet_snapshot_repository.dart';
import '../progress.dart';
import '../sync.dart';
import '../wallet.dart';
import '../wallet_sync.dart';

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
///
/// After the progress, it sends the spend entries of the account that are
/// still pending (RN-ECO-30, ARQ-04 §4), because the server computes the
/// earned honey with the progress it already has: the phone never sends
/// it (RN-ECO-31). They go in batches of at most
/// [SpendsResult.maxEntries], as the contract allows. With each answer,
/// as one [IUnitOfWork], the accepted entries stop being pending, the
/// rejected ones leave the history (the purchase is undone, RN-ECO-33,
/// D-277), the history the server keeps is joined by id (the entries of
/// another phone of the account, RN-ECO-32) and its wallet is kept as the
/// account's (RN-ECO-31). The balance may then be negative: `Wallet`
/// pays nothing until it is ≥ 0 again (RN-ECO-22, 32). If a batch fails,
/// its entries and the ones after it stay pending, and sending them again
/// is safe (RN-ECO-30). The sync report counts only the progress.
final class SyncProgressUseCase implements ICommandService<(), SyncReport> {
  /// Sends the pending results of the active profile of [_profiles], read
  /// from [_outbox], through [_progress], and then its pending spend
  /// entries of [_spends] through [_wallets], keeping each answer in
  /// [_spends] and [_snapshots], received at [_clock]'s time, inside a
  /// unit of [_unitOfWork].
  SyncProgressUseCase(
    this._progress,
    this._outbox,
    this._profiles,
    this._wallets,
    this._spends,
    this._snapshots,
    this._clock,
    this._unitOfWork,
  );

  final IProgressGateway _progress;
  final ISyncOutbox _outbox;
  final IProfileRepository _profiles;
  final IWalletGateway _wallets;
  final ISpendLedgerRepository _spends;
  final IWalletSnapshotRepository _snapshots;
  final IClock _clock;
  final IUnitOfWork _unitOfWork;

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
      for (final batch in _batchesOf(entry.value)) {
        // Each request is sent with the session of the moment: once another
        // account is active, nothing more of this one is sent (D-237).
        if (!await _stillActive(profile)) {
          return Right(SyncReport(sent: sent, confirmed: confirmed));
        }
        final answer = await _progress.push(
          GameProgress(entry.key, {
            for (final results in batch)
              results.game.topologyId: results.progress,
          }),
        );
        // The answer may belong to the account that signed in meanwhile:
        // its results stay pending, and sending them again is safe
        // (RN-COM-84).
        if (!await _stillActive(profile)) {
          return Right(SyncReport(sent: sent, confirmed: confirmed));
        }
        for (final results in batch) {
          sent += results.revisions.length;
          final consolidated = answer.sections[results.game.topologyId];
          if (consolidated == null) continue;
          confirmed += await _outbox.markSent(profile, results, consolidated);
        }
      }
    }
    await _sendSpends(profile);
    return Right(SyncReport(sent: sent, confirmed: confirmed));
  }

  /// Sends the pending spend entries of [profile] in batches and keeps
  /// each answer, as long as [profile] is still the active one (D-237).
  Future<void> _sendSpends(ProfileId profile) async {
    final pending = await _spends.pending(profile);
    for (var start = 0; start < pending.length; start += _batch) {
      if (!await _stillActive(profile)) return;
      final batch = pending.sublist(start, min(start + _batch, pending.length));
      final answer = await _wallets.pushSpends(batch);
      final kept = await _unitOfWork.run(() async {
        // The answer may belong to the account that signed in meanwhile:
        // the entries stay pending (RN-ECO-30).
        if (!await _stillActive(profile)) return false;
        await _keep(profile, batch, answer);
        return true;
      });
      if (!kept) return;
    }
  }

  /// Keeps [answer] to [batch]: the accepted entries are sent, the rejected
  /// ones leave the history (RN-ECO-33), the server's history is joined by
  /// id (RN-ECO-32) and its wallet is the account's (RN-ECO-31). An entry
  /// without an outcome stays pending.
  Future<void> _keep(
    ProfileId profile,
    List<SpendEntry> batch,
    SpendsResult answer,
  ) async {
    final ids = {for (final entry in batch) entry.id};
    final outcomes = [
      for (final outcome in answer.outcomes)
        if (ids.contains(outcome.id)) outcome,
    ];
    await _spends.markSent(profile, [
      for (final outcome in outcomes)
        if (outcome.accepted) outcome.id,
    ]);
    await _spends.remove(profile, [
      for (final outcome in outcomes)
        if (!outcome.accepted) outcome.id,
    ]);
    await _spends.merge(profile, answer.wallet.history);
    await _snapshots.write(profile, answer.wallet.snapshotAt(_clock.now()));
  }

  /// The most entries of one request (the contract's limit).
  static const _batch = SpendsResult.maxEntries;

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

  /// Splits each section of [sections] into chunks of at most
  /// [GameProgress.maxBatchLevels] levels, aligned across topologies by batch
  /// index so each PUT respects `batchLevelsLimit`.
  static List<List<PendingProgress>> _batchesOf(
    List<PendingProgress> sections,
  ) {
    final bySection = [for (final section in sections) _chunkSection(section)];
    final maxBatches = bySection.fold<int>(
      0,
      (best, chunks) => max(best, chunks.length),
    );
    return [
      for (var index = 0; index < maxBatches; index++)
        [
          for (final chunks in bySection)
            if (index < chunks.length) chunks[index],
        ],
    ];
  }

  static List<PendingProgress> _chunkSection(PendingProgress section) {
    final progress = section.progress;
    if (progress is! LevelsProgress ||
        progress.levels.length <= GameProgress.maxBatchLevels) {
      return [section];
    }
    final ids = progress.levels.keys.toList(growable: false);
    final chunks = <PendingProgress>[];
    for (
      var start = 0;
      start < ids.length;
      start += GameProgress.maxBatchLevels
    ) {
      final slice = ids.sublist(
        start,
        min(start + GameProgress.maxBatchLevels, ids.length),
      );
      final batchLevels = <String, LevelAttempt>{};
      final batchRanked = <String, LevelAttempt>{};
      final batchRevisions = <ResultKey, int>{};
      for (final id in slice) {
        batchLevels[id] = progress.levels[id]!;
        if (progress.ranked[id] case final ranked?) {
          batchRanked[id] = ranked;
        }
        final key = ResultKey.level(id);
        if (section.revisions[key] case final revision?) {
          batchRevisions[key] = revision;
        }
      }
      chunks.add(
        PendingProgress(
          section.game,
          LevelsProgress(batchLevels, ranked: batchRanked),
          batchRevisions,
        ),
      );
    }
    return chunks;
  }
}
