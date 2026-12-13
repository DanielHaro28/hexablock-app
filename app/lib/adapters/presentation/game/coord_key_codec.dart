import 'dart:convert';

import 'package:hexa_engine/hexa_engine.dart';

import '../../mappers/coord_of.dart';

/// Translates topology coordinates [C] to and from opaque `String` keys
/// without exposing coordinate types or topology geometry to the UI (T-35,
/// RNF-04).
final class CoordKeyCodec<C extends Coord> {
  CoordKeyCodec(this._coordOf, this._cellOf);

  final CoordOf<C> _coordOf;
  final CellOf<C> _cellOf;

  final Map<C, String> _encodeCache = {};
  final Map<String, C> _decodeCache = {};

  /// Encodes [coord] as a stable opaque string key.
  String encode(C coord) => _encodeCache.putIfAbsent(coord, () {
    final key = jsonEncode(_cellOf(coord));
    _decodeCache.putIfAbsent(key, () => coord);
    return key;
  });

  /// Decodes an opaque [coordKey] produced by [encode] back to [C].
  C decode(String coordKey) => _decodeCache.putIfAbsent(coordKey, () {
    final raw = jsonDecode(coordKey);
    if (raw is! List) {
      throw FormatException('Expected coordinate array, got $coordKey');
    }
    return _coordOf([
      for (final value in raw)
        if (value is num)
          value.toInt()
        else
          throw FormatException(
            'Expected numeric coordinate element, got $coordKey',
          ),
    ]);
  });
}
