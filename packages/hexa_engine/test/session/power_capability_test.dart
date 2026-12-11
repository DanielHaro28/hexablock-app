import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

void main() {
  group('RN-POD-01', () {
    test('should_be_equal_when_two_power_specs_have_the_same_fields', () {
      // Arrange
      final first = PowerSpec(
        ['p', '1'].join('-'),
        target: PowerTarget.cell,
        isRescue: true,
        changesBoard: false,
      );
      const second = PowerSpec(
        'p-1',
        target: PowerTarget.cell,
        isRescue: true,
        changesBoard: false,
      );

      // Act
      final equal = first == second;

      // Assert
      expect(equal, isTrue);
      expect(first.hashCode, second.hashCode);
      expect(first.toString(), contains('p-1'));
    });

    test('should_not_be_equal_when_any_power_spec_field_differs', () {
      // Arrange
      const base = PowerSpec('p-1', target: PowerTarget.cell);

      // Act & Assert
      expect(base, isNot(const PowerSpec('p-2', target: PowerTarget.cell)));
      expect(base, isNot(const PowerSpec('p-1', target: PowerTarget.twoCells)));
      expect(
        base,
        isNot(const PowerSpec('p-1', target: PowerTarget.cell, isRescue: true)),
      );
      expect(
        base,
        isNot(
          const PowerSpec('p-1', target: PowerTarget.cell, changesBoard: false),
        ),
      );
    });
  });
}
