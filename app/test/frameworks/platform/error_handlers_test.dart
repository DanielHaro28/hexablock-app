import 'package:flutter_test/flutter_test.dart';

import '../../support/platform_test_api.dart';

/// `installErrorHandlers` sends the errors outside a use case to the log
/// (D-163), and only a development build lets Flutter's own handler show
/// them, since its text may hold user data (SEC-MOB-05).
void main() {
  group('D-163', () {
    test('should_log_a_flutter_error_when_one_is_reported', () async {
      // Arrange
      final platform = PlatformTestApi();

      // Act
      await platform.whenAFlutterErrorIsReported();

      // Assert
      platform.thenTheFlutterErrorIsLogged();
    });

    test('should_log_an_uncaught_error_when_it_reaches_the_platform', () async {
      // Arrange
      final platform = PlatformTestApi();

      // Act
      await platform.whenAnUncaughtErrorReachesThePlatform();

      // Assert
      platform.thenTheUncaughtErrorIsLogged();
    });

    test(
      'should_mark_an_uncaught_error_handled_when_it_reaches_the_platform',
      () async {
        // Arrange
        final platform = PlatformTestApi();

        // Act
        await platform.whenAnUncaughtErrorReachesThePlatform();

        // Assert
        platform.thenThePlatformIsToldTheErrorWasHandled();
      },
    );
  });

  group('SEC-MOB-05', () {
    test('should_log_a_flutter_error_when_not_verbose', () async {
      // Arrange: a release build still logs the error, as its type.
      final platform = PlatformTestApi().givenAReleaseBuild();

      // Act
      await platform.whenAFlutterErrorIsReported();

      // Assert
      platform.thenTheFlutterErrorIsLogged();
    });

    test('should_call_the_previous_handler_when_verbose', () async {
      // Arrange: a development build.
      final platform = PlatformTestApi();

      // Act
      await platform.whenAFlutterErrorIsReported();

      // Assert
      platform.thenThePreviousHandlerIsCalled();
    });

    test('should_not_call_the_previous_handler_when_not_verbose', () async {
      // Arrange
      final platform = PlatformTestApi().givenAReleaseBuild();

      // Act
      await platform.whenAFlutterErrorIsReported();

      // Assert
      platform.thenThePreviousHandlerIsNotCalled();
    });
  });
}
