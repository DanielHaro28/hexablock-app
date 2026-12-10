import 'package:flutter/widgets.dart';

import '../../../../adapters/presentation/levels/level_select_cubit.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/hexa_colors.dart';

/// Reads one localized text of a game.
typedef GameText = String Function(AppLocalizations texts);

/// Reads the text of the chip of a game in its level selection, for what it
/// shows (D-196), or `null` for no chip.
typedef LevelChipText = String? Function(
  AppLocalizations texts,
  LevelsShown shown,
);

/// How a game appears on the home screen (NAV-01) and, if it is played by
/// levels, in its level selection (HS-01): what the catalog of the
/// composition root says about it, so the screens only read it and a
/// fifth variant is one more entry (EXTENSIBILITY.md).
final class HomeGame {
  /// The card of [gameId].
  const HomeGame({
    required this.gameId,
    required this.byLevels,
    required this.artwork,
    required this.titleOf,
    required this.descriptionOf,
    required this.colorOf,
    this.shortTitleOf,
    this.levelChipOf,
  });

  /// The `gameId` of the contract.
  final String gameId;

  /// Whether the game is played by levels (RN-COM-02): its card opens the
  /// level selection instead of a new game.
  final bool byLevels;

  /// The asset of its SVG, with its colored blob.
  final String artwork;

  /// Its name.
  final GameText titleOf;

  /// One short sentence about it.
  final GameText descriptionOf;

  /// Its color.
  final Color Function(HexaColors colors) colorOf;

  /// Its name in a tab of the leaderboard, or `null` to use [titleOf].
  final GameText? shortTitleOf;

  /// The text of its chip in the level selection, or `null` if it has none.
  final LevelChipText? levelChipOf;
}
