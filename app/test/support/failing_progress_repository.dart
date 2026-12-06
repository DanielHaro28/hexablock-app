import 'package:hexa_application/hexa_application.dart';

/// Reads what [_kept] keeps and refuses to save anything.
final class FailingProgressRepository implements IProgressRepository {
  const FailingProgressRepository(this._kept);

  final IProgressRepository _kept;

  @override
  Future<VariantProgress?> load(ProfileId profile, GameKey game) =>
      _kept.load(profile, game);

  @override
  Future<void> save(
    ProfileId profile,
    GameKey game,
    VariantProgress progress,
  ) async => throw const PersistenceException();
}
