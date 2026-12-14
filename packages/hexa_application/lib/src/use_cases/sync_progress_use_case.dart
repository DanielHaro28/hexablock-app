import 'dart:convert';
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

  /// Splits the pending [sections] of one game into `PUT` batches that respect
  /// both [GameProgress.maxBatchLevels] per section and
  /// [GameProgress.maxBatchBytes] for the full UTF-8 JSON body across all
  /// topologies and `ranked` results.
  static List<List<PendingProgress>> _batchesOf(
    List<PendingProgress> sections,
  ) {
    final batches = <List<PendingProgress>>[];
    var builder = _GameBatchBuilder();

    void flush() {
      if (builder.isEmpty) return;
      batches.add(builder.build());
      builder = _GameBatchBuilder();
    }

    for (final section in sections) {
      final progress = section.progress;
      if (progress is! LevelsProgress) {
        final sectionBytes = _highScoreSectionBytes(
          section.game.topologyId,
          progress as HighScoreProgress,
        );
        if (!builder.isEmpty && !builder.canAddHighScore(sectionBytes)) {
          flush();
        }
        builder.addHighScore(section, sectionBytes);
        continue;
      }

      for (final id in progress.levels.keys) {
        final attempt = progress.levels[id]!;
        final rankedAttempt = progress.ranked[id];
        final keyBytes = _utf8JsonBytes(id);
        final levelEntryBytes =
            keyBytes + 1 + _utf8JsonBytes(_attemptMap(attempt));
        final rankedEntryBytes = rankedAttempt == null
            ? 0
            : keyBytes + 1 + _utf8JsonBytes(_attemptMap(rankedAttempt));
        final distinctFromGeneral = rankedAttempt != attempt;

        if (!builder.isEmpty &&
            !builder.canAddLevel(
              section.game.topologyId,
              levelEntryBytes,
              rankedEntryBytes,
              distinctFromGeneral: distinctFromGeneral,
            )) {
          flush();
        }
        builder.addLevel(
          section,
          id,
          attempt,
          rankedAttempt,
          levelEntryBytes,
          rankedEntryBytes,
          distinctFromGeneral: distinctFromGeneral,
        );
      }
    }

    flush();
    return batches;
  }

  static int _utf8JsonBytes(Object? value) =>
      utf8.encode(jsonEncode(value)).length;

  static String _contractInstant(DateTime instant) {
    final text = instant.toUtc().toIso8601String();
    return text.endsWith('.000Z')
        ? '${text.substring(0, text.length - 5)}Z'
        : text;
  }

  static Map<String, Object?> _recordMap(ScoreRecord record) => {
    'score': record.score,
    'achievedAt': _contractInstant(record.achievedAt),
  };

  static Map<String, Object?> _attemptMap(LevelAttempt attempt) => {
    if (attempt.stars case final stars?) 'stars': stars,
    if (attempt.timeMs case final timeMs?) 'timeMs': timeMs,
    'moves': attempt.moves,
    if (attempt.score case final score?) 'score': score,
    'achievedAt': _contractInstant(attempt.achievedAt),
  };

  static int _highScoreSectionBytes(
    String topology,
    HighScoreProgress progress,
  ) {
    final sectionJson = <String, Object?>{
      'kind': 'highScore',
      'best': _recordMap(progress.best),
      if (progress.ranked != progress.best)
        'ranked': {
          if (progress.ranked case final ranked?) 'best': _recordMap(ranked),
        },
    };
    return _utf8JsonBytes(topology) + 1 + _utf8JsonBytes(sectionJson);
  }
}

final class _GameBatchBuilder {
  // `{"sections":{}}` = 15 bytes.
  static const _wrapperBytes = 15;
  // `{"kind":"levels","levels":{}}` = 29 bytes.
  static const _levelsSectionShellBytes = 29;
  // `,"ranked":{"levels":{}}` = 23 bytes.
  static const _rankedWrapperBytes = 23;

  final _highScores = <PendingProgress>[];
  final _levels = <String, _LevelsSectionChunk>{};
  int _sectionsCount = 0;
  int _sectionsPayloadBytes = 0;

  bool get isEmpty => _sectionsCount == 0;

  int get totalBytes =>
      _wrapperBytes +
      _sectionsPayloadBytes +
      (_sectionsCount > 1 ? _sectionsCount - 1 : 0);

  bool canAddHighScore(int sectionBytes) {
    final comma = _sectionsCount > 0 ? 1 : 0;
    return totalBytes + comma + sectionBytes <= GameProgress.maxBatchBytes;
  }

  void addHighScore(PendingProgress section, int sectionBytes) {
    _highScores.add(section);
    _sectionsCount++;
    _sectionsPayloadBytes += sectionBytes;
  }

  bool canAddLevel(
    String topology,
    int levelEntryBytes,
    int rankedEntryBytes, {
    required bool distinctFromGeneral,
  }) {
    final existing = _levels[topology];
    if (existing != null &&
        existing.levels.length >= GameProgress.maxBatchLevels) {
      return false;
    }
    final projectedDelta = existing == null
        ? (_sectionsCount > 0 ? 1 : 0) +
              _LevelsSectionChunk.initialBytes(
                topology,
                levelEntryBytes,
                rankedEntryBytes,
                distinctFromGeneral: distinctFromGeneral,
              )
        : existing.deltaBytes(
            levelEntryBytes,
            rankedEntryBytes,
            distinctFromGeneral: distinctFromGeneral,
          );
    return totalBytes + projectedDelta <= GameProgress.maxBatchBytes;
  }

  void addLevel(
    PendingProgress source,
    String levelId,
    LevelAttempt attempt,
    LevelAttempt? rankedAttempt,
    int levelEntryBytes,
    int rankedEntryBytes, {
    required bool distinctFromGeneral,
  }) {
    final topology = source.game.topologyId;
    final existing = _levels[topology];
    if (existing == null) {
      final chunk = _LevelsSectionChunk(source);
      chunk.add(
        levelId,
        attempt,
        rankedAttempt,
        levelEntryBytes,
        rankedEntryBytes,
        distinctFromGeneral: distinctFromGeneral,
      );
      _levels[topology] = chunk;
      _sectionsCount++;
      _sectionsPayloadBytes += chunk.bytes;
      return;
    }
    final before = existing.bytes;
    existing.add(
      levelId,
      attempt,
      rankedAttempt,
      levelEntryBytes,
      rankedEntryBytes,
      distinctFromGeneral: distinctFromGeneral,
    );
    _sectionsPayloadBytes += existing.bytes - before;
  }

  List<PendingProgress> build() => [
    ..._highScores,
    for (final chunk in _levels.values) chunk.build(),
  ];
}

final class _LevelsSectionChunk {
  _LevelsSectionChunk(this.source)
    : _baseBytes =
          SyncProgressUseCase._utf8JsonBytes(source.game.topologyId) +
          1 +
          _GameBatchBuilder._levelsSectionShellBytes;

  final PendingProgress source;
  final int _baseBytes;
  final levels = <String, LevelAttempt>{};
  final ranked = <String, LevelAttempt>{};
  final revisions = <ResultKey, int>{};
  int _levelsBytes = 0;
  int _rankedBytes = 0;
  bool _hasDistinctRanked = false;

  static int initialBytes(
    String topology,
    int levelEntryBytes,
    int rankedEntryBytes, {
    required bool distinctFromGeneral,
  }) {
    final base =
        SyncProgressUseCase._utf8JsonBytes(topology) +
        1 +
        _GameBatchBuilder._levelsSectionShellBytes;
    final rankedExtra = distinctFromGeneral
        ? _GameBatchBuilder._rankedWrapperBytes + rankedEntryBytes
        : 0;
    return base + levelEntryBytes + rankedExtra;
  }

  int get bytes =>
      _baseBytes +
      _levelsBytes +
      (_hasDistinctRanked
          ? _GameBatchBuilder._rankedWrapperBytes + _rankedBytes
          : 0);

  int deltaBytes(
    int levelEntryBytes,
    int rankedEntryBytes, {
    required bool distinctFromGeneral,
  }) {
    final nextLevelsBytes =
        _levelsBytes + (levels.isEmpty ? 0 : 1) + levelEntryBytes;
    final nextRankedBytes =
        _rankedBytes +
        (rankedEntryBytes == 0
            ? 0
            : (ranked.isEmpty ? 0 : 1) + rankedEntryBytes);
    final nextDistinct = _hasDistinctRanked || distinctFromGeneral;
    final nextTotal =
        _baseBytes +
        nextLevelsBytes +
        (nextDistinct
            ? _GameBatchBuilder._rankedWrapperBytes + nextRankedBytes
            : 0);
    return nextTotal - bytes;
  }

  void add(
    String levelId,
    LevelAttempt attempt,
    LevelAttempt? rankedAttempt,
    int levelEntryBytes,
    int rankedEntryBytes, {
    required bool distinctFromGeneral,
  }) {
    _levelsBytes += (levels.isEmpty ? 0 : 1) + levelEntryBytes;
    levels[levelId] = attempt;
    if (rankedAttempt != null) {
      _rankedBytes += (ranked.isEmpty ? 0 : 1) + rankedEntryBytes;
      ranked[levelId] = rankedAttempt;
    }
    if (distinctFromGeneral) {
      _hasDistinctRanked = true;
    }
    final key = ResultKey.level(levelId);
    if (source.revisions[key] case final revision?) {
      revisions[key] = revision;
    }
  }

  PendingProgress build() => PendingProgress(
    source.game,
    LevelsProgress(levels, ranked: ranked),
    revisions,
  );
}
