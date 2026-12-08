import 'package:hexa_engine/hexa_engine.dart';

import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_keys.dart';
import '../ports/profile_repository.dart';
import '../ports/progress_models.dart';
import '../ports/progress_repository.dart';
import '../ports/unit_of_work.dart';
import '../progress.dart';
import '../progress_consolidation.dart';

/// Takes the progress the guest played on the device into the active
/// account, when the player accepts after signing in (RN-COM-88, D-05), and
/// gives how many games and shapes of the guest it took.
///
/// Each game and shape of the guest is consolidated with the account's by
/// [ProgressConsolidation], the same consolidation as the server's
/// (RN-COM-83, D-213): the levels are joined, the record is the higher
/// one and each level keeps the better attempt by the rule of
/// [IProgressModels]. Only the results where the guest wins are saved, and
/// saving them for an account marks them as pending, so the next sync
/// sends them and they count in the ranking from then on (RN-COM-86, 107,
/// D-209). Then the guest forgets what was imported, so it is never
/// imported twice nor into two accounts (D-226).
///
/// A section the account cannot consolidate (another shape than the
/// account's, or levels of a game without a rule of the best attempt)
/// stays with the guest, as the download does (D-224). It reads the
/// guest's progress with [IProgressRepository.all] (D-225), without
/// knowing the variants (RNF-07), and runs as one [IUnitOfWork]: if a
/// write fails, nothing is imported (D-158). It runs only with a session
/// (`SessionAspect`, D-174), and with the guest active it imports nothing
/// (RN-COM-81).
final class ImportGuestProgressUseCase implements ICommandService<(), int> {
  /// Imports the guest's progress of [_progress] into the active profile of
  /// [_profiles], comparing the levels by the rules of [_models], inside a
  /// unit of [_unitOfWork].
  ImportGuestProgressUseCase(
    this._progress,
    this._models,
    this._profiles,
    this._unitOfWork,
  );

  final IProgressRepository _progress;
  final IProgressModels _models;
  final IProfileRepository _profiles;
  final IUnitOfWork _unitOfWork;

  @override
  Future<Either<AppFailure, int>> execute(() command) async => Right(
    await _unitOfWork.run(() async {
      final account = (await _profiles.active()).id;
      if (account == ProfileId.guest) return 0;
      var imported = 0;
      final guest = await _progress.all(ProfileId.guest);
      for (final MapEntry(key: game, value: played) in guest.entries) {
        final current = await _progress.load(account, game);
        final taken = _fromGuest(current, played, _models.of(game.gameId));
        if (taken == null) continue;
        if (taken case _Better(:final results)) {
          await _progress.save(account, game, results);
        }
        await _progress.remove(ProfileId.guest, game);
        imported++;
      }
      return imported;
    }),
  );

  /// What the account takes from [guest]: the results that beat [account],
  /// nothing if none does, or `null` if the section cannot be consolidated
  /// (D-224).
  static _Taken? _fromGuest(
    VariantProgress? account,
    VariantProgress guest,
    IProgressModel<LevelAttempt>? model,
  ) {
    switch ((account, guest, model)) {
      case (null, _, _):
        return _Better(guest);
      case (final HighScoreProgress account, final HighScoreProgress guest, _):
        final best = ProgressConsolidation.bestRecord(account, guest);
        return best == account ? const _Nothing() : _Better(best);
      case (
        final LevelsProgress account,
        final LevelsProgress guest,
        final model?,
      ):
        final best = ProgressConsolidation.bestLevels(account, guest, model);
        final taken = {
          for (final MapEntry(key: levelId, value: attempt)
              in best.levels.entries)
            if (account.levels[levelId] != attempt) levelId: attempt,
        };
        return taken.isEmpty
            ? const _Nothing()
            : _Better(LevelsProgress(taken));
      case _:
        // Another shape than the account's, or levels without a rule.
        return null;
    }
  }
}

/// What the account takes from one section of the guest.
sealed class _Taken {
  const _Taken();
}

/// The account already has as much: the section is imported with nothing
/// to save.
final class _Nothing extends _Taken {
  const _Nothing();
}

/// The account takes [results] from the guest.
final class _Better extends _Taken {
  const _Better(this.results);

  final VariantProgress results;
}

/// Whether the guest has progress on the device to import, for the app to
/// ask the player after a sign-in (RN-COM-88, D-05). It needs no session.
final class HasGuestProgressUseCase implements ICommandService<(), bool> {
  /// Reads the guest's progress from [_progress] (D-225).
  HasGuestProgressUseCase(this._progress);

  final IProgressRepository _progress;

  @override
  Future<Either<AppFailure, bool>> execute(() command) async =>
      Right((await _progress.all(ProfileId.guest)).isNotEmpty);
}
