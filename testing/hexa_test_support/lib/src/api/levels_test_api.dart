import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../application/either_values.dart';
import '../application/fake_level_repository.dart';
import '../application/fake_profile_repository.dart';
import '../application/fake_progress_repository.dart';
import '../mothers/level_mother.dart';
import '../mothers/progress_mother.dart';

/// The level selection as a test sees it (D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets the bundled and downloaded
/// levels and what each profile completed, and returns this API so the
/// calls chain; `when…` loads the list; `then…` checks the levels, their
/// order and where each one stands. This class builds the use case and its
/// doubles (D-56), so a constructor that changes is fixed here and in no
/// test (Martin, cap. 28, p. 252).
///
/// Everything happens in one game and cell shape, and the guest is the
/// active profile.
final class LevelsTestApi {
  static const _game = GameKey(LevelMother.gameId, LevelMother.topology);
  static const _otherProfile = ProfileId('someone');

  List<LevelDefinition> _bundled = const [];
  List<LevelDefinition> _downloaded = const [];
  final _saved = <(ProfileId, GameKey), VariantProgress>{};

  List<LevelSummary>? _loaded;

  /// The app bundles [levels].
  LevelsTestApi givenTheBundledLevels(List<LevelDefinition> levels) {
    _bundled = levels;
    return this;
  }

  /// The device downloaded [levels] before (LVL-01).
  LevelsTestApi givenTheDownloadedLevels(List<LevelDefinition> levels) {
    _downloaded = levels;
    return this;
  }

  /// The active profile completed the levels [ids].
  LevelsTestApi givenTheActiveProfileCompleted(Set<String> ids) =>
      _givenCompleted(ProfileId.guest, ids);

  /// The active profile completed each level of [stars] with that many
  /// stars as its best attempt (RN-HF-71).
  LevelsTestApi givenTheActiveProfileWonStars(Map<String, int> stars) {
    _saved[(ProfileId.guest, _game)] = ProgressMother.levels({
      for (final MapEntry(:key, :value) in stars.entries)
        key: ProgressMother.attempt(stars: value),
    });
    return this;
  }

  /// Another profile of the device completed the levels [ids].
  LevelsTestApi givenAnotherProfileCompleted(Set<String> ids) =>
      _givenCompleted(_otherProfile, ids);

  LevelsTestApi _givenCompleted(ProfileId profile, Set<String> ids) {
    _saved[(profile, _game)] = ProgressMother.levels({
      for (final id in ids) id: ProgressMother.attempt(),
    });
    return this;
  }

  /// The level selection loads its list (RF-02).
  Future<void> whenTheLevelsAreLoaded() async {
    final loadLevels = LoadLevelsUseCase(
      FakeLevelRepository(bundled: _bundled, downloaded: _downloaded),
      FakeProgressRepository(_saved),
      FakeProfileRepository(),
    );
    _loaded = await loadLevels.execute(_game).right;
  }

  /// The list has the levels [ids], in this order (RN-COM-72).
  void thenTheLevelsAre(List<String> ids) {
    expect([for (final summary in _list) summary.level.id], ids);
  }

  /// The level [id] in the list is at [version] (RN-COM-72).
  void thenTheVersionOf(String id, int version) {
    expect(_summaryOf(id).level.version, version);
  }

  /// The level [id] stands as [status] (RN-HS-72).
  void thenTheStatusOf(String id, LevelStatus status) {
    expect(_summaryOf(id).status, status);
  }

  /// The level [opener] opens the level [id], or none does if it is `null`
  /// (RN-COM-73).
  void thenTheLevelIsOpenedBy(String id, String? opener) {
    expect(_summaryOf(id).unlockedBy?.id, opener);
  }

  /// The active profile has not completed the level [id] (RN-HS-72).
  void thenTheLevelIsNotCompleted(String id) {
    expect(_summaryOf(id).status, isNot(LevelStatus.completed));
  }

  /// The level [id] shows [stars] stars, or none at all if it is `null`
  /// (RN-HF-72).
  void thenTheStarsOf(String id, int? stars) {
    expect(_summaryOf(id).stars, stars);
  }

  List<LevelSummary> get _list =>
      _loaded ?? (throw StateError('the levels were not loaded'));

  LevelSummary _summaryOf(String id) => _list.firstWhere(
    (summary) => summary.level.id == id,
    orElse: () => fail('level $id is not in the list'),
  );
}
