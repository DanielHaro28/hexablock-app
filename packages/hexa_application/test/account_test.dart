import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// What the player writes to create an account or sign in (API-01, API-02).
/// They are value objects, built with [AccountMother] (ESTRATEGIA-PRUEBAS
/// §5.1).
void main() {
  group('SEC-WEB-06', () {
    test('should_leave_the_email_and_the_password_out_of_a_new_account', () {
      // Arrange
      final account = AccountMother.newAccount();

      // Act
      final text = '$account';

      // Assert
      expect(
        text,
        allOf(
          isNot(contains(AccountMother.email)),
          isNot(contains(AccountMother.password)),
        ),
      );
    });

    test('should_leave_the_email_and_the_password_out_of_the_credentials', () {
      // Arrange
      final credentials = AccountMother.credentials();

      // Act
      final text = '$credentials';

      // Assert
      expect(
        text,
        allOf(
          isNot(contains(AccountMother.email)),
          isNot(contains(AccountMother.password)),
        ),
      );
    });
  });
}
