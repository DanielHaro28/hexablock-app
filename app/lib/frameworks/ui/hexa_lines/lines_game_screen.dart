import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../../adapters/presentation/game/game_cubit.dart';
import '../../../adapters/presentation/game/game_screen_state.dart';
import '../../audio/event_sounds.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/hexa_colors.dart';
import '../board/board_drag_context.dart';
import '../board/topology_layout.dart';
import '../components/grouped_number.dart';
import '../components/sheet_sections.dart';
import '../game/game_endings.dart';
import '../game/game_page.dart';
import '../game/game_powers.dart';
import '../game/how_to_play.dart';
import '../game/move_animation.dart';
import '../game_cubit_bridge.dart';
import 'lines_animation_painter.dart';
import 'lines_board_target.dart';
import 'lines_cell_painter.dart';
import 'lines_modifiers_layer.dart';
import 'lines_move_timeline.dart';
import 'lines_preview.dart';
import 'lines_tray.dart';

/// The game screen of Hexa Lines: the common [GamePage] with its painter,
/// its tray, dragging a piece to the board (HL-02) and the record beside the
/// score (HL-06).
///
/// It reads the `GameCubit` of Hexa Lines above it: a drag over the board
/// asks for a preview, and letting the piece go plays the move.
final class LinesGameScreen<C extends Coord> extends StatefulWidget {
  /// The screen of a game drawn with [layout].
  const LinesGameScreen({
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
  State<LinesGameScreen<C>> createState() => _LinesGameScreenState<C>();
}

final class _LinesGameScreenState<C extends Coord>
    extends State<LinesGameScreen<C>> {
  /// Created with the first state, which brings the topology.
  BoardDragContext<C>? _drag;
  List<(LinesModifier, bool)> _modifierChanges = const [];

  BoardDragContext<C> _dragOn(LinesState<C> state) =>
      _drag ??= BoardDragContext(
        widget.layout,
        anchorOf: (cells) => state.board.topology.inReadingOrder(cells).first,
      );

  @override
  void didUpdateWidget(LinesGameScreen<C> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layout != widget.layout) _drag = null;
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context
        .read<GameCubit<C, PieceColor, LinesMove<C>, LinesState<C>>>();
    final colors = HexaColors.of(context);
    final cellPainter = LinesCellPainter(colors);
    final page =
        GameCubitPresenterScope<C, PieceColor, LinesMove<C>, LinesState<C>>(
          builder: (context, presenter) =>
              GamePage<
                C,
                PieceColor,
                LinesMove<C>,
                GameEvent<C>,
                LinesState<C>
              >(
                presenter: presenter,
                powerTexts: _linesPowerTexts,
                titleOf: (texts) => texts.gameTitleHexaLines,
                accent: colors.gameLines,
                layout: widget.layout,
                boardSurfaceOf: (_, state) => boardSurfaceOfBoard(state.board),
                soundOf: eventSoundResolverOf(widget.sounds),
                howToPlay: widget.howToPlay,
                cellPainter: cellPainter,
                showsRecord: true,
                statusOf: _modifierChanges.isEmpty
                    ? null
                    : (_, _) => LinesModifierNotice(changes: _modifierChanges),
                overlayOf: (previousBoard, previousState, _, state, events) {
                  final timeline = LinesMoveTimeline.of(
                    previousBoard,
                    state,
                    domainEventsOf(events),
                    previousState: previousState,
                  );
                  if (timeline == null) return null;
                  return adaptMoveOverlay(
                    MoveOverlay<C, PieceColor, GameEvent<C>>(
                      timeline: timeline,
                      buildPainter: (geometry, progress) =>
                          LinesAnimationPainter<C>(
                            geometry: geometry,
                            timeline: timeline,
                            progress: progress,
                            cellPainter: cellPainter,
                            colors: colors,
                          ),
                    ),
                  );
                },
                endings: GameEndings(
                  defeatSectionsOf: (data) {
                    final SheetData(:texts, :state, :record, :newRecord) = data;
                    return [
                      SheetBody(switch ((newRecord, record)) {
                        (true, _) => texts.linesDefeatNewRecordBody(
                          scoreText(texts, state.score),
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
                boardDecoratorOf: (context, state, geometry, board) {
                  final drag = _dragOn(state)..board = geometry;
                  return LinesBoardTarget<C>(
                    geometry: geometry,
                    drag: drag,
                    onPreview: cubit.preview,
                    onClear: cubit.clearPreview,
                    onDrop: cubit.submit,
                    child: LinesModifiersLayer<C>(
                      state: state,
                      geometry: geometry,
                      board: board,
                    ),
                  );
                },
                trayOf: (context, state) => LinesTray<C>(
                  tray: state.tray,
                  drag: _dragOn(state),
                  onDragEnd: cubit.clearPreview,
                ),
              ),
        );
    return BlocListener<
      GameCubit<C, PieceColor, LinesMove<C>, LinesState<C>>,
      GameScreenState<C, LinesMove<C>, LinesState<C>>
    >(
      listenWhen: (_, current) => switch (current) {
        GameReady(:final events) => events.isNotEmpty,
        _ => _modifierChanges.isNotEmpty,
      },
      listener: (context, screen) {
        final changes = switch (screen) {
          GameReady(:final events) =>
            events
                .whereType<LinesModifierChanged<C>>()
                .map((event) => (event.modifier, event.appeared))
                .toSet()
                .toList(),
          _ => const <(LinesModifier, bool)>[],
        };
        if (changes.isNotEmpty || _modifierChanges.isNotEmpty) {
          setState(() => _modifierChanges = changes);
        }
      },
      child: page,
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
