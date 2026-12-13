import 'package:hexa_application/hexa_application.dart';

import '../adapters/presentation/levels/level_select_cubit.dart';
import '../frameworks/l10n/app_localizations.dart';
import '../frameworks/ui/screens/home/home_game.dart';
import 'hexa_fit_module.dart';
import 'hexa_lines_module.dart';
import 'hexa_merge_module.dart';
import 'hexa_sort_module.dart';

/// The four games of the suite, in the order of their home cards
/// (RN-COM-01), and whether each is played by levels (RN-COM-02).
///
/// The home screen only walks this list: a fifth variant is one more entry
/// here, with the `id` of its module, and its module in
/// `registerDependencies` (EXTENSIBILITY.md). `registerDependencies` checks
/// that both agree with `checkGameCatalog` (#373): a card without a module,
/// a module without a card, a repeated `gameId` or a game played by levels
/// without its level support stops the app at startup, instead of a card
/// that opens nothing or a game no card opens.
final List<HomeGame> gameCatalog = List.unmodifiable([
  HomeGame(
    gameId: HexaLinesModule.id,
    byLevels: false,
    artwork: 'assets/games/hexa-lines.svg',
    titleOf: (texts) => texts.gameTitleHexaLines,
    shortTitleOf: (texts) => texts.leaderboardShortHexaLines,
    descriptionOf: (texts) => texts.gameDescriptionHexaLines,
    colorOf: (colors) => colors.gameLines,
  ),
  HomeGame(
    gameId: HexaFitModule.id,
    byLevels: true,
    artwork: 'assets/games/hexa-fit.svg',
    titleOf: (texts) => texts.gameTitleHexaFit,
    shortTitleOf: (texts) => texts.leaderboardShortHexaFit,
    descriptionOf: (texts) => texts.gameDescriptionHexaFit,
    colorOf: (colors) => colors.gameFit,
    levelChipOf: _fitStars,
  ),
  HomeGame(
    gameId: HexaSortModule.id,
    byLevels: true,
    artwork: 'assets/games/hexa-sort.svg',
    titleOf: (texts) => texts.gameTitleHexaSort,
    shortTitleOf: (texts) => texts.leaderboardShortHexaSort,
    descriptionOf: (texts) => texts.gameDescriptionHexaSort,
    colorOf: (colors) => colors.gameSort,
    levelChipOf: _sortGoals,
  ),
  HomeGame(
    gameId: HexaMergeModule.id,
    byLevels: false,
    artwork: 'assets/games/hexa-merge.svg',
    titleOf: (texts) => texts.gameTitleHexaMerge,
    shortTitleOf: (texts) => texts.leaderboardShortHexaMerge,
    descriptionOf: (texts) => texts.gameDescriptionHexaMerge,
    colorOf: (colors) => colors.gameMerge,
  ),
]);

/// The stars won out of the ones the levels give (RN-HF-72, `niveles-fit`).
String _fitStars(AppLocalizations texts, LevelsShown shown) =>
    texts.levelsStars(
      shown.levels.fold(0, (sum, level) => sum + (level.stars ?? 0)),
      shown.levels.length * LevelSummary.maxStars,
    );

/// The goals of the chosen level (D-196), which its section of the contract
/// gives (RN-HS-12).
String? _sortGoals(AppLocalizations texts, LevelsShown shown) =>
    switch (shown.selected?.level.variant['goals']) {
      final int goals => texts.levelsGoals(goals),
      _ => null,
    };
