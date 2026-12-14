import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/progress_gateway_test_api.dart';
import '../../support/progress_json_mother.dart';

/// `HttpProgressGateway` against the contract (`openapi.yaml`,
/// `syncProgress`): what it sends, what it reads of the answer and what it
/// refuses.
void main() {
  LevelAttempt fit(int stars, int timeMs, int moves, String at) =>
      ProgressMother.attempt(
        stars: stars,
        timeMs: timeMs,
        moves: moves,
        at: DateTime.parse(at),
      );

  // The values of E-COM-2, on the device and consolidated.
  final level3 = fit(1, 180000, 15, '2026-11-10T14:12:00Z');
  final sentByTheDevice = GameProgress('hexa-fit', {
    'hex': ProgressMother.levels({
      'fit-hex-001': fit(2, 30000, 4, '2026-11-10T14:00:00Z'),
      'fit-hex-002': fit(3, 35000, 2, '2026-11-10T14:05:00Z'),
      'fit-hex-003': level3,
    }),
  });
  final consolidated = GameProgress('hexa-fit', {
    'hex': ProgressMother.levels({
      'fit-hex-001': fit(3, 38000, 3, '2026-11-09T20:00:00Z'),
      'fit-hex-002': fit(3, 28000, 3, '2026-11-09T20:10:00Z'),
      'fit-hex-003': level3,
    }),
  });
  final onlyLevel3 = GameProgress('hexa-fit', {
    'hex': ProgressMother.levels({'fit-hex-003': level3}),
  });
  final linesRecords = GameProgress('hexa-lines', {
    'hex': ProgressMother.record(
      score: 1240,
      at: DateTime.utc(2026, 11, 12, 18, 30),
    ),
    'square': ProgressMother.record(
      score: 860,
      at: DateTime.utc(2026, 11, 13, 9, 15),
    ),
  });

  group('RN-COM-116', () {
    test(
      'should_reject_confirmation_when_the_server_discards_a_ranked_record',
      () async {
        // Arrange
        final sent = GameProgress('hexa-lines', {
          'hex': ProgressMother.record(
            score: 9000,
            ranked: (score: 7500, achievedAt: ProgressMother.earlier),
          ),
          'square': HighScoreProgress.withRanked(
            860,
            ProgressMother.earlier,
            ranked: null,
          ),
        });
        final api = ProgressGatewayTestApi().givenTheServerAnswers(
          ProgressJsonMother.linesWithoutHexRankedRecord(),
        );

        // Act
        await api.whenTheProgressIsSent(sent);

        // Assert
        api.thenTheAnswerIsNotUnderstood();
      },
    );

    test(
      'should_round_trip_distinct_and_absent_ranked_records_when_syncing',
      () async {
        // Arrange
        final lines = GameProgress('hexa-lines', {
          'hex': ProgressMother.record(
            score: 9000,
            at: DateTime.utc(2026, 11, 14, 18),
            ranked: (
              score: 7500,
              achievedAt: DateTime.utc(2026, 11, 12, 18, 30),
            ),
          ),
          'square': HighScoreProgress.withRanked(
            860,
            DateTime.utc(2026, 11, 13, 9, 15),
            ranked: null,
          ),
        });
        final json = ProgressJsonMother.linesRankedProgress();
        final api = ProgressGatewayTestApi().givenTheServerAnswers(json);

        // Act
        await api.whenTheProgressIsSent(lines);

        // Assert
        api
          ..thenThePutWentTo('/v1/me/progress/hexa-lines', {
            'sections': json['sections'],
          })
          ..thenTheAnswerIs(lines);
      },
    );

    test(
      'should_round_trip_an_omitted_ranked_attempt_when_syncing_levels',
      () async {
        // Arrange
        final levels = GameProgress('hexa-fit', {
          'hex': ProgressMother.levels(
            {
              'fit-hex-002': fit(3, 25000, 3, '2026-11-10T15:00:00Z'),
              'fit-hex-003': fit(3, 55000, 4, '2026-11-10T15:20:00Z'),
            },
            ranked: {'fit-hex-002': fit(3, 28000, 3, '2026-11-09T20:10:00Z')},
          ),
        });
        final update = ProgressJsonMother.fitRankedUpdate();
        final api = ProgressGatewayTestApi().givenTheServerAnswers({
          'gameId': 'hexa-fit',
          ...update,
        });

        // Act
        await api.whenTheProgressIsSent(levels);

        // Assert
        api
          ..thenThePutWentTo('/v1/me/progress/hexa-fit', update)
          ..thenTheAnswerIs(levels);
      },
    );

    test(
      'should_reject_ranked_attempts_for_uncompleted_levels_when_downloading',
      () async {
        // Arrange
        final api = ProgressGatewayTestApi().givenTheServerAnswers(
          ProgressJsonMother.all([
            ProgressJsonMother.fitWithUnknownRankedLevel(),
          ]),
        );

        // Act
        await api.whenAllTheProgressIsRead();

        // Assert
        api.thenTheAnswerIsNotUnderstood();
      },
    );

    test('should_reject_a_ranked_record_higher_than_the_overall_record_when_downloading', () async {
      // Arrange
      final api = ProgressGatewayTestApi().givenTheServerAnswers(
        ProgressJsonMother.all([
          ProgressJsonMother.linesWithRankedHigherThanOverall(),
        ]),
      );

      // Act
      await api.whenAllTheProgressIsRead();

      // Assert
      api.thenTheAnswerIsNotUnderstood();
    });
  });

  group('RN-COM-86', () {
    test(
      'should_send_only_the_level_that_changed_as_the_contract_writes_it',
      () async {
        // Arrange
        final api = ProgressGatewayTestApi().givenTheServerAnswers(
          ProgressJsonMother.fitAnswer(['fit-hex-003']),
        );

        // Act
        await api.whenTheProgressIsSent(onlyLevel3);

        // Assert
        api.thenThePutWentTo(
          '/v1/me/progress/hexa-fit',
          ProgressJsonMother.fitUpdate(),
        );
      },
    );

    test('should_send_a_section_per_shape_when_two_records_changed', () async {
      // Arrange
      final api = ProgressGatewayTestApi().givenTheServerAnswers(
        ProgressJsonMother.linesProgress(),
      );

      // Act
      await api.whenTheProgressIsSent(linesRecords);

      // Assert
      api.thenThePutWentTo('/v1/me/progress/hexa-lines', {
        'sections': ProgressJsonMother.linesProgress()['sections'],
      });
    });

    test(
      'should_read_the_consolidated_levels_when_the_server_answers',
      () async {
        // Arrange
        final api = ProgressGatewayTestApi().givenTheServerAnswers(
          ProgressJsonMother.fitAnswer([
            'fit-hex-001',
            'fit-hex-002',
            'fit-hex-003',
          ]),
        );

        // Act
        await api.whenTheProgressIsSent(sentByTheDevice);

        // Assert
        api.thenTheAnswerIs(consolidated);
      },
    );

    test(
      'should_read_a_level_with_moves_and_score_when_it_has_no_stars',
      () async {
        // Arrange
        final sort = GameProgress('hexa-sort', {
          'hex': ProgressMother.levels({
            'sort-any-002': ProgressMother.attempt(
              moves: 12,
              score: 240,
              at: DateTime.utc(2026, 11, 10, 15),
            ),
          }),
        });
        final api = ProgressGatewayTestApi().givenTheServerAnswers(
          ProgressJsonMother.sortAnswer(),
        );

        // Act
        await api.whenTheProgressIsSent(sort);

        // Assert
        api.thenTheAnswerIs(sort);
      },
    );

    test('should_read_the_records_when_the_server_answers', () async {
      // Arrange
      final api = ProgressGatewayTestApi().givenTheServerAnswers(
        ProgressJsonMother.linesProgress(),
      );

      // Act
      await api.whenTheProgressIsSent(linesRecords);

      // Assert
      api.thenTheAnswerIs(linesRecords);
    });
  });

  group('RN-COM-90', () {
    test('should_ask_for_all_the_progress_of_the_account', () async {
      // Arrange
      final api = ProgressGatewayTestApi().givenTheServerAnswers(
        ProgressJsonMother.all([]),
      );

      // Act
      await api.whenAllTheProgressIsRead();

      // Assert
      api.thenTheGetWentTo('/v1/me/progress');
    });

    test('should_read_every_game_when_the_server_answers', () async {
      // Arrange
      final api = ProgressGatewayTestApi().givenTheServerAnswers(
        ProgressJsonMother.all([
          ProgressJsonMother.fitOnTheServer(),
          ProgressJsonMother.linesProgress(),
        ]),
      );

      // Act
      await api.whenAllTheProgressIsRead();

      // Assert
      api.thenAllTheProgressIs([
        GameProgress('hexa-fit', {
          'hex': ProgressMother.levels({
            'fit-hex-001': fit(3, 38000, 3, '2026-11-09T20:00:00Z'),
            'fit-hex-002': fit(3, 28000, 3, '2026-11-09T20:10:00Z'),
            'fit-hex-004': fit(2, 60000, 8, '2026-11-09T20:30:00Z'),
          }),
        }),
        linesRecords,
      ]);
    });

    test('should_recover_1001_levels_and_keep_other_games_when_downloading_all_progress', () async {
      // Arrange: 1001 levels in `levels` and `ranked.levels`, plus another game
      final allLevelsJson = <String, Object?>{
        for (var i = 1; i <= 1001; i++)
          'fit-hex-${i.toString().padLeft(4, '0')}': {
            'stars': 3,
            'timeMs': 25000,
            'moves': 3,
            'achievedAt': '2026-11-10T14:12:00Z',
          },
      };
      final allRankedJson = <String, Object?>{
        for (var i = 1; i <= 1001; i++)
          'fit-hex-${i.toString().padLeft(4, '0')}': {
            'stars': 2,
            'timeMs': 35000,
            'moves': 5,
            'achievedAt': '2026-11-10T14:00:00Z',
          },
      };
      final expectedLevels = {
        for (var i = 1; i <= 1001; i++)
          'fit-hex-${i.toString().padLeft(4, '0')}': fit(
            3,
            25000,
            3,
            '2026-11-10T14:12:00Z',
          ),
      };
      final expectedRanked = {
        for (var i = 1; i <= 1001; i++)
          'fit-hex-${i.toString().padLeft(4, '0')}': fit(
            2,
            35000,
            5,
            '2026-11-10T14:00:00Z',
          ),
      };
      final api = ProgressGatewayTestApi().givenTheServerAnswers(
        ProgressJsonMother.all([
          {
            'gameId': 'hexa-fit',
            'sections': {
              'hex': {
                'kind': 'levels',
                'levels': allLevelsJson,
                'ranked': {'levels': allRankedJson},
              },
            },
          },
          ProgressJsonMother.linesProgress(),
        ]),
      );

      // Act
      await api.whenAllTheProgressIsRead();

      // Assert
      api.thenAllTheProgressIs([
        GameProgress('hexa-fit', {
          'hex': ProgressMother.levels(expectedLevels, ranked: expectedRanked),
        }),
        linesRecords,
      ]);
    });

    test('should_read_nothing_when_the_account_has_no_progress', () async {
      // Arrange
      final api = ProgressGatewayTestApi().givenTheServerAnswers(
        ProgressJsonMother.all([]),
      );

      // Act
      await api.whenAllTheProgressIsRead();

      // Assert
      api.thenAllTheProgressIs([]);
    });
  });

  group('RN-COM-87', () {
    test('should_send_the_token_when_the_player_is_signed_in', () async {
      // Arrange
      final session = SessionMother.of();
      final api = ProgressGatewayTestApi()
          .givenTheSession(session)
          .givenTheServerAnswers(ProgressJsonMother.fitAnswer(['fit-hex-003']));

      // Act
      await api.whenTheProgressIsSent(onlyLevel3);

      // Assert
      api.thenTheRequestCarriedTheTokenOf(session);
    });

    test('should_send_the_token_when_all_the_progress_is_read', () async {
      // Arrange
      final session = SessionMother.of();
      final api = ProgressGatewayTestApi()
          .givenTheSession(session)
          .givenTheServerAnswers(ProgressJsonMother.all([]));

      // Act
      await api.whenAllTheProgressIsRead();

      // Assert
      api.thenTheRequestCarriedTheTokenOf(session);
    });

    test(
      'should_forget_the_session_when_the_server_rejects_the_read',
      () async {
        // Arrange
        final api = ProgressGatewayTestApi()
            .givenTheSession(SessionMother.of())
            .givenTheServerRejectsTheSession();

        // Act
        await api.whenAllTheProgressIsRead();

        // Assert
        api.thenTheSessionExpired();
      },
    );

    test('should_forget_the_session_when_the_server_rejects_it', () async {
      // Arrange
      final api = ProgressGatewayTestApi()
          .givenTheSession(SessionMother.of())
          .givenTheServerRejectsTheSession();

      // Act
      await api.whenTheProgressIsSent(onlyLevel3);

      // Assert
      api.thenTheSessionExpired();
    });
  });

  group('SEC-MOB-06', () {
    final three = ['fit-hex-001', 'fit-hex-002', 'fit-hex-003'];
    for (final (name, answer) in [
      (
        'it_is_of_another_game',
        ProgressJsonMother.fitAnswer(three)..['gameId'] = 'hexa-sort',
      ),
      (
        'a_level_that_was_sent_is_missing',
        ProgressJsonMother.fitAnswer(['fit-hex-001', 'fit-hex-002']),
      ),
      (
        'it_has_a_level_that_was_not_sent',
        ProgressJsonMother.fitAnswer([...three, 'fit-hex-004']),
      ),
      (
        'a_section_that_was_sent_is_missing',
        ProgressJsonMother.fitAnswer(three)..['sections'] = <String, Object?>{},
      ),
      (
        'an_attempt_has_a_field_that_was_not_sent',
        ProgressJsonMother.fitAnswerWithFirstAttempt(
          three,
          (attempt) => attempt['score'] = 10,
        ),
      ),
      (
        'an_attempt_has_no_date',
        ProgressJsonMother.fitAnswerWithFirstAttempt(
          three,
          (attempt) => attempt.remove('achievedAt'),
        ),
      ),
      (
        'a_date_is_not_in_utc',
        ProgressJsonMother.fitAnswerWithFirstAttempt(
          three,
          (attempt) => attempt['achievedAt'] = '2026-11-09T20:00:00-04:00',
        ),
      ),
      (
        'an_attempt_has_4_stars',
        ProgressJsonMother.fitAnswerWithFirstAttempt(
          three,
          (attempt) => attempt['stars'] = 4,
        ),
      ),
      (
        'the_moves_are_negative',
        ProgressJsonMother.fitAnswerWithFirstAttempt(
          three,
          (attempt) => attempt['moves'] = -1,
        ),
      ),
      (
        'the_moves_are_null',
        ProgressJsonMother.fitAnswerWithFirstAttempt(
          three,
          (attempt) => attempt['moves'] = null,
        ),
      ),
      (
        'the_stars_are_null',
        ProgressJsonMother.fitAnswerWithFirstAttempt(
          three,
          (attempt) => attempt['stars'] = null,
        ),
      ),
      (
        'the_time_is_null',
        ProgressJsonMother.fitAnswerWithFirstAttempt(
          three,
          (attempt) => attempt['timeMs'] = null,
        ),
      ),
      (
        'a_date_does_not_exist',
        ProgressJsonMother.fitAnswerWithFirstAttempt(
          three,
          (attempt) => attempt['achievedAt'] = '2026-02-31T00:00:00Z',
        ),
      ),
      ('it_is_not_an_object', <Object?>[]),
    ]) {
      test('should_not_trust_the_answer_when_$name', () async {
        // Arrange
        final api = ProgressGatewayTestApi().givenTheServerAnswers(answer);

        // Act
        await api.whenTheProgressIsSent(sentByTheDevice);

        // Assert
        api.thenTheAnswerIsNotUnderstood();
      });
    }

    for (final (name, answer) in [
      ('it_has_no_games', <String, Object?>{}),
      (
        'it_has_more_than_20_games',
        ProgressJsonMother.all([
          for (var i = 0; i < 21; i++) ProgressJsonMother.linesProgress(),
        ]),
      ),
      (
        'a_game_comes_twice',
        ProgressJsonMother.all([
          ProgressJsonMother.linesProgress(),
          ProgressJsonMother.linesProgress(),
        ]),
      ),
      (
        'a_section_has_an_unknown_kind',
        ProgressJsonMother.all([
          ProgressJsonMother.linesProgress()
            ..['sections'] = {
              'hex': {'kind': 'weekly', 'best': <String, Object?>{}},
            },
        ]),
      ),
      (
        'an_attempt_has_no_moves',
        ProgressJsonMother.all([
          ProgressJsonMother.fitOnTheServerWithFirstAttempt(
            (attempt) => attempt.remove('moves'),
          ),
        ]),
      ),
      (
        'an_attempt_carries_an_email',
        ProgressJsonMother.all([
          ProgressJsonMother.fitOnTheServerWithFirstAttempt(
            (attempt) => attempt['email'] = 'ana@hexablock.test',
          ),
        ]),
      ),
      (
        'the_stars_of_an_attempt_are_null',
        ProgressJsonMother.all([
          ProgressJsonMother.fitOnTheServerWithFirstAttempt(
            (attempt) => attempt['stars'] = null,
          ),
        ]),
      ),
      (
        'a_game_mixes_records_and_levels',
        ProgressJsonMother.all([
          ProgressJsonMother.linesProgress()
            ..['sections'] = {
              ...(ProgressJsonMother.linesProgress()['sections']!
                  as Map<String, Object?>),
              'tri': <String, Object?>{
                'kind': 'levels',
                'levels': <String, Object?>{},
              },
            },
        ]),
      ),
      (
        'a_game_has_more_than_20_shapes',
        ProgressJsonMother.all([
          ProgressJsonMother.linesProgress()
            ..['sections'] = {
              for (var i = 0; i < 21; i++)
                'shape${String.fromCharCode(97 + i)}':
                    (ProgressJsonMother.linesProgress()['sections']!
                        as Map<String, Object?>)['hex'],
            },
        ]),
      ),
      (
        'it_has_a_key_the_contract_does_not_name',
        ProgressJsonMother.all([])..['extra'] = 1,
      ),
    ]) {
      test('should_not_trust_all_the_progress_when_$name', () async {
        // Arrange
        final api = ProgressGatewayTestApi().givenTheServerAnswers(answer);

        // Act
        await api.whenAllTheProgressIsRead();

        // Assert
        api.thenTheAnswerIsNotUnderstood();
      });
    }

    test('should_not_trust_the_answer_when_a_record_comes_as_levels', () async {
      // Arrange
      final api = ProgressGatewayTestApi().givenTheServerAnswers(
        ProgressJsonMother.fitAnswer(['fit-hex-003'])
          ..['gameId'] = 'hexa-lines',
      );

      // Act
      await api.whenTheProgressIsSent(
        GameProgress('hexa-lines', {'hex': ProgressMother.record()}),
      );

      // Assert
      api.thenTheAnswerIsNotUnderstood();
    });
  });
}
