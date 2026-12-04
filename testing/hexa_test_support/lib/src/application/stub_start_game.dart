import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

/// A start use case that opens a game on a given [state] (D-56): a widget
/// test of any variant sets the board and the tray it needs, with no
/// generator involved.
///
/// It plays with [rules] and ignores the start options.
final class StubStartGame<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements
        ICommandService<StartOptions, GameSession<C, TCell, TMove, TState>> {
  /// Starts every game on [state], played with [rules]; with [undoLimit],
  /// the game can undo that many turns (D-33).
  const StubStartGame(this.rules, this.state, {this.undoLimit});

  /// The rules of the game.
  final IGameRules<C, TCell, TMove, TState> rules;

  /// The state every game starts on.
  final TState state;

  /// How many turns the game can undo, or `null` if it cannot undo.
  final int? undoLimit;

  @override
  Future<Either<AppFailure, GameSession<C, TCell, TMove, TState>>> execute(
    StartOptions command,
  ) async {
    final engine = GameEngine(rules, state);
    return Right(switch (undoLimit) {
      null => GameSession(engine),
      final limit => GameSession(
        engine,
        undo: UndoHistory(engine, limit: limit),
      ),
    });
  }
}
