import 'package:hexa_engine/hexa_engine.dart';

import 'color_stack.dart';
import 'hexa_sort_rules.dart';
import 'random_stack_source.dart';
import 'sort_level.dart';
import 'sort_move.dart';
import 'sort_scoring.dart';
import 'sort_state.dart';

/// The family of Hexa Sort (Abstract Factory, D-35, D-100): its rules, its
/// scoring and its sessions, for any cell shape (D-25).
///
/// It is created with the catalog of the levels of one cell shape, already
/// validated (D-125). A game has no undo (RN-HS-80) and no timer, so its
/// session is the engine alone (D-33).
final class HexaSortFactory<C extends Coord>
    implements VariantFamily<C, ColorStack, SortMove<C>, SortState<C>> {
  /// The factory of the levels of [catalog], by id, scored with the
  /// configured [scoring] values (RNF-11, D-193).
  ///
  /// Throws an [ArgumentError] if a key is not the id of its level, so the
  /// progress is never kept under another id (RN-COM-74): a bad catalog
  /// fails where the factory is registered.
  HexaSortFactory(
    Map<String, SortLevel<C>> catalog,
    SortScoringConfig scoring, {
    required int maxPowers,
  }) : _catalog = Map.unmodifiable(catalog),
       _scoring = _createScoring(scoring),
       _maxPowers = RangeError.checkNotNegative(maxPowers, 'maxPowers') {
    for (final MapEntry(:key, :value) in catalog.entries) {
      if (key != value.id) {
        throw ArgumentError.value(key, 'catalog', 'is not the id of its level');
      }
    }
  }

  final Map<String, SortLevel<C>> _catalog;

  final IScoringPolicy<SortState<C>, SortEvent<C>> _scoring;
  final int _maxPowers;

  /// The scoring of RN-HS-60 with the configured [values] (RNF-11, D-193).
  /// Another policy is one line here (ARQ-02 §10).
  static IScoringPolicy<SortState<C>, SortEvent<C>>
  _createScoring<C extends Coord>(SortScoringConfig values) =>
      SortScoring<C>(values);

  /// The rules, drawing the stacks with [_stacksOf] (D-186) and scored by
  /// [_scoring].
  @override
  HexaSortRules<C> createRules() =>
      HexaSortRules<C>(_stacksOf, _scoring, _maxPowers);

  /// The strategy that draws the stacks of [level]: random, with its
  /// palette and its heights (RN-HS-21). The rules draw every next stack
  /// with it and [createSession] the first one, so it changes only here
  /// (D-186).
  IPieceSource<ColorStack> _stacksOf(SortLevel<C> level) =>
      RandomStackSource(level.palette, level.generation);

  /// The level `options.levelId` of the catalog: its board with its initial
  /// stacks, no goal met and the first stack of its generator in the tray
  /// (RN-HS-11, 20, 21, 72).
  ///
  /// The stacks come from the level's seed, not from `options.seed`: a
  /// level is played as it was designed and checked (RN-HS-21, D-55), and
  /// the state records that seed, so the game is replayed from it
  /// (RN-COM-45, D-187).
  ///
  /// Throws an [ArgumentError] if `options.levelId` is `null` or not in the
  /// catalog (D-125): `StartGameUseCase` checks first that the level still
  /// exists (D-167).
  @override
  GameSession<C, ColorStack, SortMove<C>, SortState<C>> createSession(
    NewGameOptions options,
  ) {
    final id = options.levelId;
    final level = id == null
        ? throw ArgumentError.value(id, 'options.levelId', 'needs a level')
        : _catalog[id] ??
              (throw ArgumentError.value(id, 'options.levelId', 'unknown'));
    final (tray, random) = _stacksOf(level).next(Xorshift32(level.seed));
    final state = SortState(
      level: level,
      board: level.board,
      tray: tray,
      random: random,
    );
    final rules = createRules();
    return GameSession(GameEngine(rules, state, powers: rules));
  }

  /// The saved game, paused until the player resumes it (D-111,
  /// RN-COM-34), with the level it keeps, not the one of the catalog
  /// (D-165).
  @override
  GameSession<C, ColorStack, SortMove<C>, SortState<C>> continueSession(
    SavedGame<SortState<C>> saved,
  ) {
    final rules = createRules();
    return GameSession(
      GameEngine.paused(
        rules,
        saved.state,
        powers: rules,
        inRescue: saved.inRescue,
      ),
    );
  }
}
