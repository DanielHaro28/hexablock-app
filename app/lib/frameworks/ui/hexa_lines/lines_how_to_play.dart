import '../game/how_to_play.dart';

/// How many pieces the tray holds (RN-HL-20).
const int _linesTraySize = 3;

/// "How to play" of Hexa Lines (NAV-05).
final linesHowToPlay = HowToPlay(
  rules: (texts) => texts.linesHowToPlayRules(_linesTraySize),
  win: (texts) => texts.linesHowToPlayWin,
  lose: (texts) => texts.linesHowToPlayLose,
);
