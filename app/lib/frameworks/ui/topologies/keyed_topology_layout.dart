import 'dart:ui';

import 'package:hexa_engine/hexa_engine.dart';

import '../../../adapters/presentation/game/coord_key_codec.dart';
import '../board/topology_layout.dart';

/// Adapts a typed [TopologyLayout] into a `TopologyLayout<String>` keyed by
/// opaque `coordKey` values (T-35, RNF-04).
///
/// Decodes any valid `coordKey` via [CoordKeyCodec], so normalized tray piece
/// cells and off-board drag coordinates resolve identically to board cells.
final class KeyedTopologyLayout<C extends Coord>
    implements TopologyLayout<String> {
  const KeyedTopologyLayout(this._inner, this._codec);

  final TopologyLayout<C> _inner;
  final CoordKeyCodec<C> _codec;

  @override
  Offset centerOf(String cell) => _inner.centerOf(_codec.decode(cell));

  @override
  List<Offset> cornersOf(String cell) => _inner.cornersOf(_codec.decode(cell));

  @override
  String cellAt(Offset point) => _codec.encode(_inner.cellAt(point));
}
