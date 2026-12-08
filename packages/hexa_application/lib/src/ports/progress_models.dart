import 'package:hexa_engine/hexa_engine.dart';

import '../progress.dart';

/// The rule of the best attempt of each game played by levels (D-213): what
/// the consolidation of a downloaded or imported progress compares its
/// levels with (RN-COM-83).
///
/// The use cases do not know the variants (RNF-07): the composition root
/// fills it with the rule of each variant, as it does with its level
/// validator (D-205).
abstract interface class IProgressModels {
  /// The rule of the best attempt of [gameId], or `null` if the app does
  /// not play that game by levels.
  IProgressModel<LevelAttempt>? of(String gameId);
}
