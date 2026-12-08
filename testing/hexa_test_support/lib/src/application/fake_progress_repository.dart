import 'package:hexa_application/hexa_application.dart';

/// A progress repository in memory for the use case tests (D-56).
///
/// It keeps the progress by profile and game, as the real one does, so a
/// test checks what was saved and not how many times (Khorikov, p. 37).
final class FakeProgressRepository implements IProgressRepository {
  /// An empty repository, or one that already has [saved].
  FakeProgressRepository([Map<(ProfileId, GameKey), VariantProgress>? saved])
    : _saved = {...?saved};

  final Map<(ProfileId, GameKey), VariantProgress> _saved;

  /// The progress saved for [profile] in [game], if any.
  VariantProgress? savedAt(ProfileId profile, GameKey game) =>
      _saved[(profile, game)];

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
  ) async {
    _saved[(profile, game)] = progress;
  }

  @override
  Future<void> remove(ProfileId profile, GameKey game) async {
    _saved.remove((profile, game));
  }
}
