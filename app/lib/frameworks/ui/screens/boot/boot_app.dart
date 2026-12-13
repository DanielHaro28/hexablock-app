import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../adapters/presentation/boot/boot_cubit.dart';
import '../../../../adapters/presentation/boot/boot_state.dart';
import '../../components/hexa_entrance.dart';
import '../../components/hexa_fade_swap.dart';
import '../../hexablock_app.dart';
import 'boot_screen.dart';

/// The root widget while the app opens (PRG-05): the loading screen or the
/// read error of [cubit] until it is ready, and then the app that [ready]
/// builds.
class BootApp<T extends Object> extends StatelessWidget {
  /// Shows [cubit] and then [ready].
  const BootApp({
    required this.cubit,
    required this.version,
    required this.ready,
    super.key,
  });

  /// The presenter of the start of the app.
  final BootCubit<T> cubit;

  /// The version of the app that the loading screen shows.
  final String version;

  /// The app, once it can open.
  final Widget Function(BuildContext context, T value) ready;

  @override
  Widget build(BuildContext context) => BlocBuilder<BootCubit<T>, BootState<T>>(
    bloc: cubit,
    // The screen under [HexaBlockApp] listens for itself; only the language
    // and the end of the start change what is above it.
    buildWhen: (before, after) =>
        before is BootReady<T> ||
        after is BootReady<T> ||
        before.language != after.language,
    // The loading screen fades out over the app, which is already there.
    builder: (context, state) => HexaFadeSwap(
      duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
          ? HexaEntrance.reducedDuration
          : const Duration(milliseconds: 200),
      fadesIn: false,
      child: switch (state) {
        BootReady(:final value) => KeyedSubtree(
          key: const ValueKey('boot-ready'),
          child: ready(context, value),
        ),
        _ => HexaBlockApp(
          key: const ValueKey('boot-opening'),
          language: state.language,
          home: BootScreen<T>(cubit: cubit, version: version),
        ),
      },
    ),
  );
}
