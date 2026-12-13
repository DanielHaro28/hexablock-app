import 'package:hexa_application/hexa_application.dart';

/// A progress repository in memory for the use case tests (D-56).
///
/// It keeps the progress by profile and game, as the real one does, so a
/// test checks what was saved and not how many times (Khorikov, p. 37).
/// Like the real one, each save also leaves the progress queued to sync
/// (ARQ-04 §4), even if it did not change.
final class FakeProgressRepository implements IProgressRepository {
  /// An empty repository, or one that already has [saved].
  FakeProgressRepository([Map<(ProfileId, GameKey), VariantProgress>? saved])
    : _saved = {...?saved};

  final Map<(ProfileId, GameKey), VariantProgress> _saved;

  final _queued = <(ProfileId, GameKey)>{};

  bool _savesFail = false;

  bool _loadsFail = false;

  /// From now on every save throws a [PersistenceException].
  void failSaves() => _savesFail = true;

  /// From now on saves succeed again.
  void succeedSaves() => _savesFail = false;

  /// From now on every load throws a [PersistenceException]: the device
  /// cannot read the progress (RNF-35).
  void failLoads() => _loadsFail = true;

  /// The progress saved for [profile] in [game], if any.
  VariantProgress? savedAt(ProfileId profile, GameKey game) =>
      _saved[(profile, game)];

  /// Whether a save left the progress of [profile] in [game] queued to
  /// sync.
  bool isQueued(ProfileId profile, GameKey game) =>
      _queued.contains((profile, game));

  @override
  Future<VariantProgress?> load(ProfileId profile, GameKey game) async {
    if (_loadsFail) throw const PersistenceException();
    return _saved[(profile, game)];
  }

  @override
  Future<Map<GameKey, VariantProgress>> all(ProfileId profile) async {
    if (_loadsFail) throw const PersistenceException();
    return {
      for (final MapEntry(key: (owner, game), :value) in _saved.entries)
        if (owner == profile) game: value,
    };
  }

  @override
  Future<void> save(
    ProfileId profile,
    GameKey game,
    VariantProgress progress,
  ) async {
    if (_savesFail) throw const PersistenceException();
    _saved[(profile, game)] = progress;
    _queued.add((profile, game));
  }

  @override
  Future<void> remove(ProfileId profile, GameKey game) async {
    _saved.remove((profile, game));
  }
}
