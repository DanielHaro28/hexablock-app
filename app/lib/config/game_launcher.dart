import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import '../adapters/presentation/settings/active_cell_shape.dart';
import '../adapters/presentation/wallet/wallet_cubit.dart';
import 'registries.dart';
import 'variant_module.dart';

/// Draws the seed of a new game when the player gives none (RN-COM-45).
typedef SeedSource = int Function();

/// The cell shape of a new game while the player never chose one: hexagons
/// (RN-TOP-30).
const defaultTopology = 'hex';

/// The screen of a new game of [gameId] on the [ActiveCellShape], with
/// what `registerDependencies` registered in [getIt], on the level [levelId]
/// for a game played by levels. With [resume] it is the saved game instead,
/// which keeps the shape it was started with (RN-TOP-31).
///
/// The home screen opens it from the card of a game without levels or with
/// a saved game (NAV-01, DIS-11), through `pageFor`; the level selection
/// opens it with the level the player chose (HS-01).
Widget openGame(
  GetIt getIt,
  String gameId, {
  String? levelId,
  bool resume = false,
  String? topologyId,
}) {
  final entry =
      getIt<TopologyRegistry>()[topologyId ?? getIt<ActiveCellShape>().id];
  final module = getIt<VariantRegistry>()[gameId];
  final options = resume
      ? const ContinueSaved()
      : StartNew(NewGameOptions(seed: getIt<SeedSource>()(), levelId: levelId));
  final game = entry.accept(OpenGame(module, options));
  // The power bar of the game reads the wallet of the app (RN-ECO-40).
  return BlocProvider.value(value: getIt<WalletCubit>(), child: game);
}
