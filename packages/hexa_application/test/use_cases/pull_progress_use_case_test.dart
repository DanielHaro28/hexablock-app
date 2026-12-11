import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// Downloading the progress of the account at sign-in (RN-COM-90, D-213,
/// D-224), through [SyncTestApi] (D-176).
void main() {
  final later = ProgressMother.earlier.add(const Duration(hours: 1));

  group('RN-COM-116', () {
    test(
      'should_queue_a_level_when_download_improves_only_its_ranked_attempt',
      () async {
        // Arrange
        final local = ProgressMother.attempt(moves: 2);
        final ranked = ProgressMother.attempt(moves: 4);
        final api = SyncTestApi()
            .givenTheDeviceHas(
              ProgressMother.game,
              ProgressMother.levels({'a': local}, ranked: {}),
            )
            .givenTheServerHas(
              ProgressMother.game,
              ProgressMother.levels({'a': ranked}),
            );

        // Act
        await api.whenTheProgressIsDownloaded();

        // Assert
        api
          ..thenTheDeviceHas(
            ProgressMother.game,
            ProgressMother.levels({'a': local}, ranked: {'a': ranked}),
          )
          ..thenStillPendingIn(ProgressMother.game, {
            const ResultKey.level('a'),
          })
          ..thenTheDownloadTook(1);
      },
    );

    test(
      'should_queue_a_record_when_download_improves_only_its_ranked_score',
      () async {
        // Arrange
        final api = SyncTestApi()
            .givenTheDeviceHas(
              ProgressMother.game,
              HighScoreProgress.withRanked(9000, later, ranked: null),
            )
            .givenTheServerHas(
              ProgressMother.game,
              ProgressMother.record(score: 7500),
            );

        // Act
        await api.whenTheProgressIsDownloaded();

        // Assert
        api
          ..thenTheDeviceHas(
            ProgressMother.game,
            ProgressMother.record(
              score: 9000,
              at: later,
              ranked: (score: 7500, achievedAt: ProgressMother.earlier),
            ),
          )
          ..thenStillPendingIn(ProgressMother.game, {const ResultKey.record()})
          ..thenTheDownloadTook(1);
      },
    );
  });

  group('RN-COM-90', () {
    test('should_keep_every_game_and_shape_of_the_server_when_the_device_has'
        '_none', () async {
      // Arrange
      final api = SyncTestApi()
          .givenTheServerHas(ProgressMother.game, ProgressMother.record())
          .givenTheServerHas(
            ProgressMother.otherShape,
            ProgressMother.record(score: 40),
          )
          .givenTheServerHas(
            ProgressMother.otherGame,
            ProgressMother.levels({'a': ProgressMother.attempt()}),
          );

      // Act
      await api.whenTheProgressIsDownloaded();

      // Assert
      api
        ..thenTheDeviceHas(ProgressMother.game, ProgressMother.record())
        ..thenTheDeviceHas(
          ProgressMother.otherShape,
          ProgressMother.record(score: 40),
        )
        ..thenTheDeviceHas(
          ProgressMother.otherGame,
          ProgressMother.levels({'a': ProgressMother.attempt()}),
        )
        ..thenTheDownloadTook(3);
    });

    test(
      'should_not_mark_as_pending_when_it_keeps_what_the_server_has',
      () async {
        // Arrange
        final api = SyncTestApi().givenTheServerHas(
          ProgressMother.game,
          ProgressMother.record(),
        );

        // Act
        await api.whenTheProgressIsDownloaded();

        // Assert
        api.thenNothingIsPendingIn(ProgressMother.game);
      },
    );

    test('should_take_the_result_of_the_server_when_it_is_better', () async {
      // Arrange
      final api = SyncTestApi()
          .givenTheDeviceHas(
            ProgressMother.game,
            ProgressMother.levels({'a': ProgressMother.attempt(moves: 5)}),
          )
          .givenTheServerHas(
            ProgressMother.game,
            ProgressMother.levels({'a': ProgressMother.attempt(moves: 3)}),
          );

      // Act
      await api.whenTheProgressIsDownloaded();

      // Assert
      api
        ..thenTheDeviceHas(
          ProgressMother.game,
          ProgressMother.levels({'a': ProgressMother.attempt(moves: 3)}),
        )
        ..thenNothingIsPendingIn(ProgressMother.game);
    });

    test('should_keep_the_better_result_of_the_device_pending_when_the_server'
        '_has_a_worse_one', () async {
      // Arrange
      final api = SyncTestApi()
          .givenTheDeviceHas(
            ProgressMother.game,
            ProgressMother.record(score: 120, at: later),
          )
          .givenTheServerHas(
            ProgressMother.game,
            ProgressMother.record(score: 90),
          );

      // Act
      await api.whenTheProgressIsDownloaded();

      // Assert
      api
        ..thenTheDeviceHas(
          ProgressMother.game,
          ProgressMother.record(score: 120, at: later),
        )
        ..thenStillPendingIn(ProgressMother.game, {const ResultKey.record()})
        ..thenTheDownloadTook(0);
    });
  });

  group('E-COM-2', () {
    test(
      'should_leave_the_consolidated_progress_with_only_the_level_the'
      '_server_lacks_pending_when_the_device_and_the_server_differ',
      () async {
        // Arrange
        LevelAttempt attempt(int stars, int seconds, int moves, String at) =>
            ProgressMother.attempt(
              stars: stars,
              timeMs: seconds * 1000,
              moves: moves,
              at: DateTime.parse(at),
            );
        final api = SyncTestApi()
            .givenTheBestAttemptIsBy(ProgressMother.byStarsTimeMoves)
            .givenTheDeviceHas(
              ProgressMother.game,
              ProgressMother.levels({
                'fit-hex-001': attempt(2, 30, 4, '2026-11-10T14:00:00Z'),
                'fit-hex-002': attempt(3, 35, 2, '2026-11-10T14:05:00Z'),
                'fit-hex-003': attempt(1, 180, 15, '2026-11-10T14:12:00Z'),
              }),
            )
            .givenTheServerHas(
              ProgressMother.game,
              ProgressMother.levels({
                'fit-hex-001': attempt(3, 38, 3, '2026-11-09T20:00:00Z'),
                'fit-hex-002': attempt(3, 28, 3, '2026-11-09T20:10:00Z'),
                'fit-hex-004': attempt(2, 60, 8, '2026-11-09T20:30:00Z'),
              }),
            );

        // Act
        await api.whenTheProgressIsDownloaded();

        // Assert
        api
          ..thenTheDeviceHas(
            ProgressMother.game,
            ProgressMother.levels({
              'fit-hex-001': attempt(3, 38, 3, '2026-11-09T20:00:00Z'),
              'fit-hex-002': attempt(3, 28, 3, '2026-11-09T20:10:00Z'),
              'fit-hex-003': attempt(1, 180, 15, '2026-11-10T14:12:00Z'),
              'fit-hex-004': attempt(2, 60, 8, '2026-11-09T20:30:00Z'),
            }),
          )
          ..thenStillPendingIn(ProgressMother.game, {
            const ResultKey.level('fit-hex-003'),
          });
      },
    );
  });

  group('RN-COM-81', () {
    test('should_download_nothing_when_the_guest_is_playing', () async {
      // Arrange
      final api = SyncTestApi()
          .givenTheGuestPlaysWithPending(
            ProgressMother.game,
            ProgressMother.record(score: 10),
          )
          .givenTheServerHas(ProgressMother.game, ProgressMother.record());

      // Act
      await api.whenTheProgressIsDownloaded();

      // Assert
      api
        ..thenTheGuestStillHas(
          ProgressMother.game,
          ProgressMother.record(score: 10),
        )
        ..thenTheDownloadTook(0);
    });
  });

  group('D-224', () {
    test('should_skip_only_the_section_whose_shape_differs_when_the_server'
        '_sends_one', () async {
      // Arrange
      final api = SyncTestApi()
          .givenTheDeviceHas(ProgressMother.game, ProgressMother.record())
          .givenTheServerHas(
            ProgressMother.game,
            ProgressMother.levels({'a': ProgressMother.attempt()}),
          )
          .givenTheServerHas(
            ProgressMother.otherShape,
            ProgressMother.record(score: 40),
          );

      // Act
      await api.whenTheProgressIsDownloaded();

      // Assert
      api
        ..thenTheDeviceHas(ProgressMother.game, ProgressMother.record())
        ..thenTheDeviceHas(
          ProgressMother.otherShape,
          ProgressMother.record(score: 40),
        );
    });

    test('should_skip_the_levels_of_a_game_without_a_rule_of_the_best_attempt'
        '_when_the_server_sends_them', () async {
      // Arrange
      final api = SyncTestApi()
          .givenTheGameHasNoRuleOfTheBestAttempt(ProgressMother.otherGame)
          .givenTheServerHas(
            ProgressMother.otherGame,
            ProgressMother.levels({'a': ProgressMother.attempt()}),
          );

      // Act
      await api.whenTheProgressIsDownloaded();

      // Assert
      api
        ..thenTheDeviceHasNothingIn(ProgressMother.otherGame)
        ..thenTheDownloadTook(0);
    });

    test(
      'should_keep_nothing_when_the_server_sends_a_game_without_levels',
      () async {
        // Arrange
        final api = SyncTestApi().givenTheServerHas(
          ProgressMother.otherGame,
          ProgressMother.levels({}),
        );

        // Act
        await api.whenTheProgressIsDownloaded();

        // Assert
        api
          ..thenTheDeviceHasNothingIn(ProgressMother.otherGame)
          ..thenTheDownloadTook(0);
      },
    );
  });

  group('SEC-MOB-01', () {
    test('should_keep_nothing_when_another_account_signs_in_while_it_is'
        '_downloaded', () async {
      // Arrange
      final api = SyncTestApi()
          .givenAnotherAccountSignsInWhileItIsDownloaded()
          .givenTheServerHas(ProgressMother.game, ProgressMother.record());

      // Act
      await api.whenTheProgressIsDownloaded();

      // Assert
      api
        ..thenTheDeviceHasNothingIn(ProgressMother.game)
        ..thenTheDownloadTook(0);
    });
  });

  group('D-161', () {
    test('should_let_the_failure_come_through_when_the_api_fails', () async {
      // Arrange
      const failure = NetworkException(timeout: false);
      final api = SyncTestApi()
          .givenTheDeviceHas(ProgressMother.game, ProgressMother.record())
          .givenTheApiFails(failure);

      // Act
      await api.whenTheProgressIsDownloaded();

      // Assert
      api
        ..thenTheFailureComesThrough(failure)
        ..thenTheDeviceHas(ProgressMother.game, ProgressMother.record());
    });
  });
}
