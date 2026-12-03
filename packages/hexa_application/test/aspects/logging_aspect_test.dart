import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// `LoggingAspect` logs when a use case starts and how it ends (RNF-10), and
/// in development what its describer says, redacted (SEC-MOB-05,
/// SEC-WEB-06). It is seen through `AspectChain`; the use case is a sign-in
/// with an e-mail, a password and a token.
void main() {
  group('RNF-10', () {
    test('should_log_start_and_finish_when_the_service_succeeds', () async {
      // Arrange
      final aspects = AspectsTestApi();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects
        ..thenTheLogShows(['Login started', 'Login finished'])
        ..thenTheLogLevelsAre([LogLevel.debug, LogLevel.info]);
    });

    test('should_log_the_duration_when_the_service_finishes', () async {
      // Arrange
      final aspects = AspectsTestApi().givenTheUseCaseTakes(
        const Duration(milliseconds: 42),
      );

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheLoggedDurationIs(const Duration(milliseconds: 42));
    });

    test(
      'should_log_a_warning_with_the_failure_kind_when_the_service_fails',
      () async {
        // Arrange
        final aspects = AspectsTestApi()
            .givenTheUseCaseTakes(const Duration(milliseconds: 5))
            .givenTheUseCaseFailsWith(const NetworkFailure());

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects.thenTheFailureIsLoggedAsAWarningWith({
          'ms': 5,
          'failure': 'network',
          'timeout': false,
        });
      },
    );

    test(
      'should_log_the_wait_the_server_asked_when_there_are_too_many_requests',
      () async {
        // Arrange
        final aspects = AspectsTestApi().givenTheUseCaseFailsWith(
          const NetworkFailure(retryAfter: Duration(seconds: 2)),
        );

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects.thenTheFailureIsLoggedAsAWarningWith({
          'ms': 0,
          'failure': 'network',
          'timeout': false,
          'retryAfterMs': 2000,
        });
      },
    );

    test('should_log_the_rule_code_when_a_rule_stops_the_service', () async {
      // Arrange
      final aspects = AspectsTestApi().givenTheUseCaseFailsWith(
        const RuleFailure('no-saved-game'),
      );

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheFailureIsLoggedAsAWarningWith({
        'ms': 0,
        'failure': 'rule',
        'code': 'no-saved-game',
      });
    });

    test('should_log_the_conflict_code_when_the_service_conflicts', () async {
      // Arrange
      final aspects = AspectsTestApi().givenTheUseCaseFailsWith(
        const ConflictFailure('email-taken'),
      );

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheFailureIsLoggedAsAWarningWith({
        'ms': 0,
        'failure': 'conflict',
        'code': 'email-taken',
      });
    });

    test('should_return_what_the_service_returned_when_logging', () async {
      // Arrange
      final aspects = AspectsTestApi().givenTheUseCaseFailsWith(
        const PersistenceFailure(),
      );

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenItFailsWith(const PersistenceFailure());
    });

    test(
      'should_log_the_describer_error_type_when_the_description_throws',
      () async {
        // Arrange
        final aspects = AspectsTestApi()
            .givenTheChainIsVerbose()
            .givenTheDescriptionFails();

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects
          ..thenItSucceeds()
          ..thenTheStartIsLoggedWithTheDescriptionError('StateError');
      },
    );
  });

  group('D-173', () {
    test(
      'should_not_count_the_description_of_the_command_in_the_duration',
      () async {
        // Arrange: describing the command takes 30 ms, the service 2 ms.
        final aspects = AspectsTestApi()
            .givenTheUseCaseTakes(const Duration(milliseconds: 2))
            .givenTheChainIsVerbose()
            .givenDescribingTakes(const Duration(milliseconds: 30));

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects.thenTheLoggedDurationIs(const Duration(milliseconds: 2));
      },
    );
  });

  group('SEC-MOB-05', () {
    test(
      'should_log_the_fields_as_pointer_and_code_when_validation_fails_verbose',
      () async {
        // Arrange: '/email' is a pointer, not a secret, so it stays.
        final aspects = AspectsTestApi()
            .givenTheUseCaseFailsWith(
              const ValidationFailure({'/email': 'format'}),
            )
            .givenTheChainIsVerbose();

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects.thenTheFieldsOfTheFailureAreLogged(['/email: format']);
      },
    );

    test('should_log_no_fields_when_validation_fails_not_verbose', () async {
      // Arrange: a release build logs only what the failure is.
      final aspects = AspectsTestApi().givenTheUseCaseFailsWith(
        const ValidationFailure({'/email': 'format'}),
      );

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheFailureIsLoggedAsAWarningWith({
        'ms': 0,
        'failure': 'validation',
      });
    });

    test(
      'should_log_only_the_duration_when_verbose_without_a_describer',
      () async {
        // Arrange
        final aspects = AspectsTestApi().givenTheChainIsVerbose();

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects
          ..thenTheStartIsLoggedWithoutDetails()
          ..thenTheEndIsLoggedWithoutDetails();
      },
    );
  });

  group('SEC-WEB-06', () {
    test('should_redact_password_and_token_when_logging_use_case', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheChainIsVerbose()
          .givenTheUseCaseIsDescribed();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenNoSecretIsLogged();
    });
  });
}
