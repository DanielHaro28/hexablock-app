import 'package:hexa_engine/hexa_engine.dart';

import '../active_game_session.dart';
import '../command_service.dart';
import '../either.dart';
import '../errors.dart';

/// Disposes the active game session when the screen closes (T-32).
final class CloseGameUseCase<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<(), ()> {
  const CloseGameUseCase(this._activeSession);

  final ActiveGameSession<C, TCell, TMove, TState> _activeSession;

  @override
  Future<Either<AppFailure, ()>> execute(() command) async {
    await _activeSession.dispose();
    return const Right(());
  }
}
