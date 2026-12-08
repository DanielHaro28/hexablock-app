import '../game_keys.dart';
import '../progress.dart';

/// Where the progress of each profile is kept on the device (ARQ-03 §4,
/// RN-COM-80): one per profile, variant and cell shape.
abstract interface class IProgressRepository {
  /// The progress of [profile] in [game], or `null` if there is none yet.
  Future<VariantProgress?> load(ProfileId profile, GameKey game);

  /// All the progress of [profile], one entry per game and shape it has
  /// progress in; empty if it has none (RN-COM-88, D-225).
  Future<Map<GameKey, VariantProgress>> all(ProfileId profile);

  /// Keeps [progress] as the progress of [profile] in [game], replacing the
  /// one before, in one transaction. For an account, each result that
  /// changed is marked as pending, and a result that did not change (a
  /// level's attempt or the record) stays as it was (D-49, D-209).
  Future<void> save(ProfileId profile, GameKey game, VariantProgress progress);

  /// Forgets all the progress of [profile] in [game]; nothing happens if
  /// it has none (RN-COM-88, D-226).
  Future<void> remove(ProfileId profile, GameKey game);
}
