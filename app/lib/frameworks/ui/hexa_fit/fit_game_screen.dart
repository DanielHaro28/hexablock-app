import 'package:flutter/widgets.dart';

import '../../../adapters/presentation/game/game_presentation_models.dart';
import '../../../adapters/presentation/hexa_fit/fit_game_presenter.dart';
import '../../../adapters/presentation/hexa_fit/fit_presentation_models.dart';
import '../../audio/event_sounds.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_typography.dart';
import '../board/board_drag_context.dart';
import '../board/board_surface.dart';
import '../board/tile_symbol_scope.dart';
import '../board/topology_layout.dart';
import '../components/hexa_icon.dart';
import '../components/hexa_round_icon_button.dart';
import '../components/hexa_stat_chip.dart';
import '../components/time_text.dart';
import '../game/game_page.dart';
import '../game/game_powers.dart';
import '../game/how_to_play.dart';
import '../game/move_animation.dart';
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

/// The game screen of Hexa Fit (HF-01 to HF-06, T-35).
final class FitGameScreen extends StatefulWidget {
  /// The screen of a game drawn with [layout] and driven by [presenter].
  const FitGameScreen({
    required this.presenter,
    required this.layout,
    required this.sounds,
    required this.howToPlay,
    super.key,
  });

  /// Engine-independent presenter for Hexa Fit.
  final IFitGamePresenter presenter;

  /// What each event of the game sounds like (D-166).
  final EventSounds<FitEventVisual> sounds;

  /// What "How to play" explains (NAV-05).
  final HowToPlay howToPlay;

  /// Where the topology draws each cell, keyed by opaque `coordKey`.
  final TopologyLayout<String> layout;

  @override
  State<FitGameScreen> createState() => _FitGameScreenState();
}

final class _FitGameScreenState extends State<FitGameScreen> {
  BoardDragContext<String>? _drag;
  int? _selected;
  final _boardKey = GlobalKey();

  BoardDragContext<String> get _dragContext => _drag ??= BoardDragContext(
    widget.layout,
    anchorOf: (cells) => cells.first,
  );

  @override
  void didUpdateWidget(FitGameScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layout != widget.layout) _drag = null;
  }

  @override
  Widget build(BuildContext context) {
    final presenter = widget.presenter;
    return StreamBuilder<
      GameViewState<int, FitPreviewVisual, FitEventVisual, FitExtraVisual>
    >(
      initialData: presenter.viewState,
      stream: presenter.viewStream,
      builder: (context, snapshot) {
        final view = snapshot.data ?? presenter.viewState;
        final ready =
            view
                is GameViewReady<
                  int,
                  FitPreviewVisual,
                  FitEventVisual,
                  FitExtraVisual
                >
            ? view
            : null;
        final themeColors = HexaColors.of(context);
        final cellPainter = FitCellPainter(
          ready?.extra.pieceColors ?? const [],
          themeColors,
          TileSymbolScope.painterOf(context),
        );
        return FitBoardTarget(
          boardKey: _boardKey,
          dragOf: () => _drag,
          onPreview: (pieceId, anchorKey, {required placed}) {
            if (placed) {
              presenter.previewMove(pieceId: pieceId, anchorKey: anchorKey);
            } else {
              presenter.previewPlace(pieceId: pieceId, anchorKey: anchorKey);
            }
          },
          onClear: presenter.clearPreview,
          onDrop: (pieceId, anchorKey, {required placed}) {
            if (placed) {
              presenter.movePiece(pieceId: pieceId, anchorKey: anchorKey);
            } else {
              presenter.placePiece(pieceId: pieceId, anchorKey: anchorKey);
            }
          },
          onRemove: presenter.removePiece,
          child:
              GamePage<
                String,
                int,
                FitPreviewVisual,
                FitEventVisual,
                FitExtraVisual
              >(
                presenter: presenter,
                titleOf: (texts) => texts.gameTitleHexaFit,
                levelTitleOf: (texts, extra) => texts.gameLevelTitle(
                  texts.gameTitleHexaFit,
                  extra.levelOrder,
                ),
                accent: themeColors.gameFit,
                layout: widget.layout,
                boardSurfaceOf: (board, _) => BoardSurface.fromViewModel(board),
                soundOf: widget.sounds.soundOf,
                powerTexts: _fitPowerTexts,
                howToPlay: widget.howToPlay,
                showsScore: false,
                endings: fitEndings(),
                showsUndoButton: false,
                cellPainter: cellPainter,
                overlayOf: (previousBoard, _, currentBoard, extra, events) {
                  final timeline = FitMoveTimeline.of(currentBoard, events);
                  if (timeline == null) return null;
                  return MoveOverlay<
                    String,
                    int,
                    GameEventViewModel<FitEventVisual>
                  >(
                    timeline: timeline,
                    buildPainter: (geometry, progress) => FitAnimationPainter(
                      geometry: geometry,
                      timeline: timeline,
                      progress: progress,
                      cellPainter: cellPainter,
                      themeColors: themeColors,
                    ),
                  );
                },
                previewOf: fitPreviewOf,
                boardDecoratorOf: (context, extra, geometry, board) {
                  final drag = _dragContext..board = geometry;
                  final boardSurface = switch (presenter.viewState) {
                    GameViewReady(:final board) => BoardSurface.fromViewModel(
                      board,
                    ),
                    _ => BoardSurface<String, int>.fromEntries(
                      const [],
                      (_) => null,
                    ),
                  };
                  return KeyedSubtree(
                    key: _boardKey,
                    child: FitPlacedPieces(
                      extra: extra,
                      boardSurface: boardSurface,
                      geometry: geometry,
                      drag: drag,
                      onDragEnd: presenter.clearPreview,
                      painter: cellPainter,
                      board: board,
                    ),
                  );
                },
                statusOf: (context, extra) => _Figures(
                  eye: extra.eye,
                  markedCount: extra.marked.length,
                  time: presenter.currentPlayedTime,
                  moves: extra.moves,
                  thresholdsMoves: extra.thresholdsMoves,
                  thresholdsTime: extra.thresholdsTime,
                  modifiers: extra.levelModifiers,
                ),
                trayOf: (context, extra) => FitTray(
                  extra: extra,
                  layout: widget.layout,
                  drag: _dragContext,
                  onDragEnd: presenter.clearPreview,
                  selected: _selected,
                  onTarget: PowerTargeting.maybeOf(context)?.onTrayPiece,
                  onSelect: (pieceId) => setState(() => _selected = pieceId),
                ),
                actionsOf: (context, extra) {
                  final selectedPiece = switch (_selected) {
                    final id? => extra.pieceById(id),
                    null => null,
                  };
                  return _Actions(
                    canUndo: ready?.actions.canUndo ?? false,
                    canRedo: ready?.actions.canRedo ?? false,
                    undoSteps: ready?.actions.undoSteps ?? 0,
                    onUndo: presenter.undo,
                    onRedo: presenter.redo,
                    onRotate: switch (selectedPiece) {
                      final piece? when piece.isInTray && piece.canRotate =>
                        () => presenter.rotatePiece(piece.id),
                      _ => null,
                    },
                  );
                },
              ),
        );
      },
    );
  }
}

final class _Actions extends StatelessWidget {
  const _Actions({
    required this.canUndo,
    required this.canRedo,
    required this.undoSteps,
    required this.onUndo,
    required this.onRedo,
    required this.onRotate,
  });

  final bool canUndo;
  final bool canRedo;
  final int undoSteps;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback? onRotate;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        HexaRoundIconButton(
          key: FitKeys.undo,
          icon: HexaIconName.undo,
          label: texts.undoAction,
          size: HexaRoundIconButton.compactSize,
          onPressed: canUndo ? onUndo : null,
          badge: undoSteps > 0 ? undoSteps : null,
          badgeLabel: undoSteps > 0 ? texts.undoStepsLabel(undoSteps) : null,
        ),
        const SizedBox(width: HexaSpacing.s16),
        HexaRoundIconButton(
          key: FitKeys.redo,
          icon: HexaIconName.redo,
          label: texts.redoAction,
          size: HexaRoundIconButton.compactSize,
          onPressed: canRedo ? onRedo : null,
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
    );
  }
}

final class _Figures extends StatelessWidget {
  const _Figures({
    required this.eye,
    required this.markedCount,
    required this.time,
    required this.moves,
    required this.thresholdsMoves,
    required this.thresholdsTime,
    required this.modifiers,
  });

  final FitEyeVisual? eye;
  final int markedCount;
  final Duration Function() time;
  final int moves;
  final int thresholdsMoves;
  final Duration thresholdsTime;
  final Set<FitModifierVisual> modifiers;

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
    final target = timeText(thresholdsTime);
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
          Semantics(
            label: texts.fitStarMovesLabel(thresholdsMoves),
            excludeSemantics: true,
            child: HexaStatChip(
              key: FitKeys.starMoves,
              icon: HexaIconName.star,
              text: texts.fitStarMoves(thresholdsMoves),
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
              switch (eye) {
                FitEyeVisual.onTrack => texts.fitEyeOnTrack,
                FitEyeVisual.stuck => texts.fitEyeStuck,
                FitEyeVisual.marks => texts.fitEyeMarked(markedCount),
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
