import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/level_gateway_test_api.dart';
import '../../support/level_json_mother.dart';

/// `HttpLevelGateway` asks the API for the levels published after a cursor
/// and builds a `LevelPage` only from an answer that follows the contract
/// (RN-COM-77, D-200, D-204, SEC-MOB-06).
void main() {
  group('RN-COM-77', () {
    test('should_ask_for_a_page_of_100_of_the_game_and_shape_when_there_is_no_cursor', () async {
      // Arrange
      final levels = LevelGatewayTestApi().givenTheServerPublishes([]);

      // Act
      await levels.whenAPageIsFetched('hexa-sort', 'hex');

      // Assert
      levels.thenTheRequestWentTo(
        '/v1/levels?gameId=hexa-sort&topology=hex&limit=100',
      );
    });

    test('should_send_the_cursor_when_there_is_one', () async {
      // Arrange
      final levels = LevelGatewayTestApi().givenTheServerPublishes([]);

      // Act
      await levels.whenAPageIsFetched('hexa-sort', 'hex', since: 'c1_x-9');

      // Assert
      levels.thenTheRequestWentTo(
        '/v1/levels?gameId=hexa-sort&topology=hex&limit=100&cursor=c1_x-9',
      );
    });

    test(
      'should_ask_for_the_first_page_when_the_server_refuses_the_cursor',
      () async {
        // Arrange
        final levels = LevelGatewayTestApi()
            .givenTheServerRefusesTheCursor()
            .givenTheServerPublishes([
              LevelJsonMother.sortAny001(),
            ], nextCursor: 'c2');

        // Act
        await levels.whenAPageIsFetched('hexa-sort', 'hex', since: 'c1');

        // Assert
        levels.thenTheRequestsWentTo([
          '/v1/levels?gameId=hexa-sort&topology=hex&limit=100&cursor=c1',
          '/v1/levels?gameId=hexa-sort&topology=hex&limit=100',
        ]);
        levels.thenTheNextCursorIs('c2');
      },
    );

    test(
      'should_fail_after_one_more_request_when_the_first_page_is_refused_too',
      () async {
        // Arrange
        final levels = LevelGatewayTestApi()
            .givenTheServerAlwaysRefusesTheCursor();

        // Act
        await levels.whenAPageIsFetched('hexa-sort', 'hex', since: 'c1');

        // Assert
        levels
          ..thenItFailsWithAnInvalidField('/cursor')
          ..thenTheRequestsWentTo([
            '/v1/levels?gameId=hexa-sort&topology=hex&limit=100&cursor=c1',
            '/v1/levels?gameId=hexa-sort&topology=hex&limit=100',
          ]);
      },
    );

    test(
      'should_let_the_400_through_when_the_server_refuses_another_field',
      () async {
        // Arrange
        final levels = LevelGatewayTestApi()
            .givenTheServerRefusesTheField('/topology')
            .givenTheServerPublishes([]);

        // Act
        await levels.whenAPageIsFetched('hexa-sort', 'hex', since: 'c1');

        // Assert
        levels.thenItFailsWithAnInvalidField('/topology');
      },
    );

    for (final (name, cursor) in [
      ('has_a_space', 'c 1'),
      ('is_too_long', 'c' * 201),
    ]) {
      test(
        'should_ask_for_the_first_page_when_the_cursor_kept_$name',
        () async {
          // Arrange
          final levels = LevelGatewayTestApi().givenTheServerPublishes([]);

          // Act
          await levels.whenAPageIsFetched('hexa-sort', 'hex', since: cursor);

          // Assert
          levels.thenTheRequestWentTo(
            '/v1/levels?gameId=hexa-sort&topology=hex&limit=100',
          );
        },
      );
    }

    test(
      'should_give_the_levels_of_the_page_when_the_server_publishes_them',
      () async {
        // Arrange
        final levels = LevelGatewayTestApi().givenTheServerPublishes([
          LevelJsonMother.sortHex007(),
          LevelJsonMother.sortAny001(),
        ]);

        // Act
        await levels.whenAPageIsFetched('hexa-sort', 'hex');

        // Assert
        levels.thenThePageHas(['sort-hex-007', 'sort-any-001']);
      },
    );

    test('should_give_the_next_cursor_when_the_server_sends_it', () async {
      // Arrange
      final levels = LevelGatewayTestApi().givenTheServerPublishes([
        LevelJsonMother.sortAny001(),
      ], nextCursor: 'c2');

      // Act
      await levels.whenAPageIsFetched('hexa-sort', 'hex', since: 'c1');

      // Assert
      levels.thenTheNextCursorIs('c2');
    });

    test('should_give_an_empty_page_when_nothing_changed', () async {
      // Arrange
      final levels = LevelGatewayTestApi().givenTheServerPublishes(
        [],
        nextCursor: 'c1',
      );

      // Act
      await levels.whenAPageIsFetched('hexa-sort', 'hex', since: 'c1');

      // Assert
      levels.thenThePageHas([]);
    });
  });

  group('SEC-MOB-01', () {
    test('should_send_no_token_when_the_player_is_signed_in', () async {
      // Arrange
      final levels = LevelGatewayTestApi()
          .givenThePlayerIsSignedIn(SessionMother.of())
          .givenTheServerPublishes([]);

      // Act
      await levels.whenAPageIsFetched('hexa-sort', 'hex');

      // Assert
      levels.thenTheRequestCarriedNoToken();
    });
  });

  group('D-200', () {
    test(
      'should_count_the_levels_that_break_the_contract_when_the_page_has_them',
      () async {
        // Arrange
        final levels = LevelGatewayTestApi().givenTheServerPublishes([
          LevelJsonMother.sortAny001With('order', 0),
          LevelJsonMother.sortHex007(),
          'sort-hex-008',
          LevelJsonMother.fitAny(),
        ]);

        // Act
        await levels.whenAPageIsFetched('hexa-sort', 'hex');

        // Assert
        levels.thenThePageHas(['sort-hex-007'], rejected: 3);
      },
    );
  });

  group('D-204', () {
    for (final (name, page) in <(String, Object?)>[
      ('is_a_list', <Object?>[]),
      ('has_no_cursor', {'levels': <Object?>[]}),
      ('has_no_levels', {'nextCursor': 'c1'}),
      ('has_an_empty_cursor', {'levels': <Object?>[], 'nextCursor': ''}),
      ('has_a_cursor_of_201', {'levels': <Object?>[], 'nextCursor': 'c' * 201}),
      (
        'has_a_cursor_with_a_slash',
        {'levels': <Object?>[], 'nextCursor': 'c/1'},
      ),
      (
        'has_another_field',
        {'levels': <Object?>[], 'nextCursor': 'c1', 'total': 0},
      ),
      (
        'has_levels_that_are_not_a_list',
        {'levels': 'none', 'nextCursor': 'c1'},
      ),
      (
        'has_101_levels',
        {
          'levels': [
            for (var i = 0; i < 101; i++) LevelJsonMother.sortAny001(),
          ],
          'nextCursor': 'c1',
        },
      ),
    ]) {
      test(
        'should_fail_with_a_network_exception_when_the_answer_$name',
        () async {
          // Arrange
          final levels = LevelGatewayTestApi().givenTheServerAnswers(page);

          // Act
          await levels.whenAPageIsFetched('hexa-sort', 'hex');

          // Assert
          levels.thenItFailsWithANetworkException();
        },
      );
    }

    test(
      'should_fail_with_a_network_exception_when_the_server_fails',
      () async {
        // Arrange
        final levels = LevelGatewayTestApi().givenTheServerFails(500);

        // Act
        await levels.whenAPageIsFetched('hexa-sort', 'hex');

        // Assert
        levels.thenItFailsWithANetworkException();
      },
    );
  });
}
