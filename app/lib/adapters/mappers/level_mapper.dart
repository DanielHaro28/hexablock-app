import 'package:hexa_application/hexa_application.dart';

/// Reads the common part of a level of the contract
/// (`docs/contracts/schemas/level.schema.json`, RN-COM-70, D-47) into a
/// [LevelDefinition], keeping its `variant` section as data (D-185).
///
/// It checks what the schema says about the common part, so a level that
/// does not follow the contract never reaches the use cases (RN-COM-71,
/// SEC-MOB-06): it throws a [FormatException] that names the field, never
/// its value. The variant section is checked by the variant's own mapper.
final class LevelMapper {
  /// The mapper.
  const LevelMapper();

  static final _id = RegExp(
    r'^(fit|sort)-(hex|square|tri|cube|any)-[0-9]{3,4}$',
  );
  static const _games = {'hexa-fit': 'fit', 'hexa-sort': 'sort'};
  static const _topologies = {'hex', 'square', 'tri', 'cube', 'any'};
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
          id: _checkedId(id, gameId),
          gameId: gameId,
          topology: _topologies.contains(topology)
              ? topology
              : throw const FormatException('unknown level topology'),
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

  static String _checkedId(String id, String gameId) {
    final prefix = _games[gameId];
    if (prefix == null) throw const FormatException('not a level-based game');
    if (!_id.hasMatch(id) || !id.startsWith('$prefix-')) {
      throw const FormatException('level id does not follow the contract');
    }
    return id;
  }

  static Map<String, String> _name(Map<String, Object?> json) => switch (json) {
    {'es': final String es, 'en': final String en}
        when json.length == 2 && _fits(es) && _fits(en) =>
      {'es': es, 'en': en},
    _ => throw const FormatException('malformed level name'),
  };

  static bool _fits(String text) => text.isNotEmpty && text.length <= _maxName;
}
