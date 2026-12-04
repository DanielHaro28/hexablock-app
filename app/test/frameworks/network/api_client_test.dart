import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/api_test_api.dart';
import '../../support/problem_json_mother.dart';

/// The HTTP client of the API: the address of the build (SEC-MOB-02) and
/// the token of the session on each request (SEC-MOB-04).
void main() {
  group('SEC-MOB-02', () {
    test('should_send_the_request_to_the_address_of_the_build', () async {
      // Arrange
      final api = ApiTestApi().givenTheApiAnswers({});

      // Act
      await api.whenTheAppCallsTheApi();

      // Assert
      api.thenTheRequestWentToTheApi();
    });
  });

  group('SEC-MOB-04', () {
    test('should_send_the_token_when_the_player_is_logged_in', () async {
      // Arrange
      final api = ApiTestApi()
          .givenTheSession(SessionMother.of())
          .givenTheApiAnswers({});

      // Act
      await api.whenTheAppCallsTheApi();

      // Assert
      api.thenTheRequestCarriedTheToken(SessionMother.token);
    });

    test('should_send_no_token_when_nobody_is_logged_in', () async {
      // Arrange
      final api = ApiTestApi().givenTheApiAnswers({});

      // Act
      await api.whenTheAppCallsTheApi();

      // Assert
      api.thenTheRequestCarriedNoToken();
    });

    test('should_clear_the_session_when_the_api_rejects_its_token', () async {
      // Arrange
      final api = ApiTestApi()
          .givenTheSession(SessionMother.of())
          .givenTheApiAnswersTheProblem(401, ProblemJsonMother.unauthorized());

      // Act
      await api.whenTheAppCallsTheApi();

      // Assert
      api
        ..thenTheSessionExpired()
        ..thenTheSessionIsCleared();
    });

    test(
      'should_keep_the_session_when_the_api_answers_another_error',
      () async {
        // Arrange
        final api = ApiTestApi()
            .givenTheSession(SessionMother.of())
            .givenTheApiAnswersTheProblem(
              429,
              ProblemJsonMother.tooManyRequests(),
            );

        // Act
        await api.whenTheAppCallsTheApi();

        // Assert
        api.thenTheSessionIsStill(SessionMother.of());
      },
    );
  });
}
