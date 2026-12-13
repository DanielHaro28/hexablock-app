import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../../adapters/presentation/game/game_cubit.dart';
import '../../audio/event_sounds.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import '../board/topology_layout.dart';
import '../components/grouped_number.dart';
import '../components/sheet_sections.dart';
import '../game/game_endings.dart';
import '../game/game_page.dart';
import '../game/game_page_keys.dart';
import '../game/game_powers.dart';
import '../game/how_to_play.dart';
import '../game/move_animation.dart';
import '../game_cubit_bridge.dart';
import 'sort_animation_painter.dart';
import 'sort_cell_painter.dart';
import 'sort_keys.dart';
import 'sort_modifiers_layer.dart';
import 'sort_move_timeline.dart';
import 'sort_tray.dart';

/// The game screen of Hexa Sort: the common [GamePage] with the goals of
/// the level, the board with its stacks and the stack of the tray (HS-01,
/// page 34 of the design).
///
/// It reads the [GameCubit] of Hexa Sort above it: tapping a cell places
/// the stack of the tray there (HS-02, RN-HS-30); on an occupied cell the
/// move is rejected and nothing changes (RN-HS-31). The board then shows
/// the cascade, one transfer after the other (HS-03, RN-HS-45). The
/// markers are the moves and the score (RN-HS-60, 61, REVISION-DISENO
/// DIS-09); the best attempt of the level comes with PRG-03 (RN-HS-71).
/// When the level is lost, the defeat sheet says that the board is full,
/// with the goals met, the moves and the score (PRG-02); when it is won, the
/// victory sheet says that the level is cleared and shows the same figures
/// (HS-05, D-194, PRG-01). Either way, tapping the board does nothing.
final class SortGameScreen<C extends Coord> extends StatelessWidget {
  /// The screen of a game drawn with [layout].
  const SortGameScreen({
    required this.layout,
    required this.sounds,
    required this.howToPlay,
    super.key,
  });

  /// What each event of the game sounds like (D-166).
  final EventSounds sounds;

  /// What "How to play" explains (NAV-05).
  final HowToPlay howToPlay;

  /// Where the topology draws each cell.
  final TopologyLayout<C> layout;

  @override
  Widget build(BuildContext context) {
    final cubit = context
        .read<GameCubit<C, ColorStack, SortMove<C>, SortState<C>>>();
    final colors = HexaColors.of(context);
    final cellPainter = SortCellPainter(colors);
    return GameCubitPresenterScope<C, ColorStack, SortMove<C>, SortState<C>>(
      builder: (context, presenter) =>
          GamePage<C, ColorStack, SortMove<C>, GameEvent<C>, SortState<C>>(
            presenter: presenter,
            powerTexts: _sortPowerTexts,
            titleOf: (texts) => texts.gameTitleHexaSort,
            accent: colors.gameSort,
            layout: layout,
            boardSurfaceOf: (_, state) => boardSurfaceOfBoard(state.board),
            soundOf: eventSoundResolverOf(sounds),
            howToPlay: howToPlay,
            cellPainter: cellPainter,
            verticalScale: AppSizes.sortVerticalScale,
            onCellTap: (cell) => cubit.submit(PlaceStack(cell)),
            boardDecoratorOf: (_, state, geometry, board) => SortModifiersLayer(
              geometry: geometry,
              board: board,
              stacks: state.board,
              wasps: state.wasps,
              covered: state.covered,
              honeyCells: state.level.honeyCells,
            ),
            overlayOf: (previousBoard, _, _, state, events) {
              final timeline = SortMoveTimeline.of(
                previousBoard,
                state,
                domainEventsOf(events),
                reduceMotion:
                    MediaQuery.maybeDisableAnimationsOf(context) ?? false,
              );
              if (timeline == null) return null;
              return adaptMoveOverlay(
                MoveOverlay<C, ColorStack, GameEvent<C>>(
                  timeline: timeline,
                  hasReducedMotionTiming: timeline.hasReducedMotionTiming,
                  decorateBoard: (_, geometry, board, progress) {
                    final (wasps, covered) = timeline.countdownsAt(
                      state,
                      progress,
                    );
                    return SortModifiersLayer(
                      geometry: geometry,
                      board: board,
                      stacks: timeline.domainBoardAt(progress),
                      wasps: wasps,
                      covered: covered,
                      honeyCells: state.level.honeyCells,
                      notice: timeline.noticeAt(progress),
                    );
                  },
                  buildPainter: (geometry, progress) => SortAnimationPainter(
                    geometry: geometry,
                    timeline: timeline,
                    progress: progress,
                    cellPainter: cellPainter,
                    colors: colors,
                  ),
                ),
              );
            },
            movesOf: (state) => state.moves,
            endings: GameEndings(
              victoryTitleOf: (data) => data.texts.levelClearedTitle,
              // The goals met, the moves and the score (RN-HS-61), and the best
              // of the level once it is saved (DIS-09, RN-HS-71): the first time,
              // the attempt just saved.
              victorySectionsOf: (data) {
                final SheetData(:texts, :state, :bestAttempt) = data;
                return [
                  SheetChip(
                    text: texts.goalsProgress(state.goalsMet, state.goals),
                    color: data.accent,
                  ),
                  _movesAndScore(data),
                  if (bestAttempt case LevelAttempt(
                    :final moves,
                    :final score?,
                  ))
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
              // The goals met, the moves and the score; a level's best is only
              // for its victory (DIS-09).
              defeatSectionsOf: (data) {
                final SheetData(:texts, :state) = data;
                return [
                  SheetBody(texts.sortDefeatBody(state.goalsMet, state.goals)),
                  _movesAndScore(data),
                ];
              },
            ),
            statusOf: (context, state) =>
                _Goals(met: state.goalsMet, goals: state.goals),
            // Any cell gives the board's outline: a level has at least two
            // (RN-HS-12). On a shape with two cell outlines (triangles, TEC-07)
            // the tray shows the first one's.
            trayOf: (context, state) => SortTray<C>(
              stack: state.tray,
              cell: state.board.cells.first,
              layout: layout,
            ),
          ),
    );
  }
}

/// The moves and the score of the sheets of Hexa Sort (DIS-09).
SheetStats _movesAndScore<C extends Coord>(SheetData<SortState<C>> data) {
  final SheetData(:texts, :state) = data;
  return SheetStats([
    SheetStat(label: texts.movesLabel, value: scoreText(texts, state.moves)),
    SheetStat(
      label: texts.scoreLabel,
      value: scoreText(texts, state.score),
      valueKey: GamePageKeys.sheetScore,
    ),
  ]);
}

/// How many goals of the level are met (RN-HS-52), in a chip with the
/// game's color.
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
