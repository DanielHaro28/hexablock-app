/// The color of a Hexa Sort tile (RN-HS-01).
///
/// [name] is the palette name the level gives (for example `red`, a token of
/// the level contract); the screen turns it into a color of the theme and a
/// symbol (RNF-51). Two tiles match when their names are equal.
final class TileColor {
  /// A color named [name].
  const TileColor(this.name);

  /// The palette name of the color.
  final String name;

  @override
  bool operator ==(Object other) => other is TileColor && other.name == name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => name;
}

/// The content of a Hexa Sort cell: an ordered stack of tiles, from bottom
/// to top (RN-HS-01). Immutable.
///
/// A stack always has a tile: a cell without tiles is an empty cell, which
/// the board writes as `null` (D-30).
final class ColorStack {
  /// A stack of [tiles], from bottom to top.
  ///
  /// Throws an [ArgumentError] if [tiles] is empty.
  ColorStack(Iterable<TileColor> tiles) : tiles = List.unmodifiable(tiles) {
    if (this.tiles.isEmpty) {
      throw ArgumentError.value(tiles, 'tiles', 'a stack needs a tile');
    }
  }

  /// The size of a top block that meets a goal (RN-HS-50). No initial stack
  /// may have one (RN-HS-12), and no new stack is that tall (RN-HS-22).
  static const goalBlockSize = 10;

  /// The tiles, from bottom to top.
  final List<TileColor> tiles;

  /// How many tiles the stack has.
  int get height => tiles.length;

  /// The color of the top tile: the color of the top block (RN-HS-02).
  TileColor get topColor => tiles.last;

  /// The size of the top block: how many tiles in a row, from the top, have
  /// the top color (RN-HS-02). In `GRRB` it is 1; in `GRR`, 2.
  int get topBlockSize {
    final top = topColor;
    var size = 0;
    for (final tile in tiles.reversed) {
      if (tile != top) break;
      size++;
    }
    return size;
  }

  /// The stack left when the top block leaves it, or `null` if the top
  /// block is the whole stack and the cell is left empty (RN-HS-40).
  ColorStack? get withoutTopBlock {
    final rest = tiles.sublist(0, height - topBlockSize);
    return rest.isEmpty ? null : ColorStack(rest);
  }

  /// This stack with [count] tiles of [color] on top: the destination of a
  /// transfer, with the tiles in their order (RN-HS-40).
  ColorStack withBlockOnTop(TileColor color, int count) =>
      ColorStack([...tiles, for (var i = 0; i < count; i++) color]);

  @override
  bool operator ==(Object other) {
    if (other is! ColorStack || other.tiles.length != tiles.length) {
      return false;
    }
    for (var i = 0; i < tiles.length; i++) {
      if (other.tiles[i] != tiles[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(tiles);

  @override
  String toString() => 'ColorStack(${tiles.join(', ')})';
}
