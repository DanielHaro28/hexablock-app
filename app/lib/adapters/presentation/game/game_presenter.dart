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
