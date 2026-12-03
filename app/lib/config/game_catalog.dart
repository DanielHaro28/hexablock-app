import '../adapters/presentation/levels/level_select_cubit.dart';
import '../frameworks/l10n/app_localizations.dart';
import '../frameworks/ui/screens/home/home_game.dart';
import 'hexa_lines_module.dart';
import 'hexa_sort_module.dart';

/// The four games of the suite, in the order of their home cards
/// (RN-COM-01), and whether each is played by levels (RN-COM-02).
///
/// The home screen only walks this list: a fifth variant is one more entry
/// here and its module in `registerDependencies` (EXTENSIBILITY.md). A game
/// whose module is not registered yet opens a temporary screen (`pageFor`).
/// Until then its `gameId` is written here; when its module arrives, the
/// entry uses the module's `id`, as Hexa Lines does. The chip of the level
/// selection of Hexa Fit, its stars, arrives with HF-01.
final List<HomeGame> gameCatalog = List.unmodifiable([
  HomeGame(
    gameId: HexaLinesModule.id,
    byLevels: false,
    artwork: 'assets/games/hexa-lines.svg',
    titleOf: (texts) => texts.gameTitleHexaLines,
    descriptionOf: (texts) => texts.gameDescriptionHexaLines,
    colorOf: (colors) => colors.gameLines,
  ),
  HomeGame(
    gameId: 'hexa-fit',
    byLevels: true,
    artwork: 'assets/games/hexa-fit.svg',
    titleOf: (texts) => texts.gameTitleHexaFit,
    descriptionOf: (texts) => texts.gameDescriptionHexaFit,
    colorOf: (colors) => colors.gameFit,
  ),
  HomeGame(
    gameId: HexaSortModule.id,
    byLevels: true,
    artwork: 'assets/games/hexa-sort.svg',
    titleOf: (texts) => texts.gameTitleHexaSort,
    descriptionOf: (texts) => texts.gameDescriptionHexaSort,
    colorOf: (colors) => colors.gameSort,
    levelChipOf: _sortGoals,
  ),
  HomeGame(
    gameId: 'hexa-merge',
    byLevels: false,
    artwork: 'assets/games/hexa-merge.svg',
    titleOf: (texts) => texts.gameTitleHexaMerge,
    descriptionOf: (texts) => texts.gameDescriptionHexaMerge,
    colorOf: (colors) => colors.gameMerge,
  ),
]);

/// The goals of the chosen level (D-196), which its section of the contract
/// gives (RN-HS-12).
String? _sortGoals(AppLocalizations texts, LevelsShown shown) =>
    switch (shown.selected?.level.variant['goals']) {
      final int goals => texts.levelsGoals(goals),
      _ => null,
    };
