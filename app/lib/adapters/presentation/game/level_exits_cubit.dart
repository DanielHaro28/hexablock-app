import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';

import 'level_exits_state.dart';

/// Resolves the exits available after a level-based game ends (D-228, T-37).
final class LevelExitsCubit extends Cubit<LevelExitsState> {
  /// Resolves the level after [levelId] in [game] through [resolveNextLevel],
  /// or directly from [initialCatalog] when already loaded at game start (D-228).
  LevelExitsCubit({
    required this._resolveNextLevel,
    required this._game,
    required this._levelId,
    this._initialCatalog,
  }) : super(const LevelExitsLoading());

  final ICommandService<NextLevelQuery, NextLevelResolution> _resolveNextLevel;
  final GameKey _game;
  final String _levelId;
  final List<LevelDefinition>? _initialCatalog;

  /// Resolves the next level and emits the exit state.
  Future<void> load() async {
    final initial = _initialCatalog;
    if (initial != null) {
      _emitResolution(ResolveNextLevelUseCase.resolve(initial, _levelId));
      return;
    }
    final result = await _resolveNextLevel.execute(
      NextLevelQuery(_game, _levelId),
    );
    if (isClosed) return;
    switch (result) {
      case Right(:final value):
        _emitResolution(value);
      case Left():
        emit(const LevelExitsCatalogError());
    }
  }

  void _emitResolution(NextLevelResolution resolution) {
    emit(switch (resolution) {
      NextLevelAvailable(:final levelId) => LevelExitsNextAvailable(levelId),
      LastLevelReached() => const LevelExitsLastLevel(),
      CurrentLevelMissing() => const LevelExitsLevelMissing(),
    });
  }
}
