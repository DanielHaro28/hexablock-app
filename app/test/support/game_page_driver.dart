import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/adapters/presentation/game/game_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/game/game_presenter.dart';
import 'package:hexablock_app/frameworks/audio/app_sounds.dart';
import 'package:hexablock_app/frameworks/audio/audio_device.dart';
import 'package:hexablock_app/frameworks/audio/audio_facade.dart';
import 'package:hexablock_app/frameworks/audio/audio_scope.dart';
import 'package:hexablock_app/frameworks/audio/sound_id.dart';
import 'package:hexablock_app/frameworks/l10n/app_localizations.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:hexablock_app/frameworks/ui/board/board_surface.dart';
import 'package:hexablock_app/frameworks/ui/board/cell_painter.dart';
import 'package:hexablock_app/frameworks/ui/board/topology_layout.dart';
import 'package:hexablock_app/frameworks/ui/game/game_page.dart';
import 'package:hexablock_app/frameworks/ui/game/game_page_keys.dart';
import 'package:hexablock_app/frameworks/ui/game/how_to_play.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:material_ui/material_ui.dart';

/// Engine-independent driver for `GamePage` verifying pause, victory, defeat,
/// and refresh deduplication without any domain imports (T-34, D-176).
final class GamePageDriver {
  GamePageDriver(this._tester) {
    addTearDown(_presenter.close);
  }

  final WidgetTester _tester;
  final _audioDevice = _RecordingAudioDevice();
  late final _audio = AudioFacade(_audioDevice, _SilentLogger());
  final _presenter = _FakeGamePresenter();

  static final _board = BoardViewModel<String>([
    const BoardCellViewModel<String>(coordKey: '0,0', content: null),
  ]);

  Future<void> givenTheGameOpenedAfterAMove() async {
    await _openPage();
    await _emitReady(
      score: 20,
      phase: const PlayingViewModel(),
      extra: 'moved',
      events: const [VariantEventViewModel<String>('move')],
      batchId: 1,
    );
  }

  Future<void> givenTheGameWon() async {
    await _openPage();
    await _emitReady(
      score: 100,
      phase: const VictoryViewModel(canContinue: false),
      extra: 'won',
      events: const [
        PhaseChangedViewModel(
          PlayingViewModel(),
          VictoryViewModel(canContinue: false),
        ),
      ],
      batchId: 1,
      settle: true,
    );
  }

  Future<void> givenTheGameLost() async {
    await _openPage();
    await _emitReady(
      score: 50,
      phase: const GameOverViewModel(),
      extra: 'lost',
      events: const [
        PhaseChangedViewModel(PlayingViewModel(), GameOverViewModel()),
      ],
      batchId: 1,
      settle: true,
    );
  }

  Future<void> whenPausedAndResumedWithSameBatch() async {
    await _emitReady(
      score: 20,
      phase: const PausedViewModel(),
      extra: 'paused',
      events: const [VariantEventViewModel<String>('move')],
      batchId: 1,
    );
    await _emitReady(
      score: 20,
      phase: const PlayingViewModel(),
      extra: 'resumed',
      events: const [VariantEventViewModel<String>('move')],
      batchId: 1,
    );
  }

  Future<void> whenVictoryRefreshesWithSameBatch() => _emitReady(
    score: 100,
    phase: const VictoryViewModel(canContinue: false),
    extra: 'won-refreshed',
    events: const [
      PhaseChangedViewModel(
        PlayingViewModel(),
        VictoryViewModel(canContinue: false),
      ),
    ],
    batchId: 1,
  );

  Future<void> whenDefeatRefreshesWithSameBatch() => _emitReady(
    score: 50,
    phase: const GameOverViewModel(),
    extra: 'lost-refreshed',
    events: const [
      PhaseChangedViewModel(PlayingViewModel(), GameOverViewModel()),
    ],
    batchId: 1,
  );

  void thenOnlyTheMoveSoundPlayedOnce() {
    expect(_audioDevice.playedEffects, [AppSounds.place]);
  }

  void thenOnlyTheVictorySoundPlayedOnce() {
    expect(_audioDevice.playedEffects, [AppSounds.victory]);
    expect(find.byKey(GamePageKeys.victory), findsOneWidget);
  }

  void thenOnlyTheDefeatSoundPlayedOnce() {
    expect(_audioDevice.playedEffects, [AppSounds.defeat]);
    expect(find.byKey(GamePageKeys.gameOver), findsOneWidget);
  }

  Future<void> _openPage() async {
    await _audio.apply(soundEffectsOn: true, musicOn: false);
    _presenter.emit(
      GameViewReady<String, String, String, String>(
        board: _board,
        score: 10,
        phase: const PlayingViewModel(),
        actions: _actionsFor(const PlayingViewModel()),
        extra: 'initial',
        eventBatchId: 0,
      ),
    );
    await _tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: HexaBlockApp.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: HexaTheme.of(null),
        home: AudioScope(
          audio: _audio,
          settings: null,
          child: GamePage<String, String, String, String, String>(
            presenter: _presenter,
            titleOf: (_) => 'Test Game',
            accent: const Color(0xFFFFB000),
            layout: const _SingleCellLayout(),
            cellPainter: const _NoOpCellPainter(),
            boardSurfaceOf: (board, _) => BoardSurface.fromViewModel(board),
            soundOf: (event) => switch (event) {
              VariantEventViewModel(visual: 'move') => AppSounds.place,
              _ => null,
            },
            howToPlay: const HowToPlay(
              rules: _emptyText,
              win: _emptyText,
              lose: _emptyText,
            ),
          ),
        ),
      ),
    );
    await _tester.pump();
  }

  Future<void> _emitReady({
    required int score,
    required GamePhaseViewModel phase,
    required String extra,
    required List<GameEventViewModel<String>> events,
    required int batchId,
    bool settle = false,
  }) async {
    _presenter.emit(
      GameViewReady<String, String, String, String>(
        board: _board,
        score: score,
        phase: phase,
        actions: _actionsFor(phase),
        extra: extra,
        events: events,
        eventBatchId: batchId,
      ),
    );
    if (settle) {
      await _tester.pumpAndSettle();
    } else {
      await _tester.pump();
    }
  }

  static String _emptyText(AppLocalizations _) => '';

  static GameActionsViewModel _actionsFor(GamePhaseViewModel phase) =>
      GameActionsViewModel(
        canPause: phase is PlayingViewModel,
        canResume: phase is PausedViewModel,
        canContinue: phase is VictoryViewModel && phase.canContinue,
        canEndRescue: false,
        isEnded: phase is VictoryViewModel || phase is GameOverViewModel,
        canUndo: false,
        canRedo: false,
        undoSteps: 0,
        supportsPowers: false,
        awaitingPayment: false,
      );
}

final class _FakeGamePresenter
    implements IGamePresenter<String, String, String, String> {
  final _controller =
      StreamController<
        GameViewState<String, String, String, String>
      >.broadcast();
  GameViewState<String, String, String, String> _state =
      const GameViewLoading();

  void emit(GameViewState<String, String, String, String> next) {
    _state = next;
    _controller.add(next);
  }

  Future<void> close() => _controller.close();

  @override
  GameViewState<String, String, String, String> get viewState => _state;

  @override
  Stream<GameViewState<String, String, String, String>> get viewStream =>
      _controller.stream;

  @override
  bool get isClosed => false;

  @override
  bool get keepsRecord => false;

  @override
  bool get offersNewGame => true;

  @override
  Duration? get activeTime => null;

  @override
  Future<bool> canReturnToGame() async => true;

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<bool> restart() async => true;

  @override
  Future<bool> leave() async => true;

  @override
  Future<void> undo() async {}

  @override
  Future<void> redo() async {}

  @override
  Future<void> newGame() async {}

  @override
  Future<void> continuePlaying() async {}
}

final class _RecordingAudioDevice implements AudioDevice {
  final playedEffects = <SoundId>[];

  @override
  Future<void> loadEffect(SoundId sound) async {}

  @override
  Future<void> playEffect(SoundId sound) async => playedEffects.add(sound);

  @override
  Future<void> startMusic(SoundId music) async {}

  @override
  Future<void> pauseMusic() async {}

  @override
  Future<void> resumeMusic() async {}

  @override
  Future<void> dispose() async {}
}

final class _SilentLogger implements ILogger {
  @override
  void log(LogEntry entry) {}
}

final class _SingleCellLayout implements TopologyLayout<String> {
  const _SingleCellLayout();

  @override
  Offset centerOf(String cell) => Offset.zero;

  @override
  List<Offset> cornersOf(String cell) => const [
    Offset(-1, -1),
    Offset(1, -1),
    Offset(1, 1),
    Offset(-1, 1),
  ];

  @override
  String cellAt(Offset point) => '0,0';
}

final class _NoOpCellPainter extends CellPainter<String> {
  const _NoOpCellPainter();

  @override
  void paintCell(Canvas canvas, Path outline, String? content) {}
}
