import 'package:hexa_application/hexa_application.dart';

/// A level repository in memory for the use case tests (D-56): it gives
/// back the bundled and downloaded levels it was given, for any game, and
/// the ones [download] adds later, as LVL-01 will (D-188), without the ones
/// [withdraw] takes away. While [fails], it cannot read the device (RNF-35).
final class FakeLevelRepository implements ILevelRepository {
  /// A repository with [bundled] and [downloaded] levels.
  FakeLevelRepository({
    List<LevelDefinition> bundled = const [],
    List<LevelDefinition> downloaded = const [],
  }) : _bundled = List.of(bundled),
       _downloaded = List.of(downloaded);

  final List<LevelDefinition> _bundled;
  final List<LevelDefinition> _downloaded;

  /// Whether the next reads fail.
  bool fails = false;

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

  List<LevelDefinition> _read(List<LevelDefinition> levels) =>
      fails ? throw const PersistenceException() : List.unmodifiable(levels);
}
