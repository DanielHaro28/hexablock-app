import '../game/how_to_play.dart';

/// How many consecutive top discs of the same color complete a goal (RN-HS-40).
const int _sortGoalBlockSize = 10;

/// "How to play" of Hexa Sort (NAV-05).
final sortHowToPlay = HowToPlay(
  rules: (texts) => texts.sortHowToPlayRules(_sortGoalBlockSize),
  win: (texts) => texts.sortHowToPlayWin,
  lose: (texts) => texts.sortHowToPlayLose,
);
