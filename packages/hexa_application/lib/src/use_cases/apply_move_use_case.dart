import 'package:hexa_engine/hexa_engine.dart';

import '../active_game_session.dart';
import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_owner.dart';
import '../ports/saved_game_repository.dart';
import 'get_wallet_use_case.dart';
import 'use_power_use_case.dart';

/// Plays a move of any variant and keeps the saved game up to date
/// (RF-10, RN-COM-20 to 25, RN-COM-33, RNF-07).
final class ApplyMoveUseCase<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<TMove, GameTurnOutcome<C, TState>> {
  /// Plays the moves of [_activeSession], saving it under the key of
  /// [_owner] (D-243).
  ApplyMoveUseCase(
    this._activeSession,
    this._savedGames,
    this._owner, {
    this._wallet,
    this._saves = true,
  });

  final ActiveGameSession<C, TCell, TMove, TState> _activeSession;
  final ISavedGameRepository<TState> _savedGames;
  final GameOwner _owner;
  final GetWalletUseCase? _wallet;
  final bool _saves;

  @override
  Future<Either<AppFailure, GameTurnOutcome<C, TState>>> execute(
    TMove command,
  ) async {
    final session = _activeSession.currentSession;
    if (session == null) {
      return const Left(RuleFailure(ActiveGameSession.noActiveSession));
    }
    final engine = session.engine;
    if (engine.powers?.powerOf(command) != null) {
      return const Left(RuleFailure(UsePowerUseCase.invalidPower));
    }
    final wallet = _wallet;
    final completion = _saves ? _activeSession.currentCompletion : null;
    return _activeSession.runTurn(() async {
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
                    session.timer?.activeTime,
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
            _savedGames.scheduleSave(_owner.key, session.snapshot());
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
      final snapshot = _activeSession.snapshot;
      if (snapshot == null) {
        return const Left(RuleFailure(ActiveGameSession.noActiveSession));
      }
      return Right(
        GameTurnOutcome(
          move: result,
          snapshot: snapshot,
          progress: completion?.progress,
          completedLevelId: completion?.levelId,
          completionFailure: completion?.failure,
        ),
      );
    });
  }
}
