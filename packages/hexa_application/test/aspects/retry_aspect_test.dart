import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// `RetryAspect` tries a use case that uses the network again when it fails
/// with a `NetworkFailure`, waiting what its `RetryPolicy` says (D-162): 2
/// retries, after 0.5 s and 1 s; on a 429, what the server asked, unless it
/// asked for more than 5 s (D-182, D-183); and never after a timeout for a
/// request that is not safe to repeat (D-184). It is seen through
/// `AspectChain`; the use case is a sign-in.
void main() {
  const network = NetworkFailure();
  const halfASecond = Duration(milliseconds: 500);
  const oneSecond = Duration(seconds: 1);

  group('D-162', () {
    test('should_succeed_when_the_network_fails_once_and_then_works', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseIsRetried()
          .givenTheUseCaseFailsFirstWith([network]);

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects
        ..thenItSucceeds()
        ..thenTheUseCaseRan(2);
    });

    test('should_wait_half_a_second_and_then_one_second_when_the_network_keeps_failing', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseIsRetried()
          .givenTheUseCaseFailsWith(network);

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenItWaited([halfASecond, oneSecond]);
    });

    test('should_return_the_failure_after_two_retries_when_the_network_keeps_failing', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseIsRetried()
          .givenTheUseCaseFailsWith(network);

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects
        ..thenItFailsWith(network)
        ..thenTheUseCaseRan(3);
    });

    test('should_retry_when_the_adapter_throws_a_network_error', () async {
      // Arrange: the exceptions are inside the retries, so they get a Left.
      final aspects = AspectsTestApi()
          .givenTheUseCaseIsRetried()
          .givenTheUseCaseThrows(const NetworkException());

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheUseCaseRan(3);
    });

    test('should_not_retry_when_the_failure_is_not_the_network', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseIsRetried()
          .givenTheUseCaseFailsWith(const ConflictFailure('email-taken'));

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects
        ..thenTheUseCaseRan(1)
        ..thenItDidNotWait();
    });

    test('should_not_retry_when_the_use_case_is_not_retried', () async {
      // Arrange: only the use cases that use the network are retried.
      final aspects = AspectsTestApi().givenTheUseCaseFailsWith(network);

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects
        ..thenTheUseCaseRan(1)
        ..thenItDidNotWait();
    });

    test('should_not_run_the_use_case_when_the_session_rejects_it', () async {
      // Arrange: the session is outside the retries (D-173).
      final aspects = AspectsTestApi()
          .givenTheUseCaseRequiresASession()
          .givenTheUseCaseIsRetried();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects
        ..thenTheUseCaseDidNotRun()
        ..thenItDidNotWait();
    });

    test('should_log_each_attempt_when_it_retries', () async {
      // Arrange: logging is inside the retries (D-173).
      final aspects = AspectsTestApi()
          .givenTheUseCaseIsRetried()
          .givenTheUseCaseFailsFirstWith([network]);

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheLogShows([
        'Login started',
        'Login failed',
        'Login retrying',
        'Login started',
        'Login finished',
      ]);
    });

    test('should_log_the_attempt_and_the_wait_when_it_retries', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseIsRetried()
          .givenTheUseCaseFailsFirstWith([network]);

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheRetryIsLoggedAsADebugLineWith({
        'attempt': 1,
        'waitMs': 500,
      });
    });

    test('should_measure_each_attempt_alone_when_it_retries', () async {
      // Arrange: metrics are inside the retries, so the wait is not measured.
      final aspects = AspectsTestApi()
          .givenTheUseCaseIsRetried()
          .givenTheUseCaseIsMeasured()
          .givenTheUseCaseTakes(const Duration(milliseconds: 7))
          .givenTheUseCaseFailsFirstWith([network]);

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheRunsAreMeasuredAs(const [
        Duration(milliseconds: 7),
        Duration(milliseconds: 7),
      ]);
    });
  });

  group('D-182', () {
    test(
      'should_wait_what_the_server_asked_when_it_answers_too_many_requests',
      () async {
        // Arrange
        final aspects = AspectsTestApi()
            .givenTheUseCaseIsRetried()
            .givenTheUseCaseFailsFirstWith([
              const NetworkFailure(retryAfter: Duration(seconds: 3)),
            ]);

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects.thenItWaited([const Duration(seconds: 3)]);
      },
    );

    test('should_wait_the_usual_time_when_the_server_asks_for_less', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseIsRetried()
          .givenTheUseCaseFailsFirstWith([
            const NetworkFailure(retryAfter: Duration(milliseconds: 100)),
          ]);

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenItWaited([halfASecond]);
    });
  });

  group('D-183', () {
    test(
      'should_return_too_many_requests_when_the_server_keeps_answering_429',
      () async {
        // Arrange
        const tooManyRequests = NetworkFailure(
          retryAfter: Duration(seconds: 1),
        );
        final aspects = AspectsTestApi()
            .givenTheUseCaseIsRetried()
            .givenTheUseCaseFailsWith(tooManyRequests);

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects
          ..thenItFailsWith(tooManyRequests)
          ..thenTheUseCaseRan(3);
      },
    );

    test('should_wait_the_usual_time_when_a_429_has_no_retry_after', () async {
      // Arrange: the gateway gives a 429 without the header a zero wait.
      final aspects = AspectsTestApi()
          .givenTheUseCaseIsRetried()
          .givenTheUseCaseFailsFirstWith([
            const NetworkFailure(retryAfter: Duration.zero),
          ]);

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenItWaited([halfASecond]);
    });

    test('should_return_too_many_requests_at_once_when_the_server_asks_for_more_than_five_seconds', () async {
      // Arrange: the login allows 5 attempts a minute (SEC-API-04).
      const tooManyRequests = NetworkFailure(retryAfter: Duration(seconds: 60));
      final aspects = AspectsTestApi()
          .givenTheUseCaseIsRetried()
          .givenTheUseCaseFailsFirstWith([tooManyRequests]);

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert: the screen tells the player to try again later.
      aspects
        ..thenItFailsWith(tooManyRequests)
        ..thenTheUseCaseRan(1)
        ..thenItDidNotWait();
    });

    test(
      'should_retry_when_the_server_asks_for_exactly_five_seconds',
      () async {
        // Arrange
        final aspects = AspectsTestApi()
            .givenTheUseCaseIsRetried()
            .givenTheUseCaseFailsFirstWith([
              const NetworkFailure(retryAfter: Duration(seconds: 5)),
            ]);

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects.thenItWaited([const Duration(seconds: 5)]);
      },
    );
  });

  group('D-184', () {
    test(
      'should_not_retry_a_timeout_when_the_request_is_not_safe_to_repeat',
      () async {
        // Arrange: the request may have reached the server.
        const timeout = NetworkFailure(timeout: true);
        final aspects = AspectsTestApi()
            .givenTheUseCaseIsRetriedButNotAfterATimeout()
            .givenTheUseCaseFailsWith(timeout);

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects
          ..thenItFailsWith(timeout)
          ..thenTheUseCaseRan(1);
      },
    );

    test(
      'should_retry_a_failed_connection_when_the_request_is_not_safe_to_repeat',
      () async {
        // Arrange: the request never left the device.
        final aspects = AspectsTestApi()
            .givenTheUseCaseIsRetriedButNotAfterATimeout()
            .givenTheUseCaseFailsFirstWith([network]);

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects
          ..thenItSucceeds()
          ..thenTheUseCaseRan(2);
      },
    );

    test(
      'should_retry_too_many_requests_when_the_request_is_not_safe_to_repeat',
      () async {
        // Arrange: a 429 means the server did not do the request.
        final aspects = AspectsTestApi()
            .givenTheUseCaseIsRetriedButNotAfterATimeout()
            .givenTheUseCaseFailsFirstWith([
              const NetworkFailure(retryAfter: Duration(seconds: 1)),
            ]);

        // Act
        await aspects.whenTheUseCaseRuns();

        // Assert
        aspects.thenTheUseCaseRan(2);
      },
    );

    test('should_retry_a_timeout_when_the_request_is_safe_to_repeat', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseIsRetried()
          .givenTheUseCaseFailsFirstWith([const NetworkFailure(timeout: true)]);

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenTheUseCaseRan(2);
    });
  });
}
