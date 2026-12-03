import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../../../adapters/presentation/game/game_cubit.dart';
import '../../../adapters/presentation/game/game_screen_state.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import '../board/board_geometry.dart';
import '../board/board_preview.dart';
import '../board/board_view.dart';
import '../board/cell_painter.dart';
import '../board/topology_layout.dart';
import 'game_page_keys.dart';
import 'move_animation.dart';

/// Builds the variant's own part of a slot from the state of its game.
typedef SlotBuilder<TState> = Widget Function(
  BuildContext context,
  TState state,
);

/// Turns the preview of the game screen into the cells the board draws
/// (D-138), or `null` to draw nothing.
typedef PreviewBuilder<C extends Coord, TCell extends Object, TMove, TState> =
    BoardPreview<C, TCell>? Function(TState state, MovePreview<TMove> preview);

/// Wraps the drawn board of a game in [state] (see `BoardDecorator`).
typedef BoardDecoratorBuilder<C extends Coord, TState> = Widget Function(
  BuildContext context,
  TState state,
  BoardGeometry<C> geometry,
  Widget board,
);

/// The game screen, one for the four variants (D-66, page 26 of the design).
///
/// It has five slots, top to bottom: the top bar (the game's name with its
/// color), the markers, the board, the tray and the actions. The board and
/// the score are the same for every variant; the variant's module fills the
/// rest ([trayOf], [actionsOf]) and gives the [cellPainter] and the
/// topology's [layout]. Nothing moves when a slot is empty: Hexa Merge has
/// no tray and its board grows down to the actions. A variant that drags
/// pieces onto the board also gives [previewOf] and [boardDecoratorOf]
/// (HL-02); one that plays by tapping a cell gives [onCellTap] (HS-02).
/// A variant that animates the steps of a move gives [framesOf]: the board
/// plays them in order and ignores the taps on its cells until they end
/// (HS-03, D-190). A variant that drags pieces and animates its moves
/// would also have to stop the drags meanwhile.
///
/// When the game is over, a notice takes the place of the tray, so no piece
/// can be dragged any more (HL-05, D-141); the defeat screen comes with
/// PRG-02. A level won the same way says that it is cleared (HS-05, D-194);
/// the victory sheet comes with PRG-01. A victory the player may play on
/// from (RN-COM-31) leaves the screen as it is. The notice waits for
/// the animation of the last move to end. Once the game is over, the board
/// ignores the taps on its cells.
///
/// A variant may add a line under the markers ([statusOf]), such as the
/// goals of a level.
///
/// If the game did not start because the chosen level is no longer there,
/// it says so (D-167); going back to the level list comes with the level
/// selection screen.
///
/// The markers are the score and, for a variant that keeps one
/// ([showsRecord]), the saved record beside it (RN-HL-70, page 26 of the
/// design); with no record saved yet, it reads 0. A variant that counts its
/// moves ([movesOf]) shows them before the score (DIS-09, D-194).
///
/// It reads the [GameCubit] above it. Pause and "how to play" (NAV-04,
/// NAV-05) come with their stories.
final class GamePage<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    extends StatelessWidget {
  /// The screen of a game titled [titleOf] in [accent].
  const GamePage({
    required this.titleOf,
    required this.accent,
    required this.layout,
    required this.cellPainter,
    this.statusOf,
    this.trayOf,
    this.actionsOf,
    this.previewOf,
    this.boardDecoratorOf,
    this.onCellTap,
    this.framesOf,
    this.showsRecord = false,
    this.movesOf,
    super.key,
  });

  /// The game's name, in the player's language.
  final String Function(AppLocalizations texts) titleOf;

  /// The game's color: the dot of the title (REVISION-DISENO).
  final Color accent;

  /// Where the topology draws each cell.
  final TopologyLayout<C> layout;

  /// What the variant draws inside a cell.
  final CellPainter<TCell> cellPainter;

  /// A line under the markers, or `null` if the variant has none.
  final SlotBuilder<TState>? statusOf;

  /// The tray slot, or `null` if the variant has none.
  final SlotBuilder<TState>? trayOf;

  /// The actions slot, or `null` if the variant has none yet.
  final SlotBuilder<TState>? actionsOf;

  /// What the board draws for the preview of a move, or `null` if the
  /// variant has none.
  final PreviewBuilder<C, TCell, TMove, TState>? previewOf;

  /// What wraps the drawn board, or `null` if nothing does.
  final BoardDecoratorBuilder<C, TState>? boardDecoratorOf;

  /// What tapping a cell of the board does, or `null` if the variant plays
  /// no move with a tap (for example, Hexa Sort places its stack there).
  final ValueChanged<C>? onCellTap;

  /// The frames that animate the last move, or `null` if the variant draws
  /// each move straight away.
  final FramesBuilder<C, TCell, TState>? framesOf;

  /// Whether the variant keeps a record, shown beside the score.
  final bool showsRecord;

  /// The moves of the game, shown before the score, or `null` if the
  /// variant shows none.
  final int Function(TState state)? movesOf;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return ColoredBox(
      color: HexaColors.of(context).bg,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(HexaSpacing.s16),
          child:
              BlocBuilder<
                GameCubit<C, TCell, TMove, TState>,
                GameScreenState<C, TMove, TState>
              >(
                builder: (context, screen) => switch (screen) {
                  GameLoading() => _Message(texts.gameLoading),
                  GameNotStarted(failure: _levelNotFound) => _Message(
                    texts.levelNotAvailable,
                    key: GamePageKeys.notStarted,
                  ),
                  GameNotStarted() => _Message(
                    texts.gameNotStarted,
                    key: GamePageKeys.notStarted,
                  ),
                  GameReady(
                    :final state,
                    :final phase,
                    :final preview,
                    :final record,
                    :final events,
                  ) =>
                    MoveAnimation<C, TCell>(
                      events: events,
                      frames: framesOf?.call(state, events) ?? const [],
                      board: state.board,
                      builder: (context, board, {required playing}) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _TopBar(title: titleOf(texts), accent: accent),
                          const SizedBox(height: HexaSpacing.s16),
                          _Markers(
                            moves: movesOf?.call(state),
                            score: state.score,
                            record: showsRecord ? record ?? 0 : null,
                          ),
                          if (statusOf case final statusOf?) ...[
                            const SizedBox(height: HexaSpacing.s12),
                            statusOf(context, state),
                          ],
                          const SizedBox(height: HexaSpacing.s16),
                          Expanded(
                            child: Semantics(
                              label: texts.boardLabel,
                              child: _Panel(
                                bordered: true,
                                child: BoardView<C, TCell>(
                                  key: GamePageKeys.board,
                                  board: board,
                                  layout: layout,
                                  painter: cellPainter,
                                  onCellTap: playing || !phase.acceptsMoves
                                      ? null
                                      : onCellTap,
                                  preview: switch ((preview, previewOf)) {
                                    (final preview?, final previewOf?) =>
                                      previewOf(state, preview),
                                    _ => null,
                                  },
                                  decorate: switch (boardDecoratorOf) {
                                    null => null,
                                    final decorate =>
                                      (geometry, board) => decorate(
                                        context,
                                        state,
                                        geometry,
                                        board,
                                      ),
                                  },
                                ),
                              ),
                            ),
                          ),
                          if (_endNotice(texts, phase, playing: playing)
                              case final notice?) ...[
                            const SizedBox(height: HexaSpacing.s16),
                            notice,
                          ] else if (trayOf case final trayOf?) ...[
                            const SizedBox(height: HexaSpacing.s16),
                            Semantics(
                              label: texts.trayLabel,
                              child: _Panel(child: trayOf(context, state)),
                            ),
                          ],
                          if (actionsOf case final actionsOf?) ...[
                            const SizedBox(height: HexaSpacing.s16),
                            actionsOf(context, state),
                          ],
                        ],
                      ),
                    ),
                },
              ),
        ),
      ),
    );
  }
}

/// The notice that takes the place of the tray once the game is over, or
/// `null` while it goes on or the last move is still [playing] (D-141,
/// D-194).
Widget? _endNotice(
  AppLocalizations texts,
  GamePhase phase, {
  required bool playing,
}) => switch (phase) {
  _ when playing => null,
  GameOverPhase() => _EndNotice(
    texts.gameOverTitle,
    key: GamePageKeys.gameOver,
  ),
  VictoryPhase(canContinue: false) => _EndNotice(
    texts.levelClearedTitle,
    key: GamePageKeys.levelCleared,
  ),
  _ => null,
};

/// The failure of a level that is no longer there (D-167).
const _levelNotFound = RuleFailure(StartGameUseCase.levelNotFound);

final class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.accent});

  final String title;
  final Color accent;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
        child: const SizedBox.square(dimension: AppSizes.accentDot),
      ),
      const SizedBox(width: HexaSpacing.s8),
      Text(title, style: HexaTypography.subtitle),
    ],
  );
}

/// The score, with the [moves] before it and the [record] after it when
/// they are not `null`, side by side.
final class _Markers extends StatelessWidget {
  const _Markers({
    required this.moves,
    required this.score,
    required this.record,
  });

  final int? moves;
  final int score;
  final int? record;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final markers = [
      if (moves case final moves?)
        _Marker(
          label: texts.movesLabel,
          value: moves,
          valueKey: GamePageKeys.moves,
        ),
      _Marker(
        label: texts.scoreLabel,
        value: score,
        valueKey: GamePageKeys.score,
      ),
      if (record case final record?)
        _Marker(
          label: texts.recordLabel,
          value: record,
          valueKey: GamePageKeys.record,
        ),
    ];
    if (markers case [final only]) return only;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, marker) in markers.indexed) ...[
          if (index > 0) const SizedBox(width: HexaSpacing.s16),
          Expanded(child: marker),
        ],
      ],
    );
  }
}

final class _Marker extends StatelessWidget {
  const _Marker({
    required this.label,
    required this.value,
    required this.valueKey,
  });

  final String label;
  final int value;

  /// The key of the value, so a test reads it (GamePageKeys).
  final Key valueKey;

  @override
  Widget build(BuildContext context) => _Panel(
    padding: const EdgeInsets.symmetric(
      horizontal: HexaSpacing.s16,
      vertical: HexaSpacing.s12,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: HexaTypography.label.copyWith(
            color: HexaColors.of(context).inkSoft,
          ),
        ),
        Text('$value', key: valueKey, style: HexaTypography.title),
      ],
    ),
  );
}

final class _Panel extends StatelessWidget {
  const _Panel({
    required this.child,
    this.bordered = false,
    this.padding = const EdgeInsets.all(HexaSpacing.s12),
  });

  final Widget child;

  /// Whether it is the board's panel: ink outline, `radius-board` and its
  /// own padding (HexBoard).
  final bool bordered;

  /// The padding of a panel that is not the board's.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    final radii = HexaRadii.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(
          bordered ? radii.board : radii.card,
        ),
        border: bordered
            ? Border.all(color: colors.ink, width: HexaBorders.board)
            : null,
      ),
      child: Padding(
        padding: bordered ? const EdgeInsets.all(HexaSpacing.s16) : padding,
        child: child,
      ),
    );
  }
}

/// Says that the game is over, or that the level is cleared, as soon as it
/// is (a live region, so a screen reader announces it).
final class _EndNotice extends StatelessWidget {
  const _EndNotice(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: _Panel(
      child: Center(child: Text(title, style: HexaTypography.subtitle)),
    ),
  );
}

final class _Message extends StatelessWidget {
  const _Message(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Center(child: Text(text));
}
