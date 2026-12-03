import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../theme/app_motion.dart';
import '../game/move_animation.dart';

/// The frames that show the cascade of a Hexa Sort move, one transfer after
/// the other and tile by tile (RN-HS-45, D-190, "Movimiento" in the
/// design).
///
/// They start from the board right after the stack was placed, held for
/// [AppMotion.place]. Each [StackTransferred] then moves its tiles one by
/// one, [AppMotion.tileInterval] apart, and its last tile stays for
/// [AppMotion.transfer]. No rule runs here: the boards on the way come
/// from the board of the game, going back through the events.
abstract final class SortTransferFrames {
  /// The frames of the cascade in [events] that left [state], or none when
  /// no block moved.
  static List<BoardFrame<C, ColorStack>> of<C extends Coord>(
    SortState<C> state,
    List<GameEvent<C>> events,
  ) {
    final transfers = events.whereType<StackTransferred<C>>().toList();
    if (transfers.isEmpty) return const [];
    var board = state.board;
    for (final transfer in transfers.reversed) {
      final before = _before(board, transfer);
      if (before == null) return const [];
      board = before;
    }
    final frames = [BoardFrame(board, AppMotion.place)];
    for (final transfer in transfers) {
      final origin = board.cell(transfer.origin)?.tiles ?? const [];
      final destination = board.cell(transfer.destination);
      for (var moved = 1; moved <= transfer.count; moved++) {
        board = board.withCells({
          transfer.origin: _stack(origin.take(origin.length - moved)),
          transfer.destination: _withBlock(destination, transfer.color, moved),
        });
        frames.add(
          BoardFrame(
            board,
            moved < transfer.count
                ? AppMotion.tileInterval
                : AppMotion.transfer,
          ),
        );
      }
    }
    return frames;
  }

  /// [board] as it was before [transfer], or `null` if [board] does not
  /// end with the block it moved: then the move is drawn with no animation.
  static Board<C, ColorStack>? _before<C extends Coord>(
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

  /// [stack] with [count] tiles of [color] on top, or only those tiles if
  /// the cell was empty.
  static ColorStack _withBlock(ColorStack? stack, TileColor color, int count) =>
      stack?.withBlockOnTop(color, count) ??
      ColorStack(List.filled(count, color));

  static ColorStack? _stack(Iterable<TileColor> tiles) =>
      tiles.isEmpty ? null : ColorStack(tiles);
}
