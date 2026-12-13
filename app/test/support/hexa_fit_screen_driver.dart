import 'package:drift/native.dart';
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/adapters/mappers/fit_level_mapper.dart';
import 'package:hexablock_app/adapters/presentation/game/coord_key_codec.dart';
import 'package:hexablock_app/adapters/presentation/hexa_fit/fit_presentation_models.dart';
import 'package:hexablock_app/config/dependencies.dart';
import 'package:hexablock_app/config/hexa_fit_module.dart';
import 'package:hexablock_app/frameworks/ui/board/board_geometry.dart';
import 'package:hexablock_app/frameworks/ui/board/board_view.dart';
import 'package:hexablock_app/frameworks/ui/board/piece_drag.dart';
import 'package:hexablock_app/frameworks/ui/board/shape_view.dart';
import 'package:hexablock_app/frameworks/ui/board/tile_symbol_scope.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_round_icon_button.dart';
import 'package:hexablock_app/frameworks/ui/components/sheet_sections.dart';
import 'package:hexablock_app/frameworks/ui/game/game_page_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexa_fit/fit_cell_painter.dart';
import 'package:hexablock_app/frameworks/ui/hexa_fit/fit_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:hexablock_app/frameworks/ui/navigation/app_navigator.dart';
import 'package:hexablock_app/frameworks/ui/screens/home/home_keys.dart';
import 'package:hexablock_app/frameworks/ui/screens/levels/level_select_keys.dart';
import 'package:hexablock_app/frameworks/ui/topologies/hex_layout.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Hexa Fit as the player opens it (D-176, ESTRATEGIA-PRUEBAS §5.1): the app
/// wired as `main` does, with the levels it ships, from its card on the home
/// screen.
///
/// `given…` set the device and the progress up, a single `when…` opens the
/// level selection or a level, and `then…` check what the screen shows,
/// found by its keys. The board and the tray are painted on a canvas, so
/// what they show is what the screen asks them to paint.
final class HexaFitScreenDriver {
  bool _symbolsHidden = false;

  /// The player chose to hide the symbols on the tiles (RN-COM-117).
  HexaFitScreenDriver givenTheSymbolsAreHidden() {
    _symbolsHidden = true;
    return this;
  }

  /// Every board and tray piece on screen is painted without symbols.
  void thenNoTileShowsASymbol() {
    final painters = [
      for (final widget in _tester.widgetList(
        find.byWidgetPredicate(
          (widget) =>
              widget is BoardView<String, int> ||
              widget is ShapeView<String, int>,
        ),
      ))
        switch (widget) {
          BoardView<String, int>(:final painter) => painter,
          ShapeView<String, int>(:final painter) => painter,
          _ => null,
        },
    ];
    expect(painters, hasLength(greaterThan(1)));
    for (final painter in painters) {
      expect((painter! as FitCellPainter).symbols.visible, isFalse);
    }
  }

  /// [app] under what the player chose about the symbols.
  Widget _withSymbols(Widget app) =>
      _symbolsHidden ? TileSymbolScope(visible: false, child: app) : app;

  /// A driver of the app on the screen of [_tester].
  HexaFitScreenDriver(this._tester);

  final WidgetTester _tester;

  static const _game = GameKey(HexaFitModule.id, defaultTopology);

  static const _layout = HexLayout();
  static final _codec = CoordKeyCodec<HexCoord>(
    (cell) => HexCoord(cell[0], cell[1]),
    (coord) => [coord.q, coord.r],
  );

  /// Enough of a move for a drag to start: past the slop of a drag.
  static const _dragStart = Offset(0, -2 * kTouchSlop);

  /// The clock of the app, which only moves when a test says so.
  final _clock = FakeClock();

  /// The best attempt the first level had before the test.
  LevelAttempt? _before;

  TestGesture? _gesture;
  bool _tearDownSet = false;
  Locale _locale = const Locale('es');
  Size _size = const Size(390, 844);
  List<int> _stars = const [];
  late final GetIt _getIt;

  /// The device is set to the language [code].
  HexaFitScreenDriver givenTheDeviceLanguageIs(String code) {
    _locale = Locale(code);
    return this;
  }

  /// The screen is [size] dp.
  HexaFitScreenDriver givenAScreenOf(Size size) {
    _size = size;
    return this;
  }

  /// The player completed the first levels with [stars], one value each.
  HexaFitScreenDriver givenTheFirstLevelsWereWonWith(List<int> stars) {
    _stars = stars;
    return this;
  }

  /// The player had already won the first level with this attempt.
  HexaFitScreenDriver givenTheFirstLevelWasWonIn({
    required int stars,
    required Duration time,
    required int moves,
  }) {
    _before = ProgressMother.attempt(
      stars: stars,
      timeMs: time.inMilliseconds,
      moves: moves,
    );
    return this;
  }

  /// [time] goes by on the first level (RN-HF-52).
  Future<void> whenTimePasses(Duration time) async {
    await _openTheFirstLevel();
    _clock.advance(time);
    await _settle();
  }

  /// Closes the app with a paused level and continues it from Home.
  Future<HexaFitScreenDriver> givenTheOfferedLevelWasContinued() async {
    await whenThePlayerPlaysTheLevelOffered();
    await _tap(GamePageKeys.pause);
    await _tester.pumpWidget(const SizedBox.shrink());
    await _tester.pumpWidget(
      _withSymbols(HexaBlockApp(home: _getIt<AppNavigator>().home)),
    );
    await _settle();
    await _tap(HomeKeys.card(HexaFitModule.id));
    await whenThePlayerResumes();
    return this;
  }

  /// Replays the level from the victory sheet.
  Future<void> whenThePlayerRepeatsTheLevel() => _tap(GamePageKeys.repeatLevel);

  /// Opens the level selection from the victory sheet.
  Future<void> whenThePlayerTapsAllTheLevels() => _tap(GamePageKeys.allLevels);

  /// The first level was cleared with its reference moves.
  Future<void> givenTheFirstLevelWasCleared() =>
      whenThePlayerSolvesTheFirstLevel(taking: Duration.zero);

  /// The final level was cleared with its reference solution.
  Future<void> givenTheLastLevelWasCleared() =>
      whenThePlayerSolvesTheLastLevel();

  /// The player pauses the game (RN-COM-32).
  Future<void> whenThePlayerPauses() async {
    await _openTheFirstLevel();
    await _tap(GamePageKeys.pause);
  }

  /// The player continues the paused game.
  Future<void> whenThePlayerResumes() => _tap(GamePageKeys.resume);

  /// The player solves the first level as in E-HF-1, taking [taking]: 3
  /// moves, one of them undone.
  Future<void> whenThePlayerSolvesTheFirstLevel({
    required Duration taking,
  }) async {
    await whenThePlayerPlaces(0, at: const HexCoord(0, 0));
    await whenThePlayerUndoes();
    await whenThePlayerRotatesThePiece(0);
    await whenThePlayerPlaces(0, at: const HexCoord(2, -1));
    _clock.advance(taking);
    await whenThePlayerPlaces(1, at: const HexCoord(0, 0));
  }

  /// The player opens the last level, the one the selection offers once the
  /// others are won, and covers it with its reference solution.
  Future<void> whenThePlayerSolvesTheLastLevel() async {
    if (find.byKey(GamePageKeys.board).evaluate().isEmpty) {
      await whenThePlayerPlaysTheLevelOffered();
    }
    final definitions = (await _tester.runAsync(
      () => _getIt<ILevelRepository>().bundled(_game),
    ))!;
    const topology = HexTopology();
    final level = const FitLevelMapper().fromDefinition(
      definitions.last,
      topology,
      (cell) => HexCoord(cell[0], cell[1]),
    );
    for (final (slot, piece) in level.pieces.indexed) {
      final cells = level.solution[piece.name]!;
      final target = topology.normalize(Shape.fromCells(cells));
      while (_shapeInTheTray(slot) != target) {
        await _tap(FitKeys.piece(slot));
        await _tap(FitKeys.rotate);
      }
      final anchor = cells.firstWhere((cell) {
        final placed = topology.place(target, cell);
        return placed != null && placed.containsAll(cells);
      });
      await _tester.ensureVisible(find.byKey(FitKeys.piece(slot)));
      await _tester.pump();
      await whenThePlayerPlaces(slot, at: anchor);
    }
  }

  Shape<HexCoord> _shapeInTheTray(int slot) => Shape.fromCells([
    for (final key
        in _tester
            .widget<ShapeView<String, int>>(
              find.descendant(
                of: find.byKey(FitKeys.piece(slot), skipOffstage: false),
                matching: find.byType(ShapeView<String, int>),
                skipOffstage: false,
              ),
            )
            .cells)
      _codec.decode(key),
  ]);

  /// The player drags a finger from the cell [from] of the figure to the
  /// cell [to], on the level that is open.
  Future<void> whenThePlayerSwipesTheFigure({
    required HexCoord from,
    required HexCoord to,
  }) async {
    final origin = _tester.getTopLeft(find.byKey(GamePageKeys.board));
    final gesture = await _tester.startGesture(
      origin + _geometry.centerOf(from),
    );
    await gesture.moveBy(_dragStart);
    await gesture.moveTo(origin + _geometry.centerOf(to));
    await _settle();
    await gesture.up();
    await _settle();
  }

  /// The player taps the piece of [slot] of the level that is open.
  Future<void> whenThePlayerPicksThePiece(int slot) =>
      _tap(FitKeys.piece(slot));

  /// The piece [index] has its anchor on the figure (RN-HF-100).
  void thenThePieceIsAnchored(int index) =>
      expect(find.byKey(FitKeys.anchor(index)), findsOneWidget);

  /// The slot of the piece [index] has a lock (RN-HF-102).
  void thenThePieceIsLocked(int index) => expect(
    find.byKey(FitKeys.noRotate(index), skipOffstage: false),
    findsOneWidget,
  );

  /// The screen explains [modifier] with [text].
  void thenTheNoticeSays(FitModifier modifier, String text) => expect(
    find.descendant(
      of: find.byKey(FitKeys.notice(_modifierVisual(modifier))),
      matching: find.text(text),
    ),
    findsOneWidget,
  );

  static FitModifierVisual _modifierVisual(FitModifier modifier) =>
      switch (modifier) {
        FitModifier.anchored => FitModifierVisual.anchored,
        FitModifier.spare => FitModifierVisual.spare,
        FitModifier.noRotate => FitModifierVisual.noRotate,
      };

  /// The victory sheet is titled [title].
  void thenTheVictorySays(String title) {
    expect(
      find.descendant(
        of: find.byKey(GamePageKeys.victory),
        matching: find.text(title),
      ),
      findsOneWidget,
    );
  }

  /// The stars of completing, moves and time are [earned] (RN-HF-64).
  void thenTheStarsAre(List<bool> earned) {
    expect(
      _tester.widget<SheetStars>(find.byKey(FitKeys.victoryStars)).earned,
      earned,
    );
  }

  /// The sheet says [text] about the missing stars.
  void thenItSaysWhatIsMissing(String text) {
    expect(_textIn(FitKeys.victoryMissing), text);
  }

  /// No star is missing, so the sheet says nothing about it.
  void thenNoStarIsMissing() {
    expect(find.byKey(FitKeys.victoryMissing), findsNothing);
  }

  /// The sheet shows the [time] and the [moves] of the game.
  void thenTheVictoryFiguresAre(String time, String moves) {
    expect(
      [_textIn(FitKeys.victoryTime), _textIn(FitKeys.victoryMoves)],
      [time, moves],
    );
  }

  /// The sheet shows [text] as the best attempt of the level (RN-HF-71).
  void thenTheBestAttemptIs(String text) {
    expect(_textIn(FitKeys.victoryBest), text);
  }

  /// The device keeps the first level with this attempt (RN-HF-70, 71).
  Future<void> thenTheFirstLevelIsSavedWith({
    required int stars,
    required Duration time,
    required int moves,
  }) async {
    final saved = await _tester.runAsync(() async {
      final levels = await _getIt<ILevelRepository>().bundled(_game);
      final progress = await _getIt<IProgressRepository>().load(
        ProfileId.guest,
        _game,
      );
      return (progress! as LevelsProgress).levels[levels.first.id];
    });
    expect(
      (saved?.stars, saved?.timeMs, saved?.moves),
      (stars, time.inMilliseconds, moves),
    );
  }

  /// The victory offers every level again, and no next one.
  void thenThereIsNoNextLevel() {
    expect(find.byKey(GamePageKeys.nextLevel), findsNothing);
    expect(find.byKey(GamePageKeys.allLevels), findsOneWidget);
  }

  /// The victory offers the next level.
  void thenTheNextLevelIsOffered() {
    expect(find.byKey(GamePageKeys.nextLevel), findsOneWidget);
  }

  /// The chip of the time says [text].
  void thenTheTimeSays(String text) => expect(_textIn(FitKeys.time), text);

  /// The player opens Hexa Fit from the home screen.
  Future<void> whenThePlayerOpensHexaFit() => _open();

  /// The player opens Hexa Fit and plays the level the selection offers.
  Future<void> whenThePlayerPlaysTheLevelOffered() async {
    await _open();
    await _tap(LevelSelectKeys.play);
  }

  /// The player drags the piece of [slot] until its first cell is over
  /// [over], and keeps it there. The first level is open, whose pieces are
  /// the ones of E-HF-1 (HF-02).
  Future<void> whenThePlayerDrags(int slot, {required HexCoord over}) async {
    await _openTheFirstLevel();
    await _dragFrom(
      _tester.getCenter(find.byKey(FitKeys.piece(slot))),
      _shapeInTheTray(slot),
      over,
    );
  }

  /// The player drags the placed piece of [slot], taking it by its cell
  /// [from], until its first cell is over [over], and keeps it there. The
  /// first level is open and the piece is as it was in the tray (HF-04).
  Future<void> whenThePlayerDragsThePlacedPiece(
    int slot, {
    required HexCoord from,
    required HexCoord over,
  }) async {
    await _openTheFirstLevel();
    await _dragFrom(
      _tester.getTopLeft(find.byKey(GamePageKeys.board)) +
          _geometry.centerOf(from),
      FitStateMother.start().shapes[slot],
      over,
    );
  }

  /// The player moves the placed piece of [slot], taken by its cell
  /// [from], to the anchor [to] and lets it go (RN-HF-33).
  Future<void> whenThePlayerMovesThePlacedPiece(
    int slot, {
    required HexCoord from,
    required HexCoord to,
  }) async {
    await whenThePlayerDragsThePlacedPiece(slot, from: from, over: to);
    await _letGo();
  }

  /// The player takes the placed piece of [slot], by its cell [from], away
  /// from the figure, over the title, and lets it go (RN-HF-34).
  Future<void> whenThePlayerDropsThePlacedPieceOutsideTheFigure(
    int slot, {
    required HexCoord from,
  }) async {
    await whenThePlayerDragsThePlacedPiece(
      slot,
      from: from,
      over: const HexCoord(0, 0),
    );
    final gesture = _gesture ?? fail('No piece is being dragged');
    await gesture.moveTo(_tester.getCenter(find.text('Hexa Fit · Nivel 1')));
    await _settle();
    await _letGo();
  }

  BoardGeometry<HexCoord> get _geometry => BoardGeometry.fit(_layout, [
    for (final key in _boardView.board.cells) _codec.decode(key),
  ], _tester.getSize(find.byKey(GamePageKeys.board)));

  /// Presses at [start], drags the piece of [shape] until its first cell is
  /// over [over] and keeps the finger there.
  Future<void> _dragFrom(
    Offset start,
    Shape<HexCoord> shape,
    HexCoord over,
  ) async {
    final geometry = _geometry;
    final drag = PieceDrag(
      _layout,
      shape.cells,
      FitStateMother.start().board.topology.inReadingOrder(shape.cells).first,
      geometry.scale,
    );
    final target =
        _tester.getTopLeft(find.byKey(GamePageKeys.board)) +
        geometry.centerOf(over) -
        drag.anchorCenter +
        drag.grip;
    final gesture = await _tester.startGesture(start);
    if (_gesture == null && !_tearDownSet) {
      _tearDownSet = true;
      addTearDown(() => _gesture?.up());
    }
    _gesture = gesture;
    await gesture.moveBy(_dragStart);
    await _tester.pump();
    await gesture.moveTo(target);
    await _settle();
  }

  /// The player drags the piece of [slot] over [at] and lets it go there.
  Future<void> whenThePlayerPlaces(int slot, {required HexCoord at}) async {
    await whenThePlayerDrags(slot, over: at);
    await _letGo();
  }

  /// The player drags the piece of [slot] away from the figure, over the
  /// title, and lets it go.
  Future<void> whenThePlayerDropsOutsideTheFigure(int slot) async {
    await whenThePlayerDrags(slot, over: const HexCoord(0, 0));
    final gesture = _gesture ?? fail('No piece is being dragged');
    await gesture.moveTo(_tester.getCenter(find.text('Hexa Fit · Nivel 1')));
    await _settle();
    await _letGo();
  }

  /// The device asks to reduce motion.
  HexaFitScreenDriver givenReducedMotion() {
    _tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(_tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    return this;
  }

  /// The player plays the first level and has not touched a piece yet.
  Future<void> whenThePlayerOpensTheFirstLevel() => _openTheFirstLevel();

  /// The player taps the piece of [slot] of the tray. The first level is
  /// open (HF-03).
  Future<void> whenThePlayerTapsThePiece(int slot) async {
    await _openTheFirstLevel();
    await _tap(FitKeys.piece(slot));
  }

  /// The player taps the piece of [slot] and then «Rotar».
  Future<void> whenThePlayerRotatesThePiece(int slot) async {
    await whenThePlayerTapsThePiece(slot);
    await _tap(FitKeys.rotate);
  }

  /// The player taps «Rotar» again.
  Future<void> whenThePlayerRotatesAgain() => _tap(FitKeys.rotate);

  /// The player taps the piece of [slot] and «Rotar», and the screen shows
  /// only the first moments of the turn.
  Future<void> whenThePlayerStartsToRotateThePiece(int slot) async {
    await whenThePlayerTapsThePiece(slot);
    await _tester.tap(find.byKey(FitKeys.rotate));
    await _tester.pump();
    await _tester.pump(const Duration(milliseconds: 50));
  }

  /// The player taps «Deshacer» (HF-05). The first level is open.
  Future<void> whenThePlayerUndoes() async {
    await _openTheFirstLevel();
    await _tap(FitKeys.undo);
  }

  /// The player taps «Rehacer» (HF-05). The first level is open.
  Future<void> whenThePlayerRedoes() async {
    await _openTheFirstLevel();
    await _tap(FitKeys.redo);
  }

  /// The player already undid the last turn.
  Future<HexaFitScreenDriver> givenThePlayerUndid() async {
    await whenThePlayerUndoes();
    return this;
  }

  /// The player already placed the piece of [slot] on [at].
  Future<HexaFitScreenDriver> givenThePlayerPlaced(
    int slot, {
    required HexCoord at,
  }) async {
    await whenThePlayerPlaces(slot, at: at);
    return this;
  }

  /// The board shows [piece] on every one of [cells], and nothing else.
  void thenThePieceCovers(PieceId piece, Set<HexCoord> cells) {
    expect(
      {
        for (final cell in _boardView.board.cells)
          if (_boardView.board.cell(cell) == piece.value) cell,
      },
      {for (final cell in cells) _codec.encode(cell)},
    );
  }

  /// The piece of [slot] in the tray has exactly [cells] (HF-03).
  void thenThePieceOfTheTrayHas(int slot, Set<HexCoord> cells) {
    final view = _tester.widget<ShapeView<String, int>>(
      find.descendant(
        of: find.byKey(FitKeys.piece(slot)),
        matching: find.byType(ShapeView<String, int>),
      ),
    );
    expect(view.cells.toSet(), {for (final cell in cells) _codec.encode(cell)});
  }

  /// Only the piece of [slot] is marked as selected (HF-03).
  void thenOnlyThePieceIsSelected(int slot) {
    expect(find.byKey(FitKeys.selectedPiece), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(FitKeys.piece(slot)),
        matching: find.byKey(FitKeys.selectedPiece),
      ),
      findsOneWidget,
    );
  }

  /// No piece is marked as selected.
  void thenNoPieceIsSelected() {
    expect(find.byKey(FitKeys.selectedPiece), findsNothing);
  }

  /// «Rotar» can be tapped (HF-03).
  void thenRotateIsEnabled() => expect(_rotateButton.onPressed, isNotNull);

  /// «Rotar» is disabled.
  void thenRotateIsDisabled() => expect(_rotateButton.onPressed, isNull);

  /// «Rotar» is announced as [label].
  void thenRotateIsCalled(String label) => expect(_rotateButton.label, label);

  /// The piece turns by spinning (HF-03).
  void thenThePieceSpins(int slot) {
    expect(find.byKey(FitKeys.turnSpin(slot)), findsOneWidget);
    expect(find.byKey(FitKeys.turnFade(slot)), findsNothing);
  }

  /// The piece turns with a fade and no spin: reduced motion (HF-03).
  void thenThePieceFadesWithoutSpinning(int slot) {
    expect(find.byKey(FitKeys.turnFade(slot)), findsOneWidget);
    expect(find.byKey(FitKeys.turnSpin(slot)), findsNothing);
  }

  /// «Deshacer» can be tapped (HF-05).
  void thenUndoIsEnabled() => expect(_undoButton.onPressed, isNotNull);

  /// «Deshacer» is disabled: there is nothing to undo.
  void thenUndoIsDisabled() => expect(_undoButton.onPressed, isNull);

  /// «Rehacer» can be tapped (HF-05).
  void thenRedoIsEnabled() => expect(_redoButton.onPressed, isNotNull);

  /// «Rehacer» is disabled: there is nothing to redo.
  void thenRedoIsDisabled() => expect(_redoButton.onPressed, isNull);

  /// «Deshacer» and «Rehacer» are announced as [undo] and [redo].
  void thenTheHistoryButtonsAreCalled(String undo, String redo) {
    expect([_undoButton.label, _redoButton.label], [undo, redo]);
  }

  /// The badge of «Deshacer» counts [steps], and is announced as [label]
  /// (DIS-16).
  void thenTheUndoBadgeCounts(int steps, {required String label}) {
    expect(_undoButton.badge, steps);
    expect(_undoButton.badgeLabel, label);
    expect(
      find.descendant(
        of: find.byKey(FitKeys.undo),
        matching: find.byKey(ComponentKeys.badge),
      ),
      findsOneWidget,
    );
  }

  /// «Deshacer» has no badge: there is no step to count.
  void thenThereIsNoUndoBadge() {
    expect(
      find.descendant(
        of: find.byKey(FitKeys.undo),
        matching: find.byKey(ComponentKeys.badge),
      ),
      findsNothing,
    );
  }

  HexaRoundIconButton get _undoButton =>
      _tester.widget<HexaRoundIconButton>(find.byKey(FitKeys.undo));

  HexaRoundIconButton get _redoButton =>
      _tester.widget<HexaRoundIconButton>(find.byKey(FitKeys.redo));

  HexaRoundIconButton get _rotateButton =>
      _tester.widget<HexaRoundIconButton>(find.byKey(FitKeys.rotate));

  /// The board covers [count] cells in all.
  void thenTheCoveredCellsAre(int count) {
    expect(
      _boardView.board.cells.where((c) => _boardView.board.cell(c) != null),
      hasLength(count),
    );
  }

  /// The board previews [cells] as a move that fits (HF-02).
  void thenThePreviewFits(Set<HexCoord> cells) {
    final preview = _boardView.preview;
    expect(preview?.cells.toSet(), {for (final c in cells) _codec.encode(c)});
    expect(preview?.valid, isTrue);
  }

  /// The board previews [cells] as a move that does not fit (HF-02).
  void thenThePreviewDoesNotFit(Set<HexCoord> cells) {
    final preview = _boardView.preview;
    expect(preview?.cells.toSet(), {for (final c in cells) _codec.encode(c)});
    expect(preview?.valid, isFalse);
  }

  /// The board previews no move.
  void thenThereIsNoPreview() {
    expect(_boardView.preview, isNull);
  }

  /// The chips of the level selection say [texts].
  void thenTheSelectionChipsSay(List<String> texts) {
    expect([
      _textIn(LevelSelectKeys.progress),
      _textIn(LevelSelectKeys.gameChip),
    ], texts);
  }

  /// The game is titled [title].
  void thenTheTitleIs(String title) {
    expect(find.text(title), findsOneWidget);
  }

  /// The chips of the time, the moves and the two stars say [texts].
  void thenTheFiguresSay(List<String> texts) {
    expect([
      for (final key in [
        FitKeys.time,
        FitKeys.moves,
        FitKeys.starMoves,
        FitKeys.starTime,
      ])
        _textIn(key),
    ], texts);
  }

  /// The board is a figure of [cells] empty cells (RN-HF-20).
  void thenTheFigureIsEmptyWith(int cells) {
    final view = _tester.widget<BoardView<String, int>>(
      find.byKey(GamePageKeys.board),
    );
    expect(view.board.cells, hasLength(cells));
    expect(view.board.cells.where((c) => view.board.cell(c) != null), isEmpty);
  }

  /// The tray shows [pieces] pieces, every one of the level (DIS-14).
  void thenTheTrayShows(int pieces) {
    expect(
      find.descendant(
        of: find.byKey(FitKeys.tray),
        matching: find.byType(ShapeView<String, int>),
        skipOffstage: false,
      ),
      findsNWidgets(pieces),
    );
  }

  /// There is no score, no record and no undo (DIS-02, RN-COM-60).
  void thenThereIsNoScoreNorUndo() {
    expect(find.byKey(GamePageKeys.score), findsNothing);
    expect(find.byKey(GamePageKeys.record), findsNothing);
    expect(find.byKey(GamePageKeys.undo), findsNothing);
  }

  /// Nothing overflows.
  void thenNothingOverflows() {
    expect(_tester.takeException(), isNull);
    expect(find.byKey(GamePageKeys.board), findsOneWidget);
  }

  BoardView<String, int> get _boardView =>
      _tester.widget<BoardView<String, int>>(find.byKey(GamePageKeys.board));

  Future<void> _openTheFirstLevel() async {
    if (find.byKey(GamePageKeys.board).evaluate().isNotEmpty) return;
    if (_before == null) return whenThePlayerPlaysTheLevelOffered();
    // Once the first level is won, the selection offers the second one.
    await _open();
    await _tap(LevelSelectKeys.level(FitLevelMother.id));
    if (find.byKey(GamePageKeys.board).evaluate().isEmpty) {
      await _tap(LevelSelectKeys.play);
    }
  }

  Future<void> _letGo() async {
    final gesture = _gesture ?? fail('No piece is being dragged');
    _gesture = null;
    await gesture.up();
    await _settle();
  }

  String? _textIn(Key key) => _tester
      .widget<Text>(
        find.descendant(
          of: find.byKey(key),
          matching: find.byWidgetPredicate((widget) => widget is Text),
          matchRoot: true,
        ),
      )
      .data;

  Future<void> _tap(Key key) async {
    await _tester.ensureVisible(find.byKey(key));
    await _tester.pump();
    await _tester.tap(find.byKey(key));
    await _settle();
  }

  Future<void> _open() async {
    _getIt = GetIt.asNewInstance();
    addTearDown(_getIt.reset);
    // The bundle keeps what an earlier test was still reading.
    rootBundle.clear();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await _tester.runAsync(() async {
      await registerDependencies(
        _getIt,
        rootBundle,
        newSeed: () => 1,
        databaseExecutor: NativeDatabase.memory(),
        logger: FakeLogger(),
        baseUrl: '',
        delay: FakeDelay(FakeClock()),
        clock: _clock,
      );
      if (_before case final before?) {
        final levels = await _getIt<ILevelRepository>().bundled(_game);
        await _getIt<IProgressRepository>().save(
          ProfileId.guest,
          _game,
          ProgressMother.levels({levels.first.id: before}),
        );
      }
      if (_stars.isNotEmpty) {
        final levels = await _getIt<ILevelRepository>().bundled(_game);
        await _getIt<IProgressRepository>().save(
          ProfileId.guest,
          _game,
          ProgressMother.levels({
            for (final (index, stars) in _stars.indexed)
              levels[index].id: ProgressMother.attempt(stars: stars),
          }),
        );
      }
    });
    _tester.platformDispatcher.localesTestValue = [_locale];
    addTearDown(_tester.platformDispatcher.clearLocalesTestValue);
    _tester.view
      ..physicalSize = _size
      ..devicePixelRatio = 1;
    addTearDown(_tester.view.reset);
    await _tester.pumpWidget(
      _withSymbols(HexaBlockApp(home: _getIt<AppNavigator>().home)),
    );
    await _settle();
    await _tap(HomeKeys.card(HexaFitModule.id));
  }

  /// Lets the real database answer and the screen animate, a few frames at
  /// a time: the in-memory database runs outside the test's fake clock.
  Future<void> _settle() async {
    for (var i = 0; i < 12; i++) {
      await _tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await _tester.pump(const Duration(milliseconds: 100));
    }
  }
}
