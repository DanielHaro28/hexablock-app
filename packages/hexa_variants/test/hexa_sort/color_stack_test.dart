import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

/// A stack is a value object, so it is built directly or with its Mother
/// (D-176: no Testing API for value objects).
void main() {
  group('RN-HS-01', () {
    test('should_keep_the_tiles_from_bottom_to_top_when_built', () {
      // Arrange
      const notation = 'GRR';

      // Act
      final stack = ColorStackMother.of(notation);

      // Assert
      expect(stack.tiles, [
        ColorStackMother.green,
        ColorStackMother.red,
        ColorStackMother.red,
      ]);
    });

    test('should_throw_when_the_stack_has_no_tile', () {
      // Arrange
      const tiles = <TileColor>[];

      // Act
      ColorStack build() => ColorStack(tiles);

      // Assert
      expect(build, throwsArgumentError);
    });

    test('should_be_equal_when_two_stacks_have_the_same_tiles', () {
      // Arrange
      final stack = ColorStackMother.of('GRRB');

      // Act
      final same = ColorStackMother.of('GRRB');

      // Assert
      expect(same, stack);
      expect(same.hashCode, stack.hashCode);
    });

    test('should_differ_when_the_same_tiles_are_in_another_order', () {
      // Arrange
      final stack = ColorStackMother.of('GRR');

      // Act
      final reordered = ColorStackMother.of('RRG');

      // Assert
      expect(reordered, isNot(stack));
    });
  });

  group('RN-HS-02', () {
    test('should_have_a_top_block_of_one_blue_when_the_stack_is_GRRB', () {
      // Arrange
      final stack = ColorStackMother.of('GRRB');

      // Act
      final (color, size) = (stack.topColor, stack.topBlockSize);

      // Assert
      expect(color, ColorStackMother.blue);
      expect(size, 1);
    });

    test('should_have_a_top_block_of_two_red_when_the_stack_is_GRR', () {
      // Arrange
      final stack = ColorStackMother.of('GRR');

      // Act
      final (color, size) = (stack.topColor, stack.topBlockSize);

      // Assert
      expect(color, ColorStackMother.red);
      expect(size, 2);
    });

    test('should_count_every_tile_when_the_stack_has_one_color', () {
      // Arrange
      final stack = ColorStackMother.tower(ColorStackMother.red, 9);

      // Act
      final size = stack.topBlockSize;

      // Assert
      expect(size, 9);
    });
  });
}
