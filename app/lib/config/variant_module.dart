import 'package:flutter/widgets.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../adapters/mappers/level_family.dart';
import '../frameworks/audio/event_sounds.dart';
import '../frameworks/ui/game/how_to_play.dart';
import 'topology_entry.dart';

/// What a variant registers in the app (ARQ-02 §3.1, EXTENSIBILITY.md): it
/// knows the variant's concrete types and, given a cell shape, wires its
/// factory, the use cases of the game, the `GameCubit` and its painters.
///
/// A fifth variant registers its module in `registerDependencies` alongside
/// its configuration, home catalog entry, texts and assets; one played by
/// levels implements [LevelVariantModule] instead (D-232;
/// `docs/EXTENSIBILITY.md` §0). The engine, the use cases, the other
/// variants and the generic game UI do not change.
abstract interface class VariantModule {
  /// The `gameId` of the contract, such as `hexa-lines`.
  String get gameId;

  /// What each event of this variant sounds like (D-166).
  EventSounds get sounds;

  /// What "How to play" says about this variant (NAV-05).
  HowToPlay get howToPlay;

  /// The game screen of this variant on [entry]'s cell shape, started with
  /// [options].
  Widget open<C extends Coord>(TopologyEntry<C> entry, StartOptions options);
}

/// The module of a variant played by levels (D-232): besides its game, it
/// gives what the contract says about its levels, the rule of the best
/// attempt of a level and the validator of the levels it downloads.
///
/// `registerDependencies` builds the `LevelFamilyRegistry` (D-282), the
/// `LevelValidatorRegistry` (D-205) and the `ProgressModelRegistry`
/// (D-213) from the registered modules of this type, so a variant played
/// by levels is registered in one place. No member has a default: a module
/// that forgets one does not compile, where a missing rule used to make the
/// download of the progress drop its levels silently.
abstract interface class LevelVariantModule implements VariantModule {
  /// The prefix of the ids of its levels and whether they may be for any
  /// cell shape (RN-COM-70, 75): how `LevelMapper` reads them (D-282).
  LevelFamily get levelFamily;

  /// The best attempt of a level over the attempts the app keeps, as the
  /// variant's domain declares it (D-230): what a won level is compared
  /// with, and what the progress of the account is consolidated with.
  IProgressModel<LevelAttempt> get bestAttempt;

  /// Whether a downloaded level of this variant can be played (RN-COM-71,
  /// D-200, D-205).
  ILevelValidator get levelValidator;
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
