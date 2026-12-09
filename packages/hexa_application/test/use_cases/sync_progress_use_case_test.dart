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
}
