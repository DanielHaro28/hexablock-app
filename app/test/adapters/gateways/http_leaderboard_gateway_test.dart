import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';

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
          LeaderboardJsonMother.sortLevel(),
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
        LeaderboardJsonMother.sortLevel(),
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
        'a_level_has_4_stars',
        LeaderboardJsonMother.sortLevelWithFirstEntry(
          (entry) => entry['stars'] = 4,
        ),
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
