import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// The honey the progress earns is a pure function of the progress, the
/// level definitions and the configuration (RN-ECO-10, D-274), so it is
/// called directly with the values of [EconomyMother] and
/// [ProgressMother] (D-176: no Testing API for pure functions).
///
/// The fake games of [EconomyMother] carry the reward table of RN-ECO-11:
/// [EconomyMother.goalsGame] stands for Hexa Sort, [EconomyMother.starsGame]
/// for Hexa Fit and [EconomyMother.recordGame] for Hexa Lines.
void main() {
  const goals = EconomyMother.goalsGame;
  const stars = EconomyMother.starsGame;
  const record = EconomyMother.recordGame;

  final levels = [
    EconomyMother.goalsLevel('s1', goals: 2),
    EconomyMother.goalsLevel('s2', goals: 3, order: 2),
    EconomyMother.starsLevel('f1'),
    EconomyMother.starsLevel('f2', order: 2),
  ];

  /// The profile of E-ECO-1, with [f1Stars] stars in F1 and S1 completed
  /// in [s1Moves] moves.
  Map<GameKey, VariantProgress> profileOfEco1({
    int f1Stars = 2,
    int s1Moves = 3,
  }) => {
    EconomyMother.game(goals): ProgressMother.levels({
      's1': ProgressMother.attempt(moves: s1Moves),
      's2': ProgressMother.attempt(),
    }),
    EconomyMother.game(stars): ProgressMother.levels({
      'f1': ProgressMother.attempt(stars: f1Stars),
      'f2': ProgressMother.attempt(stars: 3),
    }),
    EconomyMother.game(record): ProgressMother.record(score: 12850),
    EconomyMother.game(record, EconomyMother.otherShape): ProgressMother.record(
      score: 2400,
    ),
  };

  group('RN-ECO-13', () {
    test('should_award_honey_for_the_overall_record_when_the_ranked_record_is_lower', () {
      // Arrange
      final progress = {
        EconomyMother.game(record): ProgressMother.record(
          score: 9000,
          ranked: (score: 7500, achievedAt: ProgressMother.earlier),
        ),
      };

      // Act
      final earnings = RewardPolicy.of(
        progress,
        levels: [],
        config: EconomyMother.config(),
      );

      // Assert
      expect(earnings.earned, 59); // 50 starting jars plus 9 for the record.
    });
  });

  group('E-ECO-1', () {
    test(
      'should_earn_134_jars_when_the_profile_of_the_example_is_added_up',
      () {
        // Arrange
        final progress = profileOfEco1();

        // Act
        final earnings = RewardPolicy.of(
          progress,
          levels: levels,
          config: EconomyMother.config(),
        );

        // Assert
        expect(earnings.earned, 134);
      },
    );
  });

  group('E-ECO-4', () {
    test('should_earn_the_same_when_a_level_is_completed_again_with_fewer'
        '_moves', () {
      // Arrange
      final progress = profileOfEco1(s1Moves: 1);

      // Act
      final earnings = RewardPolicy.of(
        progress,
        levels: levels,
        config: EconomyMother.config(),
      );

      // Assert
      expect(earnings.earned, 134);
    });

    test('should_earn_5_more_when_a_level_gets_one_more_star', () {
      // Arrange
      final progress = profileOfEco1(f1Stars: 3);

      // Act
      final earnings = RewardPolicy.of(
        progress,
        levels: levels,
        config: EconomyMother.config(),
      );

      // Assert
      expect(earnings.earned, 139);
    });
  });

  group('E-ECO-5', () {
    final fifth = EconomyMother.goalsLevel('s5', goals: 1, order: 5);

    test('should_give_one_free_use_when_the_fifth_level_is_completed', () {
      // Arrange
      final progress = {
        EconomyMother.game(goals): ProgressMother.levels({
          's5': ProgressMother.attempt(),
        }),
      };

      // Act
      final earnings = RewardPolicy.of(
        progress,
        levels: [fifth],
        config: EconomyMother.config(),
      );

      // Assert
      expect(earnings.gifts, {EconomyMother.hammer: 1});
    });

    test('should_give_it_once_when_the_fifth_level_is_completed_in_two'
        '_shapes', () {
      // Arrange
      final progress = {
        EconomyMother.game(goals): ProgressMother.levels({
          's5': ProgressMother.attempt(),
        }),
        EconomyMother.game(goals, EconomyMother.otherShape):
            ProgressMother.levels({'s5': ProgressMother.attempt()}),
      };

      // Act
      final earnings = RewardPolicy.of(
        progress,
        levels: [fifth],
        config: EconomyMother.config(),
      );

      // Assert
      expect(earnings.gifts, {EconomyMother.hammer: 1});
    });

    test('should_give_nothing_when_the_fifth_level_is_not_completed', () {
      // Arrange
      final progress = {
        EconomyMother.game(goals): ProgressMother.levels({
          's1': ProgressMother.attempt(),
        }),
      };

      // Act
      final earnings = RewardPolicy.of(
        progress,
        levels: [...levels, fifth],
        config: EconomyMother.config(),
      );

      // Assert
      expect(earnings.gifts, isEmpty);
    });
  });

  group('RN-ECO-11', () {
    test('should_earn_the_starting_gift_when_the_profile_has_no_progress', () {
      // Arrange
      const Map<GameKey, VariantProgress> progress = {};

      // Act
      final earnings = RewardPolicy.of(
        progress,
        levels: levels,
        config: EconomyMother.config(),
      );

      // Assert
      expect(earnings, EconomyMother.earnings(50));
    });

    test('should_earn_at_most_the_cap_when_the_record_is_very_high', () {
      // Arrange
      final progress = {
        EconomyMother.game(record): ProgressMother.record(score: 99000),
      };

      // Act
      final earnings = RewardPolicy.of(
        progress,
        levels: levels,
        config: EconomyMother.config(startingGift: 0),
      );

      // Assert
      expect(earnings.earned, 25);
    });

    test('should_earn_only_the_level_part_when_its_definition_is_missing', () {
      // Arrange
      final progress = {
        EconomyMother.game(goals): ProgressMother.levels({
          'unknown': ProgressMother.attempt(),
        }),
      };

      // Act
      final earnings = RewardPolicy.of(
        progress,
        levels: levels,
        config: EconomyMother.config(startingGift: 0),
      );

      // Assert
      expect(earnings.earned, 10);
    });

    test('should_earn_nothing_when_the_game_has_no_reward', () {
      // Arrange
      final progress = {
        EconomyMother.game('unpaid-game'): ProgressMother.record(score: 9000),
      };

      // Act
      final earnings = RewardPolicy.of(
        progress,
        levels: levels,
        config: EconomyMother.config(startingGift: 0),
      );

      // Assert
      expect(earnings.earned, 0);
    });

    test('should_fail_when_the_reward_does_not_match_the_progress', () {
      // Arrange
      final progress = {
        EconomyMother.game(record): ProgressMother.levels({
          's1': ProgressMother.attempt(),
        }),
      };

      // Act
      Earnings earnings() => RewardPolicy.of(
        progress,
        levels: levels,
        config: EconomyMother.config(),
      );

      // Assert
      expect(earnings, throwsArgumentError);
    });
  });

  group('RN-ECO-14', () {
    test('should_give_one_free_use_when_a_record_reaches_5000', () {
      // Arrange
      final progress = {
        EconomyMother.game(record): ProgressMother.record(score: 5000),
      };

      // Act
      final earnings = RewardPolicy.of(
        progress,
        levels: levels,
        config: EconomyMother.config(),
      );

      // Assert
      expect(earnings.gifts, {EconomyMother.bomb: 1});
    });

    test('should_give_nothing_when_the_record_is_below_5000', () {
      // Arrange
      final progress = {
        EconomyMother.game(record): ProgressMother.record(score: 4999),
      };

      // Act
      final earnings = RewardPolicy.of(
        progress,
        levels: levels,
        config: EconomyMother.config(),
      );

      // Assert
      expect(earnings.gifts, isEmpty);
    });
  });
}
