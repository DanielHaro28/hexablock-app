import 'package:hexa_application/hexa_application.dart';

import 'level_family.dart';

/// Reads the common part of a level of the contract
/// (`docs/contracts/schemas/level.schema.json`, RN-COM-70, D-47) into a
/// [LevelDefinition], keeping its `variant` section as data (D-185).
///
/// It checks what the schema says about the common part, so a level that
/// does not follow the contract never reaches the use cases (RN-COM-71,
/// SEC-MOB-06): it throws a [FormatException] that names the field, never
/// its value. The variant section is checked by the variant's own mapper.
///
/// It lists no game: which games are played by levels, the prefix of their
/// ids and whether their levels may be for any cell shape come from the
/// [LevelFamily] each one registers (D-232, #372). A `gameId` with none is
/// not a game played by levels.
final class LevelMapper {
  /// The mapper of the games whose [LevelFamily] [_familyOf] finds.
  const LevelMapper(this._familyOf);

  final LevelFamilyOf _familyOf;

  /// The topologies a level may declare (`levelTopology`).
  static const _topologies = {
    'hex',
    'square',
    'tri',
    'cube',
    LevelDefinition.anyTopology,
  };

  /// The id of a level after its prefix (`levelId`): its topology and a
  /// number of 3 or 4 digits.
  static final _idAfterPrefix = RegExp(
    '^-(${_topologies.join('|')})-[0-9]{3,4}\$',
  );
  static const _fields = {
    'id',
    'gameId',
    'topology',
    'order',
    'version',
    'name',
    'variant',
  };
  static const _maxOrder = 9999, _maxName = 40;

  /// The level written as [json].
  ///
  /// Throws a [FormatException] if [json] does not follow the contract.
  LevelDefinition fromJson(Map<String, Object?> json) {
    final unknown = json.keys.where((key) => !_fields.contains(key));
    if (unknown.isNotEmpty) throw const FormatException('unknown level field');
    final family = switch (json['gameId']) {
      final String gameId =>
        _familyOf(gameId) ??
            (throw const FormatException('not a level-based game')),
      _ => throw const FormatException('malformed level'),
    };
    return switch (json) {
      {
        'id': final String id,
        'gameId': final String gameId,
        'topology': final String topology,
        'order': final int order,
        'version': final int version,
        'name': final Map<String, Object?> name,
        'variant': final Map<String, Object?> variant,
      } =>
        LevelDefinition(
          id: _checkedId(id, family),
          gameId: gameId,
          topology: _checkedTopology(topology, family),
          order: order >= 1 && order <= _maxOrder
              ? order
              : throw const FormatException('level order out of range'),
          version: version >= 1
              ? version
              : throw const FormatException('level version below 1'),
          name: _name(name),
          variant: variant,
        ),
      _ => throw const FormatException('malformed level'),
    };
  }

  /// The JSON of [level], as the contract writes it: what [fromJson] reads
  /// back into the same level (D-185, D-202).
  Map<String, Object?> toJson(LevelDefinition level) => {
    'id': level.id,
    'gameId': level.gameId,
    'topology': level.topology,
    'order': level.order,
    'version': level.version,
    'name': level.name,
    'variant': level.variant,
  };

  static String _checkedId(String id, LevelFamily family) {
    final prefix = family.idPrefix;
    if (!id.startsWith(prefix) ||
        !_idAfterPrefix.hasMatch(id.substring(prefix.length))) {
      throw const FormatException('level id does not follow the contract');
    }
    return id;
  }

  static String _checkedTopology(String topology, LevelFamily family) {
    if (!_topologies.contains(topology)) {
      throw const FormatException('unknown level topology');
    }
    if (topology == LevelDefinition.anyTopology && !family.anyTopology) {
      throw const FormatException('this game has no levels for any shape');
    }
    return topology;
  }

  static Map<String, String> _name(Map<String, Object?> json) => switch (json) {
    {'es': final String es, 'en': final String en}
        when json.length == 2 && _fits(es) && _fits(en) =>
      {'es': es, 'en': en},
    _ => throw const FormatException('malformed level name'),
  };

  static bool _fits(String text) => text.isNotEmpty && text.length <= _maxName;
}
