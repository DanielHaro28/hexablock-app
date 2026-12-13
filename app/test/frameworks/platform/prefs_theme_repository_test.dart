import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../support/theme_repository_test_api.dart';

void main() {
  const account = ProfileId('user-1');

  group('RN-TND-20', () {
    test('should_read_the_theme_when_the_app_reopens', () async {
      // Arrange
      final api = ThemeRepositoryTestApi();

      // Act
      await api.whenTheThemeIsKeptAndRead(account, 'theme-menta');

      // Assert
      api.thenTheThemeReadIs('theme-menta');
    });

    test('should_read_nothing_when_another_profile_asks', () async {
      // Arrange
      final api = ThemeRepositoryTestApi();

      // Act
      await api.whenTheThemeIsKeptAndRead(
        account,
        'theme-menta',
        reader: ProfileId.guest,
      );

      // Assert
      api.thenTheThemeReadIs(null);
    });

    test('should_read_the_default_theme_when_it_is_cleared', () async {
      // Arrange
      final api = ThemeRepositoryTestApi();

      // Act
      await api.whenTheThemeIsKeptThenCleared(account, 'theme-menta');

      // Assert
      api.thenTheThemeReadIs(null);
    });

    test('should_throw_a_persistence_error_when_the_platform_fails', () async {
      // Arrange
      final api = ThemeRepositoryTestApi().givenThePlatformFails();

      // Act
      await api.whenTheThemeIsKeptAndRead(account, 'theme-menta');

      // Assert
      api.thenAPersistenceErrorIsThrown();
    });
  });
}
