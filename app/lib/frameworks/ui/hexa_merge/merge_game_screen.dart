import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../../adapters/presentation/game/game_cubit.dart';
import '../../theme/app_colors.dart';
import '../board/topology_layout.dart';
import '../game/game_page.dart';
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
  const MergeGameScreen({required this.layout, super.key});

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
      accent: AppColors.hexaMerge,
      layout: widget.layout,
      cellPainter: const MergeCellPainter(),
      showsRecord: true,
      boardDecoratorOf: (context, state, geometry, board) => _SwipeArea(
        directionOf: _directionsOn(state).of,
        onSlide: (direction) => cubit.submit(Slide(direction)),
        child: board,
      ),
    );
  }
}

/// Reads a swipe over [child] and gives the direction closest to it.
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
  /// How far the finger moved since it started the swipe.
  Offset _moved = Offset.zero;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onPanStart: (_) => _moved = Offset.zero,
    onPanUpdate: (details) => _moved += details.delta,
    onPanEnd: (_) {
      if (widget.directionOf(_moved) case final direction?) {
        widget.onSlide(direction);
      }
      _moved = Offset.zero;
    },
    child: widget.child,
  );
}
