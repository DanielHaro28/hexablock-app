import 'package:hexa_engine/hexa_engine.dart';

import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_completion.dart';
import '../game_owner.dart';
import '../ports/saved_game_repository.dart';
import 'get_wallet_use_case.dart';
import 'use_power_use_case.dart';

/// Plays a move of any variant and keeps the saved game up to date
/// (RF-10, RN-COM-20 to 25, RN-COM-33, RNF-07).
///
/// One is built per game, around its [GameSession]. The engine plays the
/// move synchronously (D-32); then, once `submit` returned, so that the
/// snapshot has the turn (D-113):
///
/// - a game that goes on or offers rescue is saved, without waiting (D-37);
/// - a game that ended is removed (RN-COM-35, D-110);
/// - a victory that lets the player keep playing is neither, because
///   `ContinuePlayingUseCase` saves it if they do (D-112);
/// - a rejected move changes nothing (RN-COM-21).
final class ApplyMoveUseCase<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<TMove, MoveResult<C, TState>> {
  /// Plays the moves of [_session], saving it under the key of
  /// [_owner] (D-243).
  ApplyMoveUseCase(
    this._session,
    this._savedGames,
    this._owner, {
    this._wallet,
    this._completion,
    this._saves = true,
  });

  final GameSession<C, TCell, TMove, TState> _session;
  final ISavedGameRepository<TState> _savedGames;
  final GameOwner _owner;
  final GetWalletUseCase? _wallet;
  final GameCompletion<TState>? _completion;
  final bool _saves;

  @override
  Future<Either<AppFailure, MoveResult<C, TState>>> execute(
    TMove command,
  ) async {
    final engine = _session.engine;
    if (engine.powers?.powerOf(command) != null) {
      return const Left(RuleFailure(UsePowerUseCase.invalidPower));
    }
    final wallet = _wallet;
    final completion = _saves ? _completion : null;
    final result = engine.powers == null && completion == null
        ? engine.submit(command)
        : await engine.submitWith(
            command,
            (play) async {
              final prepared = await play();
              if (prepared case AcceptedMove(
                :final state,
                outcome: final outcome &&
                    (Defeat(canRescue: false) || Victory(canContinue: false)),
              )) {
                await completion?.finish(
                  state,
                  outcome,
                  _session.timer?.activeTime,
                );
              }
              return prepared;
            },
            canRescue: (powers) async {
              if (!_saves || wallet == null) return false;
              final funds = await wallet.forProfile(_owner.key.profile);
              return powers.any((power) => funds.powerCost(power.id) != null);
            },
          );
    if (_saves) {
      switch (result) {
        case AcceptedMove(outcome: Ongoing() || Defeat(canRescue: true)):
          _savedGames.scheduleSave(_owner.key, _session.snapshot());
        case AcceptedMove(
          outcome: Defeat(canRescue: false) || Victory(canContinue: false),
        ):
          if (completion == null) {
            final key = _owner.key;
            await _savedGames.ordered(
              key,
              () => _savedGames.writeImmediately(key, null),
            );
          }
        case AcceptedMove(outcome: Victory(canContinue: true)):
        case RejectedMove():
          break;
      }
    }
    return Right(result);
  }
}
