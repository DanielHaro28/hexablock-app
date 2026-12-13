import 'package:hexa_application/hexa_application.dart';

/// A saved game as persisted by the storage driver.
typedef SavedGameRecord = ({String stateJson, int codecVersion, int savedAt});

/// Driver for queued, per-key saved game persistence (D-110, D-172).
///
/// The driver owns ordering, pending writes, retry on [flush], and safe
/// error logging; the repository owns JSON envelope encoding/decoding.
abstract interface class SavedGameStorage {
  /// Queues a save for [key] whose [encode] runs on the write queue.
  void save(SavedGameKey key, String Function() encode, int codecVersion);

  /// Queues the removal of [key].
  void delete(SavedGameKey key);

  /// Current operation counter for [key], passed to [discard].
  int revisionOf(SavedGameKey key);

  /// Discards an unreadable saved game for [key] unless a newer operation
  /// happened after [revision].
  void discard(SavedGameKey key, Object error, {required int revision});

  /// Flushes pending writes (or only [key]) and throws [PersistenceException]
  /// if any write fails.
  Future<void> flush({SavedGameKey? key});

  /// Serializes [work] with pending operations for [key].
  Future<R> ordered<R>(SavedGameKey key, Future<R> Function() work);

  /// Writes or deletes [key] immediately inside the caller's transaction.
  Future<void> writeImmediately(
    SavedGameKey key,
    String Function()? encode,
    int codecVersion,
  );

  /// Reads the saved record for [key], preferring any pending operation.
  Future<SavedGameRecord?> read(SavedGameKey key);

  /// Whether [key] currently has a saved game (considering pending operations).
  Future<bool> contains(SavedGameKey key);

  /// Whether [profile] has any saved game (considering pending operations).
  Future<bool> exists(ProfileId profile);

  /// The topology of a saved game of [profile], or `null` if none exists.
  Future<String?> savedShapeOf(ProfileId profile);
}
