import 'package:hexa_engine/hexa_engine.dart';

import 'color_stack.dart';
import 'sort_level.dart';

/// The random stacks of Hexa Sort (RN-HS-21, D-11, D-60): the stack the
/// tray offers, drawn with the game's generator.
///
/// A stack is drawn in four steps, in this order:
/// 1. its height `h` = `minHeight` + `next() mod (maxHeight − minHeight + 1)`;
/// 2. its number of blocks `n` = 1 + `next() mod min(maxBlocks, h)`;
/// 3. each block starts with one tile, and each of the `h − n` tiles left
///    goes to block `next() mod n`;
/// 4. the colors, from the bottom block up: the first is
///    `palette[next() mod size]`; each next one is chosen among the palette
///    without the color of the block below, in palette order, with
///    `next() mod (size − 1)`.
///
/// So every stack takes exactly 2 + (`h` − `n`) + `n` numbers. The source
/// keeps only the configuration; the generator lives in the state
/// (RN-COM-42).
final class RandomStackSource implements IPieceSource<ColorStack> {
  /// A source of stacks of the colors of [palette] with the parameters of
  /// [generation].
  ///
  /// Throws an [ArgumentError] if [palette] has fewer than two colors, since
  /// two blocks in a row never share a color. A level's builder already
  /// checks the palette and the parameters (RN-HS-12).
  RandomStackSource(List<TileColor> palette, this.generation)
    : palette = List.unmodifiable(palette) {
    if (palette.length < 2) {
      throw ArgumentError.value(palette, 'palette', 'needs two colors');
    }
  }

  /// The colors the stacks use, in the order the level gives them.
  final List<TileColor> palette;

  /// The heights and blocks of the stacks.
  final SortGeneration generation;

  @override
  (ColorStack piece, Xorshift32 after) next(Xorshift32 random) {
    final (heightRoll, afterHeight) = random.nextInt(
      generation.maxHeight - generation.minHeight + 1,
    );
    final height = generation.minHeight + heightRoll;
    final maxBlocks = generation.maxBlocks < height
        ? generation.maxBlocks
        : height;
    final (blocksRoll, afterBlocks) = afterHeight.nextInt(maxBlocks);
    final blocks = 1 + blocksRoll;

    final sizes = List.filled(blocks, 1);
    var current = afterBlocks;
    for (var i = 0; i < height - blocks; i++) {
      final (block, after) = current.nextInt(blocks);
      sizes[block]++;
      current = after;
    }

    final tiles = <TileColor>[];
    TileColor? below;
    for (final size in sizes) {
      final choices = [
        for (final color in palette)
          if (color != below) color,
      ];
      final (choice, after) = current.nextInt(choices.length);
      final color = choices[choice];
      tiles.addAll(List.filled(size, color));
      below = color;
      current = after;
    }
    return (ColorStack(tiles), current);
  }
}
