import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../../adapters/presentation/game/game_cubit.dart';
import '../../../adapters/presentation/game/game_screen_state.dart';
import '../../audio/event_sounds.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';
import '../board/topology_layout.dart';
import '../components/grouped_number.dart';
import '../components/sheet_sections.dart';
import '../game/game_endings.dart';
import '../game/game_page.dart';
import '../game/game_powers.dart';
import '../game/how_to_play.dart';
import '../game/move_animation.dart';
import '../game_cubit_bridge.dart';
import 'merge_animation_painter.dart';
import 'merge_cell_painter.dart';
import 'merge_modifiers_layer.dart';
import 'merge_move_timeline.dart';
import 'swipe_direction.dart';

/// The game screen of Hexa Merge: the common [GamePage] with its painter,
/// the record beside the score (RN-HM-70) and no tray, so the board grows
/// down to the actions (D-66).
///
/// A swipe anywhere on the board slides it towards the direction closest
/// to the swipe's angle (HM-01). When a slide moves tiles, [MergeMoveTimeline]
/// and [MergeAnimationPainter] animate the slide, merge pop and spawn; when a
/// swipe is blocked, the board gives a brief directional micro-nudge bounce.
///
/// It reads the `GameCubit` of Hexa Merge above it.
final class MergeGameScreen<C extends Coord> extends StatefulWidget {
  /// The screen of a game drawn with [layout].
  const MergeGameScreen({
    required this.layout,
    required this.sounds,
    required this.howToPlay,
    this.modifiers,
    super.key,
  });

  /// The modifiers the game plays with, or `null` if it has none: the
  /// screen then draws none and has no line about them (RN-HM-100).
  final MergeModifiers? modifiers;

  /// What each event of the game sounds like (D-166).
  final EventSounds sounds;

  /// What "How to play" explains (NAV-05).
  final HowToPlay howToPlay;

  /// Where the topology draws each cell.
  final TopologyLayout<C> layout;

  @override
  State<MergeGameScreen<C>> createState() => _MergeGameScreenState<C>();
}

final class _MergeGameScreenState<C extends Coord>
    extends State<MergeGameScreen<C>>
    with SingleTickerProviderStateMixin {
  /// Built with the first state, which brings the topology and the cells.
  SwipeDirection<C>? _directions;

  late final AnimationController _nudgeController = AnimationController(
    vsync: this,
    duration: AppMotion.nudge,
  );
  Offset _nudgeDirection = Offset.zero;

  SwipeDirection<C> _directionsOn(MergeState<C> state) => _directions ??=
      SwipeDirection(state.board.topology, widget.layout, state.board.cells);

  @override
  void didUpdateWidget(MergeGameScreen<C> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layout != widget.layout) _directions = null;
  }

  @override
  void dispose() {
    _nudgeController.dispose();
    super.dispose();
  }

  Future<void> _handleSlide(
    GameCubit<C, Tile, MergeMove<C>, MergeState<C>> cubit,
    Direction direction,
    Offset swipeDelta,
  ) async {
    await cubit.submit(Slide(direction));
    if (!mounted) return;
    final current = cubit.state;
    if (current case GameReady(rejection: _?)) {
      _triggerNudge(swipeDelta);
    }
  }

  void _triggerNudge(Offset swipeDelta) {
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduced) return;
    final distance = swipeDelta.distance;
    if (distance <= 0) return;
    _nudgeDirection = swipeDelta / distance;
    _nudgeController.forward(from: 0);
  }

  Offset _nudgeOffset() {
    if (!_nudgeController.isAnimating) return Offset.zero;
    final t = _nudgeController.value;
    final strength = math.sin(math.pi * Curves.easeOut.transform(t));
    return _nudgeDirection * (AppSizes.nudgeDistance * strength);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context
        .read<GameCubit<C, Tile, MergeMove<C>, MergeState<C>>>();
    final colors = HexaColors.of(context);
    final cellPainter = MergeCellPainter(colors);
    return GameCubitPresenterScope<C, Tile, MergeMove<C>, MergeState<C>>(
      builder: (context, presenter) =>
          GamePage<C, Tile, MergeMove<C>, GameEvent<C>, MergeState<C>>(
            presenter: presenter,
            powerTexts: _mergePowerTexts,
            titleOf: (texts) => texts.gameTitleHexaMerge,
            accent: colors.gameMerge,
            layout: widget.layout,
            boardSurfaceOf: (_, state) => boardSurfaceOfBoard(state.board),
            soundOf: eventSoundResolverOf(widget.sounds),
            howToPlay: widget.howToPlay,
            cellPainter: cellPainter,
            showsRecord: true,
            overlayOf: (previousBoard, _, _, state, events) {
              final timeline = MergeMoveTimeline.of(
                previousBoard,
                state,
                domainEventsOf(events),
              );
              if (timeline == null) return null;
              return adaptMoveOverlay(
                MoveOverlay<C, Tile, GameEvent<C>>(
                  timeline: timeline,
                  buildPainter: (geometry, progress) =>
                      MergeAnimationPainter<C>(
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
                    (true, _) => texts.mergeDefeatNewRecordBody(
                      state.highestTile,
                      scoreText(texts, state.score),
                    ),
                    (false, final record?) => texts.mergeDefeatBody(
                      state.highestTile,
                      scoreText(texts, record),
                    ),
                    // A record that could not be read is not named (D-258).
                    (false, null) => texts.mergeDefeatUnknownRecordBody(
                      state.highestTile,
                    ),
                  }),
                  scoreStatsOf(data),
                ];
              },
            ),
            statusOf: switch (widget.modifiers) {
              null => null,
              final modifiers => (context, state) => MergeModifiersStatus<C>(
                state: state,
                modifiers: modifiers,
              ),
            },
            boardDecoratorOf: (context, state, geometry, board) =>
                AnimatedBuilder(
                  animation: _nudgeController,
                  builder: (context, child) =>
                      Transform.translate(offset: _nudgeOffset(), child: child),
                  child: _SwipeArea(
                    directionOf: _directionsOn(state).of,
                    onSlide: (direction, delta) =>
                        _handleSlide(cubit, direction, delta),
                    child: MergeModifiersLayer<C>(
                      state: state,
                      geometry: geometry,
                      board: board,
                    ),
                  ),
                ),
          ),
    );
  }
}

/// Reads a swipe over [child] and gives the direction closest to it.
///
/// The swipe goes from where the finger touched the board to where it
/// lifted, both in global coordinates: it counts the stretch the finger
/// moved before the drag was recognized (the slop of the platform), so a
/// short or quick swipe keeps its angle. A touch that never passes the slop
/// is not a drag and plays nothing.
final class _SwipeArea extends StatefulWidget {
  const _SwipeArea({
    required this.directionOf,
    required this.onSlide,
    required this.child,
  });

  /// The direction of a swipe, or `null` if it has none.
  final Direction? Function(Offset swipe) directionOf;

  /// Plays the slide towards a direction, passing the raw swipe delta.
  final void Function(Direction direction, Offset delta) onSlide;
  final Widget child;

  @override
  State<_SwipeArea> createState() => _SwipeAreaState();
}

final class _SwipeAreaState extends State<_SwipeArea> {
  /// Where the finger touched the board, in global coordinates.
  Offset? _start;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onPanDown: (details) => _start = details.globalPosition,
    onPanCancel: () => _start = null,
    onPanEnd: (details) {
      final start = _start;
      _start = null;
      if (start == null) return;
      final delta = details.globalPosition - start;
      if (widget.directionOf(delta) case final direction?) {
        widget.onSlide(direction, delta);
      }
    },
    child: widget.child,
  );
}

/// What the powers of this game are called (RN-POD-40, 41).
PowerText _mergePowerTexts(AppLocalizations texts, String id) => switch (id) {
  'merge-hammer' => (
    name: texts.powerMergeHammerName,
    instruction: texts.powerMergeHammerInstruction,
  ),
  'merge-swap' => (
    name: texts.powerMergeSwapName,
    instruction: texts.powerMergeSwapInstruction,
  ),
  'merge-broom' => (
    name: texts.powerMergeBroomName,
    instruction: texts.powerMergeBroomInstruction,
  ),
  _ => (name: id, instruction: ''),
};
