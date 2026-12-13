import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../adapters/presentation/game/game_presentation_models.dart';
import '../../../adapters/presentation/hexa_lines/lines_game_presenter.dart';
import '../../../adapters/presentation/hexa_lines/lines_presentation_models.dart';
import '../../audio/event_sounds.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/hexa_colors.dart';
import '../board/board_drag_context.dart';
import '../board/board_surface.dart';
import '../board/tile_symbol_scope.dart';
import '../board/topology_layout.dart';
import '../components/grouped_number.dart';
import '../components/sheet_sections.dart';
import '../game/game_endings.dart';
import '../game/game_page.dart';
import '../game/game_powers.dart';
import '../game/how_to_play.dart';
import '../game/move_animation.dart';
import 'lines_animation_painter.dart';
import 'lines_board_target.dart';
import 'lines_cell_painter.dart';
import 'lines_modifiers_layer.dart';
import 'lines_move_timeline.dart';
import 'lines_preview.dart';
import 'lines_tray.dart';

/// The game screen of Hexa Lines: the common [GamePage] with its painter,
/// its tray, dragging a piece to the board (HL-02) and the record beside the
/// score (HL-06, T-35).
final class LinesGameScreen extends StatefulWidget {
  /// The screen of a game drawn with [layout] and driven by [presenter].
  const LinesGameScreen({
    required this.presenter,
    required this.layout,
    required this.sounds,
    required this.howToPlay,
    super.key,
  });

  /// Engine-independent presenter for Hexa Lines.
  final ILinesGamePresenter presenter;

  /// What each event of the game sounds like (D-166).
  final EventSounds<LinesEventVisual> sounds;

  /// What "How to play" explains (NAV-05).
  final HowToPlay howToPlay;

  /// Where the topology draws each cell, keyed by opaque `coordKey`.
  final TopologyLayout<String> layout;

  @override
  State<LinesGameScreen> createState() => _LinesGameScreenState();
}

final class _LinesGameScreenState extends State<LinesGameScreen> {
  BoardDragContext<String>? _drag;
  List<LinesModifierChangeVisual> _modifierChanges = const [];
  StreamSubscription<
    GameViewState<
      LinesColorVisual,
      LinesPreviewVisual,
      LinesEventVisual,
      LinesExtraVisual
    >
  >?
  _subscription;
  int _lastEventBatchId = -1;

  BoardDragContext<String> get _dragContext => _drag ??= BoardDragContext(
    widget.layout,
    anchorOf: (cells) => cells.first,
  );

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(LinesGameScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layout != widget.layout) _drag = null;
    if (!identical(oldWidget.presenter, widget.presenter)) {
      _subscription?.cancel();
      _lastEventBatchId = -1;
      _subscribe();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _subscribe() {
    _subscription = widget.presenter.viewStream.listen(_onViewState);
  }

  void _onViewState(
    GameViewState<
      LinesColorVisual,
      LinesPreviewVisual,
      LinesEventVisual,
      LinesExtraVisual
    >
    screen,
  ) {
    if (screen case GameViewReady(:final events, :final eventBatchId)) {
      if (eventBatchId == _lastEventBatchId) return;
      _lastEventBatchId = eventBatchId;
      final changes = {
        for (final event in events)
          if (event case VariantEventViewModel(
            visual: LinesModifierChangedVisual(
              :final modifier,
              :final appeared,
            ),
          ))
            LinesModifierChangeVisual(modifier: modifier, appeared: appeared),
      }.toList();
      if (changes.isNotEmpty || _modifierChanges.isNotEmpty) {
        setState(() => _modifierChanges = changes);
      }
    } else if (_modifierChanges.isNotEmpty) {
      setState(() => _modifierChanges = const []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final presenter = widget.presenter;
    final colors = HexaColors.of(context);
    final cellPainter = LinesCellPainter(
      colors,
      TileSymbolScope.painterOf(context),
    );
    return GamePage<
      String,
      LinesColorVisual,
      LinesPreviewVisual,
      LinesEventVisual,
      LinesExtraVisual
    >(
      presenter: presenter,
      titleOf: (texts) => texts.gameTitleHexaLines,
      accent: colors.gameLines,
      layout: widget.layout,
      boardSurfaceOf: (board, _) => BoardSurface.fromViewModel(board),
      soundOf: widget.sounds.soundOf,
      powerTexts: _linesPowerTexts,
      howToPlay: widget.howToPlay,
      cellPainter: cellPainter,
      showsRecord: true,
      statusOf: _modifierChanges.isEmpty
          ? null
          : (_, _) => LinesModifierNotice(changes: _modifierChanges),
      overlayOf: (previousBoard, previousExtra, currentBoard, extra, events) {
        final timeline = LinesMoveTimeline.of(
          previousBoard,
          currentBoard,
          events,
          previousExtra: previousExtra,
        );
        if (timeline == null) return null;
        return MoveOverlay<
          String,
          LinesColorVisual,
          GameEventViewModel<LinesEventVisual>
        >(
          timeline: timeline,
          buildPainter: (geometry, progress) => LinesAnimationPainter(
            geometry: geometry,
            timeline: timeline,
            progress: progress,
            cellPainter: cellPainter,
            colors: colors,
          ),
        );
      },
      endings: GameEndings(
        defeatSectionsOf: (data) {
          final SheetData(:texts, :score, :record, :newRecord) = data;
          return [
            SheetBody(switch ((newRecord, record)) {
              (true, _) => texts.linesDefeatNewRecordBody(
                scoreText(texts, score),
              ),
              (false, final record?) => texts.linesDefeatBody(
                scoreText(texts, record),
              ),
              // A record that could not be read is not named (D-258).
              (false, null) => texts.linesDefeatUnknownRecordBody,
            }),
            scoreStatsOf(data),
          ];
        },
      ),
      previewOf: linesPreviewOf,
      boardDecoratorOf: (context, extra, geometry, board) {
        final drag = _dragContext..board = geometry;
        final boardSurface = switch (presenter.viewState) {
          GameViewReady(:final board) => BoardSurface.fromViewModel(board),
          _ => BoardSurface<String, LinesColorVisual>.fromEntries(
            const [],
            (_) => null,
          ),
        };
        return LinesBoardTarget(
          geometry: geometry,
          drag: drag,
          onPreview: (trayIndex, anchorKey) => presenter.previewPiece(
            trayIndex: trayIndex,
            anchorKey: anchorKey,
          ),
          onClear: presenter.clearPreview,
          onDrop: (trayIndex, anchorKey) =>
              presenter.placePiece(trayIndex: trayIndex, anchorKey: anchorKey),
          child: LinesModifiersLayer(
            extra: extra,
            boardSurface: boardSurface,
            geometry: geometry,
            board: board,
          ),
        );
      },
      trayOf: (context, extra) => LinesTray(
        tray: extra.tray,
        drag: _dragContext,
        onDragEnd: presenter.clearPreview,
      ),
    );
  }
}

/// What the powers of this game are called (RN-POD-40, 41).
PowerText _linesPowerTexts(AppLocalizations texts, String id) => switch (id) {
  'lines-bomb' => (
    name: texts.powerLinesBombName,
    instruction: texts.powerLinesBombInstruction,
  ),
  'lines-tray' => (
    name: texts.powerLinesTrayName,
    instruction: texts.powerLinesTrayInstruction,
  ),
  'lines-drop' => (
    name: texts.powerLinesDropName,
    instruction: texts.powerLinesDropInstruction,
  ),
  _ => (name: id, instruction: ''),
};
