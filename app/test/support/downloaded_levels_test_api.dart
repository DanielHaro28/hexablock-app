import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/repositories/local_level_repository.dart';
import 'package:hexablock_app/frameworks/persistence/app_database.dart';
import 'package:hexablock_app/frameworks/persistence/asset_level_source.dart';
import 'package:hexablock_app/frameworks/persistence/drift_downloaded_level_storage.dart';

import 'level_mapper_mother.dart';

/// The levels a device keeps, as a test sees them (D-176, ESTRATEGIA-PRUEBAS
/// §5.1): what `DriftLevelRepository` gives and keeps (ARQ-04 §5, D-201,
/// D-202, RN-COM-72, 75, 77).
///
/// A test only says what happens: `given…` leaves on the device the
/// downloads the test needs and returns this API so the calls chain; a
/// single `when…` reads, keeps a download or reopens the app; and `then…`
/// checks what came or what the device keeps. This class builds the Drift
/// database in memory (D-57), or in a file when the app is reopened, with a
/// [FakeClock], and the repository over it and over the app's real asset
/// bundle, so a constructor that changes is fixed here and in no test.
///
/// The `AppException` or `ArgumentError` of the `when…` is kept for the
/// `then…` that expects it; if none did, the test fails when it ends. The
/// database is closed when the test ends.
final class DownloadedLevelsTestApi {
  final _clock = FakeClock(startDate: DateTime.utc(2026, 12, 3));

  // What the `given…` do on the device once it is built, in order.
  final _steps = <Future<void> Function()>[];

  bool _acted = false;
  AppDatabase? _db;
  LocalLevelRepository? _repository;
  File? _file;
  Directory? _folder;

  List<LevelDefinition>? _read;
  String? _cursor;
  Object? _error;
  bool _errorExpected = false;

  /// A download for [gameId] on [topologyId] kept [levels] and [cursor].
  DownloadedLevelsTestApi givenADownloadKept(
    String gameId,
    String topologyId,
    List<LevelDefinition> levels, {
    required String cursor,
  }) => _step(
    () => _theRepository.store(
      GameKey(gameId, topologyId),
      levels,
      cursor: cursor,
    ),
  );

  /// The JSON the device keeps for the level [levelId] is no longer a
  /// level, as a broken file would leave it.
  DownloadedLevelsTestApi givenTheKeptLevelIsBroken(String levelId) => _step(
    () => _theDb.customStatement(
      'UPDATE ${_theDb.downloadedLevels.actualTableName} '
      'SET ${_theDb.downloadedLevels.json.name} = ? '
      'WHERE ${_theDb.downloadedLevels.id.name} = ?',
      ['{"id": 7}', levelId],
    ),
  );

  /// The topology column of the kept level [levelId] says [topology], not
  /// what its JSON says, as a row edited by hand would.
  DownloadedLevelsTestApi givenTheKeptLevelMovedTo(
    String levelId,
    String topology,
  ) => _step(
    () => _theDb.customStatement(
      'UPDATE ${_theDb.downloadedLevels.actualTableName} '
      'SET ${_theDb.downloadedLevels.topology.name} = ? '
      'WHERE ${_theDb.downloadedLevels.id.name} = ?',
      [topology, levelId],
    ),
  );

  /// The order and version columns of the kept level [levelId] say [order]
  /// and [version], not what its JSON says, as a row edited by hand would.
  DownloadedLevelsTestApi givenTheKeptLevelRenumbered(
    String levelId, {
    required int order,
    required int version,
  }) => _step(
    () => _theDb.customStatement(
      'UPDATE ${_theDb.downloadedLevels.actualTableName} '
      'SET "${_theDb.downloadedLevels.order.name}" = ?, '
      '${_theDb.downloadedLevels.version.name} = ? '
      'WHERE ${_theDb.downloadedLevels.id.name} = ?',
      [order, version, levelId],
    ),
  );

  /// The table of the downloaded levels is gone, as a broken file would
  /// leave it.
  DownloadedLevelsTestApi givenTheDatabaseIsBroken() => _step(
    () => _theDb.customStatement(
      'DROP TABLE ${_theDb.downloadedLevels.actualTableName}',
    ),
  );

  /// The database refuses to write any cursor, as a full disk would.
  DownloadedLevelsTestApi givenTheDatabaseRejectsTheCursor() => _step(
    () => _theDb.customStatement('''
      CREATE TRIGGER reject_cursor
      BEFORE INSERT ON ${_theDb.levelSyncCursors.actualTableName}
      BEGIN
        SELECT RAISE(ABORT, 'simulated failure');
      END;
    '''),
  );

  /// The downloaded levels of [gameId] on [topologyId] and its cursor are
  /// read.
  Future<void> whenTheDownloadedLevelsAreRead(
    String gameId,
    String topologyId,
  ) => _when(() async {
    final game = GameKey(gameId, topologyId);
    _read = await _theRepository.downloaded(game);
    _cursor = await _theRepository.cursor(game);
  });

  /// The bundled levels of [gameId] on [topologyId] are read.
  Future<void> whenTheBundledLevelsAreRead(String gameId, String topologyId) =>
      _when(() async {
        TestWidgetsFlutterBinding.ensureInitialized();
        _read = await _theRepository.bundled(GameKey(gameId, topologyId));
      });

  /// A download for [gameId] on [topologyId] keeps [levels] and [cursor].
  Future<void> whenADownloadKeeps(
    String gameId,
    String topologyId,
    List<LevelDefinition> levels, {
    required String cursor,
  }) => _when(
    () => _theRepository.store(
      GameKey(gameId, topologyId),
      levels,
      cursor: cursor,
    ),
  );

  /// The app closes and opens again, offline, on the same database file.
  Future<void> whenTheAppIsReopened() => _when(() async {
    final file = _file ?? fail('The database is not a file');
    await _theDb.close();
    _use(AppDatabase(NativeDatabase(file), clock: _clock));
  }, onAFile: true);

  /// The levels read are [ids], in this order.
  void thenTheLevelsAre(List<String> ids) {
    _expectNoError();
    expect([for (final level in _levelsRead) level.id], ids);
  }

  /// [count] levels were read.
  void thenThereAreLevels(int count) {
    _expectNoError();
    expect(_levelsRead, hasLength(count));
  }

  /// The levels read are [levels], field by field.
  void thenTheLevelsReadAre(List<LevelDefinition> levels) {
    _expectNoError();
    expect(_levelsRead.map(_fields).toList(), levels.map(_fields).toList());
  }

  /// The cursor read is [cursor] (RN-COM-77).
  void thenTheCursorIs(String? cursor) {
    _expectNoError();
    expect(_cursor, cursor);
  }

  /// The device keeps the levels [ids] of [gameId] on [topologyId], in this
  /// order, and [cursor].
  Future<void> thenTheDeviceKeeps(
    String gameId,
    String topologyId,
    List<String> ids, {
    required String? cursor,
  }) async {
    final game = GameKey(gameId, topologyId);
    expect([
      for (final level in await _theRepository.downloaded(game)) level.id,
    ], ids);
    expect(await _theRepository.cursor(game), cursor);
  }

  /// The device keeps exactly [levels] of [gameId] on [topologyId], field
  /// by field.
  Future<void> thenTheDeviceKeepsTheLevels(
    String gameId,
    String topologyId,
    List<LevelDefinition> levels,
  ) async {
    final kept = await _theRepository.downloaded(GameKey(gameId, topologyId));
    expect(kept.map(_fields).toList(), levels.map(_fields).toList());
  }

  /// The `when…` failed with a [PersistenceException], the error the
  /// adapters throw (D-39).
  void thenItFailsWithAPersistenceException() {
    _errorExpected = true;
    expect(_error, isA<PersistenceException>());
  }

  /// The `when…` was refused as a programming error.
  void thenItIsRefused() {
    _errorExpected = true;
    expect(_error, isArgumentError);
  }

  // A list, so `expect` compares the name and the variant section deeply.
  static List<Object> _fields(LevelDefinition level) => [
    level.id,
    level.gameId,
    level.topology,
    level.order,
    level.version,
    level.name,
    level.variant,
  ];

  Future<void> _when(
    Future<void> Function() action, {
    bool onAFile = false,
  }) async {
    _beforeTheWhen();
    _acted = true;
    addTearDown(_end);
    _use(
      AppDatabase(
        onAFile ? NativeDatabase(_newFile()) : NativeDatabase.memory(),
        clock: _clock,
      ),
    );
    for (final step in _steps) {
      await step();
    }
    try {
      await action();
    } on AppException catch (error) {
      _error = error;
    } on ArgumentError catch (error) {
      _error = error;
    }
  }

  File _newFile() {
    final folder = _folder = Directory.systemTemp.createTempSync(
      'hexablock_levels_',
    );
    return _file = File('${folder.path}/hexablock.sqlite');
  }

  void _use(AppDatabase db) {
    _db = db;
    _repository = LocalLevelRepository(
      DriftDownloadedLevelStorage(db),
      AssetLevelSource(rootBundle),
      _clock,
      LevelMapperMother.ofTheApp(),
    );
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

  DownloadedLevelsTestApi _step(Future<void> Function() step) {
    _beforeTheWhen();
    _steps.add(step);
    return this;
  }

  void _beforeTheWhen() {
    if (_acted) {
      throw StateError('a test has a single when… (Khorikov, p. 43-44)');
    }
  }

  void _expectNoError() {
    expect(_error, isNull, reason: 'the when… failed: $_error');
  }

  List<LevelDefinition> get _levelsRead =>
      _read ?? (throw StateError('the levels were not read'));

  AppDatabase get _theDb => _db ?? fail('No when… built the database');

  LocalLevelRepository get _theRepository =>
      _repository ?? fail('No when… built the database');
}
