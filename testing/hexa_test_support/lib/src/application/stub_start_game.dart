import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

/// A start use case that opens a game on a given [state] (D-56) and installs
/// it into [activeSession] (T-32).
final class StubStartGame<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<StartOptions, GameSnapshot<C, TState>> {
  /// Starts every game on [state], played with [rules]; with [undoLimit],
  /// the game can undo that many turns (D-33).
  const StubStartGame(
    this.rules,
    this.state,
    this.activeSession, {
    this.undoLimit,
  });

  /// The rules of the game.
  final IGameRules<C, TCell, TMove, TState> rules;

  /// The state every game starts on.
  final TState state;

  /// The active session holder to install into.
  final ActiveGameSession<C, TCell, TMove, TState> activeSession;

  /// How many turns the game can undo, or `null` if it cannot undo.
  final int? undoLimit;

  @override
  Future<Either<AppFailure, GameSnapshot<C, TState>>> execute(
    StartOptions command,
  ) async {
    if (command is ContinueSaved) {
      return const Left(RuleFailure(StartGameUseCase.noSavedGame));
    }
    // Its powers, as the variant factories give them to the engine.
    final engine = GameEngine(
      rules,
      state,
      powers: switch (rules) {
        final IPowerCapable<TState, TMove> powers => powers,
        _ => null,
      },
    );
    final session = switch (undoLimit) {
      null => GameSession(engine),
      final limit => GameSession(
        engine,
        undo: UndoHistory(engine, limit: limit),
      ),
    };
    final snapshot = await activeSession.install(session);
    if (snapshot == null) {
      return const Left(RuleFailure(ActiveGameSession.noActiveSession));
    }
    return Right(snapshot);
  }
}
