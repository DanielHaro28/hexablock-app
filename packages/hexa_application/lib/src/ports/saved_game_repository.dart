import 'package:hexa_engine/hexa_engine.dart';

import '../game_keys.dart';

/// Whether there is a game to continue, without reading it (D-218): the
/// home screen asks about every variant and knows none of their states.
abstract interface class ISavedGameIndex {
  /// Whether [key] has a saved game, counting its pending save or removal
  /// first (D-172). It does not read the game, so one that turns out to be
  /// damaged counts too.
  Future<bool> contains(SavedGameKey key);

  /// The topology id of a saved game of [profile], in any variant, or
  /// `null` if it has none (RN-TOP-31, RN-COM-113), counting the pending
  /// saves and removals first (D-172).
  Future<String?> savedShapeOf(ProfileId profile);
}

/// Where the game in progress is kept on the device (D-37, ARQ-03 §4).
///
/// [scheduleSave] and [delete] do not wait: the adapter queues them, keeps
/// only the last one of each [SavedGameKey] and writes it, so saving never
/// delays the screen. [delete] goes through the same queue, so a finished
/// game never comes back (D-110). [flush] waits until the queue is written.
///
/// A write that fails in the queue happens after the use case returned, so
/// it cannot become a `Left` (D-172). The adapter therefore:
///
/// - never lets it escape: [scheduleSave] and [delete] do not throw, and the
///   queue leaves no error unhandled;
/// - logs it as a warning with `error.runtimeType` only: never the error's
///   `toString()` or message (a database error may hold the statement and
///   its values), the key or the profile. It lives in layer 4, like the
///   handlers of the errors outside a use case (D-163);
/// - keeps the failed operation as the pending one of its key, so the next
///   operation on that key replaces it (a save writes the whole game) or
///   [flush] writes it again, and keeps the queue working;
/// - answers [load], [exists], [contains] and [savedShapeOf] with what is
///   pending before what is written, so a finished game whose removal failed is not offered to
///   continue while the app runs.
///
/// If the app dies with a removal still pending, the finished game is on
/// disk when it opens again: an accepted risk, since avoiding it is the
/// option of D-110 that was discarded.
abstract interface class ISavedGameRepository<TState>
    implements ISavedGameIndex {
  /// Queues [game] as the saved game of [key], replacing the one before.
  /// It never throws (D-172).
  void scheduleSave(SavedGameKey key, SavedGame<TState> game);

  /// Queues the removal of the saved game of [key] (RN-COM-35). It never
  /// throws (D-172).
  void delete(SavedGameKey key);

  /// Writes the pending saves and removals, including earlier failures.
  /// With a [key], retries only that game's pending operation.
  ///
  /// Throws a `PersistenceException` if any of them fails, new or retried;
  /// the ones that failed stay pending (D-172).
  Future<void> flush({SavedGameKey? key});

  /// Reserves the queue through the commit of [work]. Earlier writes for
  /// [key] must succeed first. Never flush from inside [work].
  Future<R> ordered<R>(SavedGameKey key, Future<R> Function() work);

  /// Writes [game], or removes the saved game when it is `null`, in the
  /// caller's unit of work (RN-POD-13). Flush the earlier queued writes
  /// before opening that unit. A failed write throws and is not queued.
  Future<void> writeImmediately(SavedGameKey key, SavedGame<TState>? game);

  /// The saved game of [key], or `null` if there is none: a pending save or
  /// removal of [key] counts before what is written (D-172).
  Future<SavedGame<TState>?> load(SavedGameKey key);

  /// Whether [profile] has a saved game in any variant (RN-COM-113),
  /// counting the pending saves and removals first (D-172).
  Future<bool> exists(ProfileId profile);
}
