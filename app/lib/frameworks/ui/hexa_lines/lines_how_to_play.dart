import 'package:hexa_variants/hexa_variants.dart';

import '../game/how_to_play.dart';

/// "How to play" of Hexa Lines (NAV-05).
final linesHowToPlay = HowToPlay(
  rules: (texts) => texts.linesHowToPlayRules(LinesState.traySize),
  win: (texts) => texts.linesHowToPlayWin,
  lose: (texts) => texts.linesHowToPlayLose,
);
