import '../game/how_to_play.dart';

/// "How to play" of Hexa Merge (NAV-05), won by making the [target] tile of
/// its configuration (RN-HM-50).
HowToPlay mergeHowToPlay({required int target}) => HowToPlay(
  rules: (texts) => texts.mergeHowToPlayRules,
  win: (texts) => texts.mergeHowToPlayWin(target),
  lose: (texts) => texts.mergeHowToPlayLose,
);
