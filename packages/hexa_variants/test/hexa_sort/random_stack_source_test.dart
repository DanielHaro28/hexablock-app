import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

/// The stack source is a pure function of the generator (RN-HS-21,
/// RN-COM-41), so it is called directly, with the palette and parameters
/// of [SortLevelMother] (D-176: no Testing API for pure functions).
void main() {
  RandomStackSource source({
    List<TileColor> palette = SortLevelMother.palette,
    SortGeneration generation = SortLevelMother.generation,
  }) => RandomStackSource(palette, generation);

  group('E-HS-GEN', () {
    // The third block skips the color below it (D-60): drawing again on a
    // repeated color would give green twice.
    test('should_give_red_red_blue_green_when_the_seed_is_3', () {
      // Arrange: seed 3, palette [red, green, blue], heights 2 to 6, up to
      // 3 blocks.
      final random = Xorshift32(SortLevelMother.seed);

      // Act
      final (stack, _) = source().next(random);

      // Assert
      expect(stack, ColorStackMother.of('RRBG'));
    });

    test('should_use_six_numbers_when_the_stack_has_height_4_in_3_blocks', () {
      // Arrange: the sixth number of seed 3 is 482289907, so the generator
      // after it continues from that state.
      final random = Xorshift32(SortLevelMother.seed);

      // Act
      final (_, after) = source().next(random);

      // Assert
      expect(after, Xorshift32(482289907));
    });
  });

  group('RN-HS-21', () {
    test('should_give_the_same_stack_when_the_generator_is_the_same', () {
      // Arrange
      final random = Xorshift32(1234);

      // Act
      final (first, _) = source().next(random);
      final (second, _) = source().next(random);

      // Assert
      expect(second, first);
    });

    test('should_keep_every_height_within_the_parameters_when_drawing', () {
      // Arrange
      final stacks = _draw(source(), 200);

      // Act
      final heights = {for (final stack in stacks) stack.height};

      // Assert
      expect(heights, everyElement(inInclusiveRange(2, 6)));
    });

    test('should_never_have_more_blocks_than_the_limit_when_drawing', () {
      // Arrange
      final stacks = _draw(
        source(
          generation: const SortGeneration(
            minHeight: 4,
            maxHeight: 6,
            maxBlocks: 2,
          ),
        ),
        200,
      );

      // Act
      final counts = {for (final stack in stacks) _blocks(stack).length};

      // Assert
      expect(counts, everyElement(inInclusiveRange(1, 2)));
    });

    test('should_use_only_colors_of_the_palette_when_drawing', () {
      // Arrange
      final stacks = _draw(source(), 200);

      // Act
      final colors = {for (final stack in stacks) ...stack.tiles};

      // Assert
      expect(SortLevelMother.palette, containsAll(colors));
    });

    test('should_throw_when_the_palette_has_one_color', () {
      // Arrange
      const palette = [ColorStackMother.red];

      // Act
      RandomStackSource build() => source(palette: palette);

      // Assert
      expect(build, throwsArgumentError);
    });
  });

  group('RN-HS-22', () {
    test('should_never_give_a_top_block_of_10_when_drawing', () {
      // Arrange
      final stacks = _draw(source(), 200);

      // Act
      final tops = {for (final stack in stacks) stack.topBlockSize};

      // Assert
      expect(tops, everyElement(lessThan(10)));
    });
  });
}

/// [count] stacks drawn in a row from seed 99.
List<ColorStack> _draw(RandomStackSource source, int count) {
  final stacks = <ColorStack>[];
  var random = Xorshift32(99);
  for (var i = 0; i < count; i++) {
    final (stack, after) = source.next(random);
    stacks.add(stack);
    random = after;
  }
  return stacks;
}

/// The color of each block of [stack], from the bottom up.
List<TileColor> _blocks(ColorStack stack) => [
  for (final (i, tile) in stack.tiles.indexed)
    if (i == 0 || stack.tiles[i - 1] != tile) tile,
];
