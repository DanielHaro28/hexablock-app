import 'package:flutter_test/flutter_test.dart';

import '../../support/api_test_api.dart';
import '../../support/problem_json_mother.dart';

/// `callApi` turns what dio throws into the exception of the application
/// that the table of ARQ-03 §2 gives (D-39, D-51), with the Problem Details
/// of the contract (`docs/contracts/examples/`).
void main() {
  group('D-39', () {
    test('should_give_the_answer_when_the_api_answers_200', () async {
      // Arrange
      final api = ApiTestApi().givenTheApiAnswers({'levels': <Object?>[]});

      // Act
      await api.whenTheAppCallsTheApi();

      // Assert
      api.thenTheAnswerIs({'levels': <Object?>[]});
    });

    test('should_throw_a_network_error_when_there_is_no_network', () async {
      // Arrange
      final api = ApiTestApi().givenThereIsNoNetwork();

      // Act
      await api.whenTheAppCallsTheApi();

      // Assert
      api.thenItIsANetworkError(timeout: false);
    });
  });

  group('D-184', () {
    test('should_throw_a_network_error_without_timeout_when_the_connection_never_opened', () async {
      // Arrange: the request did not reach the server
      final api = ApiTestApi().givenTheConnectionTakesTooLong();

      // Act
      await api.whenTheAppCallsTheApi();

      // Assert
      api.thenItIsANetworkError(timeout: false);
    });

    test('should_throw_a_timeout_when_the_answer_takes_too_long', () async {
      // Arrange: the request may have reached the server
      final api = ApiTestApi().givenTheAnswerTakesTooLong();

      // Act
      await api.whenTheAppCallsTheApi();

      // Assert
      api.thenItIsANetworkError(timeout: true);
    });
  });

  group('D-184', () {
    test('should_throw_a_timeout_when_the_server_closes_the_connection_before_answering', () async {
      // Arrange: the request went out
      final api = ApiTestApi()
          .givenTheServerClosesTheConnectionBeforeAnswering();

      // Act
      await api.whenTheAppCallsTheApi();

      // Assert
      api.thenItIsANetworkError(timeout: true);
    });

    test(
      'should_throw_a_timeout_when_the_connection_breaks_while_answering',
      () async {
        // Arrange
        final api = ApiTestApi().givenTheConnectionBreaksWhileAnswering();

        // Act
        await api.whenTheAppCallsTheApi();

        // Assert
        api.thenItIsANetworkError(timeout: true);
      },
    );

    test('should_leave_the_error_as_it_was_when_the_client_fails_for_another_reason', () async {
      // Arrange
      final api = ApiTestApi().givenTheClientFailsForAnotherReason();

      // Act
      await api.whenTheAppCallsTheApi();

      // Assert
      api.thenTheErrorIsNotTranslated();
    });
  });

  group('D-51', () {
    test(
      'should_give_the_code_of_each_field_when_the_api_answers_400',
      () async {
        // Arrange
        final api = ApiTestApi().givenTheApiAnswersTheProblem(
          400,
          ProblemJsonMother.validationFailed(),
        );

        // Act
        await api.whenTheAppCallsTheApi();

        // Assert
        api.thenTheFieldsThatFailedAre({
          '/displayName': 'too-short',
          '/password': 'too-short',
        });
      },
    );

    test('should_give_the_code_when_the_api_answers_409', () async {
      // Arrange
      final api = ApiTestApi().givenTheApiAnswersTheProblem(
        409,
        ProblemJsonMother.displayNameTaken(),
      );

      // Act
      await api.whenTheAppCallsTheApi();

      // Assert (RN-COM-109)
      api.thenItIsAConflict('display-name-taken');
    });

    test(
      'should_read_the_problem_when_the_api_does_not_say_it_is_json',
      () async {
        // Arrange
        final api = ApiTestApi().givenTheApiAnswersTheProblemAsText(
          409,
          ProblemJsonMother.displayNameTaken(),
        );

        // Act
        await api.whenTheAppCallsTheApi();

        // Assert
        api.thenItIsAConflict('display-name-taken');
      },
    );
  });

  group('SEC-MOB-04', () {
    test(
      'should_throw_that_the_session_expired_when_the_api_answers_401',
      () async {
        // Arrange
        final api = ApiTestApi().givenTheApiAnswersTheProblem(
          401,
          ProblemJsonMother.unauthorized(),
        );

        // Act
        await api.whenTheAppCallsTheApi();

        // Assert
        api.thenTheSessionExpired();
      },
    );
  });

  group('D-183', () {
    test(
      'should_ask_to_wait_the_seconds_of_retry_after_when_the_api_answers_429',
      () async {
        // Arrange
        final api = ApiTestApi().givenTheApiAnswersTheProblem(
          429,
          ProblemJsonMother.tooManyRequests(),
          retryAfter: '7',
        );

        // Act
        await api.whenTheAppCallsTheApi();

        // Assert
        api.thenItAsksToWait(const Duration(seconds: 7));
      },
    );

    for (final (name, retryAfter) in [
      ('is_missing', null),
      ('is_not_a_number', 'soon'),
    ]) {
      test('should_ask_to_wait_nothing_when_retry_after_$name', () async {
        // Arrange
        final api = ApiTestApi().givenTheApiAnswersTheProblem(
          429,
          ProblemJsonMother.tooManyRequests(),
          retryAfter: retryAfter,
        );

        // Act
        await api.whenTheAppCallsTheApi();

        // Assert: still a 429, so it is not retried as a plain network error
        api.thenItAsksToWait(Duration.zero);
      });
    }
  });

  group('D-211', () {
    for (final (status, problem) in [
      (500, ProblemJsonMother.internalError()),
      (503, ProblemJsonMother.serviceUnavailable()),
    ]) {
      test(
        'should_throw_a_network_error_when_the_api_answers_$status',
        () async {
          // Arrange
          final api = ApiTestApi().givenTheApiAnswersTheProblem(
            status,
            problem,
          );

          // Act
          await api.whenTheAppCallsTheApi();

          // Assert: it reached the server, so Register does not send it again
          api.thenItIsANetworkError(timeout: true);
        },
      );
    }

    test('should_leave_the_error_as_it_was_when_the_api_answers_404', () async {
      // Arrange: the app should never cause it
      final api = ApiTestApi().givenTheApiAnswersTheProblem(
        404,
        ProblemJsonMother.notFound(),
      );

      // Act
      await api.whenTheAppCallsTheApi();

      // Assert
      api.thenTheErrorIsNotTranslated();
    });

    test('should_leave_the_error_as_it_was_when_a_400_has_no_errors', () async {
      // Arrange
      final api = ApiTestApi().givenTheApiAnswersTheProblem(
        400,
        ProblemJsonMother.implausibleResult(),
      );

      // Act
      await api.whenTheAppCallsTheApi();

      // Assert
      api.thenTheErrorIsNotTranslated();
    });
  });

  group('D-210', () {
    test(
      'should_throw_an_error_of_the_whole_form_when_the_login_is_wrong',
      () async {
        // Arrange
        final api = ApiTestApi().givenTheApiAnswersTheProblem(
          401,
          ProblemJsonMother.invalidCredentials(),
        );

        // Act
        await api.whenTheAppCallsTheApi();

        // Assert: not an expired session, and no field named
        api.thenTheFieldsThatFailedAre({'': 'invalid-credentials'});
      },
    );
  });
}
