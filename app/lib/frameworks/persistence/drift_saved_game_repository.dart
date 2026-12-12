import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../../adapters/codecs/saved_json.dart';
import 'saved_game_store.dart';

/// The saved games of one variant on the device (D-37, D-156, ARQ-04 §8):
/// [IGameStateCodec] writes each state, and the app's [SavedGameStore]
/// queues the rows (D-110, D-172).
///
/// A saved game that cannot be read, because another version of its codec
/// wrote it or its row is damaged, is discarded with a warning; the
/// progress lives in other tables.
final class DriftSavedGameRepository<TState>
    implements ISavedGameRepository<TState> {
  /// The repository over [_store], writing states with [_codec].
  const DriftSavedGameRepository(this._store, this._codec);

  final SavedGameStore _store;
  final IGameStateCodec<TState> _codec;

  @override
  void scheduleSave(SavedGameKey key, SavedGame<TState> game) =>
      _store.save(key, () => _encode(game), _codec.version);

  @override
  void delete(SavedGameKey key) => _store.delete(key);

  @override
  Future<void> flush({SavedGameKey? key}) => _store.flush(key: key);

  @override
  Future<R> ordered<R>(SavedGameKey key, Future<R> Function() work) =>
      _store.ordered(key, work);

  @override
  Future<void> writeImmediately(SavedGameKey key, SavedGame<TState>? game) =>
      _store.writeImmediately(
        key,
        game == null ? null : () => _encode(game),
        _codec.version,
      );

  @override
  Future<SavedGame<TState>?> load(SavedGameKey key) async {
    final revision = _store.revisionOf(key);
    final record = await _store.read(key);
    if (record == null) return null;
    try {
      final codec = _codec;
      if (record.codecVersion == codec.version) {
        return _decode(record.stateJson, codec.decode);
      }
      if (codec is LegacyGameStateCodec<TState>) {
        return _decode(
          record.stateJson,
          (json) => codec.decodeLegacy(record.codecVersion, json),
        );
      }
      throw const FormatException('another codec version');
    } on FormatException catch (error) {
      _store.discard(key, error, revision: revision);
      return null;
    }
  }

  @override
  Future<bool> contains(SavedGameKey key) => _store.contains(key);

  @override
  Future<bool> exists(ProfileId profile) => _store.exists(profile);

  @override
  Future<String?> savedShapeOf(ProfileId profile) =>
      _store.savedShapeOf(profile);

  String _encode(SavedGame<TState> game) => jsonEncode({
    if (game.inRescue) 'inRescue': true,
    'state': _codec.encode(game.state),
    'undo': switch (game.undo) {
      null => null,
      final undo => {
        'undo': [for (final state in undo.undoStates) _codec.encode(state)],
        'redo': [for (final state in undo.redoStates) _codec.encode(state)],
      },
    },
    'activeTimeMs': game.activeTime?.inMilliseconds,
  });

  SavedGame<TState> _decode(
    String stateJson,
    TState Function(Map<String, Object?>) decodeState,
  ) => switch (jsonDecode(stateJson)) {
    final Map<String, Object?> json &&
        {
          'state': final Map<String, Object?> state,
          'undo': final undo,
          'activeTimeMs': final int? activeTime,
        } =>
      SavedGame(
        decodeState(state),
        inRescue: switch (json) {
          {'inRescue': final bool flag} => flag,
          {'inRescue': _} => invalidSavedGame(),
          _ => false,
        },
        undo: _history(undo, decodeState),
        activeTime: activeTime == null
            ? null
            : Duration(milliseconds: activeTime),
      ),
    _ => invalidSavedGame(),
  };

  UndoSnapshot<TState>? _history(
    Object? json,
    TState Function(Map<String, Object?>) decodeState,
  ) => switch (json) {
    null => null,
    {'undo': final List<Object?> undo, 'redo': final List<Object?> redo} =>
      UndoSnapshot(
        undoStates: _states(undo, decodeState),
        redoStates: _states(redo, decodeState),
      ),
    _ => invalidSavedGame(),
  };

  List<TState> _states(
    List<Object?> states,
    TState Function(Map<String, Object?>) decodeState,
  ) => [
    for (final state in states)
      switch (state) {
        final Map<String, Object?> json => decodeState(json),
        _ => invalidSavedGame(),
      },
  ];
}
