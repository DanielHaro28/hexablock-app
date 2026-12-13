import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:material_ui/material_ui.dart' show MaterialPageRoute;

import '../../../adapters/presentation/game/game_cubit.dart';
import '../../../adapters/presentation/game/game_screen_state.dart';
import '../../../adapters/presentation/wallet/wallet_cubit.dart';
import '../../audio/audio_scope.dart';
import '../../audio/event_sounds.dart';
import '../../l10n/app_localizations.dart';
import '../../lifecycle/pause_on_background.dart';
import '../../theme/app_motion.dart';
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
import '../components/failure_text.dart';
import '../components/grouped_number.dart';
import '../components/hexa_abi.dart';
import '../components/hexa_icon.dart';
import '../components/hexa_pill_button.dart';
import '../components/hexa_quiet_link.dart';
import '../components/hexa_round_icon_button.dart';
import '../components/hexa_sheet_dialog.dart';
import '../components/sheet_sections.dart';
import '../navigation/app_route.dart';
import '../sync/session_expired_notice.dart';
import 'defeat_sheet.dart';
import 'game_account_gate.dart';
import 'game_endings.dart';
import 'game_exits.dart';
import 'game_page_keys.dart';
import 'game_powers.dart';
import 'how_to_play.dart';
import 'how_to_play_screen.dart';
import 'move_animation.dart';
import 'pause_overlay.dart';
import 'power_pulse.dart';
import 'powers_ranking_notice.dart';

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
/// When the player wins, the victory sheet covers the game (PRG-01): it says
/// the title the variant gives in its [endings] (D-234), such as "Level
/// cleared!", or "You won!" (D-194), shows the sections the variant gives
/// there (D-227) and offers what comes next: keep playing, if the victory
/// allows it (RN-HM-51), the next level or all of them, the same level
/// again, a new game, and the menu, as the [GameExits] above the screen
/// allow (D-228). Without sections, it shows the score and, for a variant
/// that keeps one, the saved record, with a chip when the score beats it
/// (D-235).
///
/// When the game is over, the defeat sheet covers it (PRG-02): it says the
/// title and shows the sections of the variant's [endings] or, without them,
/// a kind word, the score and the record, and offers to play again (a new
/// game, or the same level) and to go back to the menu. Both sheets wait for
/// the animation of the last move to end; the tray is gone under them.
/// While the game accepts no moves, the board ignores the taps on its
/// cells.
///
/// A game that can undo (D-33) shows the undo button above the actions,
/// enabled only when there is a turn to undo (RN-HM-81); the screen does
/// not ask which variant it is.
///
/// A variant may add a line under the markers ([statusOf]), such as the
/// goals of a level, and title each game on its own ([levelTitleOf]), such
/// as with the number of its level. A variant without a score
/// ([showsScore]) has no score marker (DIS-02).
///
/// If the game did not start because the chosen level is no longer there,
/// it says so and offers to go back to the level selection, which opened it
/// (D-167, D-197).
///
/// The markers are the score and, for a variant that keeps one
/// ([showsRecord]), the saved record beside it (RN-HL-70, page 26 of the
/// design); with no record saved yet, it reads 0. A variant that counts its
/// moves ([movesOf]) shows them before the score (DIS-09, D-194).
///
/// While the game goes on, the top bar has the pause button; a paused game
/// shows the sheets of [PauseOverlay] over the screen. The game pauses itself
/// when the app goes to the background (RN-COM-32), and the Back button
/// pauses it, or continues it if it is paused (D-217).
///
/// The «?» of the top bar and of the pause sheet opens [HowToPlayScreen] with
/// what the variant gives in [howToPlay] (NAV-05, D-257). From a game in
/// progress it pauses it, and going back continues it; from the pause, going
/// back returns to the pause.
///
/// It reads the [GameCubit] above it.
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
    required this.sounds,
    required this.howToPlay,
    this.statusOf,
    this.trayOf,
    this.actionsOf,
    this.previewOf,
    this.boardDecoratorOf,
    this.onCellTap,
    this.framesOf,
    this.overlayOf,
    this.verticalScale = 1,
    this.showsRecord = false,
    this.showsScore = true,
    this.showsUndoButton = true,
    this.levelTitleOf,
    this.movesOf,
    this.endings,
    this.powerTexts,
    super.key,
  });

  /// The names of the powers of the variant, or `null` if the screen shows
  /// no power bar.
  final PowerTexts? powerTexts;

  /// The game's name, in the player's language.
  final String Function(AppLocalizations texts) titleOf;

  /// The title of a game that started, or `null` to keep [titleOf].
  final String Function(AppLocalizations texts, TState state)? levelTitleOf;

  /// Whether the variant has a score, shown as a marker.
  final bool showsScore;

  /// Whether the page draws the undo button of a game that can undo. A
  /// variant that draws its own undo and redo buttons in [actionsOf], such
  /// as Hexa Fit (HF-05), turns it off.
  final bool showsUndoButton;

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

  /// Builds a continuous [MoveOverlay] for the last move, or `null` if none.
  final MoveOverlayBuilder<C, TCell, TState>? overlayOf;

  /// Optional vertical foreshortening factor passed to [BoardView].
  final double verticalScale;

  /// Whether the variant keeps a record, shown beside the score.
  final bool showsRecord;

  /// What the events of the variant sound like (D-166); those of the engine
  /// that it does not answer sound as [CommonEventSounds] says.
  final EventSounds sounds;

  /// What "How to play" explains (NAV-05).
  final HowToPlay howToPlay;

  /// Plays what [events] sound like as the board shows them, each sound
  /// once however many events ask for it (D-166).
  void _play(BuildContext context, List<GameEvent<C>> events) {
    final audio = AudioScope.maybeOf(context);
    if (audio == null) return;
    const common = CommonEventSounds();
    final heard = {
      for (final event in events)
        ?(sounds.soundOf(event) ?? common.soundOf(event)),
    };
    heard.forEach(audio.play);
  }

  /// The moves of the game, shown before the score, or `null` if the
  /// variant shows none.
  final int Function(TState state)? movesOf;

  /// What the sheets at the end of the game say, or `null` for what every
  /// game shows (D-234).
  final GameEndings<TState>? endings;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<GameCubit<C, TCell, TMove, TState>>();
    return PauseOnBackground(
      onBackground: cubit.pause,
      child: GameAccountGate(
        pause: cubit.pause,
        canReturn: cubit.canReturnToGame,
        child:
            BlocConsumer<
              GameCubit<C, TCell, TMove, TState>,
              GameScreenState<C, TMove, TState>
            >(listener: _leaveIfNothingToContinue, builder: _screen),
      ),
    );
  }

  /// A saved game that cannot be opened sends the player back, so the
  /// screen that offered it says so (D-222).
  void _leaveIfNothingToContinue(
    BuildContext context,
    GameScreenState<C, TMove, TState> screen,
  ) {
    if (screen case GameNotStarted(failure: _noSavedGame)) {
      final navigator = Navigator.of(context);
      // Only this screen: the player may already be leaving it.
      final isCurrent = ModalRoute.of(context)?.isCurrent ?? false;
      if (isCurrent && navigator.canPop()) {
        navigator.pop(RouteResult.savedGameUnreadable);
      }
    }
  }

  /// The game, and over it the sheets while it is paused.
  Widget _screen(
    BuildContext context,
    GameScreenState<C, TMove, TState> screen,
  ) {
    final cubit = context.read<GameCubit<C, TCell, TMove, TState>>();
    final phase = switch (screen) {
      GameReady(:final phase) => phase,
      _ => null,
    };
    final canPause = switch (screen) {
      GameReady(:final canPause) => canPause,
      _ => false,
    };
    final game = _game(context, screen);
    final forLevel = GameExits.maybeOf(context)?.forLevel;
    return PopScope(
      // Back pauses a game in progress or rescue, or continues a paused one (D-217).
      canPop: !canPause && phase is! PausedPhase,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (phase is PausedPhase) {
          cubit.resume();
        } else {
          cubit.pause();
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (screen case GameReady(state: ILevelBased(:final levelId))
              when forLevel != null)
            forLevel(levelId, game)
          else
            game,
          if (screen case GameReady(
            :final state,
            :final record,
            :final recordKnown,
            phase: PausedPhase(),
          ))
            PauseOverlay(
              restartText: state is ILevelBased
                  ? AppLocalizations.of(context).restartLevelAction
                  : AppLocalizations.of(context).newGameAction,
              leaveScores: cubit.keepsRecord
                  ? (
                      score: state.score,
                      record: recordKnown ? record ?? 0 : null,
                    )
                  : null,
              onResume: cubit.resume,
              onRestart: cubit.restart,
              onLeave: () => _leave(context, cubit),
              onHelp: () => _openHelp(context),
            ),
        ],
      ),
    );
  }

  /// Opens "How to play" over the game and completes when the player comes
  /// back (NAV-05).
  Future<void> _openHelp(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => HowToPlayScreen(
        gameTitle: titleOf,
        howToPlay: howToPlay,
        onBack: () => Navigator.of(context).pop(),
      ),
    ),
  );

  /// Opens the help from a game in progress, which waits paused meanwhile,
  /// so its time does not run (RN-COM-52).
  Future<void> _helpDuringTheGame(
    BuildContext context,
    GameCubit<C, TCell, TMove, TState> cubit,
  ) async {
    final paused = cubit.pause();
    await _openHelp(context);
    await paused;
    if (!cubit.isClosed) await cubit.resume();
  }

  /// Opens the shop over the game, which waits paused meanwhile; the bar
  /// reads the wallet again when the player comes back (RN-POD-11).
  Future<void> _shopDuringTheGame(
    GameCubit<C, TCell, TMove, TState> cubit,
    Future<void> Function() toShop,
    WalletCubit? wallet,
  ) async {
    final paused = cubit.pause();
    await toShop();
    await paused;
    await wallet?.load();
    if (!cubit.isClosed) await cubit.resume();
  }

  /// Ends the game (D-216) and goes back to the menu, the app's first
  /// screen.
  Future<bool> _leave(
    BuildContext context,
    GameCubit<C, TCell, TMove, TState> cubit,
  ) async {
    final navigator = Navigator.of(context);
    final left = await cubit.leave();
    if (left && navigator.mounted) {
      navigator.popUntil((route) => route.isFirst);
    }
    return left;
  }

  Widget _game(BuildContext context, GameScreenState<C, TMove, TState> screen) {
    final texts = AppLocalizations.of(context);
    return ColoredBox(
      color: HexaColors.of(context).bg,
      child: SafeArea(
        child: switch (screen) {
          GameLoading() => Padding(
            padding: _pagePadding,
            child: _Message(texts.gameLoading),
          ),
          GameNotStarted(failure: _levelNotFound) => const Padding(
            padding: _pagePadding,
            child: _LevelNotAvailable(key: GamePageKeys.notStarted),
          ),
          GameNotStarted() => Padding(
            padding: _pagePadding,
            child: _Message(texts.gameNotStarted, key: GamePageKeys.notStarted),
          ),
          GameReady(
            :final state,
            :final phase,
            :final preview,
            :final record,
            :final recordKnown,
            :final canPause,
            :final canUndo,
            :final events,
            :final failure,
            :final newRecord,
            :final bestAttempt,
          ) =>
            GamePowersHost<C, TCell, TMove, TState>(
              phase: phase,
              failure: failure,
              texts: powerTexts,
              onShop: switch (GameExits.maybeOf(context)?.toShop) {
                null => null,
                final toShop => () => _shopDuringTheGame(
                  context.read<GameCubit<C, TCell, TMove, TState>>(),
                  toShop,
                  context.read<WalletCubit?>(),
                ),
              },
              builder: (context, powers) => _TrackedMoveAnimation<C, TCell, TState>(
                state: state,
                events: events,
                frames: framesOf?.call(state, events) ?? const [],
                overlayOf: overlayOf,
                onShown: (events) => _play(context, events),
                builder:
                    (
                      context,
                      board, {
                      required playing,
                      overlay,
                      progress = 0,
                    }) => Stack(
                      fit: StackFit.expand,
                      children: [
                        Padding(
                          padding: _pagePadding,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _TopBar(
                                title:
                                    levelTitleOf?.call(texts, state) ??
                                    titleOf(texts),
                                accent: accent,
                                // Only a game in progress can be paused; once
                                // paused, the button stays, behind the sheet.
                                onPause: canPause
                                    ? context
                                          .read<
                                            GameCubit<C, TCell, TMove, TState>
                                          >()
                                          .pause
                                    : null,
                                onHelp: switch (phase) {
                                  PlayingPhase() => () => _helpDuringTheGame(
                                    context,
                                    context
                                        .read<
                                          GameCubit<C, TCell, TMove, TState>
                                        >(),
                                  ),
                                  // Behind the pause sheet: going back keeps the pause.
                                  PausedPhase() => () => _openHelp(context),
                                  _ => null,
                                },
                              ),
                              if (showsScore ||
                                  showsRecord ||
                                  movesOf != null) ...[
                                const SizedBox(height: HexaSpacing.s16),
                                _Markers(
                                  moves: movesOf?.call(state),
                                  score: showsScore ? state.score : null,
                                  // A record that could not be read is
                                  // hidden, not shown as 0 (D-258).
                                  record: showsRecord && recordKnown
                                      ? record ?? 0
                                      : null,
                                ),
                              ],
                              SessionExpiredNotice(
                                onSignIn: switch (GameExits.maybeOf(context)
                                    ?.toSignIn) {
                                  null => null,
                                  _ => () => GameAccountGate.open(context),
                                },
                                padding: const EdgeInsets.only(
                                  top: HexaSpacing.s12,
                                ),
                              ),
                              if (statusOf case final statusOf?) ...[
                                const SizedBox(height: HexaSpacing.s12),
                                statusOf(context, state),
                              ],
                              const SizedBox(height: HexaSpacing.s16),
                              Expanded(
                                child: Semantics(
                                  label: texts.boardLabel,
                                  child: IgnorePointer(
                                    ignoring: playing,
                                    child: _Panel(
                                      bordered: true,
                                      child: PowerPulse(
                                        uses:
                                            context
                                                .read<
                                                  GameCubit<
                                                    C,
                                                    TCell,
                                                    TMove,
                                                    TState
                                                  >
                                                >()
                                                .powers
                                                ?.used ??
                                            0,
                                        child: BoardView<C, TCell>(
                                          key: GamePageKeys.board,
                                          board: board,
                                          layout: layout,
                                          painter: cellPainter,
                                          verticalScale: verticalScale,
                                          hiddenCells:
                                              overlay?.timeline.hiddenCellsAt(
                                                progress,
                                              ) ??
                                              const {},
                                          overlayPainter: switch (overlay) {
                                            null => null,
                                            final active =>
                                              (geometry) => active.buildPainter(
                                                geometry,
                                                progress,
                                              ),
                                          },
                                          onCellTap: switch (powers.cellTap) {
                                            _ when playing => null,
                                            final target? => target,
                                            null when !phase.acceptsMoves =>
                                              null,
                                            null => onCellTap,
                                          },
                                          preview: switch ((
                                            preview,
                                            previewOf,
                                          )) {
                                            (
                                              final preview?,
                                              final previewOf?,
                                            ) =>
                                              previewOf(state, preview),
                                            _ => null,
                                          },
                                          decorate: switch ((
                                            overlay?.decorateBoard,
                                            boardDecoratorOf,
                                          )) {
                                            (final animate?, _) =>
                                              (geometry, board) => animate(
                                                context,
                                                geometry,
                                                board,
                                                progress,
                                              ),
                                            (null, null) => null,
                                            (null, final decorate?) =>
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
                                ),
                              ),
                              if (trayOf case final trayOf?
                                  when !_ended(phase, playing: playing)) ...[
                                const SizedBox(height: HexaSpacing.s16),
                                Semantics(
                                  label: texts.trayLabel,
                                  child: IgnorePointer(
                                    ignoring: playing,
                                    child: _Panel(
                                      child: PowerTargeting(
                                        onTrayPiece: powers.trayPiece,
                                        child: Builder(
                                          builder: (context) =>
                                              trayOf(context, state),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              // The victory sheet offers the choice first; undo
                              // comes back when the player keeps playing, and
                              // never after a defeat (RN-HM-83).
                              if (showsUndoButton &&
                                  canUndo != null &&
                                  !_ended(phase, playing: playing)) ...[
                                const SizedBox(height: HexaSpacing.s16),
                                // Merge undoes one turn and then disables it;
                                // a variant that cannot undo shows no button
                                // (RoundIconButton, D-33).
                                Center(
                                  child: HexaRoundIconButton(
                                    icon: HexaIconName.undo,
                                    label: texts.undoAction,
                                    onPressed: !playing && canUndo
                                        ? context
                                              .read<
                                                GameCubit<
                                                  C,
                                                  TCell,
                                                  TMove,
                                                  TState
                                                >
                                              >()
                                              .undo
                                        : null,
                                    key: GamePageKeys.undo,
                                  ),
                                ),
                              ],
                              if (powers.bar case final bar?) ...[
                                const SizedBox(height: HexaSpacing.s12),
                                IgnorePointer(ignoring: playing, child: bar),
                              ],
                              if (actionsOf case final actionsOf?) ...[
                                const SizedBox(height: HexaSpacing.s16),
                                IgnorePointer(
                                  ignoring: playing,
                                  child: actionsOf(context, state),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (powers.rescueSheet case final sheet? when !playing)
                          Positioned.fill(
                            child: _AnimatedSheetEntrance(child: sheet),
                          ),
                        // The sheet covers the game, the padding of the page
                        // included, inside the safe area, and waits for the
                        // last move to be shown (D-194). It lies inside the
                        // stack, so all of it takes taps.
                        if (_endSheet(
                              context,
                              state,
                              phase,
                              record: recordKnown ? record ?? 0 : null,
                              newRecord: newRecord,
                              bestAttempt: bestAttempt,
                              failure: failure,
                              playing: playing,
                            )
                            case final sheet?)
                          Positioned.fill(
                            child: _AnimatedSheetEntrance(child: sheet),
                          ),
                      ],
                    ),
              ),
            ),
        },
      ),
    );
  }

  /// The space between the edges of the screen and the game.
  static const _pagePadding = EdgeInsets.all(HexaSpacing.s16);

  /// Whether the game is won or lost and its last move already played:
  /// then its sheet is shown, and neither the tray nor undo (D-194).
  static bool _ended(GamePhase phase, {required bool playing}) =>
      !playing && (phase is VictoryPhase || phase is GameOverPhase);

  /// The sheet over the game once it is won or lost, or `null` while it
  /// goes on or the last move is still [playing] (D-194, PRG-01, PRG-02).
  /// Its title and body are what the variant gives in its [endings];
  /// without them, the common ones (D-227, D-235).
  Widget? _endSheet(
    BuildContext context,
    TState state,
    GamePhase phase, {
    required int? record,
    required bool newRecord,
    required LevelAttempt? bestAttempt,
    required AppFailure? failure,
    required bool playing,
  }) {
    if (!_ended(phase, playing: playing)) return null;
    final texts = AppLocalizations.of(context);
    final shownRecord = showsRecord ? record : null;
    SheetData<TState> data({required bool newRecord}) => SheetData(
      context: context,
      texts: texts,
      state: state,
      accent: accent,
      record: shownRecord,
      newRecord: newRecord,
      time: context.read<GameCubit<C, TCell, TMove, TState>>().activeTime,
      bestAttempt: bestAttempt,
    );
    // A game that used a power does not count for the ranking (RN-POD-31).
    final used =
        context.read<GameCubit<C, TCell, TMove, TState>>().powers?.used ?? 0;
    final ranking = [if (used > 0) powersRankingNotice(texts)];
    if (phase case VictoryPhase(:final canContinue)) {
      // A victory the player can go on from has not saved its record yet,
      // so its sheet says when the score is already above it (D-235).
      final won = data(
        newRecord:
            newRecord || (shownRecord != null && state.score > shownRecord),
      );
      return _VictorySheet<C, TCell, TMove, TState>(
        title: endings?.victoryTitleOf?.call(won) ?? texts.victoryTitle,
        canContinue: canContinue,
        sections: [
          ...endings?.victorySectionsOf?.call(won) ?? [scoreStatsOf(won)],
          ...ranking,
        ],
      );
    }
    final lost = data(newRecord: newRecord);
    return DefeatSheet(
      key: GamePageKeys.gameOver,
      title:
          endings?.defeatTitleOf?.call(lost) ??
          (newRecord ? texts.newRecordChip : texts.gameOverTitle),
      sections: [
        ...endings?.defeatSectionsOf?.call(lost) ??
            [SheetBody(texts.defeatBody), scoreStatsOf(lost)],
        ...ranking,
      ],
      retryText: state is ILevelBased ? texts.retryAction : texts.newGameAction,
      onRetry: context.read<GameCubit<C, TCell, TMove, TState>>().restart,
      notice: failure == null ? null : failureText(texts, failure),
    );
  }
}

/// The failure of a level that is no longer there (D-167).
const _levelNotFound = RuleFailure(StartGameUseCase.levelNotFound);
const _noSavedGame = RuleFailure(StartGameUseCase.noSavedGame);

/// The game's name with its color, the pause button on the left and the «?»
/// on the right.
final class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.accent,
    required this.onPause,
    required this.onHelp,
  });

  final String title;
  final Color accent;

  /// Pauses the game, or `null` if it cannot be paused: there is no button
  /// then, and the title stays where it was.
  final VoidCallback? onPause;

  /// Opens "How to play", or `null` if there is no «?» button.
  final VoidCallback? onHelp;

  @override
  Widget build(BuildContext context) {
    const side = SizedBox.square(dimension: HexaSizes.touch);
    return Row(
      children: [
        if (onPause case final onPause?)
          HexaRoundIconButton(
            key: GamePageKeys.pause,
            icon: HexaIconName.pause,
            label: AppLocalizations.of(context).pauseAction,
            onPressed: onPause,
            size: HexaRoundIconButton.compactSize,
          )
        else
          side,
        const SizedBox(width: HexaSpacing.s8),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
                child: const SizedBox.square(dimension: AppSizes.accentDot),
              ),
              const SizedBox(width: HexaSpacing.s8),
              Flexible(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: HexaTypography.subtitle,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: HexaSpacing.s8),
        // Without its button the side stays as wide, so the title stays
        // centred.
        if (onHelp case final onHelp?)
          HexaRoundIconButton(
            key: GamePageKeys.help,
            icon: HexaIconName.help,
            label: AppLocalizations.of(context).howToPlayTitle,
            onPressed: onHelp,
            size: HexaRoundIconButton.compactSize,
          )
        else
          side,
      ],
    );
  }
}

/// The [moves], the [score] and the [record], side by side; each only if it
/// is not `null`.
final class _Markers extends StatelessWidget {
  const _Markers({
    required this.moves,
    required this.score,
    required this.record,
  });

  final int? moves;
  final int? score;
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
      if (score case final score?)
        _Marker(
          label: texts.scoreLabel,
          value: score,
          valueKey: GamePageKeys.score,
          animateValue: true,
        ),
      if (record case final record?)
        _Marker(
          label: texts.recordLabel,
          value: record,
          valueKey: GamePageKeys.record,
          animateValue: true,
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

final class _Marker extends StatefulWidget {
  const _Marker({
    required this.label,
    required this.value,
    required this.valueKey,
    this.animateValue = false,
  });

  final String label;
  final int value;

  /// The key of the value, so a test reads it (GamePageKeys).
  final Key valueKey;

  /// Whether changes to [value] count up smoothly with a slight scale bump.
  final bool animateValue;

  @override
  State<_Marker> createState() => _MarkerState();
}

final class _MarkerState extends State<_Marker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.scoreCount,
  );
  late int _from = widget.value;
  late int _to = widget.value;

  @override
  void didUpdateWidget(_Marker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!widget.animateValue || reduced) {
      _from = widget.value;
      _to = widget.value;
      _controller.stop();
      return;
    }
    _from = _displayedValue;
    _to = widget.value;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int get _displayedValue {
    if (!_controller.isAnimating) return _to;
    final curved = Curves.easeOutCubic.transform(_controller.value);
    return (_from + (_to - _from) * curved).round();
  }

  double get _bumpScale {
    if (!_controller.isAnimating || _to <= _from) return 1;
    final t = _controller.value;
    // Triangle pulse peaking at t = 0.35 for a crisp scale bump.
    final pulse = t < 0.35 ? t / 0.35 : (1 - t) / 0.65;
    return 1 + (AppSizes.scoreBumpScale - 1) * pulse.clamp(0.0, 1.0);
  }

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
          widget.label,
          style: HexaTypography.label.copyWith(
            color: HexaColors.of(context).inkSoft,
          ),
        ),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Transform.scale(
            scale: _bumpScale,
            alignment: Alignment.centerLeft,
            child: Text(
              scoreText(AppLocalizations.of(context), _displayedValue),
              key: widget.valueKey,
              style: HexaTypography.title,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Slides and fades an end-of-game sheet into view, respecting
/// `MediaQuery.disableAnimations`.
final class _AnimatedSheetEntrance extends StatefulWidget {
  const _AnimatedSheetEntrance({required this.child});

  final Widget child;

  @override
  State<_AnimatedSheetEntrance> createState() => _AnimatedSheetEntranceState();
}

final class _AnimatedSheetEntranceState extends State<_AnimatedSheetEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.sheetEnter,
  );
  late final CurvedAnimation _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );
  late final CurvedAnimation _slideCurve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, AppSizes.sheetSlideOffset),
    end: Offset.zero,
  ).animate(_slideCurve);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _controller
      ..duration = reduced ? AppMotion.reducedFade : AppMotion.sheetEnter
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _fade.dispose();
    _slideCurve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduced) {
      return FadeTransition(opacity: _fade, child: widget.child);
    }
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

final class _TrackedMoveAnimation<
  C extends Coord,
  TCell extends Object,
  TState extends GameState<C, TCell>
>
    extends StatefulWidget {
  const _TrackedMoveAnimation({
    required this.state,
    required this.events,
    required this.frames,
    required this.overlayOf,
    required this.onShown,
    required this.builder,
  });

  final TState state;
  final List<GameEvent<C>> events;
  final List<BoardFrame<C, TCell>> frames;
  final MoveOverlayBuilder<C, TCell, TState>? overlayOf;
  final ValueChanged<List<GameEvent<C>>> onShown;
  final AnimatedBoardBuilder<C, TCell> builder;

  @override
  State<_TrackedMoveAnimation<C, TCell, TState>> createState() =>
      _TrackedMoveAnimationState<C, TCell, TState>();
}

final class _TrackedMoveAnimationState<
  C extends Coord,
  TCell extends Object,
  TState extends GameState<C, TCell>
>
    extends State<_TrackedMoveAnimation<C, TCell, TState>> {
  TState? _previousState;

  @override
  void didUpdateWidget(_TrackedMoveAnimation<C, TCell, TState> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _previousState = oldWidget.state;
  }

  @override
  Widget build(BuildContext context) {
    return MoveAnimation<C, TCell>(
      events: widget.events,
      frames: widget.frames,
      overlayOf: switch (widget.overlayOf) {
        null => null,
        final buildOverlay => (previousBoard, _, incoming) => buildOverlay(
          previousBoard,
          _previousState,
          widget.state,
          incoming,
        ),
      },
      board: widget.state.board,
      onShown: widget.onShown,
      builder: widget.builder,
    );
  }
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

/// The victory sheet over the game (PRG-01, SheetDialog): Abi
/// celebrating, the variant's [title] and [sections], and what the player
/// can do next.
///
/// A victory that lets the player go on offers to keep playing (RN-COM-31,
/// RN-HM-51); a level offers the next one, or all the levels after the
/// last one, and to play it again; a game without levels offers a new one,
/// if its presenter does. What the routes allow comes from the [GameExits]
/// above the screen (D-228), so the sheet knows no route and no variant.
final class _VictorySheet<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    extends StatelessWidget {
  const _VictorySheet({
    required this.title,
    required this.canContinue,
    required this.sections,
  });

  /// What the sheet says first, such as "Level cleared!" (D-194).
  final String title;

  final bool canContinue;

  final List<SheetSection> sections;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final cubit = context.read<GameCubit<C, TCell, TMove, TState>>();
    final exits = GameExits.maybeOf(context);
    final toNextLevel = exits?.toNextLevel;
    final toLevels = exits?.toLevels;
    final toRetryLevel = exits?.toRetryLevel;
    final toMenu = exits?.toMenu;
    // Without a way forward, a new game is the main action (D-180).
    final offersWayForward =
        canContinue || toNextLevel != null || toLevels != null;
    // The scrim of the sheet keeps the game from taps and screen readers.
    return HexaSheetDialog(
      key: GamePageKeys.victory,
      title: title,
      mascot: AbiPose.celebrate,
      mascotLabel: texts.victoryAbiLabel,
      sections: sections,
      actions: [
        if (canContinue)
          HexaPillButton(
            text: texts.keepPlayingAction,
            onPressed: cubit.continuePlaying,
            key: GamePageKeys.keepPlaying,
          )
        else if (toNextLevel != null)
          HexaPillButton(
            text: texts.nextLevelAction,
            onPressed: toNextLevel,
            key: GamePageKeys.nextLevel,
          )
        else if (toLevels != null)
          HexaPillButton(
            text: texts.allLevelsAction,
            onPressed: toLevels,
            key: GamePageKeys.allLevels,
          ),
        if (toRetryLevel != null)
          HexaPillButton(
            text: texts.repeatLevelAction,
            variant: HexaPillVariant.secondary,
            onPressed: toRetryLevel,
            key: GamePageKeys.repeatLevel,
          )
        else if (cubit.offersNewGame)
          HexaPillButton(
            text: texts.newGameAction,
            variant: offersWayForward
                ? HexaPillVariant.secondary
                : HexaPillVariant.primary,
            onPressed: cubit.newGame,
            key: GamePageKeys.newGame,
          ),
        if (toMenu != null)
          HexaQuietLink(
            text: texts.backToMenuAction,
            onTap: toMenu,
            key: GamePageKeys.backToMenu,
          ),
      ],
    );
  }
}

/// The chosen level is no longer there: the button goes back to the level
/// selection, under this screen in the stack (D-197). It does what
/// `AppNavigator.back` does: a variant's module gets no navigator.
final class _LevelNotAvailable extends StatelessWidget {
  const _LevelNotAvailable({super.key});

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            texts.levelNotAvailable,
            textAlign: TextAlign.center,
            style: HexaTypography.body,
          ),
          const SizedBox(height: HexaSpacing.s24),
          HexaPillButton(
            key: GamePageKeys.backToLevels,
            text: texts.levelsBack,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}

final class _Message extends StatelessWidget {
  const _Message(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Center(child: Text(text));
}
