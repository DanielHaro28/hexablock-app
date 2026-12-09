import 'package:hexa_engine/hexa_engine.dart';

import 'fit_level.dart';
import 'fit_piece.dart';
import 'fit_state.dart';
import 'hexa_fit_rules.dart';

/// The family of Hexa Fit (Abstract Factory, D-35, D-100): its rules and its
/// sessions, for any cell shape (D-25).
///
/// It is created with the catalog of the levels of one cell shape, already
/// validated (D-125). It uses no chance (RN-HF-21). Its session is the
/// engine alone for now: the unlimited undo comes with HF-05 (RN-HF-80) and
/// the active time with HF-06 (RN-HF-52).
final class HexaFitFactory<C extends Coord>
    implements VariantFamily<C, PieceId, FitMove<C>, FitState<C>> {
  /// The factory of the levels of [catalog], by id.
  ///
  /// Throws an [ArgumentError] if a key is not the id of its level, so the
  /// progress is never kept under another id (RN-COM-74).
  HexaFitFactory(Map<String, FitLevel<C>> catalog)
    : _catalog = Map.unmodifiable(catalog) {
    for (final MapEntry(:key, :value) in catalog.entries) {
      if (key != value.id) {
        throw ArgumentError.value(key, 'catalog', 'is not the id of its level');
      }
    }
  }

  final Map<String, FitLevel<C>> _catalog;

  @override
  HexaFitRules<C> createRules() => HexaFitRules<C>();

  /// The level `options.levelId` of the catalog: its empty figure and every
  /// piece in the tray (RN-HF-20). `options.seed` is not used (RN-HF-21).
  ///
  /// Throws an [ArgumentError] if `options.levelId` is `null` or not in the
  /// catalog (D-125): `StartGameUseCase` checks first that the level still
  /// exists (D-167).
  @override
  GameSession<C, PieceId, FitMove<C>, FitState<C>> createSession(
    NewGameOptions options,
  ) {
    final id = options.levelId;
    final level = id == null
        ? throw ArgumentError.value(id, 'options.levelId', 'needs a level')
        : _catalog[id] ??
              (throw ArgumentError.value(id, 'options.levelId', 'unknown'));
    return GameSession(GameEngine(createRules(), FitState.start(level)));
  }

  /// The saved game, paused until the player resumes it (D-111,
  /// RN-COM-34), with the level it keeps, not the one of the catalog
  /// (D-165).
  @override
  GameSession<C, PieceId, FitMove<C>, FitState<C>> continueSession(
    SavedGame<FitState<C>> saved,
  ) => GameSession(GameEngine.paused(createRules(), saved.state));
}
