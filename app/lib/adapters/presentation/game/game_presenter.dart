import 'game_presentation_models.dart';

/// Engine- and Flutter-independent presenter contract consumed by `GamePage`
/// (T-34, ARQ-03 §4).
abstract interface class IGamePresenter<
  TCellVisual,
  TPreviewVisual,
  TEventVisual,
  TExtraVisual
> {
  GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
  get viewState;

  Stream<GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>>
  get viewStream;

  bool get isClosed;

  bool get keepsRecord;

  bool get offersNewGame;

  Duration? get activeTime;

  Future<bool> canReturnToGame();

  Future<void> pause();

  Future<void> resume();

  Future<bool> restart();

  Future<bool> leave();

  Future<void> undo();

  Future<void> redo();

  Future<void> newGame();

  Future<void> continuePlaying();
}

/// Typed target passed when using a power from UI without exposing engine
/// move types (T-34, POD-03).
sealed class PowerTargetInput<C> {
  const PowerTargetInput();
}

/// Power without target.
final class NoPowerTarget<C> extends PowerTargetInput<C> {
  const NoPowerTarget();
}

/// Power targeting a single cell [cell].
final class CellPowerTarget<C> extends PowerTargetInput<C> {
  const CellPowerTarget(this.cell);

  final C cell;
}

/// Power targeting two cells [first] and [second].
final class TwoCellsPowerTarget<C> extends PowerTargetInput<C> {
  const TwoCellsPowerTarget(this.first, this.second);

  final C first;
  final C second;
}

/// Power targeting a tray piece at [index].
final class TrayPiecePowerTarget<C> extends PowerTargetInput<C> {
  const TrayPiecePowerTarget(this.index);

  final int index;
}

/// Optional capability contract for presenters supporting powers and rescue
/// (T-34, POD-03).
abstract interface class IPowerGamePresenter<C> {
  Future<void> usePower(
    String powerId, [
    PowerTargetInput<C> target = const NoPowerTarget(),
  ]);

  Future<void> endRescue();
}
