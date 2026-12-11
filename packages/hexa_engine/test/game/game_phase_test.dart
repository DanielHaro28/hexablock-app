import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

/// The case of the exhaustive switch over [GamePhase] that [phase] falls
/// in. The file stops compiling if a phase appears or one goes away
/// (RN-COM-30).
String caseOf(GamePhase phase) => switch (phase) {
  PlayingPhase() => 'playing',
  ResolvingPhase() => 'resolving',
  RescuePhase() => 'rescue',
  PausedPhase() => 'paused',
  VictoryPhase() => 'victory',
  GameOverPhase() => 'gameOver',
};

void main() {
  const playing = PlayingPhase();
  const resolving = ResolvingPhase();
  const paused = PausedPhase();
  const rescue = RescuePhase();
  const victory = VictoryPhase(canContinue: false);
  const continuable = VictoryPhase(canContinue: true);
  const gameOver = GameOverPhase();

  group('RN-COM-30', () {
    // Each phase falls in its own case of the switch.
    const phases = <String, GamePhase>{
      'playing': playing,
      'resolving': resolving,
      'rescue': rescue,
      'paused': paused,
      'victory': victory,
      'gameOver': gameOver,
    };
    for (final MapEntry(key: name, value: phase) in phases.entries) {
      test('should_fall_in_the_${name}_case_when_switching_over_$name', () {
        // Act
        final matched = caseOf(phase);

        // Assert
        expect(matched, name);
      });
    }

    test('should_be_equal_when_two_phases_are_the_same_kind', () {
      // Arrange
      final built = VictoryPhase(canContinue: [true].single);

      // Act
      final same = built == continuable;

      // Assert
      expect(same, isTrue);
      expect(built.hashCode, continuable.hashCode);
      expect(continuable, isNot(victory));
    });
  });

  group('RN-COM-24', () {
    test('should_accept_moves_when_playing_or_in_rescue', () {
      // Arrange
      const phases = <GamePhase>[
        playing,
        resolving,
        paused,
        victory,
        gameOver,
        rescue,
      ];

      // Act
      final accepting = phases.where((phase) => phase.acceptsMoves);

      // Assert
      expect(accepting, [playing, rescue]);
    });
  });

  group('RN-COM-31', () {
    test('should_start_resolving_when_a_turn_starts_while_playing', () {
      // Act
      final next = playing.onTurnStarted();

      // Assert
      expect(next, resolving);
    });

    test('should_go_back_to_playing_when_the_turn_ends_ongoing', () {
      // Act
      final next = resolving.onTurnFinished(const Ongoing());

      // Assert
      expect(next, playing);
    });

    test('should_go_to_victory_when_the_turn_ends_in_victory', () {
      // Act
      final next = resolving.onTurnFinished(const Victory(canContinue: true));

      // Assert
      expect(next, continuable);
    });

    test('should_go_to_game_over_when_the_turn_ends_in_defeat', () {
      // Act
      final next = resolving.onTurnFinished(const Defeat());

      // Assert
      expect(next, gameOver);
    });

    test('should_pause_when_playing', () {
      // Act
      final next = playing.onPause();

      // Assert
      expect(next, paused);
    });

    test('should_play_again_when_resuming_a_pause', () {
      // Act
      final next = paused.onResume();

      // Assert
      expect(next, playing);
    });

    test('should_keep_playing_when_continuing_a_victory_that_allows_it', () {
      // Act
      final next = continuable.onContinue();

      // Assert
      expect(next, playing);
    });

    test('should_stay_in_victory_when_continuing_is_not_allowed', () {
      // Act
      final next = victory.onContinue();

      // Assert
      expect(next, victory);
    });

    // The transitions that are not allowed leave the very same phase.
    final notAllowed = <String, (GamePhase, GamePhase Function(GamePhase))>{
      'the_turn_starts_while_resolving': (
        resolving,
        (phase) => phase.onTurnStarted(),
      ),
      'the_turn_starts_while_paused': (
        paused,
        (phase) => phase.onTurnStarted(),
      ),
      'the_turn_finishes_while_playing': (
        playing,
        (phase) => phase.onTurnFinished(const Defeat()),
      ),
      'pausing_while_resolving': (resolving, (phase) => phase.onPause()),
      'pausing_after_a_victory': (victory, (phase) => phase.onPause()),
      'pausing_after_a_defeat': (gameOver, (phase) => phase.onPause()),
      'resuming_while_playing': (playing, (phase) => phase.onResume()),
      'resuming_after_a_defeat': (gameOver, (phase) => phase.onResume()),
      'continuing_while_playing': (playing, (phase) => phase.onContinue()),
      'continuing_while_paused': (paused, (phase) => phase.onContinue()),
      'continuing_after_a_defeat': (gameOver, (phase) => phase.onContinue()),
    };
    for (final MapEntry(key: condition, value: (before, transition))
        in notAllowed.entries) {
      test('should_stay_in_the_same_phase_when_$condition', () {
        // Act
        final after = transition(before);

        // Assert
        expect(after, same(before));
      });
    }
  });

  group('RN-COM-63', () {
    test('should_allow_undo_only_when_playing', () {
      // Arrange
      const phases = <GamePhase>[
        playing,
        resolving,
        paused,
        victory,
        continuable,
        gameOver,
        rescue,
      ];

      // Act
      final allowing = phases.where((phase) => phase.allowsUndo);

      // Assert
      expect(allowing, [playing]);
    });
  });

  group('RN-COM-52', () {
    test('should_count_active_time_only_when_playing_or_resolving', () {
      // Arrange
      const phases = <GamePhase>[
        playing,
        resolving,
        paused,
        victory,
        continuable,
        gameOver,
        rescue,
      ];

      // Act
      final counting = phases.where((phase) => phase.countsActiveTime);

      // Assert
      expect(counting, [playing, resolving]);
    });
  });

  group('RN-POD-21', () {
    test('should_accept_only_rescue_powers_when_in_rescue', () {
      // Arrange
      const phases = <GamePhase>[
        playing,
        resolving,
        paused,
        PausedPhase(inRescue: true),
        victory,
        continuable,
        gameOver,
        rescue,
      ];

      // Act
      final rescueOnly = phases.where((phase) => phase.acceptsOnlyRescuePowers);

      // Assert
      expect(rescueOnly, [rescue]);
    });
  });

  group('RN-POD-22', () {
    test('should_end_the_game_when_ending_rescue_from_rescue_phase', () {
      // Act
      final next = rescue.onEndRescue();

      // Assert
      expect(next, gameOver);
      expect(rescue.toString(), 'RescuePhase()');
    });

    test('should_stay_in_the_same_phase_when_ending_rescue_outside_rescue', () {
      // Arrange
      const phases = <GamePhase>[
        playing,
        resolving,
        paused,
        PausedPhase(inRescue: true),
        victory,
        continuable,
        gameOver,
      ];

      // Act & Assert
      for (final phase in phases) {
        expect(phase.onEndRescue(), same(phase));
      }
    });
  });

  group('D-34', () {
    test('should_be_equal_when_two_outcomes_are_the_same_kind', () {
      // Arrange
      final built = Victory(canContinue: [false].single);
      final rescueDefeat = Defeat(canRescue: [true].single);
      final pausedInRescue = PausedPhase(inRescue: [true].single);

      // Act
      final same = built == const Victory();

      // Assert
      expect(same, isTrue);
      expect(built.hashCode, const Victory().hashCode);
      expect(const Victory(canContinue: true), isNot(const Victory()));
      expect(const Ongoing(), isNot(const Defeat()));
      expect(rescueDefeat, const Defeat(canRescue: true));
      expect(rescueDefeat.hashCode, const Defeat(canRescue: true).hashCode);
      expect(rescueDefeat, isNot(const Defeat()));
      expect(pausedInRescue, const PausedPhase(inRescue: true));
      expect(
        pausedInRescue.hashCode,
        const PausedPhase(inRescue: true).hashCode,
      );
      expect(pausedInRescue, isNot(const PausedPhase()));
    });
  });
}
