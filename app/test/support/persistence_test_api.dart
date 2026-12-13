import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/repositories/local_profile_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_progress_repository.dart';
import 'package:hexablock_app/adapters/repositories/local_saved_game_repository.dart';
import 'package:hexablock_app/frameworks/persistence/app_database.dart';
import 'package:hexablock_app/frameworks/persistence/drift_profile_storage.dart';
import 'package:hexablock_app/frameworks/persistence/drift_progress_storage.dart';
import 'package:hexablock_app/frameworks/persistence/drift_unit_of_work.dart';
import 'package:hexablock_app/frameworks/persistence/saved_game_store.dart';

/// What the device keeps, as a test sees it (D-176, ESTRATEGIA-PRUEBAS
/// §5.1): the profiles, the progress and the units of work over the Drift
/// database (ARQ-04, D-39, D-49, D-158, D-171, RN-COM-80, RN-COM-81,
/// RNF-35), and the saved games (RN-COM-33, RN-COM-35).
///
/// A test only says what happens: `given…` leaves the device as the test
/// needs it and returns this API so the calls chain; a single `when…` reads,
/// saves, activates, runs a unit of work or reopens the app; and `then…`
/// checks what the device keeps. This class builds the database in memory
/// (D-57), or in a file when the app is reopened, with a [FakeClock], and the
/// repositories and the unit of work over it, so a constructor that changes
/// is fixed here and in no test (Martin, cap. 28, p. 252).
///
/// The `then…` read what the device keeps through the repositories. What
/// only the database knows, such as the sync marks of a record (D-49), the
/// profiles it keeps or the progress left after a profile is removed, is
/// read from its tables here, so no test touches them.
///
/// The `when…` builds the database, runs what the `given…` left for it, in
/// order, and then does its action. A `given…` that the database refuses
/// fails the test, since the device would not be the one the test
/// describes. The `AppException` of the `when…` is kept for
/// [thenItFailsWithAPersistenceException] or [thenTheErrorComesThrough]; if
/// no `then…` expected it, the test fails when it ends. The database is
/// closed when the test ends.
final class PersistenceTestApi {
  /// The clock of the database, which dates the guest it creates: it starts
  /// at [ProgressMother.now].
  final _clock = FakeClock(startDate: ProgressMother.now);

  /// What the saved games log.
  final _logger = FakeLogger();

  /// Makes the writes of saved games fail when a test asks it to.
  final _writes = _FailingSavedGameWrites();

  /// Counts what the `when…` reads from the database.
  final _reads = _CountedReads();

  // What the `given…` do on the device once it is built, in order.
  final _steps = <Future<void> Function()>[];

  bool _acted = false;
  AppDatabase? _db;
  LocalProfileRepository? _profiles;
  LocalProgressRepository? _progress;
  DriftUnitOfWork? _unitOfWork;
  LocalSavedGameRepository<String>? _savedGameRepository;
  _TextCodec _savedGameCodec = const _TextCodec();

  Profile? _profileRead;
  VariantProgress? _progressLoaded;
  Map<GameKey, VariantProgress>? _allLoaded;
  bool _loaded = false;
  SavedGame<String>? _gameLoaded;
  bool _gameRead = false;
  bool? _contains;
  Object? _unitResult;
  bool _unitRan = false;
  Object? _error;
  bool _errorExpected = false;

  /// [profile] signed in and is the active profile.
  PersistenceTestApi givenTheActiveProfileIs(Profile profile) =>
      _step('givenTheActiveProfileIs', () => _theProfiles.activate(profile));

  PersistenceTestApi givenTheCodecCanReadVersionOne() {
    _savedGameCodec = const _TextCodec(version: 2);
    return this;
  }

  /// The player went back to the guest profile.
  PersistenceTestApi givenTheGuestIsActiveAgain() => _step(
    'givenTheGuestIsActiveAgain',
    () async => _theProfiles.activate(await _theProfiles.guest()),
  );

  /// No profile is marked as active, as a database left half written.
  PersistenceTestApi givenNoProfileIsActive() => _step(
    'givenNoProfileIsActive',
    () => _theDb
        .update(_theDb.profiles)
        .write(const ProfilesCompanion(isActive: Value(false))),
  );

  /// Two profiles are marked as active: corrupt data (ARQ-04 §2).
  PersistenceTestApi givenTwoProfilesAreActive() => _step(
    'givenTwoProfilesAreActive',
    () => _theDb
        .into(_theDb.profiles)
        .insert(
          ProfilesCompanion.insert(
            id: 'user-2',
            kind: ProfileKind.account.name,
            isActive: const Value(true),
            createdAt: 0,
          ),
        ),
  );

  /// The guest is stored with a kind this version does not know.
  PersistenceTestApi givenTheGuestHasAnUnknownKind() => _step(
    'givenTheGuestHasAnUnknownKind',
    () =>
        (_theDb.update(_theDb.profiles)
              ..where((row) => row.id.equals(ProfileId.guest.value)))
            .write(const ProfilesCompanion(kind: Value('robot'))),
  );

  /// The table of the profiles is gone, as a broken file would be; the
  /// tables that refer to it lose their rows with it.
  PersistenceTestApi givenTheDatabaseIsBroken() => _step(
    'givenTheDatabaseIsBroken',
    () =>
        _theDb.customStatement('DROP TABLE ${_theDb.profiles.actualTableName}'),
  );

  /// The database refuses to write the level [levelId], as a full disk
  /// would.
  PersistenceTestApi givenTheDatabaseRejectsTheLevel(String levelId) => _step(
    'givenTheDatabaseRejectsTheLevel',
    () => _theDb.customStatement('''
      CREATE TRIGGER reject_level
      BEFORE INSERT ON ${_theDb.levelResults.actualTableName}
      WHEN NEW.${_theDb.levelResults.levelId.name} = '$levelId'
      BEGIN
        SELECT RAISE(ABORT, 'simulated failure');
      END;
    '''),
  );

  /// [profile] saved [progress] for [game].
  PersistenceTestApi givenTheProgressWasSaved(
    ProfileId profile,
    GameKey game,
    VariantProgress progress,
  ) => _step(
    'givenTheProgressWasSaved',
    () => _theProgress.save(profile, game, progress),
  );

  /// The level [levelId] of [profile] was already sent to the server, so it
  /// is no longer pending (D-49).
  PersistenceTestApi givenTheLevelWasSynced(
    String levelId, {
    ProfileId profile = ProfileId.guest,
  }) => _step(
    'givenTheLevelWasSynced',
    () =>
        (_theDb.update(_theDb.levelResults)
              ..where((row) => row.profileId.equals(profile.value))
              ..where((row) => row.levelId.equals(levelId)))
            .write(const LevelResultsCompanion(pending: Value(false))),
  );

  /// The record of [profile] in [game] was already sent to the server, so
  /// it is no longer pending (D-49).
  PersistenceTestApi givenTheRecordWasSynced(ProfileId profile, GameKey game) =>
      _step(
        'givenTheRecordWasSynced',
        () =>
            (_theDb.update(_theDb.records)
                  ..where((row) => row.profileId.equals(profile.value))
                  ..where((row) => row.gameId.equals(game.gameId))
                  ..where((row) => row.topology.equals(game.topologyId)))
                .write(const RecordsCompanion(pending: Value(false))),
      );

  /// The guest saved [state] as the game of [game] (RN-COM-33).
  PersistenceTestApi givenTheGameWasSaved(
    GameKey game,
    String state, {
    bool inRescue = false,
  }) => _step(
    'givenTheGameWasSaved',
    () async => _savedGames.scheduleSave(
      _guestGame(game),
      SavedGame(state, inRescue: inRescue),
    ),
  );

  /// The account [profile] saved [state] as its game of [game].
  PersistenceTestApi givenTheAccountSavedAGame(
    ProfileId profile,
    GameKey game,
    String state,
  ) => _step(
    'givenTheAccountSavedAGame',
    () async =>
        _savedGames.scheduleSave(SavedGameKey(profile, game), SavedGame(state)),
  );

  /// The saved game of [game] was deleted, as when the game ends
  /// (RN-COM-35).
  PersistenceTestApi givenTheGameWasDeleted(GameKey game) => _step(
    'givenTheGameWasDeleted',
    () async => _savedGames.delete(_guestGame(game)),
  );

  /// What was saved and deleted reached the storage.
  PersistenceTestApi givenTheWritesFinished() =>
      _step('givenTheWritesFinished', () => _savedGames.flush());

  /// A game saved with its undo history and its active time (D-37).
  PersistenceTestApi givenTheGameWasSavedWithItsHistory(
    GameKey game,
    String state, {
    required List<String> undo,
    required List<String> redo,
    required Duration activeTime,
  }) => _step(
    'givenTheGameWasSavedWithItsHistory',
    () async => _savedGames.scheduleSave(
      _guestGame(game),
      SavedGame(
        state,
        undo: UndoSnapshot(undoStates: undo, redoStates: redo),
        activeTime: activeTime,
      ),
    ),
  );

  /// From now on, the database refuses to write the saved games: all of
  /// them, or the ones of [game].
  PersistenceTestApi givenTheSavedGameWritesFail([GameKey? game]) => _step(
    'givenTheSavedGameWritesFail',
    () async => _writes.fail(game?.gameId),
  );

  PersistenceTestApi givenTheSavedGameWritesSucceedAgain() => _step(
    'givenTheSavedGameWritesSucceedAgain',
    () async => _writes.succeed(),
  );

  /// A row of the guest as some version of the app left it on the device.
  PersistenceTestApi givenTheDeviceStoresARow(
    GameKey game, {
    required String stateJson,
    int codecVersion = 1,
  }) => _step(
    'givenTheDeviceStoresARow',
    () => _theDb
        .into(_theDb.savedGames)
        .insert(
          SavedGamesCompanion.insert(
            profileId: ProfileId.guest.value,
            gameId: game.gameId,
            topology: game.topologyId,
            stateJson: stateJson,
            codecVersion: codecVersion,
            savedAt: 0,
          ),
        ),
  );

  /// The active profile is read.
  Future<void> whenTheActiveProfileIsRead() => _when(
    'whenTheActiveProfileIsRead',
    () async => _profileRead = await _theProfiles.active(),
  );

  /// The guest profile is read.
  Future<void> whenTheGuestIsRead() => _when(
    'whenTheGuestIsRead',
    () async => _profileRead = await _theProfiles.guest(),
  );

  /// [profile] signs in and becomes the active profile (RN-COM-89).
  Future<void> whenTheProfileIsActivated(Profile profile) =>
      _when('whenTheProfileIsActivated', () => _theProfiles.activate(profile));

  /// The active profile wears [avatarId] and then [signsInAgain] signs in
  /// (RN-TND-21).
  Future<void> whenTheAvatarIsChosenBeforeSigningInAgain(
    String avatarId,
    Profile signsInAgain,
  ) => _when('whenTheAvatarIsChosenBeforeSigningInAgain', () async {
    await _theProfiles.chooseAvatar(signsInAgain.id, avatarId);
    await _theProfiles.activate(signsInAgain);
  });

  /// [profile] wears the avatar [avatarId] (RN-TND-21).
  Future<void> whenTheAvatarIsChosen(ProfileId profile, String avatarId) =>
      _when(
        'whenTheAvatarIsChosen',
        () => _theProfiles.chooseAvatar(profile, avatarId),
      );

  /// The player goes back to the guest profile (RN-COM-89).
  Future<void> whenTheGuestIsActivatedAgain() => _when(
    'whenTheGuestIsActivatedAgain',
    () async => _theProfiles.activate(await _theProfiles.guest()),
  );

  /// The profile [profile] is removed from the device, with what it kept.
  Future<void> whenTheProfileIsRemoved(ProfileId profile) => _when(
    'whenTheProfileIsRemoved',
    () => (_theDb.delete(
      _theDb.profiles,
    )..where((row) => row.id.equals(profile.value))).go(),
  );

  /// [profile] saves [progress] for [game].
  Future<void> whenTheProgressIsSaved(
    ProfileId profile,
    GameKey game,
    VariantProgress progress,
  ) => _when(
    'whenTheProgressIsSaved',
    () => _theProgress.save(profile, game, progress),
  );

  /// The progress of [profile] for [game] is loaded.
  Future<void> whenTheProgressIsLoaded(ProfileId profile, GameKey game) =>
      _when('whenTheProgressIsLoaded', () async {
        _progressLoaded = await _theProgress.load(profile, game);
        _loaded = true;
      });

  /// All the progress of [profile] is read (D-225).
  Future<void> whenAllTheProgressIsRead(ProfileId profile) =>
      _when('whenAllTheProgressIsRead', () async {
        _allLoaded = await _theProgress.all(profile);
      });

  /// The progress of [profile] for [game] is forgotten (D-226).
  Future<void> whenTheProgressIsRemoved(ProfileId profile, GameKey game) =>
      _when(
        'whenTheProgressIsRemoved',
        () => _theProgress.remove(profile, game),
      );

  /// The app closes and opens again, offline, on the same database file.
  Future<void> whenTheAppIsReopened() =>
      _when('whenTheAppIsReopened', () async {
        final file = _file ?? fail('The database is not a file');
        await _theDb.close();
        _use(NativeDatabase(file));
      }, onAFile: true);

  /// Saves [state] and lets the queue write it, without waiting with a
  /// flush.
  Future<void> whenTheGameIsSaved(GameKey game, String state) =>
      _when('whenTheGameIsSaved', () async {
        _savedGames.scheduleSave(_guestGame(game), SavedGame(state));
        await pumpEventQueue();
      });

  Future<void> whenTheSavedGamesAreFlushed() =>
      _when('whenTheSavedGamesAreFlushed', () => _savedGames.flush());

  /// [game] is saved with [state] while the saved one is still being read.
  Future<void> whenTheGameIsSavedWhileItIsLoaded(GameKey game, String state) =>
      _when('whenTheGameIsSavedWhileItIsLoaded', () async {
        final loading = _savedGames.load(_guestGame(game));
        _savedGames.scheduleSave(_guestGame(game), SavedGame(state));
        _gameLoaded = await loading;
        _gameRead = true;
        await _savedGames.flush();
      });

  /// The game saved for [game] is loaded.
  Future<void> whenItIsAskedWhetherItContains(GameKey game) =>
      _when('whenItIsAskedWhetherItContains', () async {
        _contains = await _savedGames.contains(_guestGame(game));
      });

  /// The saved game of [game] is loaded.
  Future<void> whenTheGameIsLoaded(GameKey game) =>
      _when('whenTheGameIsLoaded', () async {
        _gameLoaded = await _savedGames.load(_guestGame(game));
        _gameRead = true;
      });

  /// A unit of work saves [progress] of the guest for [game] and then
  /// returns [value] (D-158).
  Future<void> whenAUnitSavesThenReturns(
    GameKey game,
    VariantProgress progress,
    Object value,
  ) => _when('whenAUnitSavesThenReturns', () async {
    _unitResult = await _theUnitOfWork.run(() async {
      await _theProgress.save(ProfileId.guest, game, progress);
      return value;
    });
    _unitRan = true;
  });

  /// A unit of work saves [progress] of the guest for [game] and then
  /// throws [error]: by default a [PersistenceException], as a failed write
  /// does (D-158).
  Future<void> whenAUnitSavesThenThrows(
    GameKey game,
    VariantProgress progress, {
    AppException error = const PersistenceException(),
  }) => _when(
    'whenAUnitSavesThenThrows',
    () => _theUnitOfWork.run<void>(() async {
      await _theProgress.save(ProfileId.guest, game, progress);
      throw error;
    }),
  );

  /// A unit of work saves [progress] of the guest for [game] and then
  /// answers [answer], with `runEither` (D-171).
  Future<void> whenAUnitSavesThenAnswers(
    GameKey game,
    VariantProgress progress,
    Either<AppFailure, int> answer,
  ) => _when('whenAUnitSavesThenAnswers', () async {
    _unitResult = await _theUnitOfWork.runEither(() async {
      await _theProgress.save(ProfileId.guest, game, progress);
      return answer;
    });
    _unitRan = true;
  });

  /// A unit of work saves [outer] of the guest for [outerGame]; inside it, a
  /// nested unit saves [inner] for [innerGame] and answers [refusal]. The
  /// outer unit returns what the nested one answered (D-171).
  Future<void> whenANestedUnitIsRefused({
    required GameKey outerGame,
    required VariantProgress outer,
    required GameKey innerGame,
    required VariantProgress inner,
    required AppFailure refusal,
  }) => _when('whenANestedUnitIsRefused', () async {
    _unitResult = await _theUnitOfWork.runEither(() async {
      await _theProgress.save(ProfileId.guest, outerGame, outer);
      final nested = await _theUnitOfWork.runEither(() async {
        await _theProgress.save(ProfileId.guest, innerGame, inner);
        return Left<AppFailure, int>(refusal);
      });
      return Right<AppFailure, Either<AppFailure, int>>(nested);
    });
    _unitRan = true;
  });

  /// Two scores of the guest for [game] are saved at once by the
  /// `SaveProgress` the app builds, neither waiting for the other (D-158).
  Future<void> whenTwoScoresAreSavedAtOnce(GameKey game, int one, int other) =>
      _when('whenTwoScoresAreSavedAtOnce', () async {
        final owner = GameOwner(_theProfiles, game);
        await owner.resolve();
        final saveProgress = SaveProgressUseCase(
          _theProgress,
          owner,
          _clock,
          _theUnitOfWork,
        );
        await Future.wait([
          saveProgress.execute(HighScoreResult(game, one)),
          saveProgress.execute(HighScoreResult(game, other)),
        ]);
      });

  /// Starts as an account, switches profile, and saves the finished result.
  Future<void> whenTheGameEndsAfterSwitchingProfile(
    GameResult result,
    Profile account,
  ) => _when('whenTheGameEndsAfterSwitchingProfile', () async {
    await _theProfiles.activate(ProfileMother.account(id: 'starter'));
    final owner = GameOwner(_theProfiles, result.game);
    await owner.resolve();
    await _theProfiles.activate(account);
    final save = SaveProgressUseCase(
      _theProgress,
      owner,
      _clock,
      _theUnitOfWork,
    );
    await save.execute(result);
  });

  /// The profile the `when…` read is [profile].
  void thenTheProfileReadIs(Profile profile) {
    _expectNoError();
    expect(_profileRead, profile);
  }

  /// The active profile is [profile] (RN-COM-89).
  Future<void> thenTheActiveProfileIs(Profile profile) async {
    expect(await _theProfiles.active(), profile);
  }

  /// The guest wears no avatar (RN-TND-21).
  Future<void> thenTheGuestWearsNoAvatar() async {
    expect((await _theProfiles.guest()).avatarId, isNull);
  }

  /// The guest profile is [profile]: switching profiles keeps it
  /// (RN-COM-89).
  Future<void> thenTheGuestIs(Profile profile) async {
    expect(await _theProfiles.guest(), profile);
  }

  /// The device keeps exactly the profiles [profiles], in any order
  /// (RN-COM-89).
  Future<void> thenTheDeviceKeepsTheProfiles(List<ProfileId> profiles) async {
    final rows = await _theDb.select(_theDb.profiles).get();
    expect([
      for (final row in rows) row.id,
    ], unorderedEquals([for (final profile in profiles) profile.value]));
  }

  /// The device keeps [progress] for [profile] and [game] (RN-COM-80).
  Future<void> thenTheStoredProgressIs(
    ProfileId profile,
    GameKey game,
    VariantProgress progress,
  ) async {
    expect(await _theProgress.load(profile, game), progress);
  }

  /// The device keeps nothing for [profile] and [game].
  Future<void> thenNothingIsStoredFor(ProfileId profile, GameKey game) async {
    expect(await _theProgress.load(profile, game), isNull);
  }

  /// The progress the `when…` loaded is [progress], or nothing.
  void thenTheLoadedProgressIs(VariantProgress? progress) {
    _expectNoError();
    if (!_loaded) fail('No when… loaded the progress');
    expect(_progressLoaded, progress);
  }

  /// The progress the `when…` read with `all` is [progress] (D-225).
  void thenAllTheProgressReadIs(Map<GameKey, VariantProgress> progress) {
    _expectNoError();
    expect(_allLoaded, progress);
  }

  /// The `when…` read the database with [count] queries, whatever the
  /// number of games and shapes (D-225).
  void thenTheDatabaseWasReadWith(int count) {
    _expectNoError();
    expect(_reads.count, count);
  }

  /// The record of [profile] for [game] waits to be sent, at [revision]
  /// (D-49).
  Future<void> thenTheRecordIsPendingAtRevision(
    ProfileId profile,
    GameKey game,
    int revision,
  ) => thenTheRecordIsAtRevision(profile, game, revision, pending: true);

  /// The record of [profile] for [game] is at [revision], waiting to be sent
  /// if [pending] (D-49, D-209).
  Future<void> thenTheRecordIsAtRevision(
    ProfileId profile,
    GameKey game,
    int revision, {
    required bool pending,
  }) async {
    final row =
        await (_theDb.select(_theDb.records)
              ..where((row) => row.profileId.equals(profile.value))
              ..where((row) => row.gameId.equals(game.gameId))
              ..where((row) => row.topology.equals(game.topologyId)))
            .getSingle();
    expect((row.pending, row.revision), (pending, revision));
  }

  /// The level [levelId] of [profile] is at [revision], waiting to be sent
  /// if [pending] (D-49, D-209).
  Future<void> thenTheLevelIsAtRevision(
    String levelId,
    int revision, {
    required bool pending,
    ProfileId profile = ProfileId.guest,
  }) async {
    final row =
        await (_theDb.select(_theDb.levelResults)
              ..where((row) => row.profileId.equals(profile.value))
              ..where((row) => row.levelId.equals(levelId)))
            .getSingle();
    expect((row.pending, row.revision), (pending, revision));
  }

  /// No record and no level result is left for [profile] (RNF-35).
  Future<void> thenNoProgressIsLeftFor(ProfileId profile) async {
    final records = await (_theDb.select(
      _theDb.records,
    )..where((row) => row.profileId.equals(profile.value))).get();
    final levels = await (_theDb.select(
      _theDb.levelResults,
    )..where((row) => row.profileId.equals(profile.value))).get();
    expect([...records, ...levels], isEmpty);
  }

  /// The answer to whether the repository contains the game is [expected].
  void thenItContainsTheGame(bool expected) {
    _expectNoError();
    expect(_contains, expected);
  }

  /// The game the `when…` loaded has [state], or there is none.
  void thenTheLoadedGameIs(String? state) {
    _expectNoError();
    if (!_gameRead) fail('No when… loaded a saved game');
    expect(_gameLoaded?.state, state);
  }

  /// Whether continuing the loaded game should offer rescue again.
  void thenTheLoadedRescueFlagIs(bool expected) {
    _expectNoError();
    expect(_gameLoaded?.inRescue, expected);
  }

  /// The loaded game keeps the undo history and the active time (D-37).
  void thenTheLoadedHistoryIs({
    required List<String> undo,
    required List<String> redo,
    required Duration activeTime,
  }) {
    _expectNoError();
    final loaded = _gameLoaded ?? fail('No saved game was loaded');
    expect(loaded.undo?.undoStates, undo);
    expect(loaded.undo?.redoStates, redo);
    expect(loaded.activeTime, activeTime);
  }

  /// The row of [game] on the device holds [state], or there is no row.
  Future<void> thenTheDeviceStoresTheGame(GameKey game, String? state) async {
    final row =
        await (_theDb.select(_theDb.savedGames)
              ..where((row) => row.gameId.equals(game.gameId))
              ..where((row) => row.topology.equals(game.topologyId)))
            .getSingleOrNull();
    expect(switch (row) {
      null => null,
      _ => _TextCodec.textOf(row.stateJson),
    }, state);
  }

  /// A warning was logged, and no warning carries more than the type of the
  /// error: no message, no saved state, no game and no profile (D-172).
  void thenTheWarningsCarryOnlyTheErrorType() {
    final warnings = [
      for (final entry in _logger.entries)
        if (entry.level == LogLevel.warning) entry,
    ];
    expect(warnings, isNotEmpty);
    for (final warning in warnings) {
      expect(warning.data.keys, ['errorType']);
      expect(warning.error, isNull);
      expect(warning.stackTrace, isNull);
      final text = '${warning.message} ${warning.data.values.join(' ')}';
      for (final private in ['hexa-', 'guest', _secret, 'saved_games']) {
        expect(text, isNot(contains(private)));
      }
    }
  }

  /// Whether the guest has a saved game is [exists] (RN-COM-33).
  Future<void> thenTheGuestHasASavedGame({required bool exists}) async {
    expect(await _savedGames.exists(ProfileId.guest), exists);
  }

  /// The cell shape of the guest's saved game is [shape], or `null` if there
  /// is none (RN-TOP-31).
  Future<void> thenTheGuestsSavedShapeIs(String? shape) async {
    expect(await _savedGames.savedShapeOf(ProfileId.guest), shape);
  }

  /// The unit of work gave back [result], unchanged.
  void thenTheUnitReturned(Object? result) {
    _expectNoError();
    if (!_unitRan) fail('No when… ran a unit of work');
    expect(_unitResult, result);
  }

  /// The `when…` failed with a [PersistenceException], the error the
  /// adapters throw (D-39).
  void thenItFailsWithAPersistenceException() {
    _errorExpected = true;
    expect(_error, isA<PersistenceException>());
  }

  /// The `when…` failed with the very [error] it threw: an `AppException`
  /// goes through the database unchanged (D-39).
  void thenTheErrorComesThrough(AppException error) {
    _errorExpected = true;
    expect(_error, same(error));
  }

  /// Builds the database, runs the steps of the `given…`, then does
  /// [action]; [onAFile], on a database file instead of in memory.
  Future<void> _when(
    String name,
    Future<void> Function() action, {
    bool onAFile = false,
  }) async {
    _beforeTheWhen(name);
    _acted = true;
    addTearDown(_end);
    _use(onAFile ? NativeDatabase(_newFile()) : NativeDatabase.memory());
    for (final step in _steps) {
      await step();
    }
    _reads.count = 0;
    try {
      await action();
    } on AppException catch (error) {
      _error = error;
    }
  }

  File? _file;
  Directory? _folder;

  /// A database file in a folder of its own, removed when the test ends.
  File _newFile() {
    final folder = _folder = Directory.systemTemp.createTempSync(
      'hexablock_drift_',
    );
    return _file = File('${folder.path}/hexablock.sqlite');
  }

  void _use(QueryExecutor executor) {
    final db = AppDatabase(
      executor.interceptWith(_writes).interceptWith(_reads),
      clock: _clock,
    );
    _db = db;
    _savedGameRepository = LocalSavedGameRepository(
      SavedGameStore(db, _clock, _logger),
      _savedGameCodec,
    );
    _profiles = LocalProfileRepository(DriftProfileStorage(db));
    _progress = LocalProgressRepository(DriftProgressStorage(db));
    _unitOfWork = DriftUnitOfWork(db);
  }

  /// Closes the database, and only then removes its file, which an open
  /// database keeps: the file goes even if closing fails.
  Future<void> _end() async {
    try {
      await _db?.close();
    } finally {
      _folder?.deleteSync(recursive: true);
    }
    if (_error != null && !_errorExpected) {
      fail('The when… failed and no then… expected it: $_error');
    }
  }

  PersistenceTestApi _step(String name, Future<void> Function() step) {
    _beforeTheWhen(name);
    _steps.add(() async {
      try {
        await step();
      } on PersistenceException catch (error) {
        fail('$name: the database refused it: $error');
      }
    });
    return this;
  }

  void _beforeTheWhen(String name) {
    if (_acted) {
      throw StateError('$name: a test has a single when… (Khorikov, p. 43-44)');
    }
  }

  void _expectNoError() {
    expect(_error, isNull, reason: 'the when… failed: $_error');
  }

  static SavedGameKey _guestGame(GameKey game) =>
      SavedGameKey(ProfileId.guest, game);

  AppDatabase get _theDb => _db ?? fail('No when… built the database');

  LocalProfileRepository get _theProfiles =>
      _profiles ?? fail('No when… built the database');

  LocalProgressRepository get _theProgress =>
      _progress ?? fail('No when… built the database');

  DriftUnitOfWork get _theUnitOfWork =>
      _unitOfWork ?? fail('No when… built the database');

  LocalSavedGameRepository<String> get _savedGames =>
      _savedGameRepository ?? fail('No when… built the database');
}

/// Text that a failed write holds and no log may repeat.
const _secret = 'secret-state';

/// The codec of a saved game whose state is a text.
final class _TextCodec implements LegacyGameStateCodec<String> {
  const _TextCodec({this.version = 1});

  @override
  String decodeLegacy(int version, Map<String, Object?> json) =>
      version == 1 && this.version == 2
      ? decode(json)
      : throw const FormatException('another codec version');

  static String textOf(String stateJson) =>
      ((jsonDecode(stateJson) as Map<String, Object?>)['state']!
              as Map<String, Object?>)['text']!
          as String;

  @override
  final int version;

  @override
  Map<String, Object?> encode(String state) => {'text': state};

  @override
  String decode(Map<String, Object?> json) => switch (json) {
    {'text': final String text} => text,
    _ => throw const FormatException('expected a text'),
  };
}

/// Refuses the writes of saved games while a test asks for it, with an
/// error that holds what no log may repeat.
final class _FailingSavedGameWrites extends QueryInterceptor {
  bool _failing = false;
  String? _gameId;

  void fail(String? gameId) {
    _failing = true;
    _gameId = gameId;
  }

  void succeed() => _failing = false;

  void _check(String statement, List<Object?> args) {
    if (!_failing || !statement.contains('saved_games')) return;
    if (_gameId != null && !args.contains(_gameId)) return;
    throw Exception('$_secret: $statement $args');
  }

  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    _check(statement, args);
    return super.runInsert(executor, statement, args);
  }

  @override
  Future<int> runUpdate(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    _check(statement, args);
    return super.runUpdate(executor, statement, args);
  }

  @override
  Future<int> runDelete(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    _check(statement, args);
    return super.runDelete(executor, statement, args);
  }
}

/// Counts the queries that read the database.
final class _CountedReads extends QueryInterceptor {
  int count = 0;

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    count++;
    return super.runSelect(executor, statement, args);
  }
}
