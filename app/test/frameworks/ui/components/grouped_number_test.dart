import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/ui/components/grouped_number.dart';

/// `groupedNumber` is a pure function, so it is called directly (D-176).
void main() {
  group('RN-ECO-41', () {
    test(
      'should_keep_the_sign_outside_the_groups_when_the_number_is_negative',
      () {
        // Arrange
        const value = -1500;

        // Act
        final text = groupedNumber(value, ' ');

        // Assert
        expect(text, '-1 500');
      },
    );

    test(
      'should_not_split_the_sign_when_a_negative_number_has_three_digits',
      () {
        // Arrange
        const value = -500;

        // Act
        final text = groupedNumber(value, ',');

        // Assert
        expect(text, '-500');
      },
    );
  });
}
