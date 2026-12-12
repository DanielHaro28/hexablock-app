import 'package:hexa_application/hexa_application.dart';

/// The sync queue of the device in memory, for the use case tests (D-56).
///
/// It keeps each result (a record or a level) by profile and game with its
/// pending mark and its revision, as `level_results` and `records` do in
/// Drift (ARQ-04 §2, D-49), so a test checks what the device ends up with
/// and not how it was called (Khorikov, p. 37).
final class FakeSyncOutbox implements ISyncOutbox {
  final _rows = <(ProfileId, GameKey, ResultKey), _Row>{};

  /// What [pending], [markSent] and [keepConfirmed] throw, if set, and
  /// forgetting the progress of a profile through [repository].
  AppException? failure;

  /// Keeps [progress] of [profile] in [game], as saving it does: each of
  /// its results takes the next revision and is pending if [pending].
  void keep(
    ProfileId profile,
    GameKey game,
    VariantProgress progress, {
    bool pending = true,
  }) {
    for (final (key, value) in _resultsOf(progress)) {
      final before = _rows[(profile, game, key)];
      _rows[(profile, game, key)] = _Row(
        value,
        pending: pending,
        revision: (before?.revision ?? 0) + 1,
      );
    }
  }

  /// The progress of [profile] in [game] on the device, or `null`.
  VariantProgress? progressOf(ProfileId profile, GameKey game) =>
      _progressOf(_rowsOf(profile, game));

  /// The results of [profile] in [game] that are still pending.
  Set<ResultKey> pendingOf(ProfileId profile, GameKey game) => {
    for (final MapEntry(:key, :value) in _rowsOf(profile, game).entries)
      if (value.pending) key,
  };

  @override
  Future<List<PendingProgress>> pending(ProfileId profile) async {
    if (failure case final failure?) throw failure;
    final games = {
      for (final (owner, game, _) in _rows.keys)
        if (owner == profile) game,
    };
    return [
      for (final game in games)
        if (_pendingOf(profile, game) case final rows when rows.isNotEmpty)
          PendingProgress(game, _progressOf(rows)!, {
            for (final MapEntry(:key, :value) in rows.entries)
              key: value.revision,
          }),
    ];
  }

  @override
  Future<int> markSent(
    ProfileId profile,
    PendingProgress sent,
    VariantProgress consolidated,
  ) async {
    if (failure case final failure?) throw failure;
    final answered = {
      for (final (key, value) in _resultsOf(consolidated)) key: value,
    };
    var confirmed = 0;
    for (final MapEntry(:key, value: revision) in sent.revisions.entries) {
      final row = _rows[(profile, sent.game, key)];
      final value = answered[key];
      if (row == null || value == null || row.revision != revision) continue;
      _rows[(profile, sent.game, key)] = _Row(
        value,
        pending: false,
        revision: row.revision,
      );
      confirmed++;
    }
    return confirmed;
  }

  @override
  Future<int> keepConfirmed(
    ProfileId profile,
    GameKey game,
    VariantProgress results,
  ) async {
    if (failure case final failure?) throw failure;
    if (results case LevelsProgress(levels: Map(isEmpty: true))) {
      throw StateError('keepConfirmed needs at least one result');
    }
    var kept = 0;
    for (final (key, value) in _resultsOf(results)) {
      final before = _rows[(profile, game, key)];
      _rows[(profile, game, key)] = _Row(
        value,
        pending: false,
        revision: (before?.revision ?? 0) + 1,
      );
      kept++;
    }
    return kept;
  }

  /// The device's progress as `IProgressRepository` reads it: the same
  /// rows, as `DriftProgressRepository` and `DriftSyncOutbox` share their
  /// tables.
  IProgressRepository get repository => _OutboxRepository(this);

  Map<ResultKey, _Row> _rowsOf(ProfileId profile, GameKey game) => {
    for (final MapEntry(:key, :value) in _rows.entries)
      if (key.$1 == profile && key.$2 == game) key.$3: value,
  };

  Map<ResultKey, _Row> _pendingOf(ProfileId profile, GameKey game) => {
    for (final MapEntry(:key, :value) in _rowsOf(profile, game).entries)
      if (value.pending) key: value,
  };

  static Iterable<(ResultKey, Object)> _resultsOf(VariantProgress progress) =>
      switch (progress) {
        HighScoreProgress() => [(const ResultKey.record(), progress)],
        LevelsProgress(:final levels, :final ranked) => [
          for (final MapEntry(:key, :value) in levels.entries)
            (ResultKey.level(key), (overall: value, ranked: ranked[key])),
        ],
      };

  static VariantProgress? _progressOf(Map<ResultKey, _Row> rows) {
    if (rows.isEmpty) return null;
    if (rows[const ResultKey.record()]?.value case final HighScoreProgress r) {
      return r;
    }
    final levels = <String, LevelAttempt>{};
    final ranked = <String, LevelAttempt>{};
    for (final MapEntry(:key, :value) in rows.entries) {
      if ((key.levelId, value.value) case (
        final id?,
        (overall: final LevelAttempt overall, ranked: final rankedAttempt),
      )) {
        levels[id] = overall;
        if (rankedAttempt case final LevelAttempt attempt) ranked[id] = attempt;
      }
    }
    return LevelsProgress(levels, ranked: ranked);
  }
}

/// The progress of [_outbox] read and saved as `IProgressRepository` does:
/// a save of an account marks its results as pending, and a guest's never
/// (D-209).
final class _OutboxRepository implements IProgressRepository {
  const _OutboxRepository(this._outbox);

  final FakeSyncOutbox _outbox;

  @override
  Future<VariantProgress?> load(ProfileId profile, GameKey game) async =>
      _outbox.progressOf(profile, game);

  @override
  Future<Map<GameKey, VariantProgress>> all(ProfileId profile) async => {
    for (final (owner, game, _) in _outbox._rows.keys)
      if (owner == profile)
        if (_outbox.progressOf(profile, game) case final progress?)
          game: progress,
  };

  @override
  Future<void> save(
    ProfileId profile,
    GameKey game,
    VariantProgress progress,
  ) async {
    // As `DriftProgressRepository` does, a result that did not change (a
    // level's attempt or the record) keeps its pending mark and revision.
    final before = _outbox.progressOf(profile, game);
    final changed = switch ((before, progress)) {
      (final LevelsProgress old, final LevelsProgress incoming) =>
        _changedLevels(old, incoming),
      (final HighScoreProgress old, HighScoreProgress()) when old == progress =>
        null,
      _ => progress,
    };
    if (changed == null) return;
    _outbox.keep(profile, game, changed, pending: profile != ProfileId.guest);
  }

  static LevelsProgress _changedLevels(
    LevelsProgress old,
    LevelsProgress incoming,
  ) {
    final levels = {
      for (final MapEntry(:key, :value) in incoming.levels.entries)
        if (old.levels[key] != value || old.ranked[key] != incoming.ranked[key])
          key: value,
    };
    return LevelsProgress(
      levels,
      ranked: {
        for (final id in levels.keys)
          if (incoming.ranked[id] case final attempt?) id: attempt,
      },
    );
  }

  @override
  Future<void> remove(ProfileId profile, GameKey game) async {
    if (_outbox.failure case final failure?) throw failure;
    _outbox._rows.removeWhere((key, _) => key.$1 == profile && key.$2 == game);
  }
}

/// A result kept on the device: a record or the two attempts of a level.
final class _Row {
  const _Row(this.value, {required this.pending, required this.revision});

  final Object value;
  final bool pending;
  final int revision;
}
