import '../game_keys.dart';
import '../progress.dart';
import '../sync.dart';

/// The results of each profile that the server has not confirmed yet: the
/// sync queue of the device (RN-COM-85, D-49, ARQ-03 §4).
///
/// Saving the progress of an account marks the result as pending, and a
/// guest's never is (`IProgressRepository.save`, D-209). The outbox reads
/// those marks and clears them once the server answers.
abstract interface class ISyncOutbox {
  /// The pending results of [profile], one entry per game and shape, each
  /// with the revision of its results.
  Future<List<PendingProgress>> pending(ProfileId profile);

  /// Keeps [consolidated], what the server answered for [sent], as the
  /// progress of [profile], in one transaction, and gives how many results
  /// are no longer pending (ARQ-04 §4).
  ///
  /// A result whose revision is still the one of [sent] takes its value
  /// from [consolidated] and stops being pending. One that changed while
  /// the request travelled keeps its newer value and stays pending, so it
  /// goes in the next sync and no change is lost (D-49). A result that
  /// [consolidated] does not have stays as it is.
  Future<int> markSent(
    ProfileId profile,
    PendingProgress sent,
    VariantProgress consolidated,
  );

  /// Keeps [results], which the server already has, as the progress of
  /// [profile] in [game], and gives how many results it wrote (RN-COM-90,
  /// ARQ-04 §4).
  ///
  /// Each result of [results] takes its value and is not pending, as the
  /// server has nothing to learn from it; every other result of [game]
  /// stays as it is, pending or not. [results] holds at least one result:
  /// with none there is nothing to keep, and the caller does not call.
  Future<int> keepConfirmed(
    ProfileId profile,
    GameKey game,
    VariantProgress results,
  );
}
