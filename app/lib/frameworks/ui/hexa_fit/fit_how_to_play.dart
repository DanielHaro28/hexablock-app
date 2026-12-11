import '../game/how_to_play.dart';

/// "How to play" of Hexa Fit (NAV-05).
final fitHowToPlay = HowToPlay(
  rules: (texts) => texts.fitHowToPlayRules,
  win: (texts) => texts.fitHowToPlayWin,
  lose: (texts) => texts.fitHowToPlayLose,
);
