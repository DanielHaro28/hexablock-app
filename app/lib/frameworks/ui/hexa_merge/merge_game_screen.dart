import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../../adapters/presentation/game/game_cubit.dart';
import '../../audio/event_sounds.dart';
import '../../theme/hexa_colors.dart';
import '../board/topology_layout.dart';
import '../components/sheet_sections.dart';
import '../game/game_endings.dart';
import '../game/game_page.dart';
import '../game/how_to_play.dart';
import 'merge_cell_painter.dart';
import 'swipe_direction.dart';

/// The game screen of Hexa Merge: the common [GamePage] with its painter,
/// the record beside the score (RN-HM-70) and no tray, so the board grows
/// down to the actions (D-66).
///
/// A swipe anywhere on the board slides it towards the direction closest
/// to the swipe's angle (HM-01). The screen only sends the slide: whether it
/// changes the board, and what comes of it, is for the use case (RN-HM-31).
///
/// It reads the `GameCubit` of Hexa Merge above it.
final class MergeGameScreen<C extends Coord> extends StatefulWidget {
  /// The screen of a game drawn with [layout].
  const MergeGameScreen({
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
  State<MergeGameScreen<C>> createState() => _MergeGameScreenState<C>();
}

final class _MergeGameScreenState<C extends Coord>
    extends State<MergeGameScreen<C>> {
  /// Built with the first state, which brings the topology and the cells.
  SwipeDirection<C>? _directions;

  SwipeDirection<C> _directionsOn(MergeState<C> state) => _directions ??=
      SwipeDirection(state.board.topology, widget.layout, state.board.cells);

  @override
  void didUpdateWidget(MergeGameScreen<C> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layout != widget.layout) _directions = null;
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<GameCubit<C, Tile, Slide, MergeState<C>>>();
    return GamePage<C, Tile, Slide, MergeState<C>>(
      titleOf: (texts) => texts.gameTitleHexaMerge,
      accent: HexaColors.of(context).gameMerge,
      layout: widget.layout,
      sounds: widget.sounds,
      howToPlay: widget.howToPlay,
      cellPainter: MergeCellPainter(HexaColors.of(context)),
      showsRecord: true,
      endings: GameEndings(
        defeatSectionsOf: (data) {
          final SheetData(:texts, :state, :record, :newRecord) = data;
          return [
            SheetBody(
              newRecord
                  ? texts.mergeDefeatNewRecordBody(
                      state.highestTile,
                      state.score,
                    )
                  : texts.mergeDefeatBody(state.highestTile, record ?? 0),
            ),
            scoreStatsOf(data),
          ];
        },
      ),
      boardDecoratorOf: (context, state, geometry, board) => _SwipeArea(
        directionOf: _directionsOn(state).of,
        onSlide: (direction) => cubit.submit(Slide(direction)),
        child: board,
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

  /// Plays the slide towards a direction.
  final void Function(Direction direction) onSlide;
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
      if (widget.directionOf(details.globalPosition - start)
          case final direction?) {
        widget.onSlide(direction);
      }
    },
    child: widget.child,
  );
}
