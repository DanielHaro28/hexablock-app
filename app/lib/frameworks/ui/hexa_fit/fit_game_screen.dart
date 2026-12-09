import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';

import '../../../adapters/presentation/game/game_cubit.dart';
import '../../../adapters/presentation/game/game_screen_state.dart';
import '../../audio/event_sounds.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../board/topology_layout.dart';
import '../components/hexa_icon.dart';
import '../components/hexa_stat_chip.dart';
import '../game/game_page.dart';
import 'fit_cell_painter.dart';
import 'fit_keys.dart';
import 'fit_tray.dart';

/// The game screen of Hexa Fit: the common [GamePage] with the time, the
/// moves and what earns each star, the empty figure and the tray with every
/// piece of the level (HF-01, RN-HF-20, `fit-inicio`). Hexa Fit has no
/// score (DIS-02).
///
/// It plays no move yet: placing and turning pieces come with HF-02 and
/// HF-03, and the timer with HF-06, so the time stays at zero.
final class FitGameScreen<C extends Coord> extends StatelessWidget {
  /// The screen of a game drawn with [layout].
  const FitGameScreen({required this.layout, required this.sounds, super.key});

  /// What each event of the game sounds like (D-166).
  final EventSounds sounds;

  /// Where the topology draws each cell.
  final TopologyLayout<C> layout;

  @override
  Widget build(BuildContext context) =>
      BlocSelector<
        GameCubit<C, PieceId, FitMove<C>, FitState<C>>,
        GameScreenState<C, FitMove<C>, FitState<C>>,
        FitLevel<C>?
      >(
        // The colors of the cells are the ones of the pieces of the level.
        selector: (screen) => switch (screen) {
          GameReady(:final state) => state.level,
          _ => null,
        },
        builder: (context, level) =>
            GamePage<C, PieceId, FitMove<C>, FitState<C>>(
              titleOf: (texts) => texts.gameTitleHexaFit,
              levelTitleOf: (texts, state) => texts.gameLevelTitle(
                texts.gameTitleHexaFit,
                state.level.order,
              ),
              accent: HexaColors.of(context).gameFit,
              layout: layout,
              sounds: sounds,
              showsScore: false,
              cellPainter: FitCellPainter([
                for (final piece in level?.pieces ?? <FitPiece<C>>[])
                  piece.color,
              ]),
              statusOf: (context, state) => _Figures(
                moves: state.moves,
                thresholds: state.level.thresholds,
              ),
              trayOf: (context, state) =>
                  FitTray<C>(state: state, layout: layout),
            ),
      );
}

/// The time and the moves of the game, and under them what earns a star of
/// each (RN-HF-62, component StatChip).
final class _Figures extends StatelessWidget {
  const _Figures({required this.moves, required this.thresholds});

  final int moves;
  final StarThresholds thresholds;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = HexaColors.of(context);
    Widget row(Widget start, Widget end) => Row(
      children: [
        Expanded(child: start),
        const SizedBox(width: HexaSpacing.s8),
        Expanded(child: end),
      ],
    );
    final time = _clock(thresholds.time);
    return Column(
      children: [
        row(
          HexaStatChip(
            key: FitKeys.time,
            icon: HexaIconName.time,
            text: _clock(Duration.zero),
            color: colors.gameFit,
          ),
          HexaStatChip(
            key: FitKeys.moves,
            icon: HexaIconName.moves,
            text: texts.fitMoves(moves),
            color: colors.gameFit,
          ),
        ),
        const SizedBox(height: HexaSpacing.s8),
        row(
          // The icon is the star: a screen reader hears it in words.
          Semantics(
            label: texts.fitStarMovesLabel(thresholds.moves),
            excludeSemantics: true,
            child: HexaStatChip(
              key: FitKeys.starMoves,
              icon: HexaIconName.star,
              text: texts.fitStarMoves(thresholds.moves),
              color: colors.star,
            ),
          ),
          Semantics(
            label: texts.fitStarTimeLabel(time),
            excludeSemantics: true,
            child: HexaStatChip(
              key: FitKeys.starTime,
              icon: HexaIconName.star,
              text: texts.fitStarTime(time),
              color: colors.star,
            ),
          ),
        ),
      ],
    );
  }

  /// [time] as minutes and seconds, such as `1:20`.
  static String _clock(Duration time) =>
      '${time.inMinutes}:${'${time.inSeconds % 60}'.padLeft(2, '0')}';
}
