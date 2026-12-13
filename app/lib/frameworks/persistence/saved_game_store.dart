import 'dart:async';

import 'package:drift/drift.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../adapters/repositories/local_saved_game_repository.dart';
import '../../adapters/repositories/stores/saved_game_storage.dart';
import 'app_database.dart';
import 'drift_error.dart';
import 'saved_game_storage.dart';

/// The queue of the saved games over `saved_games` (D-110, D-172).
///
/// There is one for the app, so the writes of every game screen go in order
/// and a write still pending outlives the screen that asked for it. It keeps
/// only the last operation of each key, writes it after the caller's turn
/// and, if that fails, keeps it pending and logs a warning with the type of
/// the error only.
final class SavedGameStore
    implements SavedGameStorage, SavedGameRepositoryFactory {
  /// The queue over [_db], logging to [_logger].
  SavedGameStore(this._db, this._clock, this._logger);

  @override
  ISavedGameRepository<TState> repositoryFor<TState>(
    IGameStateCodec<TState> codec,
  ) => LocalSavedGameRepository<TState>(this, codec);

  final AppDatabase _db;
  final IClock _clock;
  final ILogger _logger;

  final Map<SavedGameKey, _Write> _pending = {};

  // How many operations each key was asked for.
  final Map<SavedGameKey, int> _revisions = {};

  // Ends when every write asked for so far was tried; it never fails. It is
  // `null` until the first one, so the queue runs in the zone of whoever
  // writes and not in the one that built the store.
  Future<void>? _queue;

  Future<void> get _previous => _queue ?? Future<void>.value();

  /// Queues the game that [encode] writes as the saved game of [key].
  /// [encode] runs later, in the queue, so the state it reads must be
  /// immutable, as the states of the engine are.
  @override
  void save(SavedGameKey key, String Function() encode, int codecVersion) {
    final savedAt = _clock.now().toUtc().millisecondsSinceEpoch;
    _schedule(
      key,
      _Write(
        () =>
            (stateJson: encode(), codecVersion: codecVersion, savedAt: savedAt),
      ),
    );
  }

  /// Queues the removal of the saved game of [key].
  @override
  void delete(SavedGameKey key) => _schedule(key, const _Write(null));

  /// Which operations [key] had so far, to give to [discard].
  @override
  int revisionOf(SavedGameKey key) => _revisions[key] ?? 0;

  /// Removes the saved game of [key], which cannot be read any more because
  /// of [error] (ARQ-04 §8), unless [key] had another operation after
  /// [revision]: what was read is then not what is kept any more.
  @override
  void discard(SavedGameKey key, Object error, {required int revision}) {
    _warn('Saved game discarded', error);
    if (revisionOf(key) == revision) delete(key);
  }

  /// Writes what is pending, the writes that failed before included, and
  /// throws a [PersistenceException] if any of them fails.
  @override
  Future<void> flush({SavedGameKey? key}) {
    final flushed = _previous.then((_) async {
      var failed = false;
      for (final entry in _pending.entries.toList()) {
        if (key != null && entry.key != key) continue;
        if (!await _apply(entry.key, entry.value)) failed = true;
      }
      if (failed) throw const PersistenceException();
    });
    _queue = flushed.then<void>((_) {}, onError: (Object _) {});
    return flushed;
  }

  /// Keep the transaction itself on the queue. A flush followed by an
  /// independent transaction leaves a gap for a delayed save or another
  /// paid turn. Only retry the operation outstanding at reservation time.
  @override
  Future<R> ordered<R>(SavedGameKey key, Future<R> Function() work) {
    final prior = _pending[key];
    final result = _previous.then((_) async {
      if (prior != null && !await _apply(key, prior)) {
        throw const PersistenceException();
      }
      return work();
    });
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  /// Writes in the caller's transaction after earlier queued writes have
  /// been flushed. The paid move and its spend can then commit together.
  @override
  Future<void> writeImmediately(
    SavedGameKey key,
    String Function()? encode,
    int codecVersion,
  ) async {
    if (_pending.containsKey(key)) throw const PersistenceException();
    _revisions[key] = revisionOf(key) + 1;
    await runDrift(
      () => _persist(
        key,
        encode == null
            ? null
            : (
                stateJson: encode(),
                codecVersion: codecVersion,
                savedAt: _clock.now().toUtc().millisecondsSinceEpoch,
              ),
      ),
    );
  }

  /// The saved game of [key]: the pending operation counts before the row.
  @override
  Future<SavedGameRecord?> read(SavedGameKey key) => runDrift(() async {
    final pending = _pending[key];
    if (pending != null) return pending.record?.call();
    final row = await (_db.select(
      _db.savedGames,
    )..where((row) => _matches(row, key))).getSingleOrNull();
    return row == null
        ? null
        : (
            stateJson: row.stateJson,
            codecVersion: row.codecVersion,
            savedAt: row.savedAt,
          );
  });

  /// Whether [key] has a saved game: the pending operation counts before
  /// the row, whose state is not read.
  @override
  Future<bool> contains(SavedGameKey key) => runDrift(() async {
    final pending = _pending[key];
    if (pending != null) return pending.record != null;
    final table = _db.savedGames;
    final row =
        await (_db.selectOnly(table)
              ..addColumns([table.gameId])
              ..where(_matches(table, key)))
            .getSingleOrNull();
    return row != null;
  });

  /// Whether [profile] has a saved game, counting the pending operations
  /// before the rows.
  @override
  Future<bool> exists(ProfileId profile) async =>
      await savedShapeOf(profile) != null;

  @override
  Future<String?> savedShapeOf(ProfileId profile) => runDrift(() async {
    // Taken before reading: a write that ends meanwhile says the same.
    final pending = {
      for (final MapEntry(:key, :value) in _pending.entries)
        if (key.profile == profile) key.game: value.record != null,
    };
    // Only the key of each row: its state may be large.
    final table = _db.savedGames;
    final rows =
        await (_db.selectOnly(table)
              ..addColumns([table.gameId, table.topology])
              ..where(table.profileId.equals(profile.value)))
            .get();
    final games = {
      for (final row in rows)
        GameKey(row.read(table.gameId)!, row.read(table.topology)!): true,
      ...pending,
    };
    for (final MapEntry(:key, value: saved) in games.entries) {
      if (saved) return key.topologyId;
    }
    return null;
  });

  void _schedule(SavedGameKey key, _Write write) {
    _pending[key] = write;
    _revisions[key] = revisionOf(key) + 1;
    _queue = _previous
        .then<void>((_) => _apply(key, write))
        .then<void>((_) {}, onError: (Object _) {});
  }

  /// Writes [write] unless a newer operation replaced it; whether nothing
  /// failed.
  Future<bool> _apply(SavedGameKey key, _Write write) async {
    if (!identical(_pending[key], write)) return true;
    try {
      await _persist(key, write.record?.call());
    } catch (error) {
      _warn('Saved game write failed', error);
      return false;
    }
    if (identical(_pending[key], write)) _pending.remove(key);
    return true;
  }

  Future<void> _persist(SavedGameKey key, SavedGameRecord? record) async {
    if (record == null) {
      await (_db.delete(
        _db.savedGames,
      )..where((row) => _matches(row, key))).go();
      return;
    }
    await _db
        .into(_db.savedGames)
        .insertOnConflictUpdate(
          SavedGamesCompanion.insert(
            profileId: key.profile.value,
            gameId: key.game.gameId,
            topology: key.game.topologyId,
            stateJson: record.stateJson,
            codecVersion: record.codecVersion,
            savedAt: record.savedAt,
          ),
        );
  }

  // Only the type: the message of a database error may hold the statement
  // and its values (D-172).
  void _warn(String message, Object error) => _logger.log(
    LogEntry.warning(message, {'errorType': '${error.runtimeType}'}),
  );

  static Expression<bool> _matches(SavedGames row, SavedGameKey key) =>
      row.profileId.equals(key.profile.value) &
      row.gameId.equals(key.game.gameId) &
      row.topology.equals(key.game.topologyId);
}

/// A pending operation of a key: the row to write, or `null` to remove it.
final class _Write {
  const _Write(this.record);

  final SavedGameRecord Function()? record;
}
