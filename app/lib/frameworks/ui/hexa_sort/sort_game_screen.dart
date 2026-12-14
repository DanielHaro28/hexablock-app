import 'package:flutter/widgets.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../../adapters/presentation/game/game_presentation_models.dart';
import '../../../adapters/presentation/hexa_sort/sort_game_presenter.dart';
import '../../../adapters/presentation/hexa_sort/sort_presentation_models.dart';
import '../../audio/event_sounds.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import '../board/board_surface.dart';
import '../board/tile_symbol_scope.dart';
import '../board/topology_layout.dart';
import '../components/grouped_number.dart';
import '../components/sheet_sections.dart';
import '../game/game_endings.dart';
import '../game/game_page.dart';
import '../game/game_page_keys.dart';
import '../game/game_powers.dart';
import '../game/how_to_play.dart';
import '../game/move_animation.dart';
import 'sort_animation_painter.dart';
import 'sort_cell_painter.dart';
import 'sort_keys.dart';
import 'sort_modifiers_layer.dart';
import 'sort_move_timeline.dart';
import 'sort_tray.dart';

/// The game screen of Hexa Sort (HS-01 to HS-05, T-35).
final class SortGameScreen extends StatelessWidget {
  /// The screen of a game drawn with [layout] and driven by [presenter].
  const SortGameScreen({
    required this.presenter,
    required this.layout,
    required this.sounds,
    required this.howToPlay,
    super.key,
  });

  /// Engine-independent presenter for Hexa Sort.
  final ISortGamePresenter presenter;

  /// What each event of the game sounds like (D-166).
  final EventSounds<SortEventVisual> sounds;

  /// What "How to play" explains (NAV-05).
  final HowToPlay howToPlay;

  /// Where the topology draws each cell, keyed by opaque `coordKey`.
  final TopologyLayout<String> layout;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    final symbols = TileSymbolScope.painterOf(context);
    final cellPainter = SortCellPainter(colors, symbols);
    return GamePage<
      String,
      SortStackVisual,
      SortPreviewVisual,
      SortEventVisual,
      SortExtraVisual
    >(
      presenter: presenter,
      titleOf: (texts) => texts.gameTitleHexaSort,
      accent: colors.gameSort,
      layout: layout,
      boardSurfaceOf: (board, _) => BoardSurface.fromViewModel(board),
      soundOf: sounds.soundOf,
      powerTexts: _sortPowerTexts,
      howToPlay: howToPlay,
      cellPainter: cellPainter,
      verticalScale: AppSizes.sortVerticalScale,
      onCellTap: presenter.placeStack,
      boardDecoratorOf: (_, extra, geometry, board) {
        final stacks = switch (presenter.viewState) {
          GameViewReady(:final board) => BoardSurface.fromViewModel(board),
          _ => BoardSurface<String, SortStackVisual>.fromEntries(
            const [],
            (_) => null,
          ),
        };
        return SortModifiersLayer(
          geometry: geometry,
          board: board,
          stacks: stacks,
          wasps: extra.wasps,
          covered: extra.covered,
          honeyCells: extra.honeyCells,
        );
      },
      overlayOf: (previousBoard, _, currentBoard, extra, events) {
        final timeline = SortMoveTimeline.of(
          previousBoard,
          currentBoard,
          events,
          reduceMotion: MediaQuery.maybeDisableAnimationsOf(context) ?? false,
        );
        if (timeline == null) return null;
        return MoveOverlay<
          String,
          SortStackVisual,
          GameEventViewModel<SortEventVisual>
        >(
          timeline: timeline,
          hasReducedMotionTiming: timeline.hasReducedMotionTiming,
          decorateBoard: (_, geometry, board, progress) {
            final (wasps, covered) = timeline.countdownsAt(extra, progress);
            return SortModifiersLayer(
              geometry: geometry,
              board: board,
              stacks: timeline.boardAt(progress),
              wasps: wasps,
              covered: covered,
              honeyCells: extra.honeyCells,
              notice: timeline.noticeAt(progress),
            );
          },
          buildPainter: (geometry, progress) => SortAnimationPainter(
            geometry: geometry,
            timeline: timeline,
            progress: progress,
            cellPainter: cellPainter,
            colors: colors,
            symbols: symbols,
          ),
        );
      },
      movesOf: (extra) => extra.moves,
      endings: GameEndings(
        victoryTitleOf: (data) => data.texts.levelClearedTitle,
        victorySectionsOf: (data) {
          final SheetData(:texts, :state, :bestAttempt) = data;
          return [
            SheetChip(
              text: texts.goalsProgress(state.goalsMet, state.goals),
              color: data.accent,
            ),
            _movesAndScore(data),
            if (bestAttempt case LevelAttempt(:final moves, :final score?))
              SheetNote(
                texts.sortLevelBest(
                  moves,
                  groupedNumber(score, texts.homeNumberGroupSeparator),
                ),
                key: SortKeys.victoryBest,
              ),
          ];
        },
        defeatTitleOf: (data) => data.texts.sortDefeatTitle,
        defeatSectionsOf: (data) {
          final SheetData(:texts, :state) = data;
          return [
            SheetBody(texts.sortDefeatBody(state.goalsMet, state.goals)),
            _movesAndScore(data),
          ];
        },
      ),
      statusOf: (context, extra) =>
          _Goals(met: extra.goalsMet, goals: extra.goals),
      trayOf: (context, extra) => SortTray(
        stack: extra.tray,
        cellKey: extra.sampleCellKey,
        layout: layout,
      ),
    );
  }
}

SheetStats _movesAndScore(SheetData<SortExtraVisual> data) {
  final SheetData(:texts, :state, :score) = data;
  return SheetStats([
    SheetStat(label: texts.movesLabel, value: scoreText(texts, state.moves)),
    SheetStat(
      label: texts.scoreLabel,
      value: scoreText(texts, score),
      valueKey: GamePageKeys.sheetScore,
    ),
  ]);
}

final class _Goals extends StatelessWidget {
  const _Goals({required this.met, required this.goals});

  final int met;
  final int goals;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: HexaColors.of(context).surface,
        borderRadius: BorderRadius.circular(HexaRadii.of(context).chip),
        border: Border.all(
          color: HexaColors.of(context).gameSort,
          width: HexaBorders.chip,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: HexaSpacing.s16,
          vertical: HexaSpacing.s8,
        ),
        child: Text(
          AppLocalizations.of(context).goalsProgress(met, goals),
          key: SortKeys.goals,
          style: HexaTypography.bodyStrong,
        ),
      ),
    ),
  );
}

/// What the powers of this game are called (RN-POD-40, 41).
PowerText _sortPowerTexts(AppLocalizations texts, String id) => switch (id) {
  'sort-hammer' => (
    name: texts.sortHammerName,
    instruction: texts.sortHammerInstruction,
  ),
  'sort-swap' => (
    name: texts.sortSwapName,
    instruction: texts.sortSwapInstruction,
  ),
  'sort-reroll' => (
    name: texts.sortRerollName,
    instruction: texts.sortRerollInstruction,
  ),
  _ => (name: id, instruction: ''),
};
