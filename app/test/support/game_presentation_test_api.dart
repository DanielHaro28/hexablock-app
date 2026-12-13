import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';

import 'package:hexablock_app/adapters/presentation/game/game_presentation_adapter.dart';
import 'package:hexablock_app/adapters/presentation/game/game_presentation_models.dart';

/// Visual cell model for Layer 3 presentation adapter tests.
final class TestCellVisual {
  const TestCellVisual(this.text);

  final String text;

  @override
  bool operator ==(Object other) =>
      other is TestCellVisual && other.text == text;

  @override
  int get hashCode => text.hashCode;
}

/// Visual extra model for Layer 3 presentation adapter tests.
final class TestExtraVisual {
  const TestExtraVisual(this.tag);

  final String tag;

  @override
  bool operator ==(Object other) =>
      other is TestExtraVisual && other.tag == tag;

  @override
  int get hashCode => tag.hashCode;
}

/// Visual preview model for Layer 3 presentation adapter tests.
final class TestPreviewVisual {
  const TestPreviewVisual(this.coordKey);

  final String coordKey;

  @override
  bool operator ==(Object other) =>
      other is TestPreviewVisual && other.coordKey == coordKey;

  @override
  int get hashCode => coordKey.hashCode;
}

final class _TestPresentationMapper
    implements
        IVariantPresentationMapper<
          String,
          String,
          String,
          String,
          TestCellVisual,
          String,
          TestPreviewVisual,
          TestExtraVisual
        > {
  const _TestPresentationMapper();

  @override
  TestCellVisual cellVisual(String data) => TestCellVisual('v:$data');

  @override
  String eventVisual(String data) => 'anim:$data';

  @override
  TestPreviewVisual previewVisual(String data) => TestPreviewVisual(data);

  @override
  TestExtraVisual extraVisual(String extra) => TestExtraVisual('extra:$extra');
}

/// Testing API for [GamePresentationAdapter] and [GameViewState] (T-33, D-176).
final class GamePresentationTestApi {
  final GamePresentationAdapter<
    String,
    String,
    String,
    String,
    TestCellVisual,
    String,
    TestPreviewVisual,
    TestExtraVisual
  >
  _adapter = const GamePresentationAdapter(_TestPresentationMapper());

  GameStateProjection<String, String>? _stateProjection;
  TurnOutcomeProjection<String, String, String>? _turnProjection;
  EndRescueOutcomeProjection<String, String>? _endRescueProjection;
  MovePreviewProjection<String>? _previewProjection;

  GameViewState<TestCellVisual, TestPreviewVisual, String, TestExtraVisual>?
  _viewState;
  MovePreviewViewModel<TestPreviewVisual>? _previewViewModel;

  int? _record;
  bool _newRecord = false;

  /// Configures an infinite game state projection.
  GamePresentationTestApi givenAnInfiniteProjection({
    int score = 40,
    int? record = 100,
    bool newRecord = false,
    Duration? activeTime = const Duration(seconds: 12),
  }) {
    _stateProjection = GameStateProjection<String, String>(
      board: BoardProjection(const [
        BoardCellProjection(coordKey: '0,0', content: 'A'),
        BoardCellProjection(coordKey: '1,0', content: null),
      ]),
      score: score,
      phase: const PlayingPhaseProjection(),
      actions: const GameActionsProjection(
        canPause: true,
        canResume: false,
        canContinue: false,
        canEndRescue: false,
        isEnded: false,
        canUndo: true,
        canRedo: false,
        undoSteps: 1,
        supportsPowers: true,
        awaitingPayment: false,
      ),
      powersUsed: 0,
      levelId: null,
      activeTime: activeTime,
      token: 1,
      extra: 'infinite',
    );
    _record = record;
    _newRecord = newRecord;
    return this;
  }

  /// Configures a level-based turn outcome projection.
  GamePresentationTestApi givenALevelTurnOutcome({
    String levelId = 'level-03',
    bool accepted = true,
  }) {
    final state = GameStateProjection<String, String>(
      board: BoardProjection(const [
        BoardCellProjection(coordKey: '0,0', content: 'B'),
      ]),
      score: accepted ? 50 : 20,
      phase: accepted
          ? const VictoryPhaseProjection(canContinue: false)
          : const PlayingPhaseProjection(),
      actions: GameActionsProjection(
        canPause: !accepted,
        canResume: false,
        canContinue: false,
        canEndRescue: false,
        isEnded: accepted,
        canUndo: false,
        canRedo: false,
        undoSteps: 0,
        supportsPowers: false,
        awaitingPayment: false,
      ),
      powersUsed: 0,
      levelId: levelId,
      activeTime: const Duration(seconds: 30),
      token: 2,
      extra: 'level',
    );
    _turnProjection = TurnOutcomeProjection<String, String, String>(
      accepted: accepted,
      outcome: accepted
          ? const VictoryOutcomeProjection(canContinue: false)
          : null,
      rejection: accepted ? null : RejectionProjection('blocked'),
      events: accepted
          ? const [
              VariantEventProjection('clear'),
              ScoreChangedEventProjection(20, 50),
              PhaseChangedEventProjection(
                ResolvingPhaseProjection(),
                VictoryPhaseProjection(canContinue: false),
              ),
            ]
          : [MoveRejectedEventProjection(RejectionProjection('blocked'))],
      state: state,
      completedLevelId: accepted ? levelId : null,
    );
    return this;
  }

  /// Configures an end-rescue outcome projection.
  GamePresentationTestApi givenAnEndRescueOutcome({
    String levelId = 'level-05',
    int score = 75,
  }) {
    _endRescueProjection = EndRescueOutcomeProjection<String, String>(
      state: GameStateProjection<String, String>(
        board: BoardProjection(const [
          BoardCellProjection(coordKey: '0,0', content: 'R'),
        ]),
        score: score,
        phase: const GameOverPhaseProjection(),
        actions: const GameActionsProjection(
          canPause: false,
          canResume: false,
          canContinue: false,
          canEndRescue: false,
          isEnded: true,
          canUndo: false,
          canRedo: false,
          undoSteps: 0,
          supportsPowers: true,
          awaitingPayment: false,
        ),
        powersUsed: 1,
        levelId: levelId,
        activeTime: const Duration(seconds: 45),
        token: 3,
        extra: 'rescue-ended',
      ),
    );
    return this;
  }

  /// Configures a move preview projection.
  GamePresentationTestApi givenAMovePreview({
    String coordKey = '1,0',
    String? rejectionCode,
  }) {
    _previewProjection = MovePreviewProjection(
      move: coordKey,
      rejection: rejectionCode == null
          ? null
          : RejectionProjection(rejectionCode),
    );
    return this;
  }

  /// Translates the configured state projection to [GameViewReady].
  void whenStateIsAdapted() {
    _viewState = _adapter.fromState(
      _stateProjection!,
      record: _record,
      newRecord: _newRecord,
    );
  }

  /// Translates the configured turn outcome projection to [GameViewReady].
  void whenTurnOutcomeIsAdapted() {
    _viewState = _adapter.fromTurnOutcome(_turnProjection!, eventBatchId: 1);
  }

  /// Translates the configured end-rescue outcome projection to [GameViewReady].
  void whenEndRescueOutcomeIsAdapted() {
    _viewState = _adapter.fromEndRescueOutcome(_endRescueProjection!);
  }

  /// Translates the configured preview projection to [MovePreviewViewModel].
  void whenPreviewIsAdapted() {
    _previewViewModel = _adapter.fromPreview(_previewProjection!);
  }

  /// Asserts that the resulting view state is [GameViewReady] with expected
  /// visual cells, phase, actions, score, time, record, levelId, and extra.
  void thenViewIsReady({
    required int expectedScore,
    required String? expectedLevelId,
    required TestExtraVisual expectedExtra,
    required List<BoardCellViewModel<TestCellVisual>> expectedCells,
    GamePhaseViewModel? expectedPhase,
    GameActionsViewModel? expectedActions,
    Duration? expectedActiveTime,
    int? expectedRecord,
    bool? expectedNewRecord,
    String? expectedRejectionCode,
  }) {
    expect(
      _viewState,
      isA<
        GameViewReady<
          TestCellVisual,
          TestPreviewVisual,
          String,
          TestExtraVisual
        >
      >(),
    );
    final ready =
        _viewState!
            as GameViewReady<
              TestCellVisual,
              TestPreviewVisual,
              String,
              TestExtraVisual
            >;
    expect(ready.score, expectedScore);
    expect(ready.levelId, expectedLevelId);
    expect(ready.extra, expectedExtra);
    expect(ready.board.cells, expectedCells);
    if (expectedPhase != null) expect(ready.phase, expectedPhase);
    if (expectedActions != null) expect(ready.actions, expectedActions);
    if (expectedActiveTime != null) {
      expect(ready.activeTime, expectedActiveTime);
    }
    if (expectedRecord != null) expect(ready.record, expectedRecord);
    if (expectedNewRecord != null) expect(ready.newRecord, expectedNewRecord);
    if (expectedRejectionCode != null) {
      expect(ready.rejection?.code, expectedRejectionCode);
    }
  }

  /// Asserts the adapted events preserve order and visual mapping.
  void thenEventsAre(List<GameEventViewModel<String>> expected) {
    final ready =
        _viewState!
            as GameViewReady<
              TestCellVisual,
              TestPreviewVisual,
              String,
              TestExtraVisual
            >;
    expect(ready.events, expected);
  }

  /// Asserts that mutating the view model lists throws [UnsupportedError].
  void thenViewModelsAreImmutable() {
    final ready =
        _viewState!
            as GameViewReady<
              TestCellVisual,
              TestPreviewVisual,
              String,
              TestExtraVisual
            >;
    expect(
      () => ready.board.cells.add(
        const BoardCellViewModel(coordKey: '9,9', content: null),
      ),
      throwsUnsupportedError,
    );
    expect(
      () => ready.events.add(const StateRestoredViewModel()),
      throwsUnsupportedError,
    );
  }

  /// Asserts the adapted preview validity and visual payload.
  void thenPreviewIs({
    required bool isValid,
    required TestPreviewVisual move,
    String? rejectionCode,
  }) {
    expect(_previewViewModel!.isValid, isValid);
    expect(_previewViewModel!.move, move);
    expect(_previewViewModel!.rejection?.code, rejectionCode);
  }
}
