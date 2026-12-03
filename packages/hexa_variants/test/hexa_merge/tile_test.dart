import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

/// The tile of Hexa Merge, a value object built directly (D-176, the
/// exception of ESTRATEGIA-PRUEBAS §5.1).
void main() {
  group('RN-HM-01', () {
    test('should_reject_the_value_when_it_is_not_a_power_of_two', () {
      // Act + Assert
      expect(() => Tile(6), throwsArgumentError);
    });

    test('should_reject_the_value_when_it_is_below_2', () {
      // Act + Assert
      expect(() => Tile(1), throwsArgumentError);
    });

    test('should_be_equal_to_another_tile_when_both_have_the_same_value', () {
      // Act + Assert
      expect(Tile(8), Tile(8));
    });
  });

  group('RN-HM-41', () {
    test('should_merge_with_a_tile_when_it_has_the_same_value', () {
      // Act + Assert
      expect(Tile(4).canMergeWith(Tile(4)), isTrue);
    });

    test('should_not_merge_with_a_tile_when_it_has_another_value', () {
      // Act + Assert
      expect(Tile(4).canMergeWith(Tile(8)), isFalse);
    });

    test('should_give_a_tile_of_double_value_when_two_equal_tiles_merge', () {
      // Act
      final merged = Tile(16).mergedWith(Tile(16));

      // Assert
      expect(merged, Tile(32));
    });
  });

  group('RN-HM-60', () {
    test('should_be_worth_its_value_when_a_merge_produces_it', () {
      // Act + Assert
      expect(Tile(8).mergePoints, 8);
    });
  });
}
