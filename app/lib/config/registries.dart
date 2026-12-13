import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../adapters/mappers/level_family.dart';
import 'topology_entry.dart';
import 'variant_module.dart';

/// The cell shapes the app offers, by topology id (D-29).
///
/// [add] is generic, so Dart takes `C` from the entry itself: an entry can
/// never be kept as a `TopologyEntry<Coord>` by mistake, which would open
/// the game with `C = Coord` and fail at run time (ARQ-02, covariance).
final class TopologyRegistry {
  final Map<String, TopologyEntry<Coord>> _entries = {};

  /// Registers [entry] under its topology's id.
  ///
  /// Throws a [StateError] if that id is already registered.
  void add<C extends Coord>(TopologyEntry<C> entry) {
    final id = entry.topology.id;
    if (_entries.containsKey(id)) {
      throw StateError('topology $id is already registered');
    }
    _entries[id] = entry;
  }

  /// The entry of the topology [id].
  ///
  /// Throws a [StateError] if it is not registered.
  TopologyEntry<Coord> operator [](String id) =>
      _entries[id] ?? (throw StateError('no topology registered as $id'));

  /// The ids of the registered topologies, in registration order.
  Iterable<String> get ids => _entries.keys;

  /// Whether the topology [id] is registered.
  bool contains(String id) => _entries.containsKey(id);
}

/// The variants the app offers, by `gameId`.
final class VariantRegistry {
  final Map<String, VariantModule> _modules = {};

  /// Registers [module] under its `gameId`.
  ///
  /// Throws a [StateError] if that `gameId` is already registered.
  void add(VariantModule module) {
    final id = module.gameId;
    if (_modules.containsKey(id)) {
      throw StateError('variant $id is already registered');
    }
    _modules[id] = module;
  }

  /// The module of [gameId].
  ///
  /// Throws a [StateError] if it is not registered.
  VariantModule operator [](String gameId) =>
      _modules[gameId] ??
      (throw StateError('no variant registered as $gameId'));

  /// The registered modules, in registration order.
  Iterable<VariantModule> get modules => _modules.values;

  /// Whether [gameId] has a registered module.
  bool contains(String gameId) => _modules.containsKey(gameId);
}

/// The level validators of the variants played by levels, by `gameId`
/// (D-205): the [ILevelValidator] that `DownloadLevelsUseCase` gets.
///
/// It hands each level to the validator of the game it is downloaded for,
/// so the use case knows no variant (RNF-07). A variant played by levels
/// gives its own validator from its `LevelVariantModule` (D-232); a level
/// of a game with none is not valid, since the app could not play it
/// (RN-COM-71).
final class LevelValidatorRegistry implements ILevelValidator {
  final Map<String, ILevelValidator> _validators = {};

  /// Registers [validator] for the levels of [gameId].
  ///
  /// Throws a [StateError] if [gameId] already has one.
  void add(String gameId, ILevelValidator validator) {
    if (_validators.containsKey(gameId)) {
      throw StateError('variant $gameId already has a level validator');
    }
    _validators[gameId] = validator;
  }

  @override
  bool accepts(LevelDefinition level, GameKey game) =>
      _validators[game.gameId]?.accepts(level, game) ?? false;

  /// Whether [gameId] has a validator.
  bool contains(String gameId) => _validators.containsKey(gameId);
}

/// What the contract says about the levels of each variant played by
/// levels, by `gameId` (D-282): [of] is the [LevelFamilyOf] the one
/// `LevelMapper` of the app reads every level with, bundled, kept or
/// downloaded.
///
/// `registerDependencies` builds it before the levels, fills it from the
/// registered `LevelVariantModule`s, as the validators (D-205), so a
/// variant played by levels is registered in one place (D-232), and then
/// [seal]s it. Reading it before, or adding to it after, is a mistake of
/// the wiring and throws a [StateError], so no level is ever read with the
/// families of only some games.
final class LevelFamilyRegistry {
  final Map<String, LevelFamily> _families = {};
  bool _sealed = false;

  static final _prefix = RegExp(r'^[a-z]+$');

  /// Registers [family] for the levels of [gameId].
  ///
  /// Throws an [ArgumentError] if its prefix is not lowercase letters, as
  /// `levelId` writes it, and a [StateError] if [gameId] already has one,
  /// another game has its prefix (two games would read each other's ids)
  /// or the registry is sealed.
  void add(String gameId, LevelFamily family) {
    if (_sealed) throw StateError('the level families are sealed');
    if (!_prefix.hasMatch(family.idPrefix)) {
      throw ArgumentError.value(family.idPrefix, 'idPrefix');
    }
    if (_families.containsKey(gameId)) {
      throw StateError('variant $gameId already has a level family');
    }
    if (_families.values.any((other) => other.idPrefix == family.idPrefix)) {
      throw StateError('level prefix ${family.idPrefix} is already taken');
    }
    _families[gameId] = family;
  }

  /// Every game played by levels registered its family: from now on it
  /// can be read and nothing more can be added.
  void seal() => _sealed = true;

  /// The family of the levels of [gameId], or `null` if it is not a game
  /// played by levels.
  ///
  /// Throws a [StateError] if the registry is not sealed yet.
  LevelFamily? of(String gameId) => _sealed
      ? _families[gameId]
      : throw StateError('level families read before every module registered');
}

/// The rule of the best attempt of each variant played by levels, by
/// `gameId` (D-213): the [IProgressModels] that `PullProgressUseCase`
/// consolidates the downloaded levels with.
///
/// It gives each game the rule its variant declares in `hexa_variants`, so
/// the use case knows no variant (RNF-07). A variant played by levels
/// gives its rule from its `LevelVariantModule`, with its level validator
/// (D-205, D-232); a game without one is not played by levels, and its
/// levels are not consolidated (D-224).
final class ProgressModelRegistry implements IProgressModels {
  final Map<String, IProgressModel<LevelAttempt>> _models = {};

  /// Registers [model] as the rule of the best attempt of [gameId].
  ///
  /// Throws a [StateError] if [gameId] already has one.
  void add(String gameId, IProgressModel<LevelAttempt> model) {
    if (_models.containsKey(gameId)) {
      throw StateError(
        'variant $gameId already has a rule of the best attempt',
      );
    }
    _models[gameId] = model;
  }

  @override
  IProgressModel<LevelAttempt>? of(String gameId) => _models[gameId];
}
