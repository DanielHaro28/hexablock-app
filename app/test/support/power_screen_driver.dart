import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/adapters/presentation/game/coord_key_codec.dart';
import 'package:hexablock_app/adapters/presentation/game/game_cubit.dart';
import 'package:hexablock_app/adapters/presentation/game/game_screen_state.dart';
import 'package:hexablock_app/adapters/presentation/hexa_lines/lines_game_presenter.dart';
import 'package:hexablock_app/adapters/presentation/hexa_lines/lines_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/wallet/wallet_cubit.dart';
import 'package:hexablock_app/config/game_launcher.dart';
import 'package:hexablock_app/config/hexa_lines_module.dart';
import 'package:hexablock_app/frameworks/ui/board/board_geometry.dart';
import 'package:hexablock_app/frameworks/ui/board/board_view.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_jar_counter.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_tappable.dart';
import 'package:hexablock_app/frameworks/ui/game/game_exits.dart';
import 'package:hexablock_app/frameworks/ui/game/game_page_keys.dart';
import 'package:hexablock_app/frameworks/ui/game/rescue_sheet.dart';
import 'package:hexablock_app/frameworks/ui/hexa_lines/lines_event_sounds.dart';
import 'package:hexablock_app/frameworks/ui/hexa_lines/lines_game_screen.dart';
import 'package:hexablock_app/frameworks/ui/hexa_lines/lines_how_to_play.dart';
import 'package:hexablock_app/frameworks/ui/hexa_lines/lines_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:hexablock_app/frameworks/ui/topologies/hex_layout.dart';
import 'package:hexablock_app/frameworks/ui/topologies/keyed_topology_layout.dart';

typedef _Cubit =
    GameCubit<HexCoord, PieceColor, LinesMove<HexCoord>, LinesState<HexCoord>>;

/// The game screen with its powers, as the player uses it (POD-03, D-176).
///
/// It shows Hexa Lines with the real rules and use cases over the doubles of
/// `hexa_test_support`: a test says what the player has, what they tap and
/// what they see.
final class PowerScreenDriver {
  /// A driver of the screen of [_tester].
  PowerScreenDriver(this._tester);

  static final _codec = CoordKeyCodec<HexCoord>(
    (cell) => HexCoord(cell[0], cell[1]),
    (coord) => [coord.q, coord.r],
  );
  static final _layout = KeyedTopologyLayout<HexCoord>(
    const HexLayout(),
    _codec,
  );
  final WidgetTester _tester;

  /// The powers of Hexa Lines (RN-HL-90).
  static const bomb = 'lines-bomb';

  /// «Bandeja nueva» (RN-HL-90).
  static const tray = 'lines-tray';

  /// «Gota» (RN-HL-90).
  static const drop = 'lines-drop';

  static const _key = SavedGameKey(
    ProfileId.guest,
    GameKey(HexaLinesModule.id, defaultTopology),
  );

  LinesState<HexCoord> _game = LinesStateMother.state();
  int _jars = 100;
  final _owned = <String>[];
  int _shopVisits = 0;
  Size _size = const Size(400, 900);
  late final _Cubit _cubit;
  late final FakeSpendLedgerRepository _ledger;
  bool _open = false;
  bool _withoutSaving = false;

  /// The game on screen is [state].
  PowerScreenDriver givenTheGame(LinesState<HexCoord> state) {
    _game = state;
    return this;
  }

  /// The player has [jars] jars of honey.
  PowerScreenDriver givenJars(int jars) {
    _jars = jars;
    return this;
  }

  /// The player has one unit of [power] in the inventory.
  PowerScreenDriver givenAUnitOf(String power) {
    _owned.add(power);
    return this;
  }

  /// The phone measures [size].
  PowerScreenDriver givenAScreenOf(Size size) {
    _size = size;
    return this;
  }

  /// The app plays without saving (RN-COM-114).
  PowerScreenDriver givenTheAppDoesNotSave() {
    _withoutSaving = true;
    return this;
  }

  /// The player opens the screen.
  Future<void> whenTheScreenOpens() => _openTheScreen();

  /// The player taps the button of [power].
  Future<void> whenThePlayerTapsThePower(String power) async {
    await _openTheScreen();
    await _tap(find.byKey(ComponentKeys.powerButton(power)));
  }

  /// The player taps the [cell] of the board.
  Future<void> whenThePlayerTapsTheCell(HexCoord cell) async {
    final board = find.byKey(GamePageKeys.board);
    final geometry = BoardGeometry.fit(
      _layout,
      _tester.widget<BoardView<String, LinesColorVisual>>(board).board.cells,
      _tester.getSize(board),
    );
    await _tester.tapAt(
      _tester.getTopLeft(board) + geometry.centerOf(_codec.encode(cell)),
    );
    await _tester.pumpAndSettle();
  }

  /// The player drags the piece of [slot] onto [cell] and lets it go.
  Future<void> whenThePlayerPlaces(int slot, {required HexCoord at}) async {
    await _openTheScreen();
    final board = find.byKey(GamePageKeys.board);
    final geometry = BoardGeometry.fit(
      _layout,
      _tester.widget<BoardView<String, LinesColorVisual>>(board).board.cells,
      _tester.getSize(board),
    );
    final gesture = await _tester.startGesture(
      _tester.getCenter(find.byKey(LinesKeys.piece(slot))),
    );
    await gesture.moveBy(const Offset(0, -2 * kTouchSlop));
    await _tester.pump();
    // A single cell hangs a little above the finger (D-92), so the finger
    // goes below the cell until the preview is on it.
    final target =
        _tester.getTopLeft(board) + geometry.centerOf(_codec.encode(at));
    for (var lift = 0.0; lift <= 200; lift += 4) {
      await gesture.moveTo(target + Offset(0, lift));
      await _tester.pump();
      await _tester.pump();
      final preview = _tester
          .widget<BoardView<String, LinesColorVisual>>(board)
          .preview;
      if (preview != null && preview.cells.contains(_codec.encode(at))) break;
    }
    await gesture.up();
    await _tester.pumpAndSettle();
  }

  /// The player declines the rescue.
  Future<void> whenThePlayerFinishes() =>
      _tap(find.byKey(GamePageKeys.finishRescue));

  /// The player follows the link to the shop.
  Future<void> whenThePlayerOpensTheShop() =>
      _tap(find.byKey(ComponentKeys.powerShop));

  /// The button of [power] is announced as [label], with its units or
  /// price (RN-POD-40).
  void thenThePowerReads(String power, String label) => expect(
    _tester
        .widget<HexaTappable>(find.byKey(ComponentKeys.powerButton(power)))
        .label,
    label,
  );

  /// No power of the game can be tapped.
  void thenEveryPowerIsDisabled() {
    final powers = _cubit.powers!.available;
    expect(powers, isNotEmpty);
    for (final power in powers) {
      final button = _tester.widget<HexaTappable>(
        find.byKey(ComponentKeys.powerButton(power.id)),
      );
      expect(button.onTap, isNull);
    }
  }

  /// The screen shows [text].
  void thenItShows(String text) => expect(find.text(text), findsOneWidget);

  /// The screen does not show [text].
  void thenItDoesNotShow(String text) => expect(find.text(text), findsNothing);

  /// The jar counter reads [jars].
  void thenTheJarCounterReads(int jars) => expect(
    _tester.widget<HexaJarCounter>(find.byType(HexaJarCounter)).balance,
    jars,
  );

  /// [count] powers have been used in this game.
  void thenThePowersUsedAre(int count) => expect(_state.powersUsed, count);

  /// [cell] of the board is empty, or not.
  void thenTheCellIsEmpty(HexCoord cell, {bool empty = true}) =>
      expect(_state.board.cell(cell) == null, empty);

  /// The rescue is offered, or not.
  void thenTheRescueIsOffered({bool offered = true}) =>
      expect(find.byType(RescueSheet), offered ? findsOneWidget : findsNothing);

  /// The game is over.
  void thenTheGameIsOver() =>
      expect(find.byKey(GamePageKeys.gameOver), findsOneWidget);

  /// The shop was opened once.
  void thenTheShopWasOpened() => expect(_shopVisits, 1);

  /// Nothing was painted outside its space.
  void thenNothingOverflows() => expect(_tester.takeException(), isNull);

  LinesState<HexCoord> get _state => switch (_cubit.state) {
    GameReady(:final state) => state,
    _ => throw StateError('There is no game on screen'),
  };

  Future<void> _tap(Finder finder) async {
    await _tester.ensureVisible(finder);
    await _tester.tap(finder);
    await _tester.pumpAndSettle();
  }

  Future<void> _openTheScreen() async {
    if (_open) return;
    _open = true;
    _tester.view
      ..physicalSize = _size
      ..devicePixelRatio = 1;
    addTearDown(_tester.view.reset);
    _tester.platformDispatcher.localesTestValue = [const Locale('es')];
    addTearDown(_tester.platformDispatcher.clearLocalesTestValue);

    final saved = FakeSavedGameRepository<LinesState<HexCoord>>();
    final profiles = FakeProfileRepository();
    final owner = GameOwner(profiles, _key.game);
    await owner.resolve();
    final progress = FakeProgressRepository();
    _ledger = FakeSpendLedgerRepository({
      ProfileId.guest: [
        for (final (index, power) in _owned.indexed)
          SpendEntryMother.purchase(power, jars: 0, id: 'owned-$index'),
      ],
    });
    final getWallet = GetWalletUseCase(
      profiles,
      progress,
      FakeLevelRepository(),
      _ledger,
      FakeWalletSnapshotRepository(),
      FakeEconomyConfig(EconomyMother.config(startingGift: _jars)),
      FakeShopCatalog(
        ShopCatalog([
          for (final (index, (power, price)) in const [
            (bomb, 35),
            (tray, 20),
            (drop, 25),
          ].indexed)
            ShopMother.item(
              power,
              kind: ShopItemKind.power,
              price: price,
              order: index + 1,
              power: power,
            ),
        ]),
      ),
    );
    ICommandService<TCommand, TResult> guarded<TCommand, TResult>(
      ICommandService<TCommand, TResult> service,
    ) => ExceptionAspect(service, FakeLogger(), name: 'test');
    final wallet = WalletCubit(guarded(getWallet));
    addTearDown(wallet.close);
    var spends = 0;
    final activeSession =
        ActiveGameSession<
          HexCoord,
          PieceColor,
          LinesMove<HexCoord>,
          LinesState<HexCoord>
        >();
    _cubit = _Cubit(
      checkOwner: CheckGameOwnerUseCase(owner),
      startGame: StubStartGame(_rules, _game, activeSession),
      options: StartNew(NewGameOptions(seed: LinesStateMother.seed)),
      applyMove: guarded(
        ApplyMoveUseCase(activeSession, saved, owner, wallet: getWallet),
      ),
      checkMove: guarded(CheckMoveUseCase(activeSession)),
      usePower: guarded(
        _Reloading(
          UsePowerUseCase(
            activeSession,
            saved,
            owner,
            getWallet,
            _ledger,
            FakeUnitOfWork(),
            FakeClock(),
            () => 'spend-${spends++}',
          ),
          // As the wiring does after a paid power (RN-ECO-40).
          wallet.load,
        ),
      ),
      powerMoveOf: linesPowerMoveOf<HexCoord>,
      pauseGame: guarded(PauseGameUseCase(activeSession, saved, owner)),
      resumeGame: guarded(ResumeGameUseCase(activeSession)),
      leaveGame: guarded(LeaveGameUseCase(activeSession, saved, owner)),
      endRescue: guarded(EndRescueUseCase(activeSession, saved, owner)),
      closeGame: CloseGameUseCase(activeSession),
      readActiveTime: () => activeSession.activeTime,
      restartOptions: (_) => StartNew(NewGameOptions(seed: 2)),
    );
    addTearDown(_cubit.close);
    await _cubit.start();
    await _tester.pumpWidget(
      HexaBlockApp(
        withoutSaving: _withoutSaving,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<_Cubit>.value(value: _cubit),
            BlocProvider<WalletCubit>.value(value: wallet),
          ],
          child: GameExits(
            toShop: () async => _shopVisits++,
            child: LinesGameScreen(
              presenter: LinesGamePresenter(cubit: _cubit, codec: _codec),
              layout: _layout,
              sounds: const LinesEventSounds(),
              howToPlay: linesHowToPlay,
            ),
          ),
        ),
      ),
    );
    await _tester.pumpAndSettle();
  }

  static HexaLinesRules<HexCoord> get _rules => HexaLinesFactory(
    LinesPieceMother.topology,
    LinesConfig(
      board: LinesStateMother.board,
      catalog: LinesPieceMother.catalog,
      scoring: LinesScoringConfig(pointsPerLineCell: 5, maxStreakMultiplier: 3),
    ),
    maxPowers: 3,
  ).createRules();
}

/// Reloads the wallet after each use.
final class _Reloading<TCommand, TResult>
    implements ICommandService<TCommand, TResult> {
  const _Reloading(this._service, this._reload);

  final ICommandService<TCommand, TResult> _service;
  final Future<void> Function() _reload;

  @override
  Future<Either<AppFailure, TResult>> execute(TCommand command) async {
    final result = await _service.execute(command);
    await _reload();
    return result;
  }
}
