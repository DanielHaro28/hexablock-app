import 'package:hexa_engine/hexa_engine.dart';

import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_keys.dart';
import '../guest_import.dart';
import '../ports/profile_repository.dart';
import '../ports/progress_models.dart';
import '../ports/progress_repository.dart';
import '../ports/spend_ledger_repository.dart';
import '../ports/unit_of_work.dart';
import '../progress.dart';
import '../progress_consolidation.dart';

/// Takes the progress the guest played on the device into the active
/// account, when the player accepts after signing in (RN-COM-88, D-05), and
/// gives how many games and shapes of the guest it took and how many of
/// them changed the account ([GuestImport]).
///
/// Each game and shape of the guest is consolidated with the account's by
/// [ProgressConsolidation], the same consolidation as the server's
/// (RN-COM-83, D-213): the levels are joined, the record is the higher
/// one and each level keeps the better attempt by the rule of
/// [IProgressModels]. Saving the consolidated progress for an account
/// marks as pending only the results where the guest won, so the next
/// sync sends them and they count in the ranking from then on (RN-COM-86,
/// 107, D-209). Then the guest forgets what was imported, so it is never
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
///
/// The guest's spend entries go with its progress, in the same unit of
/// work (RN-ECO-35): they move to the account pending to send, so the
/// next sync sends them, and the account pays with the honey of the
/// progress it receives. The guest keeps no entry, so nothing is imported
/// twice.
final class ImportGuestProgressUseCase
    implements ICommandService<ImportGuestProgress, GuestImport> {
  /// Imports the guest's progress of [_progress] and its spend entries of
  /// [_spends] into the active profile of [_profiles], comparing the
  /// levels by the rules of [_models], inside a unit of [_unitOfWork].
  ImportGuestProgressUseCase(
    this._progress,
    this._models,
    this._profiles,
    this._unitOfWork,
    this._spends,
  );

  final IProgressRepository _progress;
  final IProgressModels _models;
  final IProfileRepository _profiles;
  final IUnitOfWork _unitOfWork;
  final ISpendLedgerRepository _spends;

  @override
  Future<Either<AppFailure, GuestImport>> execute(
    ImportGuestProgress command,
  ) async => Right(
    await _unitOfWork.run(() async {
      final account = (await _profiles.active()).id;
      if (account == ProfileId.guest) return GuestImport.nothing;
      var taken = 0;
      var saved = 0;
      final guest = await _progress.all(ProfileId.guest);
      for (final MapEntry(key: game, value: played) in guest.entries) {
        final current = await _progress.load(account, game);
        final best = _consolidated(current, played, _models.of(game.gameId));
        if (best == null) continue;
        // The whole consolidated progress: saving keeps as they were, and
        // not pending, the results that did not change (D-209).
        if (best != current) {
          await _progress.save(account, game, best);
          saved++;
        }
        await _progress.remove(ProfileId.guest, game);
        taken++;
      }
      await _spends.moveTo(ProfileId.guest, account);
      return GuestImport(taken: taken, saved: saved);
    }),
  );

  /// [account] and [guest] consolidated, or `null` if the section cannot
  /// be consolidated (D-224).
  static VariantProgress? _consolidated(
    VariantProgress? account,
    VariantProgress guest,
    IProgressModel<LevelAttempt>? model,
  ) => switch ((account, guest, model)) {
    // Levels of a game without a rule of the best attempt stay with the
    // guest even when the account has nothing there, as in the download.
    (_, LevelsProgress(), null) => null,
    // Nothing to compare with: the guest's is taken whole.
    (null, _, _) => guest,
    (final HighScoreProgress account, final HighScoreProgress guest, _) =>
      ProgressConsolidation.bestRecord(account, guest),
    (final LevelsProgress account, final LevelsProgress guest, final model?) =>
      ProgressConsolidation.bestLevels(account, guest, model),
    // Another shape than the account's, or levels without a rule.
    _ => null,
  };
}
