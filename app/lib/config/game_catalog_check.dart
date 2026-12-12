import '../frameworks/ui/screens/home/home_game.dart';
import 'registries.dart';
import 'variant_module.dart';

/// Checks that the home cards [games] and the registered [variants] agree
/// (#373, D-232): every card has its module and every module its card, no
/// `gameId` has two cards, and a card is played by levels exactly when its
/// module is a [LevelVariantModule] with its level family, its validator
/// and its best attempt registered.
///
/// `registerDependencies` calls it once the modules are registered, so a
/// fifth variant registered in one place and forgotten in the other stops
/// the app at startup, and every test that registers the dependencies.
///
/// Throws a [StateError] that names every mismatch.
void checkGameCatalog(
  Iterable<HomeGame> games, {
  required VariantRegistry variants,
  required LevelFamilyRegistry families,
  required LevelValidatorRegistry validators,
  required ProgressModelRegistry bestAttempts,
}) {
  final problems = <String>[];
  final cards = <String>{};
  for (final game in games) {
    final id = game.gameId;
    if (!cards.add(id)) problems.add('$id has two home cards');
    if (!variants.contains(id)) {
      problems.add('$id has a home card but no module');
      continue;
    }
    final levelModule = variants[id] is LevelVariantModule;
    if (game.byLevels != levelModule) {
      problems.add(
        levelModule
            ? '$id is played by levels but its card is not'
            : '$id has a card played by levels but its module is not',
      );
    }
    if (game.byLevels &&
        (families.of(id) == null ||
            !validators.contains(id) ||
            bestAttempts.of(id) == null)) {
      problems.add('$id lacks its level family, validator or best attempt');
    }
  }
  for (final module in variants.modules) {
    if (!cards.contains(module.gameId)) {
      problems.add('${module.gameId} has a module but no home card');
    }
  }
  if (problems.isNotEmpty) {
    throw StateError(
      'home cards and variants disagree: ${problems.join('; ')}',
    );
  }
}
