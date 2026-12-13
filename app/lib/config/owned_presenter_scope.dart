import 'package:flutter/widgets.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../adapters/presentation/game/game_cubit.dart';

/// Owns a [GameCubit] lifecycle for a variant screen and hands the screen a
/// domain-free presenter built from it (T-35).
final class OwnedPresenterScope<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>,
  TPresenter
>
    extends StatefulWidget {
  const OwnedPresenterScope({
    required this.createCubit,
    required this.createPresenter,
    required this.builder,
    super.key,
  });

  final GameCubit<C, TCell, TMove, TState> Function() createCubit;
  final TPresenter Function(GameCubit<C, TCell, TMove, TState> cubit)
  createPresenter;
  final Widget Function(BuildContext context, TPresenter presenter) builder;

  @override
  State<OwnedPresenterScope<C, TCell, TMove, TState, TPresenter>>
  createState() =>
      _OwnedPresenterScopeState<C, TCell, TMove, TState, TPresenter>();
}

final class _OwnedPresenterScopeState<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>,
  TPresenter
>
    extends State<OwnedPresenterScope<C, TCell, TMove, TState, TPresenter>> {
  late final GameCubit<C, TCell, TMove, TState> _cubit;
  late final TPresenter _presenter;

  @override
  void initState() {
    super.initState();
    _cubit = widget.createCubit();
    _presenter = widget.createPresenter(_cubit);
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _presenter);
}
