import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/game/game_cubit.dart';
import 'package:hexablock_app/adapters/repositories/local_profile_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_progress_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_spend_ledger_repository.dart';
import 'package:hexablock_app/config/game_wiring.dart';
import 'package:hexablock_app/frameworks/persistence/app_database.dart';
import 'package:hexablock_app/frameworks/persistence/drift_profile_storage.dart';
import 'package:hexablock_app/frameworks/persistence/drift_progress_storage.dart';
import 'package:hexablock_app/frameworks/persistence/drift_spend_ledger_storage.dart';
import 'package:hexablock_app/frameworks/persistence/drift_unit_of_work.dart';
import 'package:hexablock_app/frameworks/persistence/saved_game_store.dart';

/// A real game screen and a new Drift connection after an interrupted turn.
final class GameEndTestApi {
  static const _game = GameKey('fake-game', 'fake-shape');
  static const _first = FakeCoord(0, 0);
  final _clock = FakeClock(startDate: ProgressMother.now);
  late final File _file;
  late AppDatabase _db;
  late final GameCubit<FakeCoord, FakeCell, FakeMove, FakeState> _screen;
  late final SavedGameStore _store;
  int _saves = 0;

  Future<GameEndTestApi> givenOneTurnBeforeVictory({
    bool canContinue = false,
    bool rescue = false,
    bool defeat = false,
  }) async {
    final folder = await Directory.systemTemp.createTemp('game_end_');
    _file = File('${folder.path}/game.sqlite');
    _db = AppDatabase(NativeDatabase(_file), clock: _clock);
    addTearDown(() async {
      await _db.close();
      await folder.delete(recursive: true);
    });
    final profiles = LocalProfileRepository(DriftProfileStorage(_db));
    await profiles.activate(ProfileMother.guest());
    final ledger = LocalSpendLedgerRepository(DriftSpendLedgerStorage(_db));
    await ledger.append(
      ProfileId.guest,
      SpendEntryMother.purchase(FakePower.clear.spec.id, jars: 0),
    );
    final progress = LocalProgressRepository(DriftProgressStorage(_db));
    final logger = FakeLogger();
    _store = SavedGameStore(_db, _clock, logger);
    final family = FakeVariantFamily(
      width: rescue ? 1 : (defeat ? 2 : 3),
      rules: () => FakeRules(
        powers: const FakePowers(),
        pointsPerTurn: 10,
        victoryWhen: (state) => !defeat && state.score == 20,
        canContinue: canContinue,
      ),
    );
    _screen =
        GameWiring(
          progress: progress,
          profiles: profiles,
          clock: _clock,
          unitOfWork: DriftUnitOfWork(_db),
          chain: AspectChain(
            logger,
            FakeMetrics(),
            _clock,
            verbose: false,
            delay: FakeDelay(_clock),
          ),
          newSeed: () => 1,
          savedGames: _store,
          wallet: GetWalletUseCase(
            profiles,
            progress,
            FakeLevelRepository(),
            ledger,
            FakeWalletSnapshotRepository(),
            FakeEconomyConfig(EconomyMother.config()),
            FakeShopCatalog(ShopCatalog([])),
          ),
          spends: ledger,
          newSpendId: () => 'power-spend',
          afterSpending: () {},
          afterSavingProgress: () => _saves++,
        ).cubitFor<FakeCoord, FakeCell, FakeMove, FakeState>(
          (games, owner, session) =>
              StartGameUseCase(family, games, owner, session),
          _game,
          StartNew(NewGameOptions(seed: 1)),
          codec: _Codec(),
          keepsRecord: true,
          offersNewGame: true,
          offersPowerRescue: !defeat,
          powerMoveOf: (_, _) =>
              const FakeMove.usePower(FakePower.clear, _first),
        );
    addTearDown(() async {
      if (!_screen.isClosed) await _screen.close();
    });
    await _screen.start();
    await _screen.submit(const FakeMove(_first));
    await _store.flush();
    return this;
  }

  Future<void> givenRecordWriteFails() => _db.customStatement(
    "CREATE TRIGGER interrupt BEFORE INSERT ON records BEGIN SELECT RAISE(ABORT, 'interrupt'); END",
  );

  Future<void> whenWinningAndReopening({bool paid = false}) async {
    final turn = paid
        ? _screen.usePower(FakePower.clear.spec.id)
        : _screen.submit(const FakeMove(FakeCoord(1, 0)));
    await Future.wait([turn, _screen.close()]);
    await _reopen();
  }

  Future<void> givenRemovalFails() => _db.customStatement(
    "CREATE TRIGGER interrupt BEFORE DELETE ON saved_games BEGIN SELECT RAISE(ABORT, 'interrupt'); END",
  );

  Future<void> whenReplacingAPaidVictory() async {
    await _screen.usePower(FakePower.clear.spec.id);
    await _screen.newGame();
    await _reopen();
  }

  Future<void> whenClosingDuringTheExitPause() async {
    final exit = _screen.leave();
    await _screen.close();
    await exit;
    await _reopen();
  }

  Future<void> whenLeavingTwiceAfterAWarning() async {
    await _screen.leave();
    await _screen.leave();
    await _reopen();
  }

  Future<void> thenTheBoardWasDiscarded() async {
    expect(await _db.select(_db.savedGames).get(), isEmpty);
    expect(await _db.select(_db.records).get(), isEmpty);
  }

  Future<void> whenLeavingRescueAndReopening() async {
    await _screen.pause();
    await _screen.leave();
    await _reopen();
  }

  Future<void> whenWinningAndChoosing({required bool keepPlaying}) async {
    await _screen.usePower(FakePower.clear.spec.id);
    await _chooseAndReopen(keepPlaying);
  }

  Future<void> whenSwitchingBeforePayment({required bool keepPlaying}) async {
    await _screen.usePower(FakePower.clear.spec.id);
    await LocalProfileRepository(DriftProfileStorage(_db))
        .activate(ProfileMother.account());
    await _chooseAndReopen(keepPlaying);
  }

  Future<void> _chooseAndReopen(bool keepPlaying) async {
    if (keepPlaying) {
      await _screen.continuePlaying();
    } else {
      await _screen.leave();
    }
    await _reopen();
  }

  Future<void> whenFinishingOverAnEarlierQueuedSave() async {
    _store.save(
      const SavedGameKey(ProfileId.guest, _game),
      () => '{"score":10}',
      1,
    );
    await _screen.submit(const FakeMove(FakeCoord(1, 0)));
    await _reopen();
  }

  Future<void> _reopen() async {
    if (!_screen.isClosed) await _screen.close();
    await _store.flush();
    await _db.close();
    _db = AppDatabase(NativeDatabase(_file), clock: _clock);
  }

  Future<void> thenTheAttemptRemainsUncharged() async {
    expect(
      (await _db.select(_db.savedGames).getSingle()).stateJson,
      contains('"score":10'),
    );
    expect(
      await LocalProgressRepository(DriftProgressStorage(_db))
          .load(ProfileId.guest, _game),
      isNull,
    );
    expect(
      (await LocalSpendLedgerRepository(DriftSpendLedgerStorage(_db))
              .all(ProfileId.guest))
          .single
          .kind,
      SpendKind.purchase,
    );
    expect(_saves, 0);
  }

  Future<void> thenThePaidBoardWasSavedOnce() async {
    expect(
      (await _db.select(_db.savedGames).getSingle()).stateJson,
      contains('"score":20'),
    );
    expect(await _db.select(_db.records).get(), isEmpty);
    expect(
      (await LocalSpendLedgerRepository(DriftSpendLedgerStorage(_db))
              .all(ProfileId.guest))
          .where((e) => e.kind == SpendKind.power),
      hasLength(1),
    );
  }

  Future<void> thenTheResultReplacedTheBoard() async {
    expect(await _db.select(_db.savedGames).get(), isEmpty);
    expect((await _db.select(_db.records).getSingle()).score, 20);
    expect(_saves, 1);
  }

  Future<void> thenTheVictoryIsDurableOnce() async {
    expect(await _db.select(_db.savedGames).get(), isEmpty);
    expect((await _db.select(_db.records).getSingle()).score, 20);
    expect(_saves, 1);
    expect(
      (await LocalSpendLedgerRepository(DriftSpendLedgerStorage(_db))
              .all(ProfileId.guest))
          .where((e) => e.kind == SpendKind.power),
      hasLength(1),
    );
  }
}

final class _Codec implements IGameStateCodec<FakeState> {
  @override
  int get version => 1;
  @override
  Map<String, Object?> encode(FakeState state) => {'score': state.score};
  @override
  FakeState decode(Map<String, Object?> json) => FakeState(
    Board<FakeCoord, FakeCell>.of(
      const FakeTopology(),
      ShapeSpec('rectangle', [3, 1]),
    ).withCells({GameEndTestApi._first: const FakeCell('x')}),
    score: json['score'] as int,
  );
}
