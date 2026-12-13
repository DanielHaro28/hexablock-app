import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:material_ui/material_ui.dart' show MaterialPageRoute;

import '../../../adapters/presentation/game/game_presentation_models.dart';
import '../../../adapters/presentation/game/game_presenter.dart';
import '../../../adapters/presentation/wallet/wallet_cubit.dart';
import '../../audio/app_sounds.dart';
import '../../audio/audio_scope.dart';
import '../../audio/sound_id.dart';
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
import '../board/board_surface.dart';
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

/// Builds the variant's own part of a slot from its presentation [extra] data.
typedef SlotBuilder<TExtraVisual> = Widget Function(
  BuildContext context,
  TExtraVisual extra,
);

/// Turns the preview of the game screen into the cells the board draws
/// (D-138), or `null` to draw nothing.
typedef PreviewBuilder<
  C extends Object,
  TCellVisual extends Object,
  TPreviewVisual,
  TExtraVisual
> = BoardPreview<C, TCellVisual>? Function(
  TExtraVisual extra,
  MovePreviewViewModel<TPreviewVisual> preview,
);

/// Wraps the drawn board of a game in [extra] (see `BoardDecorator`).
typedef BoardDecoratorBuilder<C extends Object, TExtraVisual> = Widget Function(
  BuildContext context,
  TExtraVisual extra,
  BoardGeometry<C> geometry,
  Widget board,
);

/// Resolves the sound to play for [event], or `null` to use the common
/// sounds.
typedef EventSoundResolver<TEventVisual> = SoundId? Function(
  GameEventViewModel<TEventVisual> event,
);

/// The game screen, one for the four variants (D-66, page 26 of the design).
///
/// Consumes an engine-independent [IGamePresenter] and [GameViewState], keeping
/// Flutter layout, gestures, drawing, and animation playback decoupled from the
/// domain (T-34, ARQ-01 §2).
final class GamePage<
  C extends Object,
  TCellVisual extends Object,
  TPreviewVisual,
  TEventVisual,
  TExtraVisual
>
    extends StatefulWidget {
  /// The screen of a game titled [titleOf] in [accent].
  const GamePage({
    required this.presenter,
    required this.titleOf,
    required this.accent,
    required this.layout,
    required this.cellPainter,
    required this.boardSurfaceOf,
    required this.howToPlay,
    this.soundOf,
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

  /// The presenter driving this screen.
  final IGamePresenter<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
  presenter;

  /// The names of the powers of the variant, or `null` if the screen shows
  /// no power bar.
  final PowerTexts? powerTexts;

  /// The game's name, in the player's language.
  final String Function(AppLocalizations texts) titleOf;

  /// The title of a game that started, or `null` to keep [titleOf].
  final String Function(AppLocalizations texts, TExtraVisual extra)?
  levelTitleOf;

  /// Whether the variant has a score, shown as a marker.
  final bool showsScore;

  /// Whether the page draws the undo button of a game that can undo.
  final bool showsUndoButton;

  /// The game's color: the dot of the title (REVISION-DISENO).
  final Color accent;

  /// Where the topology draws each cell.
  final TopologyLayout<C> layout;

  /// What the variant draws inside a cell.
  final CellPainter<TCellVisual> cellPainter;

  /// Builds the [BoardSurface] drawn by [BoardView] and [MoveAnimation].
  final BoardSurface<C, TCellVisual> Function(
    BoardViewModel<TCellVisual> board,
    TExtraVisual extra,
  )
  boardSurfaceOf;

  /// Resolves variant-specific sounds for presentation events.
  final EventSoundResolver<TEventVisual>? soundOf;

  /// A line under the markers, or `null` if the variant has none.
  final SlotBuilder<TExtraVisual>? statusOf;

  /// The tray slot, or `null` if the variant has none.
  final SlotBuilder<TExtraVisual>? trayOf;

  /// The actions slot, or `null` if the variant has none yet.
  final SlotBuilder<TExtraVisual>? actionsOf;

  /// What the board draws for the preview of a move, or `null` if the
  /// variant has none.
  final PreviewBuilder<C, TCellVisual, TPreviewVisual, TExtraVisual>? previewOf;

  /// What wraps the drawn board, or `null` if nothing does.
  final BoardDecoratorBuilder<C, TExtraVisual>? boardDecoratorOf;

  /// What tapping a cell of the board does, or `null` if the variant plays
  /// no move with a tap.
  final ValueChanged<C>? onCellTap;

  /// The frames that animate the last move, or `null` if the variant draws
  /// each move straight away.
  final FramesBuilder<
    C,
    TCellVisual,
    GameEventViewModel<TEventVisual>,
    TExtraVisual
  >?
  framesOf;

  /// Builds a continuous [MoveOverlay] for the last move, or `null` if none.
  final MoveOverlayBuilder<
    C,
    TCellVisual,
    GameEventViewModel<TEventVisual>,
    TExtraVisual
  >?
  overlayOf;

  /// Optional vertical foreshortening factor passed to [BoardView].
  final double verticalScale;

  /// Whether the variant keeps a record, shown beside the score.
  final bool showsRecord;

  /// What "How to play" explains (NAV-05).
  final HowToPlay howToPlay;

  /// The moves of the game, shown before the score, or `null` if the
  /// variant shows none.
  final int Function(TExtraVisual extra)? movesOf;

  /// What the sheets at the end of the game say, or `null` for what every
  /// game shows (D-234).
  final GameEndings<TExtraVisual>? endings;

  @override
  State<GamePage<C, TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>>
  createState() =>
      _GamePageState<
        C,
        TCellVisual,
        TPreviewVisual,
        TEventVisual,
        TExtraVisual
      >();
}

final class _GamePageState<
  C extends Object,
  TCellVisual extends Object,
  TPreviewVisual,
  TEventVisual,
  TExtraVisual
>
    extends
        State<
          GamePage<C, TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
        > {
  bool _poppedUnreadable = false;

  void _play(
    BuildContext context,
    List<GameEventViewModel<TEventVisual>> events,
  ) {
    final audio = AudioScope.maybeOf(context);
    if (audio == null) return;
    final heard = {
      for (final event in events)
        ?(widget.soundOf?.call(event) ?? _commonSoundOf(event)),
    };
    heard.forEach(audio.play);
  }

  SoundId? _commonSoundOf(GameEventViewModel<TEventVisual> event) =>
      switch (event) {
        PhaseChangedViewModel(to: VictoryViewModel()) => AppSounds.victory,
        PhaseChangedViewModel(to: GameOverViewModel()) => AppSounds.defeat,
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final presenter = widget.presenter;
    return PauseOnBackground(
      onBackground: presenter.pause,
      child: GameAccountGate(
        pause: presenter.pause,
        canReturn: presenter.canReturnToGame,
        child:
            _PresenterBuilder<
              TCellVisual,
              TPreviewVisual,
              TEventVisual,
              TExtraVisual
            >(
              presenter: presenter,
              onState: _scheduleLeaveIfNothingToContinue,
              builder: _screen,
            ),
      ),
    );
  }

  /// A saved game that cannot be opened sends the player back, so the
  /// screen that offered it says so (D-222).
  void _scheduleLeaveIfNothingToContinue(
    BuildContext context,
    GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
    screen,
  ) {
    if (_poppedUnreadable) return;
    if (screen case GameViewNotStarted(failure: _noSavedGame)) {
      _poppedUnreadable = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final navigator = Navigator.of(context);
        final isCurrent = ModalRoute.of(context)?.isCurrent ?? false;
        if (isCurrent && navigator.canPop()) {
          navigator.pop(RouteResult.savedGameUnreadable);
        }
      });
    }
  }

  /// The game, and over it the sheets while it is paused.
  Widget _screen(
    BuildContext context,
    GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
    screen,
  ) {
    final presenter = widget.presenter;
    final phase = switch (screen) {
      GameViewReady(:final phase) => phase,
      _ => null,
    };
    final canPause = switch (screen) {
      GameViewReady(:final actions) => actions.canPause,
      _ => false,
    };
    final game = _game(context, screen);
    final forLevel = GameExits.maybeOf(context)?.forLevel;
    return PopScope(
      // Back pauses a game in progress or rescue, or continues a paused one (D-217).
      canPop: !canPause && phase is! PausedViewModel,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (phase is PausedViewModel) {
          presenter.resume();
        } else {
          presenter.pause();
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (screen case GameViewReady(:final levelId?) when forLevel != null)
            forLevel(levelId, game)
          else
            game,
          if (screen case GameViewReady(
            :final score,
            :final record,
            :final recordKnown,
            :final levelId,
            phase: PausedViewModel(),
          ))
            PauseOverlay(
              restartText: levelId != null
                  ? AppLocalizations.of(context).restartLevelAction
                  : AppLocalizations.of(context).newGameAction,
              leaveScores: presenter.keepsRecord
                  ? (score: score, record: recordKnown ? record ?? 0 : null)
                  : null,
              onResume: presenter.resume,
              onRestart: presenter.restart,
              onLeave: () => _leave(context, presenter),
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
        gameTitle: widget.titleOf,
        howToPlay: widget.howToPlay,
        onBack: () => Navigator.of(context).pop(),
      ),
    ),
  );

  /// Opens the help from a game in progress, which waits paused meanwhile,
  /// so its time does not run (RN-COM-52).
  Future<void> _helpDuringTheGame(
    BuildContext context,
    IGamePresenter<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
    presenter,
  ) async {
    final paused = presenter.pause();
    await _openHelp(context);
    await paused;
    if (!presenter.isClosed) await presenter.resume();
  }

  /// Opens the shop over the game, which waits paused meanwhile; the bar
  /// reads the wallet again when the player comes back (RN-POD-11).
  Future<void> _shopDuringTheGame(
    IGamePresenter<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
    presenter,
    Future<void> Function() toShop,
    WalletCubit? wallet,
  ) async {
    final paused = presenter.pause();
    await toShop();
    await paused;
    await wallet?.load();
    if (!presenter.isClosed) await presenter.resume();
  }

  /// Ends the game (D-216) and goes back to the menu, the app's first
  /// screen.
  Future<bool> _leave(
    BuildContext context,
    IGamePresenter<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
    presenter,
  ) async {
    final navigator = Navigator.of(context);
    final left = await presenter.leave();
    if (left && navigator.mounted) {
      navigator.popUntil((route) => route.isFirst);
    }
    return left;
  }

  Widget _game(
    BuildContext context,
    GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
    screen,
  ) {
    final texts = AppLocalizations.of(context);
    final presenter = widget.presenter;
    return ColoredBox(
      color: HexaColors.of(context).bg,
      child: SafeArea(
        child: switch (screen) {
          GameViewLoading() => Padding(
            padding: _pagePadding,
            child: _Message(texts.gameLoading),
          ),
          GameViewNotStarted(failure: _levelNotFound) => const Padding(
            padding: _pagePadding,
            child: _LevelNotAvailable(key: GamePageKeys.notStarted),
          ),
          GameViewNotStarted() => Padding(
            padding: _pagePadding,
            child: _Message(texts.gameNotStarted, key: GamePageKeys.notStarted),
          ),
          GameViewReady(
            :final board,
            :final score,
            :final phase,
            :final actions,
            :final extra,
            :final preview,
            :final record,
            :final recordKnown,
            :final events,
            :final eventBatchId,
            :final failure,
            :final newRecord,
            :final bestAttempt,
            :final levelId,
            :final powersUsed,
            :final powers,
          ) =>
            GamePowersHost<C>(
              phase: phase,
              powers: powers,
              failure: failure,
              texts: widget.powerTexts,
              powerPresenter: switch (presenter) {
                final IPowerGamePresenter<C> p => p,
                _ => null,
              },
              onShop: switch (GameExits.maybeOf(context)?.toShop) {
                null => null,
                final toShop => () => _shopDuringTheGame(
                  presenter,
                  toShop,
                  context.read<WalletCubit?>(),
                ),
              },
              builder: (context, powerUi) =>
                  _TrackedMoveAnimation<
                    C,
                    TCellVisual,
                    GameEventViewModel<TEventVisual>,
                    TExtraVisual
                  >(
                    extra: extra,
                    board: widget.boardSurfaceOf(board, extra),
                    events: events,
                    eventBatchId: eventBatchId,
                    frames: widget.framesOf?.call(extra, events) ?? const [],
                    overlayOf: widget.overlayOf,
                    onShown: (shown) => _play(context, shown),
                    builder:
                        (
                          context,
                          animatedBoard, {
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
                                        widget.levelTitleOf?.call(
                                          texts,
                                          extra,
                                        ) ??
                                        widget.titleOf(texts),
                                    accent: widget.accent,
                                    onPause: actions.canPause
                                        ? presenter.pause
                                        : null,
                                    onHelp: switch (phase) {
                                      PlayingViewModel() =>
                                        () => _helpDuringTheGame(
                                          context,
                                          presenter,
                                        ),
                                      PausedViewModel() => () => _openHelp(
                                        context,
                                      ),
                                      _ => null,
                                    },
                                  ),
                                  if (widget.showsScore ||
                                      widget.showsRecord ||
                                      widget.movesOf != null) ...[
                                    const SizedBox(height: HexaSpacing.s16),
                                    _Markers(
                                      moves: widget.movesOf?.call(extra),
                                      score: widget.showsScore ? score : null,
                                      record: widget.showsRecord && recordKnown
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
                                  if (widget.statusOf case final statusOf?) ...[
                                    const SizedBox(height: HexaSpacing.s12),
                                    statusOf(context, extra),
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
                                            uses: powersUsed,
                                            child: BoardView<C, TCellVisual>(
                                              key: GamePageKeys.board,
                                              board: animatedBoard,
                                              layout: widget.layout,
                                              painter: widget.cellPainter,
                                              verticalScale:
                                                  widget.verticalScale,
                                              hiddenCells:
                                                  overlay?.timeline
                                                      .hiddenCellsAt(
                                                        progress,
                                                      ) ??
                                                  const {},
                                              overlayPainter: switch (overlay) {
                                                null => null,
                                                final active =>
                                                  (geometry) =>
                                                      active.buildPainter(
                                                        geometry,
                                                        progress,
                                                      ),
                                              },
                                              onCellTap: playing
                                                  ? null
                                                  : powerUi.cellTap ??
                                                        (phase.acceptsMoves
                                                            ? widget.onCellTap
                                                            : null),
                                              preview: switch ((
                                                preview,
                                                widget.previewOf,
                                              )) {
                                                (
                                                  final preview?,
                                                  final previewOf?,
                                                ) =>
                                                  previewOf(extra, preview),
                                                _ => null,
                                              },
                                              decorate: switch ((
                                                overlay?.decorateBoard,
                                                widget.boardDecoratorOf,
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
                                                    extra,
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
                                  if (widget.trayOf case final trayOf?
                                      when !_ended(
                                        phase,
                                        playing: playing,
                                      )) ...[
                                    const SizedBox(height: HexaSpacing.s16),
                                    Semantics(
                                      label: texts.trayLabel,
                                      child: IgnorePointer(
                                        ignoring: playing,
                                        child: _Panel(
                                          child: PowerTargeting(
                                            onTrayPiece: powerUi.trayPiece,
                                            child: Builder(
                                              builder: (context) =>
                                                  trayOf(context, extra),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (actions.canUndo case final canUndo?
                                      when widget.showsUndoButton &&
                                          !_ended(phase, playing: playing)) ...[
                                    const SizedBox(height: HexaSpacing.s16),
                                    Center(
                                      child: HexaRoundIconButton(
                                        icon: HexaIconName.undo,
                                        label: texts.undoAction,
                                        onPressed: !playing && canUndo
                                            ? presenter.undo
                                            : null,
                                        key: GamePageKeys.undo,
                                      ),
                                    ),
                                  ],
                                  if (powerUi.bar case final bar?) ...[
                                    const SizedBox(height: HexaSpacing.s12),
                                    IgnorePointer(
                                      ignoring: playing,
                                      child: bar,
                                    ),
                                  ],
                                  if (widget.actionsOf
                                      case final actionsOf?) ...[
                                    const SizedBox(height: HexaSpacing.s16),
                                    IgnorePointer(
                                      ignoring: playing,
                                      child: actionsOf(context, extra),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (powerUi.rescueSheet case final sheet?
                                when !playing)
                              Positioned.fill(
                                child: _AnimatedSheetEntrance(child: sheet),
                              ),
                            if (_endSheet(
                                  context,
                                  extra,
                                  score: score,
                                  levelId: levelId,
                                  phase: phase,
                                  powersUsed: powersUsed,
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
  static bool _ended(GamePhaseViewModel phase, {required bool playing}) =>
      !playing && (phase is VictoryViewModel || phase is GameOverViewModel);

  /// The sheet over the game once it is won or lost, or `null` while it
  /// goes on or the last move is still [playing] (D-194, PRG-01, PRG-02).
  Widget? _endSheet(
    BuildContext context,
    TExtraVisual extra, {
    required int score,
    required String? levelId,
    required GamePhaseViewModel phase,
    required int powersUsed,
    required int? record,
    required bool newRecord,
    required LevelAttempt? bestAttempt,
    required AppFailure? failure,
    required bool playing,
  }) {
    if (!_ended(phase, playing: playing)) return null;
    final texts = AppLocalizations.of(context);
    final presenter = widget.presenter;
    final shownRecord = widget.showsRecord ? record : null;
    SheetData<TExtraVisual> data({required bool newRecord}) => SheetData(
      context: context,
      texts: texts,
      state: extra,
      score: score,
      accent: widget.accent,
      record: shownRecord,
      newRecord: newRecord,
      time: presenter.activeTime,
      bestAttempt: bestAttempt,
    );
    // A game that used a power does not count for the ranking (RN-POD-31).
    final ranking = [if (powersUsed > 0) powersRankingNotice(texts)];
    if (phase case VictoryViewModel(:final canContinue)) {
      final won = data(
        newRecord: newRecord || (shownRecord != null && score > shownRecord),
      );
      return _VictorySheet(
        presenter: presenter,
        title: widget.endings?.victoryTitleOf?.call(won) ?? texts.victoryTitle,
        canContinue: canContinue,
        sections: [
          ...widget.endings?.victorySectionsOf?.call(won) ??
              [scoreStatsOf(won)],
          ...ranking,
        ],
      );
    }
    final lost = data(newRecord: newRecord);
    return DefeatSheet(
      key: GamePageKeys.gameOver,
      title:
          widget.endings?.defeatTitleOf?.call(lost) ??
          (newRecord ? texts.newRecordChip : texts.gameOverTitle),
      sections: [
        ...widget.endings?.defeatSectionsOf?.call(lost) ??
            [SheetBody(texts.defeatBody), scoreStatsOf(lost)],
        ...ranking,
      ],
      retryText: levelId != null ? texts.retryAction : texts.newGameAction,
      onRetry: presenter.restart,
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
  final VoidCallback? onPause;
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
  final Key valueKey;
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
  C extends Object,
  TCellVisual extends Object,
  TEvent,
  TExtraVisual
>
    extends StatefulWidget {
  const _TrackedMoveAnimation({
    required this.extra,
    required this.board,
    required this.events,
    required this.eventBatchId,
    required this.frames,
    required this.overlayOf,
    required this.onShown,
    required this.builder,
  });

  final TExtraVisual extra;
  final BoardSurface<C, TCellVisual> board;
  final List<TEvent> events;
  final int eventBatchId;
  final List<BoardFrame<C, TCellVisual, TEvent>> frames;
  final MoveOverlayBuilder<C, TCellVisual, TEvent, TExtraVisual>? overlayOf;
  final ValueChanged<List<TEvent>> onShown;
  final AnimatedBoardBuilder<C, TCellVisual, TEvent> builder;

  @override
  State<_TrackedMoveAnimation<C, TCellVisual, TEvent, TExtraVisual>>
  createState() =>
      _TrackedMoveAnimationState<C, TCellVisual, TEvent, TExtraVisual>();
}

final class _TrackedMoveAnimationState<
  C extends Object,
  TCellVisual extends Object,
  TEvent,
  TExtraVisual
>
    extends State<_TrackedMoveAnimation<C, TCellVisual, TEvent, TExtraVisual>> {
  TExtraVisual? _previousExtra;

  @override
  void didUpdateWidget(
    _TrackedMoveAnimation<C, TCellVisual, TEvent, TExtraVisual> oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);
    _previousExtra = oldWidget.extra;
  }

  @override
  Widget build(BuildContext context) {
    return MoveAnimation<C, TCellVisual, TEvent>(
      events: widget.events,
      eventBatchId: widget.eventBatchId,
      frames: widget.frames,
      overlayOf: switch (widget.overlayOf) {
        null => null,
        final buildOverlay =>
          (previousBoard, targetBoard, incoming) => buildOverlay(
            previousBoard,
            _previousExtra,
            targetBoard,
            widget.extra,
            incoming,
          ),
      },
      board: widget.board,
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
  final bool bordered;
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

/// The victory sheet over the game (PRG-01, SheetDialog).
final class _VictorySheet<
  TCellVisual,
  TPreviewVisual,
  TEventVisual,
  TExtraVisual
>
    extends StatelessWidget {
  const _VictorySheet({
    required this.presenter,
    required this.title,
    required this.canContinue,
    required this.sections,
  });

  final IGamePresenter<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
  presenter;
  final String title;
  final bool canContinue;
  final List<SheetSection> sections;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final exits = GameExits.maybeOf(context);
    final toNextLevel = exits?.toNextLevel;
    final toLevels = exits?.toLevels;
    final toRetryLevel = exits?.toRetryLevel;
    final toMenu = exits?.toMenu;
    final offersWayForward =
        canContinue || toNextLevel != null || toLevels != null;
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
            onPressed: presenter.continuePlaying,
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
        else if (presenter.offersNewGame)
          HexaPillButton(
            text: texts.newGameAction,
            variant: offersWayForward
                ? HexaPillVariant.secondary
                : HexaPillVariant.primary,
            onPressed: presenter.newGame,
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

final class _PresenterBuilder<
  TCellVisual,
  TPreviewVisual,
  TEventVisual,
  TExtraVisual
>
    extends StatefulWidget {
  const _PresenterBuilder({
    required this.presenter,
    required this.onState,
    required this.builder,
  });

  final IGamePresenter<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
  presenter;
  final void Function(
    BuildContext context,
    GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
    state,
  )
  onState;
  final Widget Function(
    BuildContext context,
    GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
    state,
  )
  builder;

  @override
  State<
    _PresenterBuilder<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
  >
  createState() =>
      _PresenterBuilderState<
        TCellVisual,
        TPreviewVisual,
        TEventVisual,
        TExtraVisual
      >();
}

final class _PresenterBuilderState<
  TCellVisual,
  TPreviewVisual,
  TEventVisual,
  TExtraVisual
>
    extends
        State<
          _PresenterBuilder<
            TCellVisual,
            TPreviewVisual,
            TEventVisual,
            TExtraVisual
          >
        > {
  late GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
  _state;
  StreamSubscription<
    GameViewState<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
  >?
  _subscription;

  @override
  void initState() {
    super.initState();
    _state = widget.presenter.viewState;
    widget.onState(context, _state);
    _subscribe();
  }

  @override
  void didUpdateWidget(
    _PresenterBuilder<TCellVisual, TPreviewVisual, TEventVisual, TExtraVisual>
    oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.presenter, widget.presenter)) {
      _subscription?.cancel();
      _state = widget.presenter.viewState;
      widget.onState(context, _state);
      _subscribe();
    }
  }

  void _subscribe() {
    _subscription = widget.presenter.viewStream.listen((next) {
      if (!mounted) return;
      widget.onState(context, next);
      setState(() => _state = next);
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _state);
}

final class _Message extends StatelessWidget {
  const _Message(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Center(child: Text(text));
}
