import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../l10n/app_localizations.dart';
import '../components/sheet_sections.dart';
import '../components/time_text.dart';
import '../game/game_endings.dart';
import '../game/game_exits.dart';
import 'fit_keys.dart';

/// What the victory sheet of Hexa Fit says (RN-HF-64, DIS-02, DIS-03,
/// `victoria-fit`): the three stars with what earns each one, what to do to
/// get the missing ones, the time and the moves, and the best attempt of the
/// level. Hexa Fit has no score and no defeat (RN-HF-51).
///
/// After the last level the title says that every level is done
/// (`victoria-fit-ultimo`).
GameEndings<FitState<C>> fitEndings<C extends Coord>() => GameEndings(
  victoryTitleOf: (data) {
    final exits = GameExits.maybeOf(data.context);
    // The last level has all the levels to go back to and no next one
    // (D-228).
    final isLast = exits?.toLevels != null && exits?.toNextLevel == null;
    return isLast
        ? data.texts.fitAllLevelsClearedTitle(data.state.level.order)
        : data.texts.levelClearedTitle;
  },
  victorySectionsOf: _sections,
);

List<SheetSection> _sections<C extends Coord>(SheetData<FitState<C>> data) {
  final SheetData(:texts, :state, :bestAttempt) = data;
  final thresholds = state.level.thresholds;
  // The time the Hourglass stopped does not count (RN-HF-92).
  final time = state.playedTime(data.time ?? Duration.zero);
  final stars = FitStars.of(thresholds, moves: state.moves, time: time);
  final target = timeText(thresholds.time);
  return [
    SheetStars(
      key: FitKeys.victoryStars,
      earned: stars.earned,
      labels: [
        texts.fitStarComplete,
        texts.fitStarMoves(thresholds.moves),
        texts.fitStarTime(target),
      ],
      spoken: texts.fitStarsEarned(stars.count),
    ),
    if (_missing(texts, stars, thresholds.moves, target) case final missing?)
      SheetNote(missing, key: FitKeys.victoryMissing),
    SheetStats([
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

/// What the player has to do to earn the missing stars, or `null` if none
/// is missing.
String? _missing(AppLocalizations texts, FitStars stars, int moves, String t) =>
    switch ((stars.forMoves, stars.forTime)) {
      (true, true) => null,
      (true, false) => texts.fitMissingTimeStar(t),
      (false, true) => texts.fitMissingMovesStar(moves),
      (false, false) => texts.fitMissingBothStars(moves, t),
    };
