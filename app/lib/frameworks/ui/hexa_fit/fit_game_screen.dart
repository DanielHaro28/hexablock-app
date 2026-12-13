import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../../adapters/presentation/game/game_cubit.dart';
import '../../../adapters/presentation/game/game_screen_state.dart';
import '../../audio/event_sounds.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_typography.dart';
import '../board/board_drag_context.dart';
import '../board/topology_layout.dart';
import '../components/hexa_icon.dart';
import '../components/hexa_round_icon_button.dart';
import '../components/hexa_stat_chip.dart';
import '../components/time_text.dart';
import '../game/game_page.dart';
import '../game/game_powers.dart';
import '../game/how_to_play.dart';
import '../game/move_animation.dart';
import '../game_cubit_bridge.dart';
import 'fit_animation_painter.dart';
import 'fit_board_target.dart';
import 'fit_cell_painter.dart';
import 'fit_clock.dart';
import 'fit_endings.dart';
import 'fit_keys.dart';
import 'fit_modifier_notices.dart';
import 'fit_move_timeline.dart';
import 'fit_placed_pieces.dart';
import 'fit_preview.dart';
import 'fit_tray.dart';

/// The game screen of Hexa Fit: the common [GamePage] with the time, the
/// moves and what earns each star, the figure and the tray with every piece
/// of the level (HF-01, RN-HF-20, `fit-inicio`), and dragging a piece to the
/// figure (HF-02), turning the selected piece with «Rotar» (HF-03), and taking
/// a placed piece off the figure or to another place (HF-04), and going back
/// and forward through the turns without limit (HF-05). Hexa Fit has no
/// score (DIS-02). When the figure is covered, the victory sheet says which
/// stars were earned (HF-06, [fitEndings]).
///
/// It reads the `GameCubit` of Hexa Fit above it: a drag over the figure
/// asks for a preview, and letting the piece go plays the move.
final class FitGameScreen<C extends Coord> extends StatefulWidget {
  /// The screen of a game drawn with [layout].
  const FitGameScreen({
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
  State<FitGameScreen<C>> createState() => _FitGameScreenState<C>();
}

final class _FitGameScreenState<C extends Coord>
    extends State<FitGameScreen<C>> {
  /// Created with the first state, which brings the topology.
  BoardDragContext<C>? _drag;

  /// The piece the player touched last, the one «Rotar» turns (HF-03). It is
  /// what the player sees, not part of the game.
  PieceId? _selected;

  /// The drawn board, to find where it is on the screen.
  final _boardKey = GlobalKey();

  BoardDragContext<C> _dragOn(FitState<C> state) => _drag ??= BoardDragContext(
    widget.layout,
    anchorOf: (cells) => state.board.topology.inReadingOrder(cells).first,
  );

  @override
  void didUpdateWidget(FitGameScreen<C> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layout != widget.layout) _drag = null;
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context
        .read<GameCubit<C, PieceId, FitMove<C>, FitState<C>>>();
    return BlocSelector<
      GameCubit<C, PieceId, FitMove<C>, FitState<C>>,
      GameScreenState<C, FitMove<C>, FitState<C>>,
      FitLevel<C>?
    >(
      // The colors of the cells are the ones of the pieces of the level.
      selector: (screen) => switch (screen) {
        GameReady(:final state) => state.level,
        _ => null,
      },
      builder: (context, level) {
        final themeColors = HexaColors.of(context);
        final cellPainter = FitCellPainter([
          for (final piece in level?.pieces ?? <FitPiece<C>>[]) piece.color,
        ], themeColors);
        return FitBoardTarget<C>(
          boardKey: _boardKey,
          dragOf: () => _drag,
          onPreview: cubit.preview,
          onClear: cubit.clearPreview,
          onDrop: cubit.submit,
          child: GameCubitPresenterScope<C, PieceId, FitMove<C>, FitState<C>>(
            builder: (context, presenter) =>
                GamePage<C, PieceId, FitMove<C>, GameEvent<C>, FitState<C>>(
                  presenter: presenter,
                  powerTexts: _fitPowerTexts,
                  titleOf: (texts) => texts.gameTitleHexaFit,
                  levelTitleOf: (texts, state) => texts.gameLevelTitle(
                    texts.gameTitleHexaFit,
                    state.level.order,
                  ),
                  accent: themeColors.gameFit,
                  layout: widget.layout,
                  boardSurfaceOf: (_, state) =>
                      boardSurfaceOfBoard(state.board),
                  soundOf: eventSoundResolverOf(widget.sounds),
                  howToPlay: widget.howToPlay,
                  showsScore: false,
                  endings: fitEndings<C>(),
                  // «Deshacer» and «Rehacer» are in the bottom bar with «Rotar».
                  showsUndoButton: false,
                  cellPainter: cellPainter,
                  overlayOf: (previousBoard, _, _, state, events) {
                    final timeline = FitMoveTimeline.of(
                      previousBoard,
                      state,
                      domainEventsOf(events),
                    );
                    if (timeline == null) return null;
                    return adaptMoveOverlay(
                      MoveOverlay<C, PieceId, GameEvent<C>>(
                        timeline: timeline,
                        buildPainter: (geometry, progress) =>
                            FitAnimationPainter<C>(
                              geometry: geometry,
                              timeline: timeline,
                              progress: progress,
                              cellPainter: cellPainter,
                              themeColors: themeColors,
                            ),
                      ),
                    );
                  },
                  previewOf: fitPreviewOf,
                  boardDecoratorOf: (context, state, geometry, board) {
                    // The target is the whole screen: the board only says where
                    // its cells are.
                    _dragOn(state).board = geometry;
                    // The placed pieces are dragged from the figure (HF-04).
                    return KeyedSubtree(
                      key: _boardKey,
                      child: FitPlacedPieces<C>(
                        state: state,
                        geometry: geometry,
                        drag: _dragOn(state),
                        onDragEnd: cubit.clearPreview,
                        painter: cellPainter,
                        board: board,
                      ),
                    );
                  },
                  statusOf: (context, state) => _Figures(
                    time: () =>
                        state.playedTime(cubit.activeTime ?? Duration.zero),
                    moves: state.moves,
                    eye: state.eye,
                    thresholds: state.level.thresholds,
                    modifiers: {
                      for (final piece in state.level.pieces)
                        ...piece.modifiers,
                    },
                  ),
                  trayOf: (context, state) => FitTray<C>(
                    state: state,
                    layout: widget.layout,
                    drag: _dragOn(state),
                    onDragEnd: cubit.clearPreview,
                    selected: _selected,
                    onSelect: (piece) => setState(() => _selected = piece),
                    // A marked Melt takes the piece tapped (RN-HF-93).
                    onTarget: switch (PowerTargeting.maybeOf(context)
                        ?.onTrayPiece) {
                      final melt? => (piece) => melt(piece.value),
                      null => null,
                    },
                  ),
                  actionsOf: (context, state) => _Actions<C>(
                    onUndo: cubit.undo,
                    onRedo: cubit.redo,
                    // A piece that is no longer in the tray cannot be turned,
                    // nor one the level does not let turn (RN-HF-102).
                    onRotate: switch (_selected) {
                      final piece?
                          when state.tray.contains(piece) &&
                              state.pieces[piece.value].canRotate =>
                        () => cubit.submit(
                          RotateFitPiece<C>(
                            piece,
                            // The only rotation in 2D (D-250); the axis of a 3D board
                            // is still to be decided (D-251).
                            state.board.topology.basicRotations.first,
                          ),
                        ),
                      _ => null,
                    },
                  ),
                ),
          ),
        );
      },
    );
  }
}

/// The bottom bar (RoundIconButton of 48 dp): «Deshacer» and «Rehacer» go
/// back and forward through the turns without limit (HF-05, RN-HF-80), and
/// «Rotar» turns the selected piece of the tray one basic step (HF-03).
///
/// Each one is disabled when it has nothing to do. The badge of «Deshacer»
/// counts the steps that can be undone, it is no limit (DIS-16); with none
/// it shows no badge.
final class _Actions<C extends Coord> extends StatelessWidget {
  const _Actions({
    required this.onUndo,
    required this.onRedo,
    required this.onRotate,
  });

  final VoidCallback onUndo;
  final VoidCallback onRedo;

  /// `null` with no piece to turn.
  final VoidCallback? onRotate;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return BlocSelector<
      GameCubit<C, PieceId, FitMove<C>, FitState<C>>,
      GameScreenState<C, FitMove<C>, FitState<C>>,
      ({bool canUndo, bool canRedo, int steps})
    >(
      selector: (screen) => switch (screen) {
        GameReady(:final canUndo, :final canRedo, :final undoSteps) => (
          canUndo: canUndo ?? false,
          canRedo: canRedo ?? false,
          steps: undoSteps,
        ),
        _ => (canUndo: false, canRedo: false, steps: 0),
      },
      builder: (context, history) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          HexaRoundIconButton(
            key: FitKeys.undo,
            icon: HexaIconName.undo,
            label: texts.undoAction,
            size: HexaRoundIconButton.compactSize,
            onPressed: history.canUndo ? onUndo : null,
            badge: history.steps > 0 ? history.steps : null,
            badgeLabel: history.steps > 0
                ? texts.undoStepsLabel(history.steps)
                : null,
          ),
          const SizedBox(width: HexaSpacing.s16),
          HexaRoundIconButton(
            key: FitKeys.redo,
            icon: HexaIconName.redo,
            label: texts.redoAction,
            size: HexaRoundIconButton.compactSize,
            onPressed: history.canRedo ? onRedo : null,
          ),
          const SizedBox(width: HexaSpacing.s16),
          HexaRoundIconButton(
            key: FitKeys.rotate,
            icon: HexaIconName.rotate,
            label: texts.fitRotateAction,
            size: HexaRoundIconButton.compactSize,
            onPressed: onRotate,
          ),
        ],
      ),
    );
  }
}

/// The time and the moves of the game, and under them what earns a star of
/// each (RN-HF-62, component StatChip).
final class _Figures extends StatelessWidget {
  const _Figures({
    required this.time,
    required this.moves,
    required this.thresholds,
    required this.modifiers,
    required this.eye,
  });

  /// What the Bee Eye said, or `null` (RN-HF-91).
  final FitEyeReading? eye;

  /// The time played now.
  final Duration Function() time;

  final int moves;
  final StarThresholds thresholds;

  /// The modifiers of the level, explained under the figures.
  final Set<FitModifier> modifiers;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = HexaColors.of(context);
    Widget row(Widget start, Widget end) => Row(
      children: [
        Expanded(child: start),
        const SizedBox(width: HexaSpacing.s8),
        Expanded(child: end),
      ],
    );
    final target = timeText(thresholds.time);
    return Column(
      children: [
        row(
          FitClock(
            read: time,
            builder: (context, played) => HexaStatChip(
              key: FitKeys.time,
              icon: HexaIconName.time,
              text: played,
              color: colors.gameFit,
            ),
          ),
          HexaStatChip(
            key: FitKeys.moves,
            icon: HexaIconName.moves,
            text: texts.fitMoves(moves),
            color: colors.gameFit,
          ),
        ),
        const SizedBox(height: HexaSpacing.s8),
        row(
          // The icon is the star: a screen reader hears it in words.
          Semantics(
            label: texts.fitStarMovesLabel(thresholds.moves),
            excludeSemantics: true,
            child: HexaStatChip(
              key: FitKeys.starMoves,
              icon: HexaIconName.star,
              text: texts.fitStarMoves(thresholds.moves),
              color: colors.star,
            ),
          ),
          Semantics(
            label: texts.fitStarTimeLabel(target),
            excludeSemantics: true,
            child: HexaStatChip(
              key: FitKeys.starTime,
              icon: HexaIconName.star,
              text: texts.fitStarTime(target),
              color: colors.star,
            ),
          ),
        ),
        if (modifiers.isNotEmpty) FitModifierNotices(modifiers),
        if (eye case final eye?) ...[
          const SizedBox(height: HexaSpacing.s8),
          Semantics(
            liveRegion: true,
            child: Text(
              key: FitKeys.eyeVerdict,
              switch (eye.verdict) {
                FitEyeVerdict.onTrack => texts.fitEyeOnTrack,
                FitEyeVerdict.stuck => texts.fitEyeStuck,
                FitEyeVerdict.marks => texts.fitEyeMarked(eye.marked.length),
              },
              textAlign: TextAlign.center,
              style: HexaTypography.bodyStrong,
            ),
          ),
        ],
      ],
    );
  }
}

/// What the powers of this game are called (RN-POD-40, 41).
PowerText _fitPowerTexts(AppLocalizations texts, String id) => switch (id) {
  'fit-eye' => (
    name: texts.powerFitEyeName,
    instruction: texts.powerFitEyeInstruction,
  ),
  'fit-hourglass' => (
    name: texts.powerFitHourglassName,
    instruction: texts.powerFitHourglassInstruction,
  ),
  'fit-melt' => (
    name: texts.powerFitMeltName,
    instruction: texts.powerFitMeltInstruction,
  ),
  _ => (name: id, instruction: ''),
};
