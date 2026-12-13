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
import 'package:hexablock_app/adapters/presentation/hexa_sort/sort_game_presenter.dart';
import 'package:hexablock_app/adapters/presentation/hexa_sort/sort_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/wallet/wallet_cubit.dart';
import 'package:hexablock_app/config/game_launcher.dart';
import 'package:hexablock_app/frameworks/ui/board/board_geometry.dart';
import 'package:hexablock_app/frameworks/ui/board/board_view.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/game/game_page_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexa_sort/sort_event_sounds.dart';
import 'package:hexablock_app/frameworks/ui/hexa_sort/sort_game_screen.dart';
import 'package:hexablock_app/frameworks/ui/hexa_sort/sort_how_to_play.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:hexablock_app/frameworks/ui/topologies/hex_layout.dart';
import 'package:hexablock_app/frameworks/ui/topologies/keyed_topology_layout.dart';

typedef _Cubit =
    GameCubit<HexCoord, ColorStack, SortMove<HexCoord>, SortState<HexCoord>>;

/// The Hexa Sort screen with its powers, for the power that needs two cells
/// (POD-03, D-176).
final class SortPowerScreenDriver {
  /// A driver of the screen of [_tester].
  SortPowerScreenDriver(this._tester);

  static final _codec = CoordKeyCodec<HexCoord>(
    (cell) => HexCoord(cell[0], cell[1]),
    (coord) => [coord.q, coord.r],
  );
  static final _layout = KeyedTopologyLayout<HexCoord>(
    const HexLayout(),
    _codec,
  );
  final WidgetTester _tester;

  /// «Intercambio» (RN-HS-90).
  static const swap = 'sort-swap';

  late final _Cubit _cubit;
  Map<HexCoord, ColorStack> _stacks = const {};

  /// The board has [stacks].
  SortPowerScreenDriver givenTheStacks(Map<HexCoord, String> stacks) {
    _stacks = {
      for (final MapEntry(:key, :value) in stacks.entries)
        key: ColorStackMother.of(value),
    };
    return this;
  }

  /// The player opens the screen and taps the button of [power].
  Future<void> whenThePlayerTapsThePower(String power) async {
    await _openTheScreen();
    final button = find.byKey(ComponentKeys.powerButton(power));
    await _tester.ensureVisible(button);
    await _tester.tap(button);
    await _tester.pumpAndSettle();
  }

  /// The player taps the [cell] of the board.
  Future<void> whenThePlayerTapsTheCell(HexCoord cell) async {
    final board = find.byKey(GamePageKeys.board);
    final geometry = BoardGeometry.fit(
      _layout,
      _tester.widget<BoardView<String, SortStackVisual>>(board).board.cells,
      _tester.getSize(board),
    );
    await _tester.tapAt(
      _tester.getTopLeft(board) + geometry.centerOf(_codec.encode(cell)),
    );
    await _tester.pumpAndSettle();
  }

  /// [cell] holds [stack].
  void thenTheCellHolds(HexCoord cell, String stack) =>
      expect(_state.board.cell(cell), ColorStackMother.of(stack));

  /// [count] powers have been used in this game.
  void thenThePowersUsedAre(int count) => expect(_state.powersUsed, count);

  /// The screen shows [text].
  void thenItShows(String text) => expect(find.text(text), findsOneWidget);

  SortState<HexCoord> get _state => switch (_cubit.state) {
    GameReady(:final state) => state,
    _ => throw StateError('There is no game on screen'),
  };

  var _open = false;

  Future<void> _openTheScreen() async {
    if (_open) return;
    _open = true;
    _tester.view
      ..physicalSize = const Size(400, 900)
      ..devicePixelRatio = 1;
    addTearDown(_tester.view.reset);
    _tester.platformDispatcher.localesTestValue = [const Locale('es')];
    addTearDown(_tester.platformDispatcher.clearLocalesTestValue);

    final level = SortLevelMother.level();
    const key = GameKey('hexa-sort', defaultTopology);
    final saved = FakeSavedGameRepository<SortState<HexCoord>>();
    final profiles = FakeProfileRepository();
    final owner = GameOwner(profiles, key);
    await owner.resolve();
    final ledger = FakeSpendLedgerRepository();
    final getWallet = GetWalletUseCase(
      profiles,
      FakeProgressRepository(),
      FakeLevelRepository(),
      ledger,
      FakeWalletSnapshotRepository(),
      FakeEconomyConfig(EconomyMother.config(startingGift: 100)),
      FakeShopCatalog(
        ShopCatalog([
          ShopMother.item(
            swap,
            kind: ShopItemKind.power,
            price: 30,
            power: swap,
          ),
        ]),
      ),
    );
    ICommandService<TCommand, TResult> guarded<TCommand, TResult>(
      ICommandService<TCommand, TResult> service,
    ) => ExceptionAspect(service, FakeLogger(), name: 'test');
    final wallet = WalletCubit(guarded(getWallet));
    addTearDown(wallet.close);
    final activeSession =
        ActiveGameSession<
          HexCoord,
          ColorStack,
          SortMove<HexCoord>,
          SortState<HexCoord>
        >();
    _cubit = _Cubit(
      checkOwner: CheckGameOwnerUseCase(owner),
      startGame: StubStartGame(
        HexaSortFactory(
          {level.id: level},
          SortScoringConfig(pointsPerTile: 1, pointsPerGoal: 100),
          maxPowers: 3,
        ).createRules(),
        SortStateMother.state(level: level, stacks: _stacks),
        activeSession,
      ),
      options: StartNew(NewGameOptions(seed: 3, levelId: level.id)),
      applyMove: guarded(ApplyMoveUseCase(activeSession, saved, owner)),
      checkMove: guarded(CheckMoveUseCase(activeSession)),
      usePower: guarded(
        UsePowerUseCase(
          activeSession,
          saved,
          owner,
          getWallet,
          ledger,
          FakeUnitOfWork(),
          FakeClock(),
          () => 'spend',
        ),
      ),
      powerMoveOf: sortPowerMoveOf<HexCoord>,
      pauseGame: guarded(PauseGameUseCase(activeSession, saved, owner)),
      resumeGame: guarded(ResumeGameUseCase(activeSession)),
      leaveGame: guarded(LeaveGameUseCase(activeSession, saved, owner)),
      endRescue: guarded(EndRescueUseCase(activeSession, saved, owner)),
      closeGame: CloseGameUseCase(activeSession),
      readActiveTime: () => activeSession.activeTime,
      restartOptions: (_) => StartNew(NewGameOptions(seed: 3)),
    );
    addTearDown(_cubit.close);
    await _cubit.start();
    await _tester.pumpWidget(
      HexaBlockApp(
        home: MultiBlocProvider(
          providers: [
            BlocProvider<_Cubit>.value(value: _cubit),
            BlocProvider<WalletCubit>.value(value: wallet),
          ],
          child: SortGameScreen(
            presenter: SortGamePresenter(cubit: _cubit, codec: _codec),
            layout: _layout,
            sounds: const SortEventSounds(),
            howToPlay: sortHowToPlay,
          ),
        ),
      ),
    );
    await _tester.pumpAndSettle();
  }
}
