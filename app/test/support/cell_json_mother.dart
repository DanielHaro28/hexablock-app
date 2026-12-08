import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexablock_app/adapters/codecs/cell_json.dart';

/// Writes and reads hexagon cells as the app does: `[q, r]` (D-219).
abstract final class CellJsonMother {
  static const hex = CellJson<HexCoord>(HexTopology(), _read, _write);

  static HexCoord _read(List<int> cell) => switch (cell) {
    [final q, final r] => HexCoord(q, r),
    _ => throw const FormatException('expected [q, r]'),
  };

  static List<int> _write(HexCoord cell) => [cell.q, cell.r];
}
