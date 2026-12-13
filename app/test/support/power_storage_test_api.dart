import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/repositories/local_profile_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_saved_game_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_spend_ledger_repository.dart';
import 'package:hexablock_app/frameworks/persistence/app_database.dart';
import 'package:hexablock_app/frameworks/persistence/drift_profile_storage.dart';
import 'package:hexablock_app/frameworks/persistence/drift_spend_ledger_storage.dart';
import 'package:hexablock_app/frameworks/persistence/drift_unit_of_work.dart';
import 'package:hexablock_app/frameworks/persistence/saved_game_store.dart';

/// A paid turn across the actual Drift repositories and transaction.
final class PowerStorageTestApi {
  static const _game = GameKey('fake-game', 'fake-shape');
  static const _key = SavedGameKey(ProfileId.guest, _game);
  static const _target = FakeCoord(0, 0);

  final _clock = FakeClock(startDate: ProgressMother.now);
  late final _db = AppDatabase(NativeDatabase.memory(), clock: _clock);
  late final _ledger = LocalSpendLedgerRepository(DriftSpendLedgerStorage(_db));
  late final _profiles = LocalProfileRepository(DriftProfileStorage(_db));
  late final _owner = GameOwner(_profiles, _game);
  late final _games = LocalSavedGameRepository(
    SavedGameStore(_db, _clock, FakeLogger()),
    _Codec(),
  );
  final _family = FakeVariantFamily(
    undoLimit: 1,
    rules: () => FakeRules(powers: const FakePowers()),
  );
  late final _session = _family.createSession(NewGameOptions(seed: 1));
  late final _activeSession =
      ActiveGameSession<FakeCoord, FakeCell, FakeMove, FakeState>();
  Either<AppFailure, MoveResult<FakeCoord, FakeState>>? _result;

  Future<PowerStorageTestApi> givenASavedBoardAndAnOwnedPower() =>
      _givenSavedBoardAndPower(FakePower.clear);

  Future<PowerStorageTestApi> givenASavedBoardAndAnOwnedNonBoardPower() =>
      _givenSavedBoardAndPower(FakePower.wait);

  Future<PowerStorageTestApi> _givenSavedBoardAndPower(FakePower power) async {
    addTearDown(_db.close);
    addTearDown(_activeSession.dispose);
    await _activeSession.install(_session);
    await _profiles.activate(ProfileMother.guest());
    await _owner.resolve();
    await _ledger.append(
      _key.profile,
      SpendEntryMother.purchase(power.spec.id, jars: 0),
    );
    await ApplyMoveUseCase(
      _activeSession,
      _games,
      _owner,
    ).execute(const FakeMove(_target));
    await _games.flush();
    return this;
  }

  Future<PowerStorageTestApi> givenTheNewSnapshotCannotBeWritten() async {
    await _db.customStatement(
      'CREATE TRIGGER fail_power_snapshot BEFORE UPDATE ON saved_games '
      "BEGIN SELECT RAISE(ABORT, 'test failure'); END",
    );
    return this;
  }

  Future<void> whenThePlayerUsesThePower() => _usePower(FakePower.clear);

  Future<void> whenThePlayerUsesTheNonBoardPower() => _usePower(FakePower.wait);

  Future<void> _usePower(FakePower power) async {
    // The spends Drift keeps are the whole balance of a power (#370).
    final wallet = FakeWalletReader(_ledger, ShopCatalog([]));
    _result =
        (await ExceptionAspect(
              UsePowerUseCase(
                _activeSession,
                _games,
                _owner,
                wallet,
                _ledger,
                DriftUnitOfWork(_db),
                _clock,
                () => 'power-spend',
              ),
              FakeLogger(),
              name: 'UsePower',
            ).execute((
              powerId: power.spec.id,
              move: FakeMove.usePower(power, _target),
            )))
            .map((turn) => turn.move);
  }

  Future<void> thenTheSpendAndSavedMoveWereCommitted() async {
    expect(_result, isA<Right<AppFailure, MoveResult<FakeCoord, FakeState>>>());
    final saved = (await _games.load(_key))!;
    expect(saved.state.board.cell(_target), isNull);
    expect(saved.state.powersUsed, 1);
    expect(saved.undo?.undoStates.single.board.cell(_target), isNotNull);
    expect(_session.engine.state.powersUsed, 1);
    expect((await _ledger.pending(_key.profile)).last.id, 'power-spend');
  }

  Future<void> thenTheNonBoardPowerKeptThePreviousUndoState() async {
    expect(_result, isA<Right<AppFailure, MoveResult<FakeCoord, FakeState>>>());
    final saved = (await _games.load(_key))!;
    expect(saved.state.board.cell(_target), isNotNull);
    expect(saved.state.powersUsed, 1);
    expect(saved.undo?.undoStates.single.board.cell(_target), isNull);
    expect(_session.engine.state.powersUsed, 1);
    expect((await _ledger.pending(_key.profile)).last.id, 'power-spend');
  }

  Future<void> thenTheSpendAndMoveWereBothRolledBack() async {
    expect(
      _result,
      const Left<AppFailure, MoveResult<FakeCoord, FakeState>>(
        PersistenceFailure(),
      ),
    );
    final saved = (await _games.load(_key))!;
    expect(saved.state.board.cell(_target), isNotNull);
    expect(saved.state.powersUsed, 0);
    expect(_session.engine.state.powersUsed, 0);
    expect(_session.engine.state.board.cell(_target), isNotNull);
    expect((await _ledger.all(_key.profile)).single.kind, SpendKind.purchase);
  }
}

final class _Codec implements IGameStateCodec<FakeState> {
  @override
  int get version => 1;

  @override
  Map<String, Object?> encode(FakeState state) => {
    'powersUsed': state.powersUsed,
    'firstCellTaken': state.board.cell(PowerStorageTestApi._target) != null,
  };

  @override
  FakeState decode(Map<String, Object?> json) {
    final board = Board<FakeCoord, FakeCell>.of(
      const FakeTopology(),
      ShapeSpec('rectangle', [3, 1]),
    );
    return FakeState(
      json['firstCellTaken'] == true
          ? board.withCells({PowerStorageTestApi._target: const FakeCell('x')})
          : board,
      powersUsed: json['powersUsed'] as int,
    );
  }
}
