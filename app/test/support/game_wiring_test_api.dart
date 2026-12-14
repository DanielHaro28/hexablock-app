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

/// A game wired as the composition root wires it (`GameWiring`), with the
/// real chain of aspects, so a test sees what the player's actions go
/// through (D-176, #374).
///
/// `given…` opens the game, a single `when…` does what the player does, and
/// `then…` reads what the aspects logged and measured.
final class GameWiringTestApi {
  static const _game = GameKey('fake-game', 'fake-shape');
  static const _first = FakeCoord(0, 0);

  final _clock = FakeClock(startDate: ProgressMother.now);
  final _logger = FakeLogger();
  final _metrics = FakeMetrics();
  late final GameCubit<FakeCoord, FakeCell, FakeMove, FakeState> _screen;

  /// The game is open, on a board of three cells, and nothing was logged
  /// or measured since it started.
  Future<GameWiringTestApi> givenTheGameIsOpen() async {
    final db = AppDatabase(NativeDatabase.memory(), clock: _clock);
    addTearDown(db.close);
    final profiles = LocalProfileRepository(DriftProfileStorage(db));
    await profiles.activate(ProfileMother.guest());
    final ledger = LocalSpendLedgerRepository(DriftSpendLedgerStorage(db));
    final progress = LocalProgressRepository(DriftProgressStorage(db));
    final store = SavedGameStore(db, _clock, _logger);
    _screen =
        GameWiring(
          progress: progress,
          profiles: profiles,
          clock: _clock,
          unitOfWork: DriftUnitOfWork(db),
          chain: AspectChain(
            _logger,
            _metrics,
            _clock,
            verbose: true,
            delay: FakeDelay(_clock),
          ),
          newSeed: () => 1,
          savedGames: store,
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
          newSpendId: () => 'spend',
          afterSpending: () {},
        ).cubitFor<FakeCoord, FakeCell, FakeMove, FakeState>(
          (games, owner, session) => StartGameUseCase(
            FakeVariantFamily(width: 3, rules: FakeRules.new),
            games,
            owner,
            session,
          ),
          _game,
          StartNew(NewGameOptions(seed: 1)),
          codec: _Codec(),
          keepsRecord: true,
        );
    addTearDown(() async {
      if (!_screen.isClosed) await _screen.close();
      await store.flush();
    });
    await _screen.start();
    _logger.entries.clear();
    _metrics.records.clear();
    return this;
  }

  /// The player plays a move on the first cell.
  Future<void> whenThePlayerPlays() => _screen.submit(const FakeMove(_first));

  /// The player drags a piece over the first cell, without letting it go.
  Future<void> whenThePlayerPreviews() =>
      _screen.preview(const FakeMove(_first));

  /// The aspects logged that [useCase] finished exactly [times] times.
  void thenTheLogSaysItFinished(String useCase, {required int times}) => expect(
    _logger.messages.where((message) => message == '$useCase finished'),
    hasLength(times),
  );

  /// No log entry names [useCase] (D-138).
  void thenNothingIsLoggedAbout(String useCase) => expect(
    _logger.messages.where((message) => message.contains(useCase)),
    isEmpty,
  );

  /// The aspects measured [useCase] exactly [times] times.
  void thenItWasMeasured(String useCase, {required int times}) => expect(
    _metrics.records.where((record) => record.$1 == useCase),
    hasLength(times),
  );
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
    ),
    score: json['score'] as int,
  );
}
