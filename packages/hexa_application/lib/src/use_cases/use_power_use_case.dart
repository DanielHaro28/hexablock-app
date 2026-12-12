import 'package:hexa_engine/hexa_engine.dart';

import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_owner.dart';
import '../ports/clock.dart';
import '../ports/saved_game_repository.dart';
import '../ports/spend_ledger_repository.dart';
import '../ports/unit_of_work.dart';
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
    implements ICommandService<UsePower<TMove>, MoveResult<C, TState>> {
  UsePowerUseCase(
    this._session,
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

  final GameSession<C, TCell, TMove, TState> _session;
  final ISavedGameRepository<TState> _savedGames;
  final GameOwner _owner;
  final GetWalletUseCase _wallet;
  final ISpendLedgerRepository _ledger;
  final IUnitOfWork _unitOfWork;
  final IClock _clock;
  final String Function() _newSpendId;
  final bool _saves;

  @override
  Future<Either<AppFailure, MoveResult<C, TState>>> execute(
    UsePower<TMove> command,
  ) async {
    if (!_saves) return const Left(RuleFailure(savingRequired));
    final engine = _session.engine;
    final (:powerId, :move) = command;
    final power = engine.powers?.powerOf(move);
    if (power == null || power.id != powerId) {
      return const Left(RuleFailure(invalidPower));
    }
    if (engine.check(move) case final reason?) {
      return Right(
        RejectedMove(reason, List.unmodifiable([MoveRejected<C>(reason)])),
      );
    }

    final key = _owner.key;
    final profile = key.profile;
    late Wallet wallet;
    late SpendEntry spend;
    return engine.submitWith<Either<AppFailure, MoveResult<C, TState>>>(
      move,
      (play) async {
        // The queued writes run outside the transaction and must finish
        // before the paid move replaces the saved game.
        await _savedGames.flush(key: key);
        return _unitOfWork.runEither(() async {
          if (!await _owner.isActive()) {
            return const Left(RuleFailure(GameOwner.changed));
          }
          wallet = await _wallet.forProfile(profile);
          final cost = wallet.powerCost(powerId);
          if (cost == null) return const Left(RuleFailure(cannotPay));
          spend = SpendEntry(
            id: _newSpendId(),
            kind: SpendKind.power,
            item: powerId,
            jars: cost.jars,
            units: cost.units,
            createdAt: _clock.now(),
          );
          final result = await play();
          if (result is AcceptedMove<C, TState>) {
            await _ledger.append(profile, spend);
            final saved = switch (result.outcome) {
              Defeat(canRescue: false) || Victory(canContinue: false) => null,
              _ => _session.snapshotAfter(
                result,
                changesBoard: power.changesBoard,
              ),
            };
            await _savedGames.writeImmediately(key, saved);
          }
          return Right(result);
        });
      },
      canRescue: (powers) => powers.any(
        (power) => wallet.powerCost(power.id, after: spend) != null,
      ),
      shouldCommit: (result) =>
          result is Right<AppFailure, MoveResult<C, TState>>,
    );
  }
}
