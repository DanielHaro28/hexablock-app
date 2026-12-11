import 'package:hexa_application/hexa_application.dart';

import 'level_mother.dart';
import 'progress_mother.dart';

/// Valid economy configurations, level definitions and rewards for the
/// tests, built in one place (D-176; Khorikov, p. 45).
///
/// This package names no variant (RNF-04), so the reward table of
/// RN-ECO-11 is given to fake games of each kind: [goalsGame] pays
/// `10 + goals` per level, [starsGame] `10 + 5 × stars` per level, and
/// [recordGame] and [otherRecordGame] ⌊ record / 1000 ⌋, at most 25. The
/// real file, with the real games, is tested where it is read.
abstract final class EconomyMother {
  /// A game played by levels whose levels pay for their goals.
  static const goalsGame = 'goals-game';

  /// A game played by levels whose levels pay for their stars.
  static const starsGame = 'stars-game';

  /// A game with a record.
  static const recordGame = 'record-game';

  /// Another game with a record.
  static const otherRecordGame = 'other-record-game';

  /// The cell shape the progress of the tests is played on.
  static const shape = LevelMother.topology;

  /// Another cell shape.
  static const otherShape = 'other-shape';

  /// The power [goalsGame]'s achievement gives.
  static const hammer = 'hammer';

  /// The power [starsGame]'s achievement gives.
  static const eye = 'eye';

  /// The power [recordGame]'s achievement gives.
  static const bomb = 'bomb';

  /// The power [otherRecordGame]'s achievement gives.
  static const broom = 'broom';

  /// The economy of RN-ECO-11 and RN-ECO-14 on the fake games: a gift of
  /// [startingGift], the reward table and the achievements (level 5 and a
  /// record of 5 000), with 3 powers per game (RN-POD-10).
  static EconomyConfig config({
    int startingGift = 50,
    Map<String, GameReward>? rewards,
    List<Achievement>? achievements,
    int powersPerGame = 3,
  }) => EconomyConfig(
    startingGift: startingGift,
    rewards:
        rewards ??
        {
          goalsGame: LevelReward(
            perLevel: 10,
            levelField: 'goals',
            perFieldUnit: 1,
          ),
          starsGame: LevelReward(perLevel: 10, perStar: 5),
          recordGame: RecordReward(divisor: 1000, cap: 25),
          otherRecordGame: RecordReward(divisor: 1000, cap: 25),
        },
    achievements:
        achievements ??
        [
          LevelAchievement(gameId: goalsGame, order: 5, item: hammer),
          LevelAchievement(gameId: starsGame, order: 5, item: eye),
          RecordAchievement(gameId: recordGame, score: 5000, item: bomb),
          RecordAchievement(gameId: otherRecordGame, score: 5000, item: broom),
        ],
    powersPerGame: powersPerGame,
  );

  /// The level [id] of [goalsGame] in place [order], with [goals] goals.
  static LevelDefinition goalsLevel(
    String id, {
    required int goals,
    int order = 1,
  }) => LevelMother.level(
    id: id,
    order: order,
    game: goalsGame,
    shape: shape,
    variant: {'goals': goals},
  );

  /// The level [id] of [starsGame] in place [order].
  static LevelDefinition starsLevel(String id, {int order = 1}) =>
      LevelMother.level(id: id, order: order, game: starsGame, shape: shape);

  /// The key of [gameId] played on [topologyId].
  static GameKey game(String gameId, [String topologyId = shape]) =>
      GameKey(gameId, topologyId);

  /// The last wallet the server sent for an account (RN-ECO-31): [earned]
  /// and [spent] jars, and its [inventory].
  static WalletSnapshot serverWallet({
    int earned = 0,
    int spent = 0,
    Map<String, int> inventory = const {},
  }) => WalletSnapshot(
    earned: earned,
    spent: spent,
    inventory: inventory,
    updatedAt: ProgressMother.now,
  );

  /// The wallet the API answers for an account (RN-ECO-31, 34): [earned]
  /// and [spent] jars, its [inventory] and the [history] it keeps.
  static RemoteWallet remoteWallet({
    int earned = 0,
    int spent = 0,
    Map<String, int> inventory = const {},
    List<SpendEntry> history = const [],
  }) => RemoteWallet(
    earned: earned,
    spent: spent,
    inventory: inventory,
    history: history,
  );

  /// [earned] jars and the [gifts] of the achievements.
  static Earnings earnings(int earned, [Map<String, int> gifts = const {}]) =>
      Earnings(earned, gifts);
}
