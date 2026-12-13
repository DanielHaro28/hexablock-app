import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import 'game_cubit.dart';
import 'game_presentation_adapter.dart';
import 'game_presentation_models.dart';
import 'game_presenter.dart';
import 'game_screen_state.dart';

/// Resolves a contextual move preview using the current domain [state] when the
/// visual preview depends on board/tray geometry (e.g. Lines and Fit, T-35).
typedef ContextualPreviewResolver<TState, TMove, TPreviewVisual> =
    MovePreviewViewModel<TPreviewVisual>? Function(
      TState state,
      TMove move,
      RejectionReason? rejection,
    );

/// Generic Layer 3 presenter bridging [GameCubit] to [IGamePresenter] via
/// [GameProjector] and [GamePresentationAdapter] (T-33, T-35, DRY).
class ProjectedGamePresenter<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>,
  TCellData,
  TEventData,
  TPreviewData,
  TExtra,
  TCellVisual,
  TEventVisual,
  TPreviewVisual,
  TExtraVisual
>
    implements
        IPowerGamePresenter<String>,
        IGamePresenter<
          TCellVisual,
          TPreviewVisual,
          TEventVisual,
          TExtraVisual
        > {
  ProjectedGamePresenter({
    required this._cubit,
    required this._decodeCell,
    required IVariantProjectionMapper<
      C,
      TCell,
      TMove,
      TState,
      TCellData,
      TEventData,
      TPreviewData,
      TExtra
    >
    projectionMapper,
    required IVariantPresentationMapper<
      TCellData,
      TEventData,
      TPreviewData,
      TExtra,
      TCellVisual,
      TEventVisual,
      TPreviewVisual,
      TExtraVisual
    >
    presentationMapper,
    this._previewResolver,
  }) : _projector = GameProjector(projectionMapper),
       _adapter = GamePresentationAdapter(presentationMapper);

  final C Function(String) _decodeCell;

  @override
  Future<void> usePower(
    String powerId, [
    PowerTargetInput<String> target = const NoPowerTarget(),
  ]) => switch (target) {
    NoPowerTarget() => _cubit.usePower(powerId),
    CellPowerTarget(:final cell) => _cubit.usePower(powerId, _decodeCell(cell)),
    TwoCellsPowerTarget(:final first, :final second) => _cubit.usePower(
      powerId,
      (_decodeCell(first), _decodeCell(second)),
    ),
    TrayPiecePowerTarget(:final index) => _cubit.usePower(powerId, index),
  };

  @override
  Future<void> endRescue() => _cubit.endRescue();

  final GameCubit<C, TCell, TMove, TState> _cubit;
  final GameProjector<
    C,
    TCell,
    TMove,
    TState,
    TCellData,
    TEventData,
    TPreviewData,
    TExtra
  >
  _projector;
  final GamePresentationAdapter<
    TCellData,
    TEventData,
    TPreviewData,
    TExtra,
    TCellVisual,
    TEventVisual,
    TPreviewVisual,
    TExtraVisual
  >
  _adapter;
  final ContextualPreviewResolver<TState, TMove, TPreviewVisual>?
  _previewResolver;

  GameScreenState<C, TMove, TState>? _lastScreen;
  GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>?
  _lastView;
  List<GameEvent<C>>? _lastEvents;
  int _eventBatchId = 0;

  /// Exposes the wrapped [GameCubit] for variant-specific presenter methods in
  /// subclasses.
  GameCubit<C, TCell, TMove, TState> get cubit => _cubit;

  /// Exposes the current domain state if the game is ready, or `null`.
  TState? get currentDomainState => switch (_cubit.state) {
    GameReady(:final state) => state,
    _ => null,
  };

  @override
  GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
  get viewState => _adapt(_cubit.state);

  @override
  late final Stream<
    GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
  >
  viewStream = _cubit.stream.map(_adapt);

  @override
  bool get isClosed => _cubit.isClosed;

  @override
  bool get keepsRecord => _cubit.keepsRecord;

  @override
  bool get offersNewGame => _cubit.offersNewGame;

  @override
  Duration? get activeTime => _cubit.activeTime;

  @override
  Future<bool> canReturnToGame() => _cubit.canReturnToGame();

  @override
  Future<void> pause() => _cubit.pause();

  @override
  Future<void> resume() => _cubit.resume();

  @override
  Future<bool> restart() => _cubit.restart();

  @override
  Future<bool> leave() => _cubit.leave();

  @override
  Future<void> undo() => _cubit.undo();

  @override
  Future<void> redo() => _cubit.redo();

  @override
  Future<void> newGame() => _cubit.newGame();

  @override
  Future<void> continuePlaying() => _cubit.continuePlaying();

  /// Submits a variant [move] to the cubit.
  Future<void> submitDomainMove(TMove move) => _cubit.submit(move);

  /// Requests a move preview for [move].
  Future<void> previewDomainMove(TMove move) => _cubit.preview(move);

  /// Clears the active move preview.
  void clearDomainPreview() => _cubit.clearPreview();

  GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual> _adapt(
    GameScreenState<C, TMove, TState> screen,
  ) {
    if (identical(screen, _lastScreen) && _lastView != null) {
      return _lastView!;
    }
    final adapted = switch (screen) {
      GameLoading() =>
        GameViewLoading<
          TCellVisual,
          TPreviewVisual,
          TEventVisual,
          TExtraVisual
        >(),
      GameNotStarted(:final failure) =>
        GameViewNotStarted<
          TCellVisual,
          TPreviewVisual,
          TEventVisual,
          TExtraVisual
        >(failure),
      GameReady() => _adaptReady(screen),
    };
    _lastScreen = screen;
    _lastView = adapted;
    return adapted;
  }

  GameViewReady<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
  _adaptReady(GameReady<C, TMove, TState> screen) {
    final events = screen.events;
    if (events.isNotEmpty && !identical(events, _lastEvents)) {
      _eventBatchId++;
      _lastEvents = events;
    }
    final preview = screen.preview;
    final rejection = screen.rejection;
    return _adapter.fromState(
      _projector.projectSnapshot(screen.snapshot),
      events: _projector
          .projectEvents(events)
          .map(_adapter.adaptEvent)
          .toList(),
      eventBatchId: _eventBatchId,
      rejection: rejection == null
          ? null
          : _adapter.adaptRejection(_projector.projectRejection(rejection)),
      failure: screen.failure,
      record: screen.record,
      recordKnown: screen.recordKnown,
      newRecord: screen.newRecord,
      bestAttempt: screen.bestAttempt,
      preview: preview == null
          ? null
          : _previewResolver != null
          ? _previewResolver(screen.state, preview.move, preview.rejection)
          : _adapter.fromPreview(
              _projector.projectPreview(preview.move, preview.rejection),
            ),
    );
  }
}
