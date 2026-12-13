import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/leaderboard_gateway_test_api.dart';
import '../../support/leaderboard_json_mother.dart';

/// `HttpLeaderboardGateway` against the contract (`openapi.yaml`,
/// `getLeaderboard`): what it asks for, what it reads of the answer and
/// what it refuses.
void main() {
  group('RF-74', () {
    test(
      'should_ask_for_the_ranking_of_the_game_when_no_level_is_chosen',
      () async {
        // Arrange
        final api = LeaderboardGatewayTestApi().givenTheServerAnswers(
          LeaderboardJsonMother.sortGlobal(),
        );

        // Act
        await api.whenTheRankingIsFetched('hexa-sort', 'hex');

        // Assert
        api.thenTheRequestWentTo(
          '/v1/leaderboard/hexa-sort?topology=hex&limit=20&offset=0',
        );
      },
    );

    test('should_ask_for_the_level_when_one_is_chosen', () async {
      // Arrange
      final api = LeaderboardGatewayTestApi().givenTheServerAnswers(
        LeaderboardJsonMother.sortLevel(offset: 40),
      );

      // Act
      await api.whenTheRankingIsFetched(
        'hexa-sort',
        'hex',
        levelId: 'sort-any-002',
        offset: 40,
      );

      // Assert
      api.thenTheRequestWentTo(
        '/v1/leaderboard/hexa-sort'
        '?topology=hex&levelId=sort-any-002&limit=20&offset=40',
      );
    });
  });

  // The API orders the ranking (RN-COM-102 to 105); the app keeps the order
  // and the positions it reads, and never sorts them again.
  group('E-COM-3', () {
    test('should_keep_the_order_and_the_positions_of_the_server_when_the_ranking_of_a_level_of_fit_arrives', () async {
      // Arrange
      final api = LeaderboardGatewayTestApi().givenTheServerAnswers(
        LeaderboardJsonMother.fitLevel(),
      );

      // Act
      await api.whenTheRankingIsFetched(
        'hexa-fit',
        'hex',
        levelId: 'fit-hex-003',
      );

      // Assert
      api.thenTheRanksAre(const [(1, 'Beto'), (2, 'Ana'), (3, 'Caro')]);
    });

    test('should_keep_the_order_and_the_positions_of_the_server_when_the_ranking_of_a_level_of_sort_arrives', () async {
      // Arrange
      final api = LeaderboardGatewayTestApi().givenTheServerAnswers(
        LeaderboardJsonMother.sortLevel(),
      );

      // Act
      await api.whenTheRankingIsFetched(
        'hexa-sort',
        'hex',
        levelId: 'sort-any-002',
      );

      // Assert
      api.thenTheRanksAre(const [(1, 'Caro'), (2, 'Beto'), (3, 'Ana')]);
    });

    test('should_keep_the_position_the_server_gave_when_two_players_tie_in_every_metric', () async {
      // Arrange: only the server knows who got there first (RN-COM-105)
      final api = LeaderboardGatewayTestApi().givenTheServerAnswers(
        LeaderboardJsonMother.sortLevelTiedByTime(),
      );

      // Act
      await api.whenTheRankingIsFetched(
        'hexa-sort',
        'hex',
        levelId: 'sort-any-002',
      );

      // Assert
      api.thenTheRanksAre(const [(1, 'Caro'), (2, 'Ana'), (3, 'Beto')]);
    });
  });

  group('RN-COM-103', () {
    test('should_read_the_moves_and_the_score_when_the_ranking_is_of_a_level_of_sort', () async {
      // Arrange
      final api = LeaderboardGatewayTestApi().givenTheServerAnswers(
        LeaderboardJsonMother.sortLevel(),
      );

      // Act
      await api.whenTheRankingIsFetched(
        'hexa-sort',
        'hex',
        levelId: 'sort-any-002',
      );

      // Assert
      api.thenThePageIs(
        LeaderboardKind.levelByMoves,
        total: 3,
        entries: const [
          LeaderboardEntry(rank: 1, displayName: 'Caro', moves: 10, score: 224),
          LeaderboardEntry(rank: 2, displayName: 'Beto', moves: 12, score: 265),
          LeaderboardEntry(rank: 3, displayName: 'Ana', moves: 12, score: 240),
        ],
      );
    });
  });

  group('RN-COM-102', () {
    test('should_read_the_stars_and_the_time_when_the_ranking_is_of_a_level_of_fit', () async {
      // Arrange
      final api = LeaderboardGatewayTestApi().givenTheServerAnswers(
        LeaderboardJsonMother.fitLevel(),
      );

      // Act
      await api.whenTheRankingIsFetched(
        'hexa-fit',
        'hex',
        levelId: 'fit-hex-003',
      );

      // Assert
      api.thenThePageIs(
        LeaderboardKind.levelByStars,
        total: 3,
        entries: const [
          LeaderboardEntry(
            rank: 1,
            displayName: 'Beto',
            stars: 3,
            time: Duration(seconds: 50),
            moves: 3,
          ),
          LeaderboardEntry(
            rank: 2,
            displayName: 'Ana',
            stars: 3,
            time: Duration(seconds: 50),
            moves: 4,
          ),
          LeaderboardEntry(
            rank: 3,
            displayName: 'Caro',
            stars: 2,
            time: Duration(seconds: 30),
            moves: 6,
          ),
        ],
        me: const LeaderboardEntry(
          rank: 2,
          displayName: 'Ana',
          stars: 3,
          time: Duration(seconds: 50),
          moves: 4,
        ),
      );
    });

    test('should_not_trust_the_answer_when_a_level_has_4_stars', () async {
      // Arrange
      final json = LeaderboardJsonMother.fitLevel();
      ((json['entries']! as List<Object?>).first!
              as Map<String, Object?>)['stars'] =
          4;
      final api = LeaderboardGatewayTestApi().givenTheServerAnswers(json);

      // Act
      await api.whenTheRankingIsFetched(
        'hexa-fit',
        'hex',
        levelId: 'fit-hex-003',
      );

      // Assert
      api.thenTheAnswerIsNotUnderstood();
    });
  });

  group('RN-COM-101', () {
    test('should_read_the_score_when_the_ranking_is_by_best_score', () async {
      // Arrange
      final api = LeaderboardGatewayTestApi().givenTheServerAnswers(
        LeaderboardJsonMother.linesHighScore(),
      );

      // Act
      await api.whenTheRankingIsFetched('hexa-lines', 'hex');

      // Assert
      api.thenThePageIs(
        LeaderboardKind.highScore,
        total: 3,
        entries: const [
          LeaderboardEntry(rank: 1, displayName: 'Caro', score: 4900),
          LeaderboardEntry(rank: 2, displayName: 'Beto', score: 4800),
          LeaderboardEntry(rank: 3, displayName: 'Ana', score: 4700),
        ],
      );
    });
  });

  group('RN-COM-104', () {
    test('should_read_the_completed_levels_and_the_stars_when_the_ranking_is_of_the_game', () async {
      // Arrange
      final api = LeaderboardGatewayTestApi().givenTheServerAnswers(
        LeaderboardJsonMother.fitGlobal(),
      );

      // Act
      await api.whenTheRankingIsFetched('hexa-fit', 'hex');

      // Assert
      api.thenThePageIs(
        LeaderboardKind.completedLevels,
        total: 3,
        entries: const [
          LeaderboardEntry(
            rank: 1,
            displayName: 'Beto',
            completedLevels: 29,
            totalStars: 79,
          ),
          LeaderboardEntry(
            rank: 2,
            displayName: 'Ana',
            completedLevels: 28,
            totalStars: 78,
          ),
          LeaderboardEntry(
            rank: 3,
            displayName: 'Caro',
            completedLevels: 27,
            totalStars: 77,
          ),
        ],
      );
    });

    test('should_read_the_completed_levels_without_stars_when_the_levels_give_none', () async {
      // Arrange
      final api = LeaderboardGatewayTestApi().givenTheServerAnswers(
        LeaderboardJsonMother.sortGlobal(),
      );

      // Act
      await api.whenTheRankingIsFetched('hexa-sort', 'hex');

      // Assert
      api.thenThePageIs(
        LeaderboardKind.completedLevels,
        total: 3,
        entries: const [
          LeaderboardEntry(rank: 1, displayName: 'Caro', completedLevels: 29),
          LeaderboardEntry(rank: 2, displayName: 'Beto', completedLevels: 28),
          LeaderboardEntry(rank: 3, displayName: 'Ana', completedLevels: 27),
        ],
      );
    });
  });

  group('RN-COM-106', () {
    test(
      'should_read_the_position_of_the_player_when_the_api_gives_it',
      () async {
        // Arrange
        final api = LeaderboardGatewayTestApi().givenTheServerAnswers(
          LeaderboardJsonMother.sortLevelWithMe(),
        );

        // Act
        await api.whenTheRankingIsFetched(
          'hexa-sort',
          'hex',
          levelId: 'sort-any-002',
        );

        // Assert
        api.thenThePositionOfThePlayerIs(
          const LeaderboardEntry(
            rank: 3,
            displayName: 'Ana',
            moves: 12,
            score: 240,
          ),
        );
      },
    );
  });

  group('SEC-MOB-01', () {
    test('should_send_the_token_when_the_player_is_signed_in', () async {
      // Arrange: with the token, the answer brings the position of the
      // player (RN-COM-106)
      final api = LeaderboardGatewayTestApi()
          .givenThePlayerIsSignedIn(SessionMother.of())
          .givenTheServerAnswers(LeaderboardJsonMother.sortGlobal());

      // Act
      await api.whenTheRankingIsFetched('hexa-sort', 'hex');

      // Assert
      api.thenTheRequestCarriedTheTokenOf(SessionMother.of());
    });
  });

  group('SEC-MOB-06', () {
    for (final (name, answer) in [
      (
        'the_page_is_of_another_level',
        LeaderboardJsonMother.sortLevel()..['levelId'] = 'sort-any-003',
      ),
      (
        'a_field_is_missing',
        LeaderboardJsonMother.sortLevel()..remove('total'),
      ),
      (
        'the_kind_is_unknown',
        LeaderboardJsonMother.sortLevel()..['kind'] = 'weekly',
      ),
      (
        'an_entry_carries_an_email',
        LeaderboardJsonMother.sortLevelWithFirstEntry(
          (entry) => entry['email'] = 'caro@hexablock.test',
        ),
      ),
      (
        'a_display_name_is_too_long',
        LeaderboardJsonMother.sortLevelWithFirstEntry(
          (entry) => entry['displayName'] = 'Caro' * 6,
        ),
      ),
      (
        'an_entry_has_a_metric_of_another_ranking',
        LeaderboardJsonMother.sortLevelWithFirstEntry(
          (entry) => entry['stars'] = 2,
        ),
      ),
      (
        'an_entry_lacks_a_metric_of_its_ranking',
        LeaderboardJsonMother.sortLevelWithFirstEntry(
          (entry) => entry.remove('score'),
        ),
      ),
      (
        'a_metric_is_null',
        LeaderboardJsonMother.sortLevelWithFirstEntry(
          (entry) => entry['score'] = null,
        ),
      ),
      (
        'the_ranking_of_the_level_says_it_is_of_the_game',
        LeaderboardJsonMother.sortLevel()..['kind'] = 'levelsGlobal',
      ),
      (
        'the_page_starts_at_another_offset',
        LeaderboardJsonMother.sortLevel(offset: 40),
      ),
      (
        'the_page_has_another_limit',
        LeaderboardJsonMother.sortLevel()..['limit'] = 50,
      ),
      (
        'it_has_more_entries_than_were_asked_for',
        LeaderboardJsonMother.sortLevel()
          ..['entries'] = [
            for (
              var rank = 1;
              rank <= LeaderboardQuery.defaultLimit + 1;
              rank++
            )
              {'rank': rank, 'displayName': 'Caro', 'moves': 10, 'score': 224},
          ],
      ),
      (
        'the_position_of_the_player_is_not_an_entry',
        LeaderboardJsonMother.sortLevel()
          ..['me'] = {
            'rank': 0,
            'displayName': 'Ana',
            'moves': 12,
            'score': 240,
          },
      ),
      (
        'a_rank_is_0',
        LeaderboardJsonMother.sortLevelWithFirstEntry(
          (entry) => entry['rank'] = 0,
        ),
      ),
      ('it_is_not_a_page', <Object?>[]),
    ]) {
      test('should_not_trust_the_answer_when_$name', () async {
        // Arrange
        final api = LeaderboardGatewayTestApi().givenTheServerAnswers(answer);

        // Act
        await api.whenTheRankingIsFetched(
          'hexa-sort',
          'hex',
          levelId: 'sort-any-002',
        );

        // Assert
        api.thenTheAnswerIsNotUnderstood();
      });
    }
  });
}
