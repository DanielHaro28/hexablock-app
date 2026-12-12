import 'package:flutter/widgets.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/mappers/level_family.dart';
import 'package:hexablock_app/config/topology_entry.dart';
import 'package:hexablock_app/config/variant_module.dart';
import 'package:hexablock_app/frameworks/audio/event_sounds.dart';
import 'package:hexablock_app/frameworks/ui/game/how_to_play.dart';

/// A variant the app does not have, for the tests of its registration
/// (D-56, #373): its game screen is an empty box keyed by its `gameId`, so
/// a test sees which module opened.
final class FakeVariantModule implements VariantModule {
  /// The module of [gameId].
  const FakeVariantModule(this.gameId);

  @override
  final String gameId;

  @override
  EventSounds get sounds => const CommonEventSounds();

  @override
  HowToPlay get howToPlay =>
      HowToPlay(rules: (_) => gameId, win: (_) => gameId, lose: (_) => gameId);

  @override
  Widget open<C extends Coord>(TopologyEntry<C> entry, StartOptions options) =>
      SizedBox(key: ValueKey(gameId));
}

/// [FakeVariantModule] played by levels: its levels are `<idPrefix>-…`, it
/// accepts every downloaded level and its best attempt has the fewest
/// moves.
final class FakeLevelVariantModule extends FakeVariantModule
    implements LevelVariantModule {
  /// The module of [gameId], whose level ids start with [idPrefix].
  const FakeLevelVariantModule(super.gameId, this.idPrefix);

  /// The first part of the id of each of its levels.
  final String idPrefix;

  @override
  LevelFamily get levelFamily => LevelFamily(idPrefix, anyTopology: true);

  @override
  ILevelValidator get levelValidator => const FakeLevelValidator();

  @override
  IProgressModel<LevelAttempt> get bestAttempt => ProgressMother.fewestMoves;
}
