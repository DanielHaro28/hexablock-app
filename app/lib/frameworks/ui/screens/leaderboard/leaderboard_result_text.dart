import 'package:hexa_application/hexa_application.dart';

import '../../../l10n/app_localizations.dart';
import '../../components/grouped_number.dart';
import '../../hexa_fit/fit_clock.dart';

/// The result of [entry] as a ranking of [kind] writes it (component
/// LeaderboardRow, RN-COM-101 to 104).
///
/// The mapper only lets in entries with the results their kind needs, so a
/// missing one is written as zero rather than breaking the screen. A time is
/// rounded up, as the victory writes it (D-255).
String leaderboardResultText(
  AppLocalizations texts,
  LeaderboardKind kind,
  LeaderboardEntry entry,
) {
  String grouped(int? value) =>
      groupedNumber(value ?? 0, texts.homeNumberGroupSeparator);
  switch (kind) {
    case LeaderboardKind.highScore:
      return grouped(entry.score);
    case LeaderboardKind.levelByStars:
      return texts.leaderboardByStars(
        entry.stars ?? 0,
        fitResultTimeText(entry.time ?? Duration.zero),
        entry.moves ?? 0,
      );
    case LeaderboardKind.levelByMoves:
      return texts.leaderboardByMoves(entry.moves ?? 0, grouped(entry.score));
    case LeaderboardKind.completedLevels:
      final levels = texts.leaderboardCompletedLevels(
        entry.completedLevels ?? 0,
      );
      return switch (entry.totalStars) {
        null => levels,
        final stars => texts.leaderboardLevelsAndStars(levels, stars),
      };
  }
}
