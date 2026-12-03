import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:hexablock_app/adapters/mappers/sort_level_mapper.dart';
import 'package:hexablock_app/frameworks/persistence/asset_level_repository.dart';

import 'fake_asset_bundle.dart';
import 'level_json_mother.dart';
import 'lines_config_json_mother.dart';

/// The levels the app ships, as a test sees them (D-176, ESTRATEGIA-PRUEBAS
/// §5.1): what `AssetLevelRepository` reads from the app's assets.
///
/// A test only says what happens: a single `when…` reads the bundled levels
/// of a game and a cell shape, and `then…` checks which ones came and that
/// each one is a valid level of its variant. This class builds the
/// repository on the app's real asset bundle, so the tests check the files
/// that ship (D-53). Until the Drift tables of LVL-01 (2/4), the same
/// repository keeps the downloaded levels in memory.
final class BundledLevelsTestApi {
  AssetBundle? _bundle;
  List<LevelDefinition>? _read;
  Object? _error;
  final _downloads = <(GameKey, List<LevelDefinition>, String)>[];
  String? _cursor;

  /// The app ships only [files] (path → text) instead of its real assets.
  BundledLevelsTestApi givenTheShippedFiles(Map<String, String> files) {
    _bundle = FakeAssetBundle(files);
    return this;
  }

  /// The text of the contract example `sort-any-001`, with [changes].
  static String sortLevel([Map<String, Object?> changes = const {}]) =>
      jsonEncode({...LevelJsonMother.sortAny001(), ...changes});

  /// A download for [gameId] on [topologyId] kept [levels] and [cursor].
  BundledLevelsTestApi givenADownloadKept(
    String gameId,
    String topologyId,
    List<LevelDefinition> levels, {
    required String cursor,
  }) {
    _downloads.add((GameKey(gameId, topologyId), levels, cursor));
    return this;
  }

  /// The downloaded levels of [gameId] on [topologyId] and its cursor are
  /// read.
  Future<void> whenTheDownloadedLevelsAreRead(
    String gameId,
    String topologyId,
  ) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final repository = AssetLevelRepository(_bundle ?? rootBundle);
    for (final (game, levels, cursor) in _downloads) {
      await repository.store(game, levels, cursor: cursor);
    }
    final game = GameKey(gameId, topologyId);
    _read = await repository.downloaded(game);
    _cursor = await repository.cursor(game);
  }

  /// The cursor read is [cursor] (RN-COM-77).
  void thenTheCursorIs(String? cursor) {
    expect(_cursor, cursor);
  }

  /// The bundled levels of [gameId] on the cell shape [topologyId] are read.
  Future<void> whenTheBundledLevelsAreRead(
    String gameId,
    String topologyId,
  ) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    try {
      _read = await AssetLevelRepository(_bundle ?? rootBundle)
          .bundled(GameKey(gameId, topologyId));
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
