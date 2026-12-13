import 'package:hexa_engine/hexa_engine.dart';

import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_completion.dart';
import '../game_owner.dart';
import '../ports/saved_game_repository.dart';

/// Keeps playing after a victory that allows it, such as reaching the
/// target tile of Hexa Merge (RN-COM-31, RN-HM-51), and saves the game.
///
/// One is built per game, around its [GameSession]. `ApplyMoveUseCase`
/// neither saves nor deletes a game whose victory lets the player go on:
/// this use case saves it once the player chooses to, so a game left on the
/// victory notice is not continued later as if it were being played
/// (D-112). In any other phase it returns a [RuleFailure] with
/// [cannotContinue] and changes nothing.
final class ContinuePlayingUseCase<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<(), GamePhase> {
  /// Continues the game of [_session], saving it under the key of
  /// [_owner] (D-243).
  ContinuePlayingUseCase(
    this._session,
    this._savedGames,
    this._owner, {
    this._completion,
  });

  /// The [RuleFailure] code when the game is not at a victory that lets the
  /// player go on.
  static const cannotContinue = 'cannot-continue';

  final GameSession<C, TCell, TMove, TState> _session;
  final ISavedGameRepository<TState> _savedGames;
  final GameOwner _owner;
  final GameCompletion<TState>? _completion;

  @override
  Future<Either<AppFailure, GamePhase>> execute(() command) async {
    final engine = _session.engine;
    if (engine.phase case VictoryPhase(canContinue: true)) {
      final completion = _completion;
      if (completion != null && completion.awaitingPayment) {
        final choice = await completion.choose(
          engine.state,
          continuing: _session.snapshot(),
        );
        if (choice case Left(:final value)) return Left(value);
        engine.continuePlaying();
        return Right(engine.phase);
      }
      engine.continuePlaying();
      _savedGames.scheduleSave(_owner.key, _session.snapshot());
      return Right(engine.phase);
    }
    return const Left(RuleFailure(cannotContinue));
  }
}
