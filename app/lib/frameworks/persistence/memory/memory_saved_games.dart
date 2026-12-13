import 'package:hexa_application/hexa_application.dart';

import 'package:hexa_engine/hexa_engine.dart';

import '../saved_game_storage.dart';
import 'memory_unit_of_work.dart';

/// The games in progress while the app does not save (RN-COM-114): they last
/// as long as the app is open.
final class MemorySavedGames implements SavedGameRepositoryFactory {
  final _games = <SavedGameKey, Object>{};

  final _order = MemoryUnitOfWork();

  @override
  ISavedGameRepository<TState> repositoryFor<TState>(
    IGameStateCodec<TState> codec,
  ) => _MemorySavedGameRepository<TState>(this);

  @override
  Future<bool> contains(SavedGameKey key) async => _games.containsKey(key);

  @override
  Future<String?> savedShapeOf(ProfileId profile) async {
    for (final key in _games.keys) {
      if (key.profile == profile) return key.game.topologyId;
    }
    return null;
  }
}

/// The saved games of one variant in [_all]. The states are immutable, so
/// they are kept as they are.
final class _MemorySavedGameRepository<TState>
    implements ISavedGameRepository<TState> {
  const _MemorySavedGameRepository(this._all);

  final MemorySavedGames _all;

  @override
  void scheduleSave(SavedGameKey key, SavedGame<TState> game) =>
      _all._games[key] = game;

  @override
  void delete(SavedGameKey key) => _all._games.remove(key);

  @override
  Future<void> flush({SavedGameKey? key}) async {}

  @override
  Future<R> ordered<R>(SavedGameKey key, Future<R> Function() work) =>
      _all._order.run(work);

  @override
  Future<void> writeImmediately(
    SavedGameKey key,
    SavedGame<TState>? game,
  ) async => game == null ? delete(key) : scheduleSave(key, game);

  @override
  Future<SavedGame<TState>?> load(SavedGameKey key) async =>
      switch (_all._games[key]) {
        final SavedGame<TState> game => game,
        _ => null,
      };

  @override
  Future<bool> contains(SavedGameKey key) => _all.contains(key);

  @override
  Future<bool> exists(ProfileId profile) async =>
      await _all.savedShapeOf(profile) != null;

  @override
  Future<String?> savedShapeOf(ProfileId profile) => _all.savedShapeOf(profile);
}
