import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/api_client_test_api.dart';
import '../../support/problem_json_mother.dart';

/// `DioApiClient` wraps dio (ADR-001, D-203): it only speaks HTTPS to the
/// base URL, with time and size limits, and turns every error into the
/// `AppException` of ARQ-03 §2 (D-204).
void main() {
  group('D-203', () {
    test('should_give_the_json_when_the_server_answers_200', () async {
      // Arrange
      final api = ApiClientTestApi().givenTheServerAnswers(200, {
        'levels': <Object?>[],
        'nextCursor': 'c1',
      });

      // Act
      await api.whenGetting('/v1/levels');

      // Assert
      api.thenTheJsonIs({'levels': <Object?>[], 'nextCursor': 'c1'});
    });

    test('should_ask_the_base_url_for_the_path_when_getting', () async {
      // Arrange
      final api = ApiClientTestApi()
          .givenTheApiAt('https://hexablock-api.example')
          .givenTheServerAnswers(200, <String, Object?>{});

      // Act
      await api.whenGetting(
        '/v1/levels',
        query: {'gameId': 'hexa-sort', 'topology': 'hex'},
      );

      // Assert
      api.thenTheRequestWentTo(
        'https://hexablock-api.example/v1/levels?gameId=hexa-sort&topology=hex',
      );
    });

    test(
      'should_give_up_before_the_end_when_the_answer_passes_4_mib',
      () async {
        // Arrange
        final api = ApiClientTestApi().givenTheServerSends(8);

        // Act
        await api.whenGetting('/v1/levels');

        // Assert
        api.thenItGaveUpBeforeTheEnd();
      },
    );

    test('should_give_up_before_the_end_when_it_declares_over_4_mib', () async {
      // Arrange
      final api = ApiClientTestApi().givenTheServerSends(5, declared: true);

      // Act
      await api.whenGetting('/v1/levels');

      // Assert
      api.thenItGaveUpBeforeTheEnd();
    });
  });

  group('SEC-MOB-03', () {
    test('should_refuse_the_client_when_the_base_url_is_not_https', () async {
      // Arrange
      final api = ApiClientTestApi()
          .givenTheApiAt('http://hexablock-api.example')
          .givenTheServerAnswers(200, <String, Object?>{});

      // Act
      await api.whenGetting('/v1/levels');

      // Assert
      api.thenItIsRefused();
    });

    test('should_accept_the_base_url_when_it_ends_with_a_slash', () async {
      // Arrange
      final api = ApiClientTestApi()
          .givenTheApiAt('https://hexablock-api.example/')
          .givenTheServerAnswers(200, <String, Object?>{});

      // Act
      await api.whenGetting('/v1/levels');

      // Assert
      api.thenTheJsonIs(<String, Object?>{});
    });

    test('should_refuse_the_client_when_the_base_url_carries_a_user', () async {
      // Arrange
      final api = ApiClientTestApi()
          .givenTheApiAt('https://user@hexablock-api.example')
          .givenTheServerAnswers(200, <String, Object?>{});

      // Act
      await api.whenGetting('/v1/levels');

      // Assert
      api.thenItIsRefused();
    });

    for (final (name, baseUrl) in [
      ('a_path', 'https://hexablock-api.example/api'),
      ('a_query', 'https://hexablock-api.example?env=dev'),
      ('a_fragment', 'https://hexablock-api.example#dev'),
    ]) {
      test(
        'should_refuse_the_client_when_the_base_url_carries_$name',
        () async {
          // Arrange
          final api = ApiClientTestApi()
              .givenTheApiAt(baseUrl)
              .givenTheServerAnswers(200, <String, Object?>{});

          // Act
          await api.whenGetting('/v1/levels');

          // Assert
          api.thenItIsRefused();
        },
      );
    }

    for (final path in [
      'https://other.example/v1/levels',
      '//other.example/v1/levels',
      'v1/levels',
      '/v1/levels?limit=1',
    ]) {
      test('should_send_nothing_when_the_path_is_$path', () async {
        // Arrange
        final api = ApiClientTestApi().givenTheServerAnswers(
          200,
          <String, Object?>{},
        );

        // Act
        await api.whenGetting(path);

        // Assert
        api
          ..thenItIsRefused()
          ..thenNothingWasSent();
      });
    }

    test(
      'should_fail_with_a_network_exception_when_the_server_redirects',
      () async {
        // Arrange
        final api = ApiClientTestApi().givenTheServerAnswers(
          302,
          null,
          headers: {
            'location': ['http://hexablock-api.example/v1/levels'],
          },
        );

        // Act
        await api.whenGetting('/v1/levels');

        // Assert
        api.thenItFailsWithANetworkException(timeout: true);
      },
    );
  });

  group('D-204', () {
    for (final status in [403, 404, 500, 503]) {
      test(
        'should_fail_with_a_network_exception_when_the_server_answers_$status',
        () async {
          // Arrange
          final api = ApiClientTestApi().givenTheServerAnswers(status, null);

          // Act
          await api.whenGetting('/v1/levels');

          // Assert: it reached the server (D-211)
          api.thenItFailsWithANetworkException(timeout: true);
        },
      );
    }

    for (final (name, body) in [
      ('is_empty', ''),
      ('is_html', '<html>'),
      ('is_json_without_errors', '{"error":"x"}'),
      ('has_empty_errors', '{"errors":[]}'),
      ('has_errors_without_a_pointer', '{"errors":[{"code":"too-long"}]}'),
    ]) {
      test('should_fail_with_a_network_exception_when_a_400_$name', () async {
        // Arrange
        final api = ApiClientTestApi().givenTheServerAnswersText(400, body);

        // Act
        await api.whenGetting('/v1/levels');

        // Assert: it reached the server (D-211)
        api.thenItFailsWithANetworkException(timeout: true);
      });
    }

    test(
      'should_fail_with_a_network_exception_when_the_answer_is_not_json',
      () async {
        // Arrange
        final api = ApiClientTestApi().givenTheServerAnswersText(200, '{"le');

        // Act
        await api.whenGetting('/v1/levels');

        // Assert: it reached the server (D-211)
        api.thenItFailsWithANetworkException(timeout: true);
      },
    );

    test(
      'should_fail_with_a_network_exception_when_there_is_no_connection',
      () async {
        // Arrange
        final api = ApiClientTestApi().givenThereIsNoConnection();

        // Act
        await api.whenGetting('/v1/levels');

        // Assert
        api.thenItFailsWithANetworkException();
      },
    );

    test(
      'should_fail_with_a_network_exception_when_the_certificate_is_bad',
      () async {
        // Arrange
        final api = ApiClientTestApi().givenTheCertificateIsBad();

        // Act
        await api.whenGetting('/v1/levels');

        // Assert
        api.thenItFailsWithANetworkException();
      },
    );

    test(
      'should_fail_with_a_network_exception_when_a_conflict_has_no_code',
      () async {
        // Arrange
        final api = ApiClientTestApi().givenTheServerAnswers(
          409,
          ProblemJsonMother.displayNameTakenWithoutCode(),
        );

        // Act
        await api.whenGetting('/v1/levels');

        // Assert: it reached the server (D-211)
        api.thenItFailsWithANetworkException(timeout: true);
      },
    );
  });

  group('D-184', () {
    test(
      'should_say_it_did_not_reach_the_server_when_it_cannot_connect_in_time',
      () async {
        // Arrange
        final api = ApiClientTestApi().givenTheRequestTimesOutWhile(
          RequestPhase.connecting,
        );

        // Act
        await api.whenGetting('/v1/levels');

        // Assert: Register and Login may send it again
        api.thenItFailsWithANetworkException();
      },
    );

    for (final phase in [
      RequestPhase.sending,
      RequestPhase.waitingForTheAnswer,
    ]) {
      test(
        'should_say_it_timed_out_when_it_runs_out_of_time_${phase.name}',
        () async {
          // Arrange
          final api = ApiClientTestApi().givenTheRequestTimesOutWhile(phase);

          // Act
          await api.whenGetting('/v1/levels');

          // Assert
          api.thenItFailsWithANetworkException(timeout: true);
        },
      );
    }

    test('should_say_it_timed_out_when_the_server_closes_the_connection_before_answering', () async {
      // Arrange: the request went out
      final api = ApiClientTestApi()
          .givenTheServerClosesTheConnectionBeforeAnswering();

      // Act
      await api.whenPosting('/v1/auth/register', {'displayName': 'Ana'});

      // Assert
      api.thenItFailsWithANetworkException(timeout: true);
    });

    test('should_say_it_timed_out_when_the_connection_breaks', () async {
      // Arrange
      final api = ApiClientTestApi().givenTheConnectionBreaks();

      // Act
      await api.whenPosting('/v1/auth/register', {'displayName': 'Ana'});

      // Assert
      api.thenItFailsWithANetworkException(timeout: true);
    });

    test('should_say_it_timed_out_when_the_body_never_comes', () async {
      // Arrange
      final api = ApiClientTestApi().givenTheBodyStalls();

      // Act
      await api.whenGetting('/v1/levels');

      // Assert
      api.thenItFailsWithANetworkException(timeout: true);
    });

    test('should_say_it_timed_out_when_the_server_never_answers', () async {
      // Arrange
      final api = ApiClientTestApi().givenTheServerNeverAnswers();

      // Act
      await api.whenGetting('/v1/levels');

      // Assert
      api.thenItFailsWithANetworkException(timeout: true);
    });
  });

  group('D-183', () {
    test(
      'should_give_what_retry_after_asks_when_the_api_answers_429',
      () async {
        // Arrange
        final api = ApiClientTestApi().givenTheServerAnswers(
          429,
          ProblemJsonMother.tooManyRequests(),
          headers: {
            'retry-after': ['3'],
          },
        );

        // Act
        await api.whenGetting('/v1/levels');

        // Assert
        api.thenItFailsWithANetworkException(
          retryAfter: const Duration(seconds: 3),
        );
      },
    );

    test('should_wait_a_day_at_most_when_retry_after_is_huge', () async {
      // Arrange
      final api = ApiClientTestApi().givenTheServerAnswers(
        429,
        ProblemJsonMother.tooManyRequests(),
        headers: {
          'retry-after': ['99999999999999'],
        },
      );

      // Act
      await api.whenGetting('/v1/levels');

      // Assert
      api.thenItFailsWithANetworkException(retryAfter: const Duration(days: 1));
    });

    for (final (name, headers) in [
      ('missing', const <String, List<String>>{}),
      (
        'not_a_number',
        const {
          'retry-after': ['soon'],
        },
      ),
      (
        'zero',
        const {
          'retry-after': ['0'],
        },
      ),
      (
        'repeated',
        const {
          'retry-after': ['3', '4'],
        },
      ),
    ]) {
      test('should_wait_zero_when_retry_after_is_$name', () async {
        // Arrange
        final api = ApiClientTestApi().givenTheServerAnswers(
          429,
          ProblemJsonMother.tooManyRequests(),
          headers: headers,
        );

        // Act
        await api.whenGetting('/v1/levels');

        // Assert
        api.thenItFailsWithANetworkException(retryAfter: Duration.zero);
      });
    }
  });

  group('SEC-MOB-04', () {
    test('should_say_the_session_expired_when_the_api_answers_401', () async {
      // Arrange
      final api = ApiClientTestApi().givenTheServerAnswers(401, null);

      // Act
      await api.whenGetting('/v1/levels');

      // Assert
      api.thenItFailsWithAnExpiredSession();
    });
  });

  group('D-51', () {
    test('should_give_the_code_when_the_api_answers_409', () async {
      // Arrange
      final api = ApiClientTestApi().givenTheServerAnswers(
        409,
        ProblemJsonMother.displayNameTaken(),
      );

      // Act
      await api.whenGetting('/v1/levels');

      // Assert
      api.thenItFailsWithAConflict('display-name-taken');
    });

    test('should_give_each_field_when_the_api_answers_400', () async {
      // Arrange
      final api = ApiClientTestApi().givenTheServerAnswers(
        400,
        ProblemJsonMother.validationFailed(),
      );

      // Act
      await api.whenGetting('/v1/levels');

      // Assert
      api.thenItFailsWithInvalidFields({
        '/displayName': 'too-short',
        '/password': 'too-short',
      });
    });

    test('should_leave_out_a_field_that_breaks_the_contract_when_the_api_answers_400', () async {
      // Arrange
      final api = ApiClientTestApi().givenTheServerAnswers(
        400,
        ProblemJsonMother.validationFailedWith({
          'pointer': '/email',
          'code': 'Not A Code',
        }),
      );

      // Act
      await api.whenGetting('/v1/levels');

      // Assert
      api.thenItFailsWithInvalidFields({
        '/displayName': 'too-short',
        '/password': 'too-short',
      });
    });
  });

  group('API-01', () {
    test('should_post_the_body_as_json_when_posting', () async {
      // Arrange
      final api = ApiClientTestApi().givenTheServerAnswers(201, {'ok': true});

      // Act
      await api.whenPosting('/v1/auth/register', {'displayName': 'Ana'});

      // Assert
      api.thenThePostCarried({'displayName': 'Ana'});
    });

    test('should_give_the_json_when_the_post_is_answered_201', () async {
      // Arrange
      final api = ApiClientTestApi().givenTheServerAnswers(201, {'ok': true});

      // Act
      await api.whenPosting('/v1/auth/register', {'displayName': 'Ana'});

      // Assert
      api.thenTheJsonIs({'ok': true});
    });
  });

  group('API-03', () {
    test('should_put_the_body_as_json_when_putting', () async {
      // Arrange
      final api = ApiClientTestApi().givenTheServerAnswers(200, {'ok': true});

      // Act
      await api.whenPutting('/v1/me/progress/hexa-lines', {'sections': {}});

      // Assert
      api.thenThePutCarried({'sections': <String, Object?>{}});
    });

    test('should_give_the_json_when_the_put_is_answered_200', () async {
      // Arrange
      final api = ApiClientTestApi().givenTheServerAnswers(200, {'ok': true});

      // Act
      await api.whenPutting('/v1/me/progress/hexa-lines', {'sections': {}});

      // Assert
      api.thenTheJsonIs({'ok': true});
    });

    test('should_send_the_token_when_it_puts_with_a_session', () async {
      // Arrange
      final api = ApiClientTestApi()
          .givenTheSession(SessionMother.of())
          .givenTheServerAnswers(200, {'ok': true});

      // Act
      await api.whenPutting('/v1/me/progress/hexa-lines', {
        'sections': {},
      }, authenticated: true);

      // Assert
      api.thenTheRequestCarriedTheToken(SessionMother.of().accessToken);
    });
  });

  group('SEC-MOB-01', () {
    test('should_send_the_token_when_the_player_is_signed_in', () async {
      // Arrange
      final api = ApiClientTestApi()
          .givenTheSession(SessionMother.of())
          .givenTheServerAnswers(200, {'sections': <Object?>[]});

      // Act
      await api.whenGetting('/v1/me/progress', authenticated: true);

      // Assert
      api.thenTheRequestCarriedTheToken(SessionMother.token);
    });

    test('should_send_no_token_when_nobody_is_signed_in', () async {
      // Arrange
      final api = ApiClientTestApi().givenTheServerAnswers(200, {
        'sections': <Object?>[],
      });

      // Act
      await api.whenGetting('/v1/me/progress', authenticated: true);

      // Assert
      api.thenTheRequestCarriedNoToken();
    });

    test('should_send_no_token_when_the_operation_is_public', () async {
      // Arrange
      final api = ApiClientTestApi()
          .givenTheSession(SessionMother.of())
          .givenTheServerAnswers(200, {'levels': <Object?>[]});

      // Act
      await api.whenGetting('/v1/levels');

      // Assert
      api.thenTheRequestCarriedNoToken();
    });

    test(
      'should_send_no_token_when_the_player_signs_in_with_a_session',
      () async {
        // Arrange: an account whose session expired signs in again (D-237)
        final api = ApiClientTestApi()
            .givenTheSession(SessionMother.of())
            .givenTheServerAnswers(200, {'ok': true});

        // Act
        await api.whenPosting('/v1/auth/login', {'email': 'a'});

        // Assert
        api.thenTheRequestCarriedNoToken();
      },
    );
  });

  group('SEC-MOB-04 (session)', () {
    test('should_forget_the_session_when_the_api_rejects_its_token', () async {
      // Arrange
      final api = ApiClientTestApi()
          .givenTheSession(SessionMother.of())
          .givenTheServerAnswers(401, ProblemJsonMother.unauthorized());

      // Act
      await api.whenGetting('/v1/me/progress', authenticated: true);

      // Assert
      api
        ..thenItFailsWithAnExpiredSession()
        ..thenTheSessionIsForgotten();
    });

    test('should_keep_the_session_of_another_account_when_the_rejection_of_an_older_session_arrives', () async {
      // Arrange: a request of the first account waits for its answer
      final first = SessionMother.of(accessToken: 'test-first-token');
      final other = SessionMother.of(accessToken: 'test-other-token');
      final api = ApiClientTestApi()
          .givenTheSession(first)
          .givenTheServerAnswersLate(401, ProblemJsonMother.unauthorized());

      // Act
      await api.whenAnotherAccountSignsInWhileARequestWaits(
        '/v1/me/progress',
        other,
      );

      // Assert: the 401 was about the first session, not the one kept
      api
        ..thenItFailsWithAnExpiredSession()
        ..thenTheSessionIsStill(other);
    });

    test('should_keep_the_session_when_the_login_is_wrong', () async {
      // Arrange: the 401 is about the credentials, not about the token
      final api = ApiClientTestApi()
          .givenTheSession(SessionMother.of())
          .givenTheServerAnswers(401, ProblemJsonMother.invalidCredentials());

      // Act
      await api.whenPosting('/v1/auth/login', {'email': 'a'});

      // Assert
      api
        ..thenItFailsWithAnErrorOfTheForm('invalid-credentials')
        ..thenTheSessionIsStill(SessionMother.of());
    });
  });

  group('D-210', () {
    test(
      'should_fail_with_an_error_of_the_whole_form_when_the_login_is_wrong',
      () async {
        // Arrange
        final api = ApiClientTestApi().givenTheServerAnswers(
          401,
          ProblemJsonMother.invalidCredentials(),
        );

        // Act
        await api.whenPosting('/v1/auth/login', {'email': 'a'});

        // Assert: it does not say which field failed (SEC-API-02)
        api.thenItFailsWithAnErrorOfTheForm('invalid-credentials');
      },
    );
  });
}
