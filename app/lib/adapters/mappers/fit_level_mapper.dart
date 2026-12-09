import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import 'contract_values.dart';
import 'coord_of.dart';

/// Reads the section of a Hexa Fit level (RN-HF-11) and builds the level
/// with the domain's [FitLevelBuilder], as its director (ARQ-02 §11).
///
/// It checks what the contract's `fitVariant` says, so a level outside the
/// contract fails with a [FormatException] that names no value
/// (SEC-MOB-06). The rules of RN-HF-12 are the builder's, which throws an
/// [InvalidFitLevel].
final class FitLevelMapper {
  /// The mapper.
  const FitLevelMapper();

  static const _fields = {'figure', 'pieces', 'starThresholds', 'solution'};
  // The bounds of `fitVariant` in `level.schema.json`. The cells of a piece
  // are also a rule (RN-HF-12 b, `FitLevelBuilder.maxPieceCells`): both
  // change together.
  static const _maxFigure = 100, _maxPieces = 20, _maxPieceCells = 6;
  static final _pieceId = RegExp(r'^[A-Za-z0-9_-]{1,8}$');

  /// The Fit level of [level] on [topology], with cells read by [coordOf].
  ///
  /// Throws a [FormatException] if the section does not follow the contract
  /// and an [InvalidFitLevel] if it breaks RN-HF-12.
  FitLevel<C> fromDefinition<C extends Coord>(
    LevelDefinition level,
    GridTopology<C> topology,
    CoordOf<C> coordOf,
  ) {
    final json = level.variant;
    if (json.keys.any((key) => !_fields.contains(key))) {
      throw const FormatException('unknown Hexa Fit field');
    }
    List<C> cells(Object? json, int max) => [
      for (final cell in readContractCells(json, 1, max)) coordOf(cell),
    ];
    final builder = FitLevelBuilder(topology)
      ..withId(level.id)
      ..withOrder(level.order)
      ..withFigure(cells(json['figure'], _maxFigure))
      ..withStarThresholds(_thresholds(json['starThresholds']));
    for (final (id, color, shape) in _pieces(json['pieces'])) {
      builder.withPiece(id, cells(shape, _maxPieceCells), FitColor(color));
    }
    switch (json['solution']) {
      case final Map<String, Object?> solution
          when solution.isNotEmpty && solution.length <= _maxPieces:
        for (final MapEntry(:key, :value) in solution.entries) {
          builder.withSolution(_id(key), cells(value, _maxPieceCells));
        }
      default:
        throw const FormatException('malformed Hexa Fit solution');
    }
    return builder.build();
  }

  static StarThresholds _thresholds(Object? json) => switch (json) {
    {'moves': final int moves, 'timeMs': final int timeMs}
        when json.length == 2 && moves >= 1 && timeMs >= 1 =>
      StarThresholds(
        moves: moves,
        time: Duration(milliseconds: timeMs),
      ),
    _ => throw const FormatException('malformed Hexa Fit thresholds'),
  };

  static List<(String, String, Object?)> _pieces(Object? json) =>
      switch (json) {
        final List<Object?> pieces
            when pieces.isNotEmpty && pieces.length <= _maxPieces =>
          [for (final piece in pieces) _piece(piece)],
        _ => throw const FormatException('malformed Hexa Fit pieces'),
      };

  static (String, String, Object?) _piece(Object? json) => switch (json) {
    {
      'id': final String id,
      'color': final String color,
      'shape': final Object? shape,
    }
        when json.length == 3 && contractColors.contains(color) =>
      (_id(id), color, shape),
    _ => throw const FormatException('malformed Hexa Fit piece'),
  };

  static String _id(String id) => _pieceId.hasMatch(id)
      ? id
      : throw const FormatException('malformed Hexa Fit piece id');
}
