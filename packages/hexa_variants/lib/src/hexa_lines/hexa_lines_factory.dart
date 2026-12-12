import 'package:hexa_engine/hexa_engine.dart';

import 'hexa_lines_rules.dart';
import 'lines_modifiers.dart';
import 'lines_piece.dart';
import 'lines_piece_source.dart';
import 'lines_scoring.dart';
import 'lines_state.dart';

/// The family of Hexa Lines (Abstract Factory, D-35, D-100): its rules, its
/// piece source, its scoring and its sessions, for any cell shape (D-25).
///
/// A game is endless, has no undo (RN-HL-80) and no timer, so its session
/// is the engine alone (D-33).
final class HexaLinesFactory<C extends Coord>
    implements VariantFamily<C, PieceColor, LinesMove<C>, LinesState<C>> {
  /// The factory for [topology] with its [config] (D-132).
  ///
  /// Throws an [ArgumentError] if the catalog weights do not add up to
  /// [LinesPieceSource.totalWeight] or [topology] does not know the board
  /// shape, so a bad configuration fails where the factory is registered.
  HexaLinesFactory(
    GridTopology<C> topology,
    LinesConfig<C> config, {
    this.maxPowers = 0,
  }) : _source = LinesPieceSource(topology, config.catalog),
       _emptyBoard = Board.of(topology, config.board),
       _scoring = _createScoring(config.scoring, config.modifiers),
       _modifiers = config.modifiers,
       _monoColor = config.catalog
           .firstWhere(
             (family) => family.shape.cells.length == 1,
             orElse: () => config.catalog.first,
           )
           .color;

  final IPieceSource<LinesPiece<C>> _source;
  final Board<C, PieceColor> _emptyBoard;
  final PieceColor _monoColor;
  final LinesModifiers? _modifiers;

  /// The number of powers a game permits (RN-POD-10).
  final int maxPowers;

  final IScoringPolicy<LinesState<C>, LinesEvent<C>> _scoring;

  /// The scoring of RN-HL-60 to 64 with the configured [values] (RNF-11,
  /// D-139): the streak multiplies only the line bonus, so it rounds once
  /// (D-101). Another policy is one line here (ARQ-02 §10).
  static IScoringPolicy<LinesState<C>, LinesEvent<C>> _createScoring<
    C extends Coord
  >(LinesScoringConfig values, LinesModifiers? modifiers) => LinesScoring<C>(
    StreakMultiplier<C>(
      LineBonus<C>(values.pointsPerLineCell),
      maxMultiplier: values.maxStreakMultiplier,
    ),
    flowerPoints: modifiers?.flowerPoints ?? 0,
  );

  /// Not `const`: a constant cannot use the type variable `C`, so Dart
  /// would infer `HexaLinesRules<Never>`, which covariance lets through and
  /// fails only when a state is passed in.
  @override
  HexaLinesRules<C> createRules() => HexaLinesRules<C>(
    _scoring,
    _source,
    _monoColor,
    maxPowers,
    modifiers: _modifiers,
  );

  /// An empty board (RN-HL-10, 11) and a tray of pieces drawn from
  /// `options.seed` (RN-HL-20, RN-COM-41).
  @override
  GameSession<C, PieceColor, LinesMove<C>, LinesState<C>> createSession(
    NewGameOptions options,
  ) {
    final (tray, random) = drawTray(
      _source,
      Xorshift32(options.seed),
      LinesState.traySize,
    );
    final state = LinesState(
      board: _emptyBoard,
      tray: tray,
      random: random,
      seed: options.seed,
    );
    final rules = createRules();
    return GameSession(GameEngine(rules, state, powers: rules));
  }

  /// The saved game, paused until the player resumes it (D-111, RN-COM-34).
  @override
  GameSession<C, PieceColor, LinesMove<C>, LinesState<C>> continueSession(
    SavedGame<LinesState<C>> saved,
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
