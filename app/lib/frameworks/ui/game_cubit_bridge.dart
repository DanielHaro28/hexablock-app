import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../../adapters/presentation/game/game_cubit.dart';
import '../../adapters/presentation/game/game_cubit_presenter.dart';
import '../../adapters/presentation/game/game_presentation_models.dart';
import '../../adapters/presentation/game/game_presenter.dart';
import '../audio/event_sounds.dart';
import 'board/board_surface.dart';
import 'game/game_page.dart';
import 'game/move_animation.dart';
import 'game/move_timeline.dart';

/// Builds a [BoardSurface] from a domain [Board] for transitional variant
/// screens until T-35 migrates them to opaque `coordKey` surfaces.
BoardSurface<C, TCell> boardSurfaceOfBoard<
  C extends Coord,
  TCell extends Object
>(Board<C, TCell> board) => BoardSurface.fromEntries(board.cells, board.cell);

/// Adapts a domain [EventSounds] into a [GamePage] [EventSoundResolver].
EventSoundResolver<GameEvent<C>> eventSoundResolverOf<C extends Coord>(
  EventSounds sounds,
) =>
    (event) => switch (event) {
      VariantEventViewModel(:final visual) => sounds.soundOf(visual),
      _ => null,
    };

/// Adapts a domain [MoveOverlay] into a presentation [MoveOverlay].
MoveOverlay<C, TCell, GameEventViewModel<GameEvent<C>>>? adaptMoveOverlay<
  C extends Coord,
  TCell extends Object
>(MoveOverlay<C, TCell, GameEvent<C>>? overlay) {
  if (overlay == null) return null;
  return MoveOverlay<C, TCell, GameEventViewModel<GameEvent<C>>>(
    timeline: _ViewModelMoveTimeline<C, TCell>(overlay.timeline),
    buildPainter: overlay.buildPainter,
    decorateBoard: overlay.decorateBoard,
    hasReducedMotionTiming: overlay.hasReducedMotionTiming,
  );
}

final class _ViewModelMoveTimeline<C extends Coord, TCell extends Object>
    implements
        MoveTimeline<C, TCell, GameEventViewModel<GameEvent<C>>> {
  _ViewModelMoveTimeline(this._inner);

  final MoveTimeline<C, TCell, GameEvent<C>> _inner;

  @override
  Duration get duration => _inner.duration;

  @override
  List<TimelineCue<GameEventViewModel<GameEvent<C>>>> get cues => [
    for (final cue in _inner.cues)
      TimelineCue(at: cue.at, event: adaptGameEventViewModel(cue.event)),
  ];

  @override
  BoardSurface<C, TCell> boardAt(double t) => _inner.boardAt(t);

  @override
  Set<C> hiddenCellsAt(double t) => _inner.hiddenCellsAt(t);
}

/// Unwraps a [GameEventViewModel] back to its domain [GameEvent] for
/// transitional variant timelines until T-35 migrates them.
List<GameEvent<C>> domainEventsOf<C extends Coord>(
  List<GameEventViewModel<GameEvent<C>>> events,
) => [
  for (final event in events)
    switch (event) {
      PhaseChangedViewModel(:final from, :final to) => PhaseChanged<C>(
        _domainPhase(from),
        _domainPhase(to),
      ),
      ScoreChangedViewModel(:final from, :final to) => ScoreChanged<C>(
        from,
        to,
      ),
      StateRestoredViewModel() => StateRestored<C>(),
      MoveRejectedViewModel(:final rejection) => MoveRejected<C>(
        _KeyRejection(rejection.code),
      ),
      VariantEventViewModel(:final visual) => visual,
    },
];

GamePhase _domainPhase(GamePhaseViewModel phase) => switch (phase) {
  PlayingViewModel() => const PlayingPhase(),
  ResolvingViewModel() => const ResolvingPhase(),
  RescueViewModel() => const RescuePhase(),
  PausedViewModel(:final inRescue) => PausedPhase(inRescue: inRescue),
  VictoryViewModel(:final canContinue) => VictoryPhase(
    canContinue: canContinue,
  ),
  GameOverViewModel() => const GameOverPhase(),
};

final class _KeyRejection extends RejectionReason {
  const _KeyRejection(this.code);
  final String code;

  @override
  bool operator ==(Object other) =>
      other is _KeyRejection && other.code == code;

  @override
  int get hashCode => code.hashCode;
}

/// Caches a [GameCubitPresenter] for the active [GameCubit] across rebuilds so
/// `eventBatchId` stays monotonic (T-34).
final class GameCubitPresenterScope<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    extends StatefulWidget {
  const GameCubitPresenterScope({required this.builder, super.key});

  final Widget Function(
    BuildContext context,
    IGamePresenter<TCell, TMove, GameEvent<C>, TState> presenter,
  )
  builder;

  @override
  State<GameCubitPresenterScope<C, TCell, TMove, TState>> createState() =>
      _GameCubitPresenterScopeState<C, TCell, TMove, TState>();
}

final class _GameCubitPresenterScopeState<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    extends State<GameCubitPresenterScope<C, TCell, TMove, TState>> {
  GameCubit<C, TCell, TMove, TState>? _cubit;
  late GameCubitPresenter<C, TCell, TMove, TState> _presenter;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final cubit = context.read<GameCubit<C, TCell, TMove, TState>>();
    if (!identical(_cubit, cubit)) {
      _cubit = cubit;
      _presenter = GameCubitPresenter(cubit);
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _presenter);
}
