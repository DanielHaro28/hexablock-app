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
import 'package:hexablock_app/adapters/presentation/hexa_fit/fit_game_presenter.dart';
import 'package:hexablock_app/adapters/presentation/wallet/wallet_cubit.dart';
import 'package:hexablock_app/config/game_launcher.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexa_fit/fit_event_sounds.dart';
import 'package:hexablock_app/frameworks/ui/hexa_fit/fit_game_screen.dart';
import 'package:hexablock_app/frameworks/ui/hexa_fit/fit_how_to_play.dart';
import 'package:hexablock_app/frameworks/ui/hexa_fit/fit_keys.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:hexablock_app/frameworks/ui/topologies/hex_layout.dart';
import 'package:hexablock_app/frameworks/ui/topologies/keyed_topology_layout.dart';

typedef _Cubit =
    GameCubit<HexCoord, PieceId, FitMove<HexCoord>, FitState<HexCoord>>;

/// The Hexa Fit screen with its powers (POD-03, D-176).
final class FitPowerScreenDriver {
  /// A driver of the screen of [_tester].
  FitPowerScreenDriver(this._tester);

  static final _codec = CoordKeyCodec<HexCoord>(
    (cell) => HexCoord(cell[0], cell[1]),
    (coord) => [coord.q, coord.r],
  );
  static final _layout = KeyedTopologyLayout<HexCoord>(
    const HexLayout(),
    _codec,
  );
  final WidgetTester _tester;

  /// «Ojo de abeja» (RN-HF-90).
  static const eye = 'fit-eye';

  /// «Derretir» (RN-HF-90).
  static const melt = 'fit-melt';

  late final _Cubit _cubit;
  FitState<HexCoord> _game = FitStateMother.start();
  bool _open = false;

  /// The game on screen is [state].
  FitPowerScreenDriver givenTheGame(FitState<HexCoord> state) {
    _game = state;
    return this;
  }

  /// The player opens the screen.
  Future<void> whenTheScreenOpens() => _openTheScreen();

  /// The player taps the button of [power].
  Future<void> whenThePlayerTapsThePower(String power) async {
    await _openTheScreen();
    await _tap(find.byKey(ComponentKeys.powerButton(power)));
  }

  /// The player taps [piece] in the tray.
  Future<void> whenThePlayerTapsThePiece(PieceId piece) =>
      _tap(find.byKey(FitKeys.piece(piece.value)));

  /// The screen shows [text].
  void thenItShows(String text) => expect(find.text(text), findsOneWidget);

  /// [piece] is marked in red on the board.
  void thenThePieceIsMarked(PieceId piece) =>
      expect(find.byKey(FitKeys.eyeMark(piece.value)), findsOneWidget);

  /// [piece] is not in the tray any more.
  void thenThePieceIsMelted(PieceId piece) =>
      expect(_state.melted, contains(piece));

  /// [count] powers have been used in this game.
  void thenThePowersUsedAre(int count) => expect(_state.powersUsed, count);

  FitState<HexCoord> get _state => switch (_cubit.state) {
    GameReady(:final state) => state,
    _ => throw StateError('There is no game on screen'),
  };

  Future<void> _tap(Finder finder) async {
    await _tester.ensureVisible(finder);
    await _tester.tap(finder);
    // The clock of the game never settles: a few frames are enough.
    for (var i = 0; i < 10; i++) {
      await _tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> _openTheScreen() async {
    if (_open) return;
    _open = true;
    _tester.view
      ..physicalSize = const Size(400, 900)
      ..devicePixelRatio = 1;
    addTearDown(_tester.view.reset);
    _tester.platformDispatcher.localesTestValue = [const Locale('es')];
    addTearDown(_tester.platformDispatcher.clearLocalesTestValue);

    const key = GameKey('hexa-fit', defaultTopology);
    final saved = FakeSavedGameRepository<FitState<HexCoord>>();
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
          for (final (index, power) in const [eye, melt].indexed)
            ShopMother.item(
              power,
              kind: ShopItemKind.power,
              price: 15,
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
    final level = _game.level;
    final activeSession =
        ActiveGameSession<
          HexCoord,
          PieceId,
          FitMove<HexCoord>,
          FitState<HexCoord>
        >();
    _cubit = _Cubit(
      checkOwner: CheckGameOwnerUseCase(owner),
      startGame: StubStartGame(
        HexaFitFactory<HexCoord>(
          {level.id: level},
          FakeClock(),
          maxPowers: 3,
          hourglassDuration: const Duration(seconds: 20),
        ).createRules(),
        _game,
        activeSession,
      ),
      options: StartNew(NewGameOptions(seed: 1, levelId: level.id)),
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
      powerMoveOf: (power, target) => fitPowerMoveOf<HexCoord>(
        power,
        target,
        activeTime: () => Duration.zero,
      ),
      pauseGame: guarded(PauseGameUseCase(activeSession, saved, owner)),
      resumeGame: guarded(ResumeGameUseCase(activeSession)),
      leaveGame: guarded(LeaveGameUseCase(activeSession, saved, owner)),
      endRescue: guarded(EndRescueUseCase(activeSession, saved, owner)),
      closeGame: CloseGameUseCase(activeSession),
      readActiveTime: () => activeSession.activeTime,
      restartOptions: (_) => StartNew(NewGameOptions(seed: 1)),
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
          child: FitGameScreen(
            presenter: FitGamePresenter(cubit: _cubit, codec: _codec),
            layout: _layout,
            sounds: const FitEventSounds(),
            howToPlay: fitHowToPlay,
          ),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await _tester.pump(const Duration(milliseconds: 100));
    }
  }
}
