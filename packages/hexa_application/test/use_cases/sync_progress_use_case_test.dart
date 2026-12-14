import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// `SyncProgressUseCase`: what a sync sends, what the device keeps of the
/// answer and what stays pending (ARQ-04 §4).
void main() {
  const game = ProgressMother.game;
  const otherShape = ProgressMother.otherShape;
  const otherGame = ProgressMother.otherGame;

  group('RN-COM-86', () {
    test('should_send_only_the_results_that_changed_when_it_syncs', () async {
      // Arrange
      final changed = ProgressMother.attempt(moves: 4);
      final sync = SyncTestApi()
          .givenTheDeviceHas(
            game,
            ProgressMother.levels({'lvl-001': ProgressMother.attempt()}),
            pending: false,
          )
          .givenTheDeviceHas(game, ProgressMother.levels({'lvl-002': changed}));

      // Act
      await sync.whenTheProgressIsSynced();

      // Assert
      sync.thenTheApiReceived([
        GameProgress(game.gameId, {
          game.topologyId: ProgressMother.levels({'lvl-002': changed}),
        }),
      ]);
    });

    test(
      'should_send_every_shape_in_one_request_when_a_game_changed_in_two',
      () async {
        // Arrange
        final record = ProgressMother.record(score: 300);
        final otherRecord = ProgressMother.record(score: 200);
        final sync = SyncTestApi()
            .givenTheDeviceHas(game, record)
            .givenTheDeviceHas(otherShape, otherRecord);

        // Act
        await sync.whenTheProgressIsSynced();

        // Assert
        sync.thenTheApiReceived([
          GameProgress(game.gameId, {
            game.topologyId: record,
            otherShape.topologyId: otherRecord,
          }),
        ]);
      },
    );

    test('should_send_one_request_per_game_when_two_games_changed', () async {
      // Arrange
      final record = ProgressMother.record(score: 300);
      final otherRecord = ProgressMother.record(score: 200);
      final sync = SyncTestApi()
          .givenTheDeviceHas(game, record)
          .givenTheDeviceHas(otherGame, otherRecord);

      // Act
      await sync.whenTheProgressIsSynced();

      // Assert
      sync.thenTheApiReceived([
        GameProgress(game.gameId, {game.topologyId: record}),
        GameProgress(otherGame.gameId, {otherGame.topologyId: otherRecord}),
      ]);
    });

    test('should_keep_what_the_server_consolidated_when_it_answers', () async {
      // Arrange
      final better = ProgressMother.attempt(moves: 2);
      final sync = SyncTestApi()
          .givenTheDeviceHas(
            game,
            ProgressMother.levels({'lvl-001': ProgressMother.attempt()}),
          )
          .givenTheServerKeeps(
            game,
            ProgressMother.levels({'lvl-001': better}),
          );

      // Act
      await sync.whenTheProgressIsSynced();

      // Assert
      sync
        ..thenTheDeviceHas(game, ProgressMother.levels({'lvl-001': better}))
        ..thenNothingIsPendingIn(game);
    });

    test(
      'should_report_the_results_sent_and_confirmed_when_it_syncs',
      () async {
        // Arrange
        final sync = SyncTestApi()
            .givenTheDeviceHas(
              game,
              ProgressMother.levels({
                'lvl-001': ProgressMother.attempt(),
                'lvl-002': ProgressMother.attempt(moves: 5),
              }),
            )
            .givenTheDeviceHas(otherGame, ProgressMother.record());

        // Act
        await sync.whenTheProgressIsSynced();

        // Assert
        sync.thenTheReportIs(const SyncReport(sent: 3, confirmed: 3));
      },
    );

    test('should_not_call_the_api_when_nothing_is_pending', () async {
      // Arrange
      final sync = SyncTestApi().givenTheDeviceHas(
        game,
        ProgressMother.record(),
        pending: false,
      );

      // Act
      await sync.whenTheProgressIsSynced();

      // Assert
      sync
        ..thenNothingReachedTheApi()
        ..thenTheReportIs(SyncReport.nothingToSend);
    });
  });

  group('RN-COM-83', () {
    test('should_keep_the_record_of_the_server_when_it_is_higher', () async {
      // Arrange
      final serverRecord = ProgressMother.record(score: 900);
      final sync = SyncTestApi()
          .givenTheDeviceHas(game, ProgressMother.record(score: 300))
          .givenTheServerKeeps(game, serverRecord);

      // Act
      await sync.whenTheProgressIsSynced();

      // Assert
      sync
        ..thenTheDeviceHas(game, serverRecord)
        ..thenNothingIsPendingIn(game);
    });
  });

  group('D-49', () {
    test('should_keep_a_result_pending_when_the_player_improved_it_while_it_was_sent', () async {
      // Arrange
      final improved = ProgressMother.levels({
        'lvl-001': ProgressMother.attempt(moves: 2, at: ProgressMother.now),
      });
      final sync = SyncTestApi()
          .givenTheDeviceHas(
            game,
            ProgressMother.levels({'lvl-001': ProgressMother.attempt()}),
          )
          .givenThePlayerImprovesWhileItIsSent(game, improved);

      // Act
      await sync.whenTheProgressIsSynced();

      // Assert
      sync
        ..thenTheDeviceHas(game, improved)
        ..thenStillPendingIn(game, {const ResultKey.level('lvl-001')})
        ..thenTheReportIs(const SyncReport(sent: 1, confirmed: 0));
    });

    test(
      'should_confirm_the_other_results_when_one_changed_while_it_was_sent',
      () async {
        // Arrange
        final sync = SyncTestApi()
            .givenTheDeviceHas(
              game,
              ProgressMother.levels({
                'lvl-001': ProgressMother.attempt(),
                'lvl-002': ProgressMother.attempt(),
              }),
            )
            .givenThePlayerImprovesWhileItIsSent(
              game,
              ProgressMother.levels({
                'lvl-002': ProgressMother.attempt(moves: 2),
              }),
            );

        // Act
        await sync.whenTheProgressIsSynced();

        // Assert
        sync.thenStillPendingIn(game, {const ResultKey.level('lvl-002')});
      },
    );
  });

  group('RN-COM-84', () {
    test(
      'should_keep_the_results_pending_when_the_api_cannot_be_reached',
      () async {
        // Arrange
        const failure = NetworkException();
        final record = ProgressMother.record(score: 300);
        final sync = SyncTestApi()
            .givenTheDeviceHas(game, record)
            .givenTheApiFails(failure);

        // Act
        await sync.whenTheProgressIsSynced();

        // Assert
        sync
          ..thenTheFailureComesThrough(failure)
          ..thenTheDeviceHas(game, record)
          ..thenStillPendingIn(game, {const ResultKey.record()});
      },
    );

    test(
      'should_confirm_the_first_game_when_only_the_second_one_fails',
      () async {
        // Arrange
        const failure = NetworkException();
        final sync = SyncTestApi()
            .givenTheDeviceHas(game, ProgressMother.record(score: 300))
            .givenTheDeviceHas(otherGame, ProgressMother.record(score: 200))
            .givenTheApiFailsFor(otherGame, failure);

        // Act
        await sync.whenTheProgressIsSynced();

        // Assert
        sync
          ..thenTheFailureComesThrough(failure)
          ..thenNothingIsPendingIn(game)
          ..thenStillPendingIn(otherGame, {const ResultKey.record()});
      },
    );
  });

  group('RN-COM-87', () {
    test(
      'should_keep_the_results_pending_when_the_api_rejects_the_session',
      () async {
        // Arrange
        const failure = SessionExpiredException();
        final sync = SyncTestApi()
            .givenTheDeviceHas(game, ProgressMother.record())
            .givenTheApiFails(failure);

        // Act
        await sync.whenTheProgressIsSynced();

        // Assert
        sync
          ..thenTheFailureComesThrough(failure)
          ..thenStillPendingIn(game, {const ResultKey.record()});
      },
    );
  });

  group('RN-COM-81', () {
    test('should_not_send_the_progress_of_the_guest', () async {
      // Arrange
      final guestRecord = ProgressMother.record(score: 700);
      final sync = SyncTestApi().givenTheGuestHas(game, guestRecord);

      // Act
      await sync.whenTheProgressIsSynced();

      // Assert
      sync
        ..thenNothingReachedTheApi()
        ..thenTheGuestStillHas(game, guestRecord);
    });

    test(
      'should_not_send_the_progress_of_another_account_on_the_device',
      () async {
        // Arrange
        final otherRecord = ProgressMother.record(score: 900);
        final sync = SyncTestApi().givenAnotherAccountHas(game, otherRecord);

        // Act
        await sync.whenTheProgressIsSynced();

        // Assert
        sync
          ..thenNothingReachedTheApi()
          ..thenTheOtherAccountStillWaits(game, otherRecord);
      },
    );

    test('should_send_nothing_when_the_guest_is_playing', () async {
      // Arrange
      final sync = SyncTestApi().givenTheGuestPlaysWithPending(
        game,
        ProgressMother.record(score: 700),
      );

      // Act
      await sync.whenTheProgressIsSynced();

      // Assert
      sync.thenNothingReachedTheApi();
    });
  });

  group('D-237', () {
    test(
      'should_send_no_other_game_when_another_account_signs_in_meanwhile',
      () async {
        // Arrange: the next request would carry the token of the new
        // account (SEC-MOB-01)
        final record = ProgressMother.record(score: 300);
        final sync = SyncTestApi()
            .givenTheDeviceHas(game, record)
            .givenTheDeviceHas(otherGame, ProgressMother.record(score: 200))
            .givenAnotherAccountSignsInWhileItIsSent();

        // Act
        await sync.whenTheProgressIsSynced();

        // Assert
        sync.thenTheApiReceived([
          GameProgress(game.gameId, {game.topologyId: record}),
        ]);
      },
    );

    test('should_keep_every_result_pending_when_another_account_signs_in_meanwhile', () async {
      // Arrange: sending again later is safe (RN-COM-84)
      final sync = SyncTestApi()
          .givenTheDeviceHas(game, ProgressMother.record(score: 300))
          .givenTheDeviceHas(otherGame, ProgressMother.record(score: 200))
          .givenAnotherAccountSignsInWhileItIsSent();

      // Act
      await sync.whenTheProgressIsSynced();

      // Assert
      sync
        ..thenStillPendingIn(game, {const ResultKey.record()})
        ..thenStillPendingIn(otherGame, {const ResultKey.record()});
    });
  });

  group('RN-COM-86 · chunked batches over 1000 levels', () {
    int jsonBytesOf(GameProgress update) {
      String instantOf(DateTime instant) {
        final text = instant.toUtc().toIso8601String();
        return text.endsWith('.000Z')
            ? '${text.substring(0, text.length - 5)}Z'
            : text;
      }

      Map<String, Object?> attemptJson(LevelAttempt a) => {
        if (a.stars case final s?) 'stars': s,
        if (a.timeMs case final t?) 'timeMs': t,
        'moves': a.moves,
        if (a.score case final sc?) 'score': sc,
        'achievedAt': instantOf(a.achievedAt),
      };

      final body = {
        'sections': {
          for (final entry in update.sections.entries)
            entry.key: switch (entry.value) {
              HighScoreProgress(:final best, :final ranked) => {
                'kind': 'highScore',
                'best': {
                  'score': best.score,
                  'achievedAt': instantOf(best.achievedAt),
                },
                if (ranked != best)
                  'ranked': {
                    if (ranked != null)
                      'best': {
                        'score': ranked.score,
                        'achievedAt': instantOf(ranked.achievedAt),
                      },
                  },
              },
              LevelsProgress(:final levels, :final ranked) => {
                'kind': 'levels',
                'levels': {
                  for (final e in levels.entries) e.key: attemptJson(e.value),
                },
                if (!LevelsProgress.sameAttempts(levels, ranked))
                  'ranked': {
                    'levels': {
                      for (final e in ranked.entries)
                        e.key: attemptJson(e.value),
                    },
                  },
              },
            },
        },
      };
      return utf8.encode(jsonEncode(body)).length;
    }

    test('should_split_a_section_over_1000_levels_into_batches_keeping_ranked_and_revisions', () async {
      // Arrange: 1001 pending levels; odd levels have a distinct ranked attempt,
      // even levels are power-only (absent from ranked).
      final levels = <String, LevelAttempt>{};
      final ranked = <String, LevelAttempt>{};
      for (var i = 1; i <= 1001; i++) {
        final id = 'lvl-${i.toString().padLeft(4, '0')}';
        levels[id] = ProgressMother.attempt(moves: 3);
        if (i.isOdd) {
          ranked[id] = ProgressMother.attempt(moves: 5);
        }
      }
      final sync = SyncTestApi().givenTheDeviceHas(
        game,
        ProgressMother.levels(levels, ranked: ranked),
      );

      // Act
      await sync.whenTheProgressIsSynced();

      // Assert: every batch stays within 1000 levels and 102400 bytes, and all 1001 confirm
      sync
        ..thenEveryRequestSatisfies((request) {
          expect(
            jsonBytesOf(request),
            lessThanOrEqualTo(GameProgress.maxBatchBytes),
          );
          final section = request.sections[game.topologyId]! as LevelsProgress;
          expect(
            section.levels.length,
            lessThanOrEqualTo(GameProgress.maxBatchLevels),
          );
          for (final id in section.levels.keys) {
            expect(section.ranked[id], ranked[id]);
          }
        })
        ..thenNothingIsPendingIn(game)
        ..thenTheReportIs(const SyncReport(sent: 1001, confirmed: 1001));
    });

    test('should_keep_every_batch_within_102400_bytes_when_1001_fit_levels_have_distinct_ranked', () async {
      // Arrange: 1001 Hexa Fit levels with distinct ranked attempts (~176 KB if sent in 1000)
      final levels = <String, LevelAttempt>{};
      final ranked = <String, LevelAttempt>{};
      for (var i = 1; i <= 1001; i++) {
        final id = 'fit-hex-${i.toString().padLeft(4, '0')}';
        levels[id] = ProgressMother.attempt(stars: 3, timeMs: 25000, moves: 3);
        ranked[id] = ProgressMother.attempt(stars: 2, timeMs: 35000, moves: 5);
      }
      final sync = SyncTestApi().givenTheDeviceHas(
        game,
        ProgressMother.levels(levels, ranked: ranked),
      );

      // Act
      await sync.whenTheProgressIsSynced();

      // Assert
      sync
        ..thenEveryRequestSatisfies((request) {
          expect(
            jsonBytesOf(request),
            lessThanOrEqualTo(GameProgress.maxBatchBytes),
          );
          final section = request.sections[game.topologyId]! as LevelsProgress;
          expect(
            section.levels.length,
            lessThanOrEqualTo(GameProgress.maxBatchLevels),
          );
          expect(section.ranked.length, section.levels.length);
        })
        ..thenNothingIsPendingIn(game)
        ..thenTheReportIs(const SyncReport(sent: 1001, confirmed: 1001));
    });

    test(
      'should_split_across_multiple_topologies_to_stay_within_102400_bytes',
      () async {
        // Arrange: 700 Fit levels in `hex` and 700 in `square` (each <= 1000, but > 102400 bytes combined)
        final hexLevels = {
          for (var i = 1; i <= 700; i++)
            'fit-hex-${i.toString().padLeft(4, '0')}': ProgressMother.attempt(
              stars: 3,
              timeMs: 25000,
              moves: 3,
            ),
        };
        final squareLevels = {
          for (var i = 1; i <= 700; i++)
            'fit-sq-${i.toString().padLeft(4, '0')}': ProgressMother.attempt(
              stars: 3,
              timeMs: 25000,
              moves: 3,
            ),
        };
        final sync = SyncTestApi()
            .givenTheDeviceHas(game, ProgressMother.levels(hexLevels))
            .givenTheDeviceHas(otherShape, ProgressMother.levels(squareLevels));

        // Act
        await sync.whenTheProgressIsSynced();

        // Assert
        sync
          ..thenEveryRequestSatisfies((request) {
            expect(
              jsonBytesOf(request),
              lessThanOrEqualTo(GameProgress.maxBatchBytes),
            );
          })
          ..thenNothingIsPendingIn(game)
          ..thenNothingIsPendingIn(otherShape)
          ..thenTheReportIs(const SyncReport(sent: 1400, confirmed: 1400));
      },
    );

    test('should_keep_first_batch_confirmed_and_retry_only_remaining_levels_when_second_batch_fails', () async {
      // Arrange
      const failure = NetworkException(timeout: true);
      final levels = {
        for (var i = 1; i <= 1001; i++)
          'lvl-${i.toString().padLeft(4, '0')}': ProgressMother.attempt(),
      };
      final sync = SyncTestApi()
          .givenTheDeviceHas(game, ProgressMother.levels(levels))
          .givenTheApiFailsOnRequest(2, failure);

      // Act 1: second batch fails
      await sync.whenTheProgressIsSynced();

      // Assert 1: first 1000 are confirmed, only lvl-1001 remains pending
      sync
        ..thenTheFailureComesThrough(failure)
        ..thenStillPendingIn(game, {const ResultKey.level('lvl-1001')});

      // Act 2: retry sends only the remaining 1 level
      await sync.whenTheProgressIsSynced();

      // Assert 2
      sync
        ..thenNothingIsPendingIn(game)
        ..thenTheReportIs(const SyncReport(sent: 1, confirmed: 1));
    });
  });
}
