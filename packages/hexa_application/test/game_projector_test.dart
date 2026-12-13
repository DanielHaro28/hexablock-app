import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('T-33 · GameProjector', () {
    test('should_project_board_and_actions_without_replaying_turn_when_infinite_game_plays', () async {
      // Arrange
      final api = await GameProjectionTestApi().givenAStartedInfiniteGame(
        width: 3,
        pointsPerTurn: 10,
        undoLimit: 2,
      );
      await api.givenAMoveWasPlayed(0, label: 'A');

      // Act
      api.whenTheTurnOutcomeIsProjected();

      // Assert
      api
        ..thenNoTurnWasReplayed()
        ..thenTheLevelIdIs(null)
        ..thenTheScoreIs(10)
        ..thenThePhaseIs(const PlayingPhaseProjection())
        ..thenUndoActionsAre(canUndo: true, canRedo: false, undoSteps: 1)
        ..thenTheBoardHas(
          cellCount: 3,
          occupiedCount: 1,
          coordKey: '0,0',
          content: 'A',
        )
        ..thenTheProjectionsAreImmutable();
    });

    test('should_preserve_active_time_when_snapshot_is_projected_after_time_passes', () async {
      // Arrange
      final api = await GameProjectionTestApi().givenAStartedInfiniteGame();
      api.givenTimePassed(const Duration(seconds: 42));

      // Act
      api.whenTheCurrentSessionSnapshotIsProjected();

      // Assert
      api
        ..thenNoTurnWasReplayed()
        ..thenTheActiveTimeIs(const Duration(seconds: 42));
    });

    test(
      'should_preserve_event_order_when_accepted_turn_is_projected',
      () async {
        // Arrange
        final api = await GameProjectionTestApi().givenAStartedInfiniteGame(
          width: 3,
          pointsPerTurn: 20,
        );
        await api.givenAMoveWasPlayed(1, label: 'B');

        // Act
        api.whenTheTurnOutcomeIsProjected();

        // Assert
        api
          ..thenNoTurnWasReplayed()
          ..thenTheTurnWasAcceptedWithEvents(const [
            PhaseChangedEventProjection(
              PlayingPhaseProjection(),
              ResolvingPhaseProjection(),
            ),
            VariantEventProjection('fake:apply'),
            VariantEventProjection('fake:resolve'),
            VariantEventProjection('fake:afterResolve'),
            ScoreChangedEventProjection(0, 20),
            PhaseChangedEventProjection(
              ResolvingPhaseProjection(),
              PlayingPhaseProjection(),
            ),
          ]);
      },
    );

    test(
      'should_project_rejection_and_details_when_move_is_rejected',
      () async {
        // Arrange
        final api = await GameProjectionTestApi().givenAStartedInfiniteGame(
          width: 3,
        );
        await api.givenAMoveWasPlayed(0, label: 'A');
        await api.givenAMoveWasPlayed(0, label: 'B');

        // Act
        api.whenTheTurnOutcomeIsProjected();

        // Assert
        api
          ..thenNoTurnWasReplayed()
          ..thenTheTurnWasRejectedWith(
            'cell-occupied',
            details: {'coord': '0,0'},
          )
          ..thenTheProjectionsAreImmutable();
      },
    );

    test('should_project_valid_preview_when_move_is_legal', () async {
      // Arrange
      final api = await GameProjectionTestApi().givenAStartedInfiniteGame(
        width: 3,
      );
      await api.givenAMoveWasPlayed(0, label: 'A');

      // Act
      await api.whenAMovePreviewIsProjected(1);

      // Assert
      api
        ..thenNoTurnWasReplayed()
        ..thenThePreviewIs(isValid: true);
    });

    test('should_project_rejected_preview_when_move_is_blocked', () async {
      // Arrange
      final api = await GameProjectionTestApi().givenAStartedInfiniteGame(
        width: 3,
      );
      await api.givenAMoveWasPlayed(0, label: 'A');

      // Act
      await api.whenAMovePreviewIsProjected(0);

      // Assert
      api
        ..thenNoTurnWasReplayed()
        ..thenThePreviewIs(isValid: false, rejectionCode: 'cell-occupied');
    });

    test(
      'should_project_level_id_and_paused_phase_when_level_game_is_paused',
      () async {
        // Arrange
        final api = await GameProjectionTestApi().givenAStartedLevelGame(
          levelId: 'level-07',
          width: 2,
          pointsPerTurn: 25,
        );
        await api.givenTheGameWasPaused();

        // Act
        api.whenTheSnapshotIsProjected();

        // Assert
        api
          ..thenNoTurnWasReplayed()
          ..thenTheLevelIdIs('level-07')
          ..thenThePhaseIs(const PausedPhaseProjection(inRescue: false));
      },
    );

    test(
      'should_project_victory_phase_and_score_when_level_game_is_won',
      () async {
        // Arrange
        final api = await GameProjectionTestApi().givenAStartedLevelGame(
          levelId: 'level-07',
          width: 2,
          pointsPerTurn: 25,
          victoryWhen: (state) => state.score >= 25,
        );
        await api.givenAMoveWasPlayed(0, label: 'W');

        // Act
        api.whenTheTurnOutcomeIsProjected();

        // Assert
        api
          ..thenNoTurnWasReplayed()
          ..thenTheLevelIdIs('level-07')
          ..thenTheScoreIs(25)
          ..thenThePhaseIs(const VictoryPhaseProjection(canContinue: false));
      },
    );

    test('should_project_rescue_phase_when_level_game_offers_rescue', () async {
      // Arrange
      final api = await GameProjectionTestApi().givenAStartedLevelGame(
        levelId: 'level-09',
        width: 1,
        withRescuePowers: true,
      );
      await api.givenAMoveWasPlayed(0, label: 'R');

      // Act
      api.whenTheTurnOutcomeIsProjected();

      // Assert
      api
        ..thenNoTurnWasReplayed()
        ..thenThePhaseIs(const RescuePhaseProjection());
    });

    test('should_project_game_over_when_rescue_ends', () async {
      // Arrange
      final api = await GameProjectionTestApi().givenAStartedLevelGame(
        levelId: 'level-09',
        width: 1,
        withRescuePowers: true,
      );
      await api.givenAMoveWasPlayed(0, label: 'R');
      await api.givenRescueWasEnded();

      // Act
      api.whenTheEndRescueOutcomeIsProjected();

      // Assert
      api
        ..thenNoTurnWasReplayed()
        ..thenThePhaseIs(const GameOverPhaseProjection());
    });

    test('should_project_playing_phase_when_engine_phase_is_playing', () {
      // Arrange
      final api = GameProjectionTestApi()..givenAnInfiniteGame();

      // Act
      api.whenAPhaseIsProjected(const PlayingPhase());

      // Assert
      api.thenThePhaseIs(const PlayingPhaseProjection());
    });

    test('should_project_resolving_phase_when_engine_phase_is_resolving', () {
      // Arrange
      final api = GameProjectionTestApi()..givenAnInfiniteGame();

      // Act
      api.whenAPhaseIsProjected(const ResolvingPhase());

      // Assert
      api.thenThePhaseIs(const ResolvingPhaseProjection());
    });

    test('should_project_rescue_phase_when_engine_phase_is_rescue', () {
      // Arrange
      final api = GameProjectionTestApi()..givenAnInfiniteGame();

      // Act
      api.whenAPhaseIsProjected(const RescuePhase());

      // Assert
      api.thenThePhaseIs(const RescuePhaseProjection());
    });

    test('should_project_paused_in_rescue_phase_when_engine_phase_is_paused_in_rescue', () {
      // Arrange
      final api = GameProjectionTestApi()..givenAnInfiniteGame();

      // Act
      api.whenAPhaseIsProjected(const PausedPhase(inRescue: true));

      // Assert
      api.thenThePhaseIs(const PausedPhaseProjection(inRescue: true));
    });

    test('should_project_victory_can_continue_phase_when_engine_phase_allows_continuing', () {
      // Arrange
      final api = GameProjectionTestApi()..givenAnInfiniteGame();

      // Act
      api.whenAPhaseIsProjected(const VictoryPhase(canContinue: true));

      // Assert
      api.thenThePhaseIs(const VictoryPhaseProjection(canContinue: true));
    });

    test('should_project_game_over_phase_when_engine_phase_is_game_over', () {
      // Arrange
      final api = GameProjectionTestApi()..givenAnInfiniteGame();

      // Act
      api.whenAPhaseIsProjected(const GameOverPhase());

      // Assert
      api.thenThePhaseIs(const GameOverPhaseProjection());
    });

    test('should_update_undo_actions_when_last_move_is_undone', () async {
      // Arrange
      final api = await GameProjectionTestApi().givenAStartedInfiniteGame(
        width: 3,
        undoLimit: 2,
        allowsRedo: true,
      );
      await api.givenAMoveWasPlayed(0, label: 'A');
      await api.givenTheLastMoveWasUndone();

      // Act
      api.whenTheSnapshotIsProjected();

      // Assert
      api.thenUndoActionsAre(canUndo: false, canRedo: true, undoSteps: 0);
    });

    test('should_update_redo_actions_when_undone_move_is_redone', () async {
      // Arrange
      final api = await GameProjectionTestApi().givenAStartedInfiniteGame(
        width: 3,
        undoLimit: 2,
        allowsRedo: true,
      );
      await api.givenAMoveWasPlayed(0, label: 'A');
      await api.givenTheLastMoveWasUndone();
      await api.givenTheLastMoveWasRedone();

      // Act
      api.whenTheSnapshotIsProjected();

      // Assert
      api.thenUndoActionsAre(canUndo: true, canRedo: false, undoSteps: 1);
    });

    test(
      'should_project_powers_metadata_when_session_supports_powers',
      () async {
        // Arrange
        final api = await GameProjectionTestApi().givenAStartedLevelGame(
          levelId: 'level-09',
          width: 1,
          withRescuePowers: true,
        );

        // Act
        api.whenTheCurrentSessionSnapshotIsProjected();

        // Assert
        api.thenThePowersAreProjected();
      },
    );
  });

  group('T-33 · projection equality and hashing', () {
    test(
      'should_match_rejection_in_set_when_details_inserted_in_reverse_order',
      () {
        final a = RejectionProjection('blocked', details: {'x': '1', 'y': '2'});
        final b = RejectionProjection('blocked', details: {'y': '2', 'x': '1'});

        expect(a, equals(b));
        expect(a.hashCode, equals(b.hashCode));
        expect({a}.contains(b), isTrue);
        expect(a.toString(), contains('blocked'));
      },
    );

    test(
      'should_support_value_equality_hashCode_and_toString_across_projections',
      () {
        final cell1 = const BoardCellProjection<String>(
          coordKey: '0,0',
          content: 'A',
        );
        final cell2 = const BoardCellProjection<String>(
          coordKey: '0,0',
          content: 'A',
        );
        expect(cell1, equals(cell2));
        expect(cell1.hashCode, equals(cell2.hashCode));
        expect(cell1.toString(), contains('0,0'));

        final board1 = BoardProjection([cell1]);
        final board2 = BoardProjection([cell2]);
        expect(board1, equals(board2));
        expect(board1.hashCode, equals(board2.hashCode));
        expect(board1.isFull, isTrue);
        expect(board1.cellByKey('0,0'), equals(cell1));
        expect(board1.toString(), contains('cells: 1'));

        const phases = <GamePhaseProjection>[
          PlayingPhaseProjection(),
          ResolvingPhaseProjection(),
          RescuePhaseProjection(),
          PausedPhaseProjection(),
          PausedPhaseProjection(inRescue: true),
          VictoryPhaseProjection(canContinue: true),
          GameOverPhaseProjection(),
        ];
        for (final p in phases) {
          expect(p.hashCode, isA<int>());
          expect(p.toString(), isNotEmpty);
        }
        expect(
          const VictoryPhaseProjection(canContinue: true),
          isNot(equals(const VictoryPhaseProjection(canContinue: false))),
        );
        expect(
          const PausedPhaseProjection(inRescue: true),
          isNot(equals(const PausedPhaseProjection())),
        );

        const actions1 = GameActionsProjection(
          canPause: true,
          canResume: false,
          canContinue: false,
          canEndRescue: false,
          isEnded: false,
          canUndo: true,
          canRedo: false,
          undoSteps: 1,
          supportsPowers: true,
          awaitingPayment: false,
        );
        const actions2 = GameActionsProjection(
          canPause: true,
          canResume: false,
          canContinue: false,
          canEndRescue: false,
          isEnded: false,
          canUndo: true,
          canRedo: false,
          undoSteps: 1,
          supportsPowers: true,
          awaitingPayment: false,
        );
        expect(actions1, equals(actions2));
        expect(actions1.hashCode, equals(actions2.hashCode));
        expect(actions1.toString(), isNotEmpty);

        final events = <GameEventProjection<String>>[
          const PhaseChangedEventProjection(
            PlayingPhaseProjection(),
            ResolvingPhaseProjection(),
          ),
          const ScoreChangedEventProjection(0, 10),
          const VariantEventProjection('ev'),
        ];
        for (final e in events) {
          expect(e.hashCode, isA<int>());
          expect(e.toString(), isNotEmpty);
        }

        const outcomes = <GameOutcomeProjection>[
          OngoingOutcomeProjection(),
          VictoryOutcomeProjection(canContinue: true),
          DefeatOutcomeProjection(canRescue: true),
        ];
        for (final o in outcomes) {
          expect(o.hashCode, isA<int>());
          expect(o.toString(), isNotEmpty);
        }

        const preview1 = MovePreviewProjection<String>(move: 'm1');
        const preview2 = MovePreviewProjection<String>(move: 'm1');
        expect(preview1, equals(preview2));
        expect(preview1.hashCode, equals(preview2.hashCode));
        expect(preview1.isValid, isTrue);
        expect(preview1.toString(), contains('m1'));

        const spec = PowerSpecProjection(
          id: 'p1',
          target: PowerTargetProjection.cell,
        );
        expect(
          spec,
          equals(
            const PowerSpecProjection(
              id: 'p1',
              target: PowerTargetProjection.cell,
            ),
          ),
        );
        expect(spec.hashCode, isA<int>());
        expect(spec.toString(), contains('p1'));

        final powers1 = GamePowersProjection(
          available: [spec],
          rescue: [spec],
          used: 1,
          max: 3,
        );
        final powers2 = GamePowersProjection(
          available: [spec],
          rescue: [spec],
          used: 1,
          max: 3,
        );
        expect(powers1, equals(powers2));
        expect(powers1.hashCode, equals(powers2.hashCode));

        final state1 = GameStateProjection<String, String>(
          board: board1,
          score: 10,
          phase: const PlayingPhaseProjection(),
          actions: actions1,
          powersUsed: 1,
          levelId: 'lvl-1',
          activeTime: const Duration(seconds: 5),
          token: 1,
          extra: 'ex',
          powers: powers1,
        );
        final state2 = GameStateProjection<String, String>(
          board: board2,
          score: 10,
          phase: const PlayingPhaseProjection(),
          actions: actions2,
          powersUsed: 1,
          levelId: 'lvl-1',
          activeTime: const Duration(seconds: 5),
          token: 1,
          extra: 'ex',
          powers: powers2,
        );
        expect(state1, equals(state2));
        expect(state1.hashCode, equals(state2.hashCode));
        expect(state1.toString(), isNotEmpty);

        final snap1 = GameSnapshot<FakeCoord, String>(
          state: 's',
          phase: const RescuePhase(),
          canPause: true,
          canResume: false,
          canContinue: false,
          canEndRescue: true,
          isEnded: false,
          canUndo: false,
          canRedo: false,
          undoSteps: 0,
          powersUsed: 1,
          supportsPowers: true,
          levelId: 'lvl-1',
          awaitingPayment: false,
          activeTime: const Duration(seconds: 3),
          token: 1,
          powers: GamePowersSnapshot(
            available: const [PowerSpec('p1', target: PowerTarget.cell)],
            rescue: const [PowerSpec('p1', target: PowerTarget.cell)],
            used: 1,
            max: 3,
          ),
        );
        final paused = snap1.asPaused();
        expect(paused.phase, const PausedPhase(inRescue: true));
        expect(paused.canPause, isFalse);
        expect(paused.canResume, isTrue);
        expect(snap1.hashCode, isA<int>());
        expect(snap1.toString(), contains('token: 1'));
        expect(snap1 == snap1.asPaused(), isFalse);
      },
    );
  });
}
