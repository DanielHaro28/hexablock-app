import 'package:hexa_application/hexa_application.dart';

/// The progress while the app does not save (RN-COM-114).
final class MemoryProgressRepository implements IProgressRepository {
  final _saved = <(ProfileId, GameKey), VariantProgress>{};

  @override
  Future<VariantProgress?> load(ProfileId profile, GameKey game) async =>
      _saved[(profile, game)];

  @override
  Future<Map<GameKey, VariantProgress>> all(ProfileId profile) async => {
    for (final MapEntry(key: (owner, game), :value) in _saved.entries)
      if (owner == profile) game: value,
  };

  @override
  Future<void> save(
    ProfileId profile,
    GameKey game,
    VariantProgress progress,
  ) async => _saved[(profile, game)] = progress;

  @override
  Future<void> remove(ProfileId profile, GameKey game) async =>
      _saved.remove((profile, game));
}
