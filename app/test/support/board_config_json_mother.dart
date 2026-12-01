/// The configuration files of a variant with a board per cell shape
/// (`assets/config/<gameId>.json`, RN-TOP-11), as JSON (D-176).
abstract final class BoardConfigJsonMother {
  /// A configuration whose only topology, `hex`, has [board].
  static Map<String, Object?> withHexBoard(Object? board) => {
    'gameId': 'hexa-sort',
    'topologies': {
      'hex': {'board': board},
    },
  };

  /// A configuration whose `hex` board is a hexagon of radius 2 (RN-HS-10).
  static Map<String, Object?> hexagonOfRadius2() => withHexBoard({
    'kind': 'hexagon',
    'size': [2],
  });

  /// A configuration with no topologies.
  static Map<String, Object?> withoutTopologies() => {'gameId': 'hexa-sort'};
}
