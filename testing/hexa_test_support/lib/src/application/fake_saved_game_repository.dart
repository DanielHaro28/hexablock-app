import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

/// A saved-game repository in memory for the use case tests (D-56).
///
/// It keeps the games by key, as the real one does, so a test checks what is
/// saved with [savedAt], not which methods were called (D-176; Khorikov,
/// p. 37). Saving and deleting take effect at once, so [flush] has nothing
/// to wait for, unless [holdSaves] makes each save wait for [flush], like
/// the real queue that writes after the use case answered (D-37).
final class FakeSavedGameRepository<TState>
    implements ISavedGameRepository<TState> {
  /// An empty repository, or one that already has [saved].
  FakeSavedGameRepository([Map<SavedGameKey, SavedGame<TState>>? saved])
    : _saved = {...?saved};

  final Map<SavedGameKey, SavedGame<TState>> _saved;

  /// The saves that wait for [flush], while [holdSaves] holds them.
  final Map<SavedGameKey, SavedGame<TState>> _waiting = {};
  bool _holding = false;
  bool _flushFails = false;

  /// From now on each save waits until [flush] writes it.
  void holdSaves() => _holding = true;

  /// From now on [flush] fails, as a device that cannot write (D-172).
  void failFlushes() => _flushFails = true;

  /// The game saved under [key], if any.
  SavedGame<TState>? savedAt(SavedGameKey key) => _saved[key];

  @override
  void scheduleSave(SavedGameKey key, SavedGame<TState> game) {
    if (_holding) {
      _waiting[key] = game;
    } else {
      _saved[key] = game;
    }
  }

  @override
  void delete(SavedGameKey key) {
    _waiting.remove(key);
    _saved.remove(key);
  }

  @override
  Future<void> flush({SavedGameKey? key}) async {
    if (_flushFails) throw const PersistenceException();
    if (key == null) {
      _saved.addAll(_waiting);
      _waiting.clear();
    } else if (_waiting.remove(key) case final game?) {
      _saved[key] = game;
    }
  }

  @override
  Future<R> ordered<R>(SavedGameKey key, Future<R> Function() work) async {
    await flush(key: key);
    return work();
  }

  @override
  Future<void> writeImmediately(
    SavedGameKey key,
    SavedGame<TState>? game,
  ) async {
    if (game == null) {
      delete(key);
    } else {
      _saved[key] = game;
    }
  }

  @override
  Future<SavedGame<TState>?> load(SavedGameKey key) async => _saved[key];

  @override
  Future<bool> contains(SavedGameKey key) async => _saved.containsKey(key);

  @override
  Future<bool> exists(ProfileId profile) async =>
      _saved.keys.any((key) => key.profile == profile);

  @override
  Future<String?> savedShapeOf(ProfileId profile) async {
    for (final key in _saved.keys) {
      if (key.profile == profile) return key.game.topologyId;
    }
    return null;
  }
}
