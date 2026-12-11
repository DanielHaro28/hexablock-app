import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexablock_app/adapters/codecs/fit_state_codec.dart';
import 'package:hexablock_app/adapters/codecs/lines_state_codec.dart';
import 'package:hexablock_app/adapters/codecs/merge_state_codec.dart';
import 'package:hexablock_app/adapters/codecs/sort_state_codec.dart';

import 'cell_json_mother.dart';

/// A saved game written and read back, as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1, ARQ-04 §8).
///
/// `given…` set the state and what changes in what was saved; the `when…`
/// writes the state as the device keeps it, as JSON text, and reads it back;
/// `then…` check what was read. This class builds the codecs, so a
/// constructor that changes is fixed here and in no test.
final class StateCodecTestApi<TState> {
  StateCodecTestApi._(this._codec);

  /// The codec of Hexa Fit on hexagons.
  static StateCodecTestApi<FitState<HexCoord>> fit() =>
      StateCodecTestApi._(const FitStateCodec(CellJsonMother.hex));

  /// The codec of Hexa Lines on hexagons.
  static StateCodecTestApi<LinesState<HexCoord>> lines() =>
      StateCodecTestApi._(const LinesStateCodec(CellJsonMother.hex));

  /// The codec of Hexa Merge on hexagons.
  static StateCodecTestApi<MergeState<HexCoord>> merge() =>
      StateCodecTestApi._(const MergeStateCodec(CellJsonMother.hex));

  /// The codec of Hexa Sort on hexagons.
  static StateCodecTestApi<SortState<HexCoord>> sort() =>
      StateCodecTestApi._(const SortStateCodec(CellJsonMother.hex));

  final IGameStateCodec<TState> _codec;
  final List<(List<String>, Object?)> _changes = [];
  final Set<String> _omittedFields = {};
  TState? _state;
  TState? _read;
  Object? _error;

  /// The state that is saved.
  StateCodecTestApi<TState> givenTheState(TState state) {
    _state = state;
    return this;
  }

  /// What was saved holds [value] at [path], a field inside the others.
  StateCodecTestApi<TState> givenTheSavedFieldIs(
    List<String> path,
    Object? value,
  ) {
    _changes.add((path, value));
    return this;
  }

  StateCodecTestApi<TState> givenTheSavedStateHasNoField(String field) {
    _omittedFields.add(field);
    return this;
  }

  /// Writes the state and reads it back from its JSON text.
  void whenItIsSavedAndReadBack({int? legacyVersion}) {
    final state = _state ?? fail('no givenTheState');
    final json = _asMap(jsonDecode(jsonEncode(_codec.encode(state))));
    _omittedFields.forEach(json.remove);
    for (final (path, value) in _changes) {
      var field = json;
      for (final name in path.take(path.length - 1)) {
        field = _asMap(field[name]);
      }
      field[path.last] = value;
    }
    try {
      _read = switch ((_codec, legacyVersion)) {
        (final LegacyGameStateCodec<TState> codec, final int version) =>
          codec.decodeLegacy(version, json),
        (_, null) => _codec.decode(json),
        _ => fail('codec does not support legacy versions'),
      };
    } on FormatException catch (error) {
      _error = error;
    }
  }

  /// The state read is the one saved.
  void thenTheStateReadIsTheSame() => expect(_theRead, _state);

  /// [draw] gets the same from the state read as from the one saved: the
  /// next piece of its generator (RN-COM-42).
  void thenTheNextDrawIsTheSame(Object? Function(TState state) draw) =>
      expect(draw(_theRead), draw(_state ?? fail('no givenTheState')));

  /// What was saved is refused.
  void thenItIsRefused() => expect(_error, isA<FormatException>());

  TState get _theRead =>
      _read ?? fail('Nothing was read: ${_error ?? 'no when…'}');

  static Map<String, Object?> _asMap(Object? json) => switch (json) {
    final Map<String, Object?> map => map,
    _ => fail('not a JSON object: $json'),
  };
}
