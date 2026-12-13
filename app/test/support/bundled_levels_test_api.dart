import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/adapters/mappers/sort_level_mapper.dart';
import 'package:hexablock_app/adapters/repositories/local_level_repository.dart';
import 'package:hexablock_app/adapters/repositories/stores/level_storage.dart';
import 'package:hexablock_app/frameworks/persistence/asset_level_source.dart';

import 'fake_asset_bundle.dart';
import 'level_json_mother.dart';
import 'level_mapper_mother.dart';
import 'lines_config_json_mother.dart';

/// The levels the app ships, as a test sees them (D-176, ESTRATEGIA-PRUEBAS
/// §5.1): what `AssetLevelReader` reads from the app's assets.
///
/// A test only says what happens: a single `when…` reads the bundled levels
/// of a game and a cell shape, and `then…` checks which ones came and that
/// each one is a valid level of its variant. This class builds the
/// reader on the app's real asset bundle, so the tests check the files
/// that ship (D-53).
final class BundledLevelsTestApi {
  AssetBundle? _bundle;
  List<LevelDefinition>? _read;
  Object? _error;

  /// The app ships only [files] (path → text) instead of its real assets.
  BundledLevelsTestApi givenTheShippedFiles(Map<String, String> files) {
    _bundle = FakeAssetBundle(files);
    return this;
  }

  /// The text of the contract example `sort-any-001`, with [changes].
  static String sortLevel([Map<String, Object?> changes = const {}]) =>
      jsonEncode({...LevelJsonMother.sortAny001(), ...changes});

  /// The bundled levels of [gameId] on the cell shape [topologyId] are read.
  Future<void> whenTheBundledLevelsAreRead(
    String gameId,
    String topologyId,
  ) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    try {
      _read = await LocalLevelRepository(
        const _UnusedDownloadedStorage(),
        AssetLevelSource(_bundle ?? rootBundle),
        FakeClock(),
        LevelMapperMother.ofTheApp(),
      ).bundled(GameKey(gameId, topologyId));
    } on FormatException catch (error) {
      _error = error;
    }
  }

  /// Reading failed: a shipped file is not a level of that game, a broken
  /// build that `ExceptionAspect` reports.
  void thenReadingFails() {
    expect(_read, isNull, reason: 'the levels were read');
    expect(_error, isFormatException);
  }

  /// The levels that came are [ids].
  void thenTheLevelsAre(List<String> ids) {
    expect([for (final level in _levels) level.id], ids);
  }

  /// [count] levels came.
  void thenThereAreLevels(int count) {
    expect(_levels, hasLength(count));
  }

  /// At least [count] levels came.
  void thenThereAreAtLeastLevels(int count) {
    expect(_levels.length, greaterThanOrEqualTo(count));
  }

  /// Every level that came is for [topologies].
  void thenEveryLevelIsFor(Set<String> topologies) {
    expect({
      for (final level in _levels) level.topology,
    }, everyElement(isIn(topologies)));
  }

  /// Every level that came is a valid Hexa Sort level on hexagons with the
  /// board of RN-HS-10 (RN-HS-12).
  void thenEveryLevelIsAValidSortLevelOnHexagons() {
    for (final level in _levels) {
      expect(
        () => const SortLevelMapper().fromDefinition(
          level,
          SortLevelMother.topology,
          SortLevelMother.board,
          LinesConfigJsonMother.hexCell,
        ),
        returnsNormally,
        reason: level.id,
      );
    }
  }

  /// The levels that came have different ids and different orders.
  void thenNoTwoLevelsShareAnIdOrAnOrder() {
    expect({for (final level in _levels) level.id}, hasLength(_levels.length));
    expect({
      for (final level in _levels) level.order,
    }, hasLength(_levels.length));
  }

  /// Every level that came is a level of [gameId].
  void thenEveryLevelIsOf(String gameId) {
    expect(_levels.map((level) => level.gameId), everyElement(gameId));
  }

  List<LevelDefinition> get _levels =>
      _read ?? (throw StateError('the levels were not read'));
}

final class _UnusedDownloadedStorage implements DownloadedLevelStorage {
  const _UnusedDownloadedStorage();

  @override
  Future<List<StoredDownloadedLevel>> readDownloaded(
    String gameId,
    List<String> topologies,
  ) => throw UnimplementedError();

  @override
  Future<String?> readCursor(String gameId, String topology) =>
      throw UnimplementedError();

  @override
  Future<void> storeLevelsAndCursor(
    String gameId,
    String topology,
    List<StoredDownloadedLevel> levels,
    String cursor,
  ) => throw UnimplementedError();
}
