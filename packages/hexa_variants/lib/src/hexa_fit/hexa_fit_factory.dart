import 'package:hexa_engine/hexa_engine.dart';

import 'fit_level.dart';
import 'fit_piece.dart';
import 'fit_state.dart';
import 'hexa_fit_rules.dart';

/// The family of Hexa Fit (Abstract Factory, D-35, D-100): its rules and its
/// sessions, for any cell shape (D-25).
///
/// It is created with the catalog of the levels of one cell shape, already
/// validated (D-125). It uses no chance (RN-HF-21). Its session undoes and
/// redoes without limit (RN-HF-80, HF-05); the moves are not given back by
/// an undo (RN-HF-61, D-109). It measures the active time with the clock it
/// receives (RN-HF-52), which an undo does not rewind either (RN-COM-61).
final class HexaFitFactory<C extends Coord>
    implements VariantFamily<C, PieceId, FitMove<C>, FitState<C>> {
  /// The factory of the levels of [catalog], by id, whose games measure
  /// their time with [_clock].
  ///
  /// Throws an [ArgumentError] if a key is not the id of its level, so the
  /// progress is never kept under another id (RN-COM-74).
  ///
  /// [maxPowers] and [hourglassDuration] come from the configuration
  /// (RN-POD-10, RN-HF-92, RN-COM-04): with the defaults, the game has no
  /// powers.
  HexaFitFactory(
    Map<String, FitLevel<C>> catalog,
    this._clock, {
    this.maxPowers = 0,
    this.hourglassDuration = Duration.zero,
  }) : _catalog = Map.unmodifiable(catalog) {
    for (final MapEntry(:key, :value) in catalog.entries) {
      if (key != value.id) {
        throw ArgumentError.value(key, 'catalog', 'is not the id of its level');
      }
    }
  }

  final Map<String, FitLevel<C>> _catalog;
  final IMonotonicClock _clock;

  /// The number of powers a game permits (RN-POD-10).
  final int maxPowers;

  /// How long the Hourglass stops the time (RN-HF-92).
  final Duration hourglassDuration;

  @override
  HexaFitRules<C> createRules() => HexaFitRules<C>(
    maxPowers: maxPowers,
    hourglassDuration: hourglassDuration,
  );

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
    final rules = createRules();
    return _sessionOf(GameEngine(rules, FitState.start(level), powers: rules));
  }

  /// The saved game, paused until the player resumes it (D-111,
  /// RN-COM-34), with the level it keeps, not the one of the catalog
  /// (D-165).
  @override
  GameSession<C, PieceId, FitMove<C>, FitState<C>> continueSession(
    SavedGame<FitState<C>> saved,
  ) {
    final rules = createRules();
    return _sessionOf(
      GameEngine.paused(
        rules,
        saved.state,
        powers: rules,
        inRescue: saved.inRescue,
      ),
      from: saved.undo,
      elapsed: saved.activeTime ?? Duration.zero,
    );
  }

  /// A session for [engine] that undoes without limit and redoes (RN-HF-80),
  /// starting with the history in [from], if any (D-107), and with [elapsed]
  /// already played (D-37).
  ///
  /// An undo or a redo restores the whole state except the moves, the
  /// powers used and the time the Hourglass stopped, which stay as they are:
  /// they count what the player did, not where the pieces are (RN-HF-61,
  /// D-109, RN-POD-12). The Bee Eye and the Hourglass are not in the history
  /// (RN-POD-03).
  GameSession<C, PieceId, FitMove<C>, FitState<C>> _sessionOf(
    GameEngine<C, PieceId, FitMove<C>, FitState<C>> engine, {
    UndoSnapshot<FitState<C>>? from,
    Duration elapsed = Duration.zero,
  }) => GameSession(
    engine,
    undo: UndoHistory(
      engine,
      allowsRedo: true,
      carryOver: (restored, current) => restored.copyWith(
        moves: current.moves,
        powersUsed: current.powersUsed,
        freeze: current.freeze,
        // The answer of the Bee Eye lasts until the next move, and an undo
        // or a redo is not a reading of the pieces it brings back (RN-HF-91).
        clearEye: true,
      ),
      from: from,
    ),
    timer: ActiveTimer(engine, _clock, elapsed: elapsed),
  );
}
