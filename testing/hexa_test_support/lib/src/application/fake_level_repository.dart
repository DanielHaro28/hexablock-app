import 'package:hexa_application/hexa_application.dart';

/// A level repository in memory for the use case tests (D-56): it gives
/// back the bundled and downloaded levels it was given, for any game.
final class FakeLevelRepository implements ILevelRepository {
  /// A repository with [bundled] and [downloaded] levels.
  FakeLevelRepository({
    List<LevelDefinition> bundled = const [],
    List<LevelDefinition> downloaded = const [],
  }) : _bundled = List.of(bundled),
       _downloaded = List.of(downloaded);

  final List<LevelDefinition> _bundled;
  final List<LevelDefinition> _downloaded;

  @override
  Future<List<LevelDefinition>> bundled(GameKey game) async =>
      List.unmodifiable(_bundled);

  @override
  Future<List<LevelDefinition>> downloaded(GameKey game) async =>
      List.unmodifiable(_downloaded);
}
