// A value object: built with its Mother, without a Testing API (D-176).
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('RN-COM-81', () {
    test('should_be_a_guest_when_kind_is_guest', () {
      // Arrange
      final profile = ProfileMother.guest();

      // Act
      final isGuest = profile.isGuest;

      // Assert
      expect(isGuest, isTrue);
      expect(profile.displayName, isNull);
    });

    test('should_not_be_a_guest_when_kind_is_account', () {
      // Arrange
      final profile = ProfileMother.account(displayName: 'Ana');

      // Act
      final isGuest = profile.isGuest;

      // Assert
      expect(isGuest, isFalse);
      expect(profile.displayName, 'Ana');
    });

    test('should_equal_another_profile_when_all_fields_match', () {
      // Arrange
      final ana = ProfileMother.account(displayName: 'Ana');
      final anaAgain = ProfileMother.account(displayName: 'Ana');
      final beto = ProfileMother.account(displayName: 'Beto');

      // Act
      final equal = ana == anaAgain && ana.hashCode == anaAgain.hashCode;
      final different = ana == beto;

      // Assert
      expect(equal, isTrue);
      expect(different, isFalse);
    });
  });
}
