import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

void main() {
  final expiresAt = DateTime.utc(2026, 11, 29, 18, 30);
  final session = Session(accessToken: 'a-secret-jwt', expiresAt: expiresAt);

  group('D-174', () {
    test('should_be_valid_when_now_is_before_it_expires', () {
      // Arrange
      final now = expiresAt.subtract(const Duration(seconds: 1));

      // Act
      final valid = session.isValidAt(now);

      // Assert
      expect(valid, isTrue);
    });

    test('should_be_expired_when_now_is_the_instant_it_expires', () {
      // Arrange
      final now = expiresAt;

      // Act
      final valid = session.isValidAt(now);

      // Assert
      expect(valid, isFalse);
    });

    test('should_be_expired_when_now_is_after_it_expires', () {
      // Arrange
      final now = expiresAt.add(const Duration(hours: 1));

      // Act
      final valid = session.isValidAt(now);

      // Assert
      expect(valid, isFalse);
    });
  });

  group('SEC-WEB-06', () {
    test('should_leave_the_token_out_when_turned_into_text', () {
      // Arrange
      // Act
      final text = '$session';

      // Assert
      expect(text, isNot(contains('a-secret-jwt')));
    });
  });
}
