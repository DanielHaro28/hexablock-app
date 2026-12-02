import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/app_motion.dart';
import '../game/move_animation.dart';

/// The frames that show the cascade of a Hexa Sort move, one transfer after
/// the other and tile by tile, with the goals it meets (RN-HS-45, D-190,
/// "Movimiento" in the design).
///
/// They start from the board right after the stack was placed, held for
/// [AppMotion.place]. Each [StackTransferred] then moves its tiles one by
/// one, [AppMotion.tileInterval] apart, and its last tile stays for
/// [AppMotion.transfer]. Each [GoalCompleted] takes its block off the
/// board for [AppMotion.clear] (RN-HS-50). No rule runs here: the boards
/// on the way come from the board of the game, going back through the
/// events.
abstract final class SortTransferFrames {
  /// The frames of the cascade in [events] that left [state], or none when
  /// no block moved.
  static List<BoardFrame<C, ColorStack>> of<C extends Coord>(
    SortState<C> state,
    List<GameEvent<C>> events,
  ) {
    final steps = [
      for (final event in events.whereType<SortEvent<C>>())
        if (event is StackTransferred<C> || event is GoalCompleted<C>) event,
    ];
    if (steps.isEmpty) return const [];
    var board = state.board;
    for (final step in steps.reversed) {
      final before = switch (step) {
        StackTransferred<C>() => _beforeTransfer(board, step),
        GoalCompleted<C>() => _beforeGoal(board, step),
        StackPlaced<C>() || StackOffered<C>() => board,
      };
      if (before == null) return const [];
      board = before;
    }
    final frames = [BoardFrame(board, AppMotion.place)];
    for (final step in steps) {
      frames.addAll(switch (step) {
        StackTransferred<C>() => _transferFrames(frames.last.board, step),
        GoalCompleted<C>() => [_goalFrame(frames.last.board, step)],
        StackPlaced<C>() || StackOffered<C>() => const [],
      });
    }
    return frames;
  }

  /// The tiles of [transfer] leaving its origin one by one, from [board].
  static List<BoardFrame<C, ColorStack>> _transferFrames<C extends Coord>(
    Board<C, ColorStack> board,
    StackTransferred<C> transfer,
  ) {
    final origin = board.cell(transfer.origin)?.tiles ?? const [];
    final destination = board.cell(transfer.destination);
    return [
      for (var moved = 1; moved <= transfer.count; moved++)
        BoardFrame(
          board.withCells({
            transfer.origin: _stack(origin.take(origin.length - moved)),
            transfer.destination: _withBlock(
              destination,
              transfer.color,
              moved,
            ),
          }),
          moved < transfer.count ? AppMotion.tileInterval : AppMotion.transfer,
        ),
    ];
  }

  /// [board] once the block of [goal] left it (RN-HS-50).
  static BoardFrame<C, ColorStack> _goalFrame<C extends Coord>(
    Board<C, ColorStack> board,
    GoalCompleted<C> goal,
  ) {
    final tiles = board.cell(goal.cell)?.tiles ?? const [];
    return BoardFrame(
      board.withCells({
        goal.cell: _stack(tiles.take(tiles.length - goal.count)),
      }),
      AppMotion.clear,
    );
  }

  /// [board] as it was before [transfer], or `null` if [board] does not
  /// end with the block it moved: then the move is drawn with no animation.
  static Board<C, ColorStack>? _beforeTransfer<C extends Coord>(
    Board<C, ColorStack> board,
    StackTransferred<C> transfer,
  ) {
    final destination =
        board.cell(transfer.destination)?.tiles ?? const <TileColor>[];
    final below = destination.length - transfer.count;
    if (below <= 0 ||
        destination.skip(below).any((tile) => tile != transfer.color)) {
      return null;
    }
    return board.withCells({
      transfer.destination: _stack(destination.take(below)),
      transfer.origin: _withBlock(
        board.cell(transfer.origin),
        transfer.color,
        transfer.count,
      ),
    });
  }

  /// [board] as it was before [goal]: its block back on its cell.
  static Board<C, ColorStack> _beforeGoal<C extends Coord>(
    Board<C, ColorStack> board,
    GoalCompleted<C> goal,
  ) => board.withCells({
    goal.cell: _withBlock(board.cell(goal.cell), goal.color, goal.count),
  });

  /// [stack] with [count] tiles of [color] on top, or only those tiles if
  /// the cell was empty.
  static ColorStack _withBlock(ColorStack? stack, TileColor color, int count) =>
      stack?.withBlockOnTop(color, count) ??
      ColorStack(List.filled(count, color));

  static ColorStack? _stack(Iterable<TileColor> tiles) =>
      tiles.isEmpty ? null : ColorStack(tiles);
}
