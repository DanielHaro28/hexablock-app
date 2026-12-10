import '../game/how_to_play.dart';

/// "How to play" of Hexa Sort (NAV-05).
final sortHowToPlay = HowToPlay(
  rules: (texts) => texts.sortHowToPlayRules,
  win: (texts) => texts.sortHowToPlayWin,
  lose: (texts) => texts.sortHowToPlayLose,
);
