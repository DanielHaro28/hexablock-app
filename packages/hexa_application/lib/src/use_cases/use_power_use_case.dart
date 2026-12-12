import 'package:hexa_engine/hexa_engine.dart';

import '../active_game_session.dart';
import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_owner.dart';
import '../ports/clock.dart';
import '../ports/saved_game_repository.dart';
import '../ports/spend_ledger_repository.dart';
import '../ports/unit_of_work.dart';
import '../progress.dart';
import '../wallet.dart';
import 'get_wallet_use_case.dart';

/// A power selected in the presenter and the move built by its variant.
typedef UsePower<TMove> = ({String powerId, TMove move});

/// Plays one paid power of any variant (RN-POD-11 to 13, RN-ECO-37).
final class UsePowerUseCase<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<UsePower<TMove>, GameTurnOutcome<C, TState>> {
  UsePowerUseCase(
    this._activeSession,
    this._savedGames,
    this._owner,
    this._wallet,
    this._ledger,
    this._unitOfWork,
    this._clock,
    this._newSpendId, {
    this._saves = true,
  });

  static const cannotPay = 'cannot-pay';
  static const savingRequired = 'saving-required';
  static const invalidPower = 'invalid-power';

  final ActiveGameSession<C, TCell, TMove, TState> _activeSession;
  final ISavedGameRepository<TState> _savedGames;
  final GameOwner _owner;
  final GetWalletUseCase _wallet;
  final ISpendLedgerRepository _ledger;
  final IUnitOfWork _unitOfWork;
  final IClock _clock;
  final String Function() _newSpendId;
  final bool _saves;

  @override
  Future<Either<AppFailure, GameTurnOutcome<C, TState>>> execute(
    UsePower<TMove> command,
  ) async {
    if (!_saves) return const Left(RuleFailure(savingRequired));
    final session = _activeSession.currentSession;
    if (session == null) {
      return const Left(RuleFailure(ActiveGameSession.noActiveSession));
    }
    final completion = _activeSession.currentCompletion;
    final engine = session.engine;
    final (:powerId, :move) = command;
    final power = engine.powers?.powerOf(move);
    if (power == null || power.id != powerId) {
      return const Left(RuleFailure(invalidPower));
    }
    if (engine.check(move) case final reason?) {
      final snapshot = _activeSession.snapshot;
      if (snapshot == null) {
        return const Left(RuleFailure(ActiveGameSession.noActiveSession));
      }
      return Right(
        GameTurnOutcome(
          move: RejectedMove(
            reason,
            List.unmodifiable([MoveRejected<C>(reason)]),
          ),
          snapshot: snapshot,
        ),
      );
    }

    final key = _owner.key;
    final profile = key.profile;
    late Wallet wallet;
    late SpendEntry spend;
    Future<RuleFailure?> prepareSpend({SpendEntry? previous}) async {
      if (!await _owner.isActive()) return const RuleFailure(GameOwner.changed);
      wallet = await _wallet.forProfile(profile);
      final cost = wallet.powerCost(powerId);
      if (cost == null) return const RuleFailure(cannotPay);
      spend = SpendEntry(
        id: previous?.id ?? _newSpendId(),
        kind: SpendKind.power,
        item: powerId,
        jars: cost.jars,
        units: cost.units,
        createdAt: previous?.createdAt ?? _clock.now(),
      );
      return null;
    }

    return _activeSession.runTurn(() async {
      VariantProgress? kept;
      final answer = await engine
          .submitWith<Either<AppFailure, MoveResult<C, TState>>>(
            move,
            (play) async {
              return _savedGames.ordered(
                key,
                () => _unitOfWork.runEither<MoveResult<C, TState>>(() async {
                  final failure = await prepareSpend();
                  if (failure != null) return Left(failure);
                  final result = await play();
                  if (result is AcceptedMove<C, TState>) {
                    switch (result.outcome) {
                      case Defeat(canRescue: false) ||
                          Victory(canContinue: false):
                        final prepared = completion?.prepare(
                          result.state,
                          result.outcome,
                          activeTime: session.timer?.activeTime,
                        );
                        await _ledger.append(profile, spend);
                        kept = await completion?.consolidate(prepared);
                        await _savedGames.writeImmediately(key, null);
                      case Victory(canContinue: true):
                        if (completion == null) {
                          return const Left(RuleFailure(savingRequired));
                        }
                      case Ongoing() || Defeat(canRescue: true):
                        await _ledger.append(profile, spend);
                        await _savedGames.writeImmediately(
                          key,
                          session.snapshotAfter(
                            result,
                            changesBoard: power.changesBoard,
                          ),
                        );
                    }
                  }
                  return Right(result);
                }),
              );
            },
            canRescue: (powers) => powers.any(
              (power) => wallet.powerCost(power.id, after: spend) != null,
            ),
            shouldCommit: (result) =>
                result is Right<AppFailure, MoveResult<C, TState>>,
          );
      if (answer case Right(
        value: AcceptedMove(outcome: Victory(canContinue: true)),
      )) {
        completion?.deferPayment(() async {
          final failure = await prepareSpend(previous: spend);
          if (failure != null) return failure;
          await _ledger.append(profile, spend);
          return null;
        });
      }
      if (kept != null) completion?.publish(kept);
      final snapshot = _activeSession.snapshot;
      if (snapshot == null) {
        return const Left(RuleFailure(ActiveGameSession.noActiveSession));
      }
      return answer.map(
        (moveResult) => GameTurnOutcome(
          move: moveResult,
          snapshot: snapshot,
          progress: completion?.progress,
          completedLevelId: completion?.levelId,
          completionFailure: completion?.failure,
        ),
      );
    });
  }
}
