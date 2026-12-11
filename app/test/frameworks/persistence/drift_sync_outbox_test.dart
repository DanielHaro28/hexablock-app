import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/sync_outbox_test_api.dart';

/// `DriftSyncOutbox` over the Drift database: what it lists as pending and
/// what it keeps of an answer of the server (ARQ-04 §4, D-49).
void main() {
  const game = ProgressMother.game;
  const otherGame = ProgressMother.otherGame;
  final level1 = ProgressMother.attempt(moves: 5);
  final level2 = ProgressMother.attempt(moves: 6);
  final better = ProgressMother.attempt(moves: 2);

  group('RN-COM-116', () {
    test(
      'should_queue_a_new_revision_when_only_the_ranked_attempt_changes',
      () async {
        // Arrange
        final progress = ProgressMother.levels(
          {'lvl-001': better},
          ranked: {'lvl-001': level1},
        );
        final outbox = SyncOutboxTestApi()
            .givenTheAccountSaved(
              game,
              ProgressMother.levels({'lvl-001': better}, ranked: {}),
            )
            .givenTheAccountSaved(game, progress);

        // Act
        await outbox.whenThePendingResultsAreRead();

        // Assert
        outbox.thenThePendingResultsAre([
          PendingProgress(game, progress, {
            const ResultKey.level('lvl-001'): 2,
          }),
        ]);
      },
    );

    test(
      'should_keep_the_ranked_result_when_the_server_confirms_a_record',
      () async {
        // Arrange
        final record = ProgressMother.record(
          score: 9000,
          ranked: (score: 7500, achievedAt: ProgressMother.earlier),
        );
        final outbox = SyncOutboxTestApi().givenTheAccountSaved(
          game,
          ProgressMother.record(score: 7000),
        );

        // Act
        await outbox.whenTheServerAnswers(game, record);

        // Assert
        await outbox.thenTheAccountHas(game, record);
        await outbox.thenStillPendingIn(game, {});
      },
    );
  });

  group('D-49', () {
    test('should_list_the_pending_levels_with_their_revision', () async {
      // Arrange
      final outbox = SyncOutboxTestApi().givenTheAccountSaved(
        game,
        ProgressMother.levels({'lvl-001': level1, 'lvl-002': level2}),
      );

      // Act
      await outbox.whenThePendingResultsAreRead();

      // Assert
      outbox.thenThePendingResultsAre([
        PendingProgress(
          game,
          ProgressMother.levels({'lvl-001': level1, 'lvl-002': level2}),
          {
            const ResultKey.level('lvl-001'): 1,
            const ResultKey.level('lvl-002'): 1,
          },
        ),
      ]);
    });

    test('should_leave_out_a_level_the_server_already_confirmed', () async {
      // Arrange
      final outbox = SyncOutboxTestApi()
          .givenTheAccountSaved(
            game,
            ProgressMother.levels({'lvl-001': level1, 'lvl-002': level2}),
          )
          .givenTheServerConfirmed('lvl-001');

      // Act
      await outbox.whenThePendingResultsAreRead();

      // Assert
      outbox.thenThePendingResultsAre([
        PendingProgress(game, ProgressMother.levels({'lvl-002': level2}), {
          const ResultKey.level('lvl-002'): 1,
        }),
      ]);
    });

    test('should_list_a_record_at_its_last_revision', () async {
      // Arrange
      final record = ProgressMother.record(score: 500);
      final outbox = SyncOutboxTestApi()
          .givenTheAccountSaved(otherGame, ProgressMother.record(score: 300))
          .givenTheAccountSaved(otherGame, record);

      // Act
      await outbox.whenThePendingResultsAreRead();

      // Assert
      outbox.thenThePendingResultsAre([
        PendingProgress(otherGame, record, {const ResultKey.record(): 2}),
      ]);
    });

    test('should_keep_the_consolidated_level_and_clear_its_mark_when_it_did_not_change', () async {
      // Arrange
      final outbox = SyncOutboxTestApi().givenTheAccountSaved(
        game,
        ProgressMother.levels({'lvl-001': level1}),
      );

      // Act
      await outbox.whenTheServerAnswers(
        game,
        ProgressMother.levels({'lvl-001': better}),
      );

      // Assert
      outbox.thenTheConfirmedResultsAre(1);
      await outbox.thenTheAccountHas(
        game,
        ProgressMother.levels({'lvl-001': better}),
      );
      await outbox.thenStillPendingIn(game, {});
    });

    test('should_keep_the_record_of_the_server_and_clear_its_mark_when_it_did_not_change', () async {
      // Arrange
      final serverRecord = ProgressMother.record(score: 900);
      final outbox = SyncOutboxTestApi().givenTheAccountSaved(
        otherGame,
        ProgressMother.record(score: 300),
      );

      // Act
      await outbox.whenTheServerAnswers(otherGame, serverRecord);

      // Assert
      await outbox.thenTheAccountHas(otherGame, serverRecord);
      await outbox.thenStillPendingIn(otherGame, {});
    });

    test(
      'should_keep_the_newer_level_pending_when_it_changed_while_it_was_sent',
      () async {
        // Arrange
        final newer = ProgressMother.attempt(moves: 1, at: ProgressMother.now);
        final outbox = SyncOutboxTestApi()
            .givenTheAccountSaved(
              game,
              ProgressMother.levels({'lvl-001': level1}),
            )
            .givenTheAccountSavesWhileItIsSent(
              game,
              ProgressMother.levels({'lvl-001': newer}),
            );

        // Act
        await outbox.whenTheServerAnswers(
          game,
          ProgressMother.levels({'lvl-001': better}),
        );

        // Assert
        outbox.thenTheConfirmedResultsAre(0);
        await outbox.thenTheAccountHas(
          game,
          ProgressMother.levels({'lvl-001': newer}),
        );
        await outbox.thenStillPendingIn(game, {
          const ResultKey.level('lvl-001'),
        });
      },
    );

    test(
      'should_keep_the_newer_record_pending_when_it_changed_while_it_was_sent',
      () async {
        // Arrange
        final newer = ProgressMother.record(score: 700);
        final outbox = SyncOutboxTestApi()
            .givenTheAccountSaved(otherGame, ProgressMother.record(score: 300))
            .givenTheAccountSavesWhileItIsSent(otherGame, newer);

        // Act
        await outbox.whenTheServerAnswers(
          otherGame,
          ProgressMother.record(score: 500),
        );

        // Assert
        outbox.thenTheConfirmedResultsAre(0);
        await outbox.thenTheAccountHas(otherGame, newer);
        await outbox.thenStillPendingIn(otherGame, {const ResultKey.record()});
      },
    );

    test(
      'should_not_count_a_result_again_when_two_syncs_keep_the_same_answer',
      () async {
        // Arrange
        final outbox = SyncOutboxTestApi().givenTheAccountSaved(
          game,
          ProgressMother.levels({'lvl-001': level1}),
        );

        // Act
        await outbox.whenTheSameAnswerIsKeptTwice(
          game,
          ProgressMother.levels({'lvl-001': better}),
        );

        // Assert
        outbox.thenTheConfirmedResultsAre(0);
      },
    );

    test(
      'should_leave_a_level_pending_when_the_answer_does_not_have_it',
      () async {
        // Arrange
        final outbox = SyncOutboxTestApi().givenTheAccountSaved(
          game,
          ProgressMother.levels({'lvl-001': level1, 'lvl-002': level2}),
        );

        // Act
        await outbox.whenTheServerAnswers(
          game,
          ProgressMother.levels({'lvl-001': better}),
        );

        // Assert
        await outbox.thenStillPendingIn(game, {
          const ResultKey.level('lvl-002'),
        });
      },
    );
  });

  group('RN-COM-81', () {
    test('should_not_list_the_progress_of_the_guest', () async {
      // Arrange
      final outbox = SyncOutboxTestApi().givenTheGuestSaved(
        game,
        ProgressMother.levels({'lvl-001': level1}),
      );

      // Act
      await outbox.whenThePendingResultsOfTheGuestAreRead();

      // Assert
      outbox.thenThePendingResultsAre([]);
    });
  });

  group('RN-COM-90', () {
    test('should_keep_the_results_without_marking_them_when_the_device_had'
        '_none', () async {
      // Arrange
      final outbox = SyncOutboxTestApi();

      // Act
      await outbox.whenTheServerResultsAreKept(
        game,
        ProgressMother.levels({'lvl-001': level1}),
      );

      // Assert
      outbox.thenTheKeptResultsAre(1);
      await outbox.thenTheAccountHas(
        game,
        ProgressMother.levels({'lvl-001': level1}),
      );
      await outbox.thenStillPendingIn(game, {});
    });

    test('should_clear_only_the_mark_of_the_result_it_keeps_when_others_are'
        '_pending', () async {
      // Arrange
      final outbox = SyncOutboxTestApi().givenTheAccountSaved(
        game,
        ProgressMother.levels({'lvl-001': level1, 'lvl-002': level2}),
      );

      // Act
      await outbox.whenTheServerResultsAreKept(
        game,
        ProgressMother.levels({'lvl-001': better}),
      );

      // Assert
      await outbox.thenTheAccountHas(
        game,
        ProgressMother.levels({'lvl-001': better, 'lvl-002': level2}),
      );
      await outbox.thenStillPendingIn(game, {const ResultKey.level('lvl-002')});
    });

    test('should_replace_a_pending_record_without_the_mark_when_the_server'
        '_has_a_higher_one', () async {
      // Arrange
      final outbox = SyncOutboxTestApi().givenTheAccountSaved(
        game,
        ProgressMother.record(score: 90),
      );

      // Act
      await outbox.whenTheServerResultsAreKept(
        game,
        ProgressMother.record(score: 120),
      );

      // Assert
      await outbox.thenTheAccountHas(game, ProgressMother.record(score: 120));
      await outbox.thenStillPendingIn(game, {});
    });
  });

  group('D-39', () {
    test(
      'should_fail_with_a_persistence_exception_when_the_database_is_broken',
      () async {
        // Arrange
        final outbox = SyncOutboxTestApi().givenTheDatabaseIsBroken();

        // Act
        await outbox.whenThePendingResultsAreRead();

        // Assert
        outbox.thenItFailsWithAPersistenceException();
      },
    );
  });
}
