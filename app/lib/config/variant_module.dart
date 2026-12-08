import 'package:flutter/widgets.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../frameworks/audio/event_sounds.dart';
import 'topology_entry.dart';

/// What a variant registers in the app (ARQ-02 §3.1, EXTENSIBILITY.md): it
/// knows the variant's concrete types and, given a cell shape, wires its
/// factory, the use cases of the game, the `GameCubit` and its painters.
///
/// A fifth variant registers its module in `registerDependencies` alongside
/// its configuration, home catalog entry, texts and assets and, if it is
/// played by levels, its level validator in the `LevelValidatorRegistry`
/// (D-205; `docs/EXTENSIBILITY.md` §0); the engine, the use cases, the other
/// variants and the generic game UI do not change.
abstract interface class VariantModule {
  /// The `gameId` of the contract, such as `hexa-lines`.
  String get gameId;

  /// What each event of this variant sounds like (D-166).
  EventSounds get sounds;

  /// The game screen of this variant on [entry]'s cell shape, started with
  /// [options].
  Widget open<C extends Coord>(TopologyEntry<C> entry, StartOptions options);
}

/// Opens [module]'s game on the visited topology (ARQ-02 §3.1).
final class OpenGame implements TopologyEntryVisitor<Widget> {
  /// Opens [module] with [options].
  const OpenGame(this.module, this.options);

  /// The variant to open.
  final VariantModule module;

  /// How the game starts.
  final StartOptions options;

  @override
  Widget visit<C extends Coord>(TopologyEntry<C> entry) =>
      module.open<C>(entry, options);
}
