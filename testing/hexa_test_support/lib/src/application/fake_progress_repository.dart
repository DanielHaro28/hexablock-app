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

  bool _savesFail = false;

  /// From now on every save throws a [PersistenceException].
  void failSaves() => _savesFail = true;

  /// The progress saved for [profile] in [game], if any.
  VariantProgress? savedAt(ProfileId profile, GameKey game) =>
      _saved[(profile, game)];

  @override
  Future<VariantProgress?> load(ProfileId profile, GameKey game) async =>
      _saved[(profile, game)];

  @override
  Future<void> save(
    ProfileId profile,
    GameKey game,
    VariantProgress progress,
  ) async {
    if (_savesFail) throw const PersistenceException();
    _saved[(profile, game)] = progress;
  }
}
