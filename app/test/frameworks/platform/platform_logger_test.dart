import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../support/platform_test_api.dart';

/// `PlatformLogger` writes each entry as a line of the console (D-163): in
/// development every level and the text of the errors, in release only
/// warnings and errors and the type of an error (SEC-MOB-05), and always
/// redacted (SEC-WEB-06). The log entries are value objects, built directly
/// (D-176).
void main() {
  final error = StateError('player@example.test broke it');
  final stack = StackTrace.fromString('#0 main (file.dart:1)');
  final unexpected = LogEntry.error(
    'Save unexpected error',
    const {},
    error: error,
    stackTrace: stack,
  );

  group('D-163', () {
    test('should_write_every_level_with_its_data_when_verbose', () async {
      // Arrange
      final platform = PlatformTestApi().givenTheAppLogged(
        const LogEntry.debug('ApplyMove started', {'move': 'm'}),
      );

      // Act
      await platform.whenTheAppLogs(
        const LogEntry.info('ApplyMove finished', {'ms': 3}),
      );

      // Assert
      platform.thenTheConsoleShows([
        '[hexablock] DEBUG ApplyMove started {move: m}',
        '[hexablock] INFO ApplyMove finished {ms: 3}',
      ]);
    });

    test('should_write_only_warnings_and_errors_when_not_verbose', () async {
      // Arrange
      final platform = PlatformTestApi()
          .givenAReleaseBuild()
          .givenTheAppLogged(const LogEntry.debug('Login started'))
          .givenTheAppLogged(
            const LogEntry.info('Login finished', {'ms': 320}),
          );

      // Act
      await platform.whenTheAppLogs(
        const LogEntry.warning('Login failed', {'failure': 'network'}),
      );

      // Assert
      platform.thenTheConsoleShows([
        '[hexablock] WARNING Login failed {failure: network}',
      ]);
    });

    test(
      'should_write_the_redacted_error_and_its_stack_when_verbose',
      () async {
        // Arrange
        final platform = PlatformTestApi();

        // Act
        await platform.whenTheAppLogs(unexpected);

        // Assert
        platform.thenTheConsoleShows([
          '[hexablock] ERROR Save unexpected error\n'
              'StateError: Bad state: ${Redactor.mask} broke it\n'
              '#0 main (file.dart:1)',
        ]);
      },
    );
  });

  group('SEC-WEB-06', () {
    test('should_redact_the_data_when_writing_in_any_build', () async {
      // Arrange
      final platform = PlatformTestApi().givenAReleaseBuild();

      // Act
      await platform.whenTheAppLogs(
        const LogEntry.warning('Login failed', {'password': 'hunter2'}),
      );

      // Assert
      platform.thenTheConsoleShows([
        '[hexablock] WARNING Login failed {password: ${Redactor.mask}}',
      ]);
    });
  });

  group('SEC-MOB-05', () {
    test(
      'should_write_only_the_error_type_and_stack_when_not_verbose',
      () async {
        // Arrange
        final platform = PlatformTestApi().givenAReleaseBuild();

        // Act
        await platform.whenTheAppLogs(unexpected);

        // Assert
        platform.thenTheConsoleShows([
          '[hexablock] ERROR Save unexpected error\nStateError\n'
              '#0 main (file.dart:1)',
        ]);
      },
    );
  });
}
