import 'package:hexa_application/hexa_application.dart';

import '../../../adapters/presentation/hexa_fit/fit_presentation_models.dart';
import '../../l10n/app_localizations.dart';
import '../components/sheet_sections.dart';
import '../components/time_text.dart';
import '../game/game_endings.dart';
import '../game/game_exits.dart';
import 'fit_keys.dart';

/// What the victory sheet of Hexa Fit says (RN-HF-64, DIS-02, DIS-03, T-35).
GameEndings<FitExtraVisual> fitEndings() => GameEndings(
  victoryTitleOf: (data) {
    final exits = GameExits.maybeOf(data.context);
    final isLast = exits?.isLastLevel ?? false;
    return isLast
        ? data.texts.fitAllLevelsClearedTitle(data.state.levelOrder)
        : data.texts.levelClearedTitle;
  },
  victorySectionsOf: _sections,
);

List<SheetSection> _sections(SheetData<FitExtraVisual> data) {
  final SheetData(:texts, :state, :bestAttempt) = data;
  final stars = state.stars;
  final target = timeText(state.thresholdsTime);
  return [
    SheetStars(
      key: FitKeys.victoryStars,
      earned: stars.earned,
      labels: [
        texts.fitStarComplete,
        texts.fitStarMoves(state.thresholdsMoves),
        texts.fitStarTime(target),
      ],
      spoken: texts.fitStarsEarned(stars.count),
    ),
    if (_missing(texts, stars, state.thresholdsMoves, target)
        case final missing?)
      SheetNote(missing, key: FitKeys.victoryMissing),
    SheetStats([
      // A time that was not measured is not shown (T-39).
      if (state.playedTime case final time?)
        SheetStat(
          label: texts.fitTimeLabel,
          value: resultTimeText(time),
          valueKey: FitKeys.victoryTime,
        ),
      SheetStat(
        label: texts.movesLabel,
        value: '${state.moves}',
        valueKey: FitKeys.victoryMoves,
      ),
    ]),
    if (bestAttempt case LevelAttempt(
      :final stars?,
      :final timeMs?,
      :final moves,
    ))
      SheetNote(
        texts.fitBestAttempt(
          stars,
          resultTimeText(Duration(milliseconds: timeMs)),
          moves,
        ),
        key: FitKeys.victoryBest,
      ),
  ];
}

String? _missing(
  AppLocalizations texts,
  FitStarsVisual stars,
  int moves,
  String target,
) => switch ((stars.forMoves, stars.forTime)) {
  (true, true) => null,
  (true, false) => texts.fitMissingTimeStar(target),
  (false, true) => texts.fitMissingMovesStar(moves),
  (false, false) => texts.fitMissingBothStars(moves, target),
};
