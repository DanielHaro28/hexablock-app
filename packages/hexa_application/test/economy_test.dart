import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// The economy configuration and the spend entries are values (RN-ECO-11,
/// 14, 20), built directly or with [EconomyMother] (D-176: no Testing API
/// for values). What they reject is a configuration or an entry that
/// cannot exist.
void main() {
  group('RN-ECO-11', () {
    test('should_fail_when_a_level_reward_counts_units_of_no_field', () {
      // Arrange
      const perFieldUnit = 1;

      // Act
      LevelReward reward() => LevelReward(perFieldUnit: perFieldUnit);

      // Assert
      expect(reward, throwsArgumentError);
    });

    test('should_fail_when_a_record_reward_divides_by_zero', () {
      // Arrange
      const divisor = 0;

      // Act
      RecordReward reward() => RecordReward(divisor: divisor, cap: 25);

      // Assert
      expect(reward, throwsArgumentError);
    });

    test('should_fail_when_the_starting_gift_is_negative', () {
      // Arrange
      const startingGift = -1;

      // Act
      EconomyConfig config() =>
          EconomyMother.config(startingGift: startingGift);

      // Assert
      expect(config, throwsArgumentError);
    });
  });

  group('RN-ECO-14', () {
    test('should_fail_when_an_achievement_names_no_level', () {
      // Arrange
      const order = 0;

      // Act
      LevelAchievement achievement() => LevelAchievement(
        gameId: EconomyMother.goalsGame,
        order: order,
        item: EconomyMother.hammer,
      );

      // Assert
      expect(achievement, throwsArgumentError);
    });
  });

  group('RN-POD-10', () {
    test('should_fail_when_a_game_allows_no_powers', () {
      // Arrange
      const powersPerGame = 0;

      // Act
      EconomyConfig config() =>
          EconomyMother.config(powersPerGame: powersPerGame);

      // Assert
      expect(config, throwsArgumentError);
    });
  });

  group('RN-ECO-20', () {
    test('should_fail_when_an_entry_pays_negative_jars', () {
      // Arrange
      const jars = -5;

      // Act
      SpendEntry entry() =>
          SpendEntryMother.purchase(ShopMother.theme, jars: jars);

      // Assert
      expect(entry, throwsArgumentError);
    });

    test('should_be_equal_when_two_entries_have_the_same_values', () {
      // Arrange
      final entry = SpendEntryMother.purchase(ShopMother.theme, jars: 120);

      // Act
      final same = SpendEntryMother.purchase(ShopMother.theme, jars: 120);

      // Assert
      expect(same, entry);
    });
  });

  group('D-274', () {
    test('should_be_equal_when_two_level_rewards_have_the_same_values', () {
      // Arrange
      final reward = LevelReward(
        perLevel: 10,
        levelField: 'goals',
        perFieldUnit: 1,
      );

      // Act
      final same = LevelReward(
        perLevel: 10,
        levelField: 'goals',
        perFieldUnit: 1,
      );

      // Assert
      expect((same, same.hashCode), (reward, reward.hashCode));
    });

    test('should_differ_when_two_level_rewards_count_other_fields', () {
      // Arrange
      final reward = LevelReward(levelField: 'goals', perFieldUnit: 1);

      // Act
      final other = LevelReward(levelField: 'tiles', perFieldUnit: 1);

      // Assert
      expect(other, isNot(reward));
    });

    test('should_fail_when_the_level_field_is_empty', () {
      // Arrange
      const levelField = '';

      // Act
      LevelReward reward() => LevelReward(levelField: levelField);

      // Assert
      expect(reward, throwsArgumentError);
    });

    test('should_fail_when_a_level_pays_negative_honey', () {
      // Arrange
      const perLevel = -10;

      // Act
      LevelReward reward() => LevelReward(perLevel: perLevel);

      // Assert
      expect(reward, throwsArgumentError);
    });
  });

  group('RN-ECO-11', () {
    test('should_be_equal_when_two_record_rewards_have_the_same_values', () {
      // Arrange
      final reward = RecordReward(divisor: 1000, cap: 25);

      // Act
      final same = RecordReward(divisor: 1000, cap: 25);

      // Assert
      expect((same, same.hashCode), (reward, reward.hashCode));
    });

    test('should_fail_when_the_cap_is_negative', () {
      // Arrange
      const cap = -1;

      // Act
      RecordReward reward() => RecordReward(divisor: 1000, cap: cap);

      // Assert
      expect(reward, throwsArgumentError);
    });
  });

  group('RN-ECO-14', () {
    test(
      'should_be_equal_when_two_level_achievements_have_the_same_values',
      () {
        // Arrange
        LevelAchievement fifth() => LevelAchievement(
          gameId: EconomyMother.goalsGame,
          order: 5,
          item: EconomyMother.hammer,
        );

        // Act
        final same = fifth();

        // Assert
        expect((same, same.hashCode), (fifth(), fifth().hashCode));
      },
    );

    test(
      'should_be_equal_when_two_record_achievements_have_the_same_values',
      () {
        // Arrange
        RecordAchievement high() => RecordAchievement(
          gameId: EconomyMother.recordGame,
          score: 5000,
          item: EconomyMother.bomb,
        );

        // Act
        final same = high();

        // Assert
        expect((same, same.hashCode), (high(), high().hashCode));
      },
    );

    test('should_fail_when_a_record_achievement_needs_no_points', () {
      // Arrange
      const score = 0;

      // Act
      RecordAchievement achievement() => RecordAchievement(
        gameId: EconomyMother.recordGame,
        score: score,
        item: EconomyMother.bomb,
      );

      // Assert
      expect(achievement, throwsArgumentError);
    });

    test('should_fail_when_an_achievement_gives_no_item', () {
      // Arrange
      const item = '';

      // Act
      RecordAchievement achievement() => RecordAchievement(
        gameId: EconomyMother.recordGame,
        score: 5000,
        item: item,
      );

      // Assert
      expect(achievement, throwsArgumentError);
    });
  });
}
