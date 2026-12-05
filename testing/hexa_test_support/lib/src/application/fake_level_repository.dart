import 'package:hexa_application/hexa_application.dart';

/// A level repository in memory for the use case tests (D-56): it gives
/// back the bundled and downloaded levels it was given, for any game, and
/// the ones [download] or [store] add later (D-188), without the ones
/// [withdraw] takes away, and the cursor of each game. While [fails], it
/// cannot read the device (RNF-35).
final class FakeLevelRepository implements ILevelRepository {
  /// A repository with [bundled] and [downloaded] levels, and the
  /// [cursors] of the downloads before.
  FakeLevelRepository({
    List<LevelDefinition> bundled = const [],
    List<LevelDefinition> downloaded = const [],
    Map<GameKey, String> cursors = const {},
  }) : _bundled = List.of(bundled),
       _downloaded = List.of(downloaded),
       _cursors = Map.of(cursors);

  final List<LevelDefinition> _bundled;
  final List<LevelDefinition> _downloaded;
  final Map<GameKey, String> _cursors;

  /// Whether the next reads fail.
  bool fails = false;

  /// How many times [store] saved a page.
  int stores = 0;

  /// Adds [levels] to the downloaded ones.
  void download(Iterable<LevelDefinition> levels) => _downloaded.addAll(levels);

  /// Takes the level [id] away, as a server that withdrew it (LVL-02).
  void withdraw(String id) {
    _bundled.removeWhere((level) => level.id == id);
    _downloaded.removeWhere((level) => level.id == id);
  }

  @override
  Future<List<LevelDefinition>> bundled(GameKey game) async => _read(_bundled);

  @override
  Future<List<LevelDefinition>> downloaded(GameKey game) async =>
      _read(_downloaded);

  @override
  Future<String?> cursor(GameKey game) async =>
      fails ? throw const PersistenceException() : _cursors[game];

  @override
  Future<void> store(
    GameKey game,
    List<LevelDefinition> levels, {
    required String cursor,
  }) async {
    if (fails) throw const PersistenceException();
    stores++;
    final ids = {for (final level in levels) level.id};
    _downloaded
      ..removeWhere((level) => ids.contains(level.id))
      ..addAll(levels);
    _cursors[game] = cursor;
  }

  List<LevelDefinition> _read(List<LevelDefinition> levels) =>
      fails ? throw const PersistenceException() : List.unmodifiable(levels);
}
