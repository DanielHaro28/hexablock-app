import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';

import 'adapters/presentation/avatar/avatar_cubit.dart';
import 'adapters/presentation/boot/boot_cubit.dart';
import 'adapters/presentation/settings/settings_cubit.dart';
import 'adapters/presentation/sync/sync_cubit.dart';
import 'adapters/presentation/theme/theme_cubit.dart';
import 'config/app_version.dart';
import 'config/dependencies.dart';
import 'config/open_app.dart';
import 'config/save_mode.dart';
import 'frameworks/audio/audio_facade.dart';
import 'frameworks/platform/error_handlers.dart';
import 'frameworks/platform/platform_logger.dart';
import 'frameworks/ui/hexablock_app.dart';
import 'frameworks/ui/navigation/app_navigator.dart';
import 'frameworks/ui/screens/boot/boot_app.dart';

/// Composition root (layer 4, ARQ-03 §6).
///
/// It sends the errors outside the use cases to the log first (D-163), so
/// a failure while starting is logged too. Then it shows the loading screen
/// while [openApp] registers the app and reads the device; if that fails,
/// the player can try again (PRG-05). Once ready, it starts the sync of the
/// progress, which sends the queue each time the network comes back without
/// making the game wait (API-08, RN-COM-86), and opens the home screen
/// (NAV-01).
Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final logger = PlatformLogger(verbose: kDebugMode);
  installErrorHandlers(logger, binding.platformDispatcher, verbose: kDebugMode);
  final boot = BootCubit<GetIt>(
    (report) => openApp(rootBundle, logger: logger, report: report),
    withoutSaving: (report) => openApp(
      rootBundle,
      logger: logger,
      report: report,
      withoutSaving: true,
    ),
    // A late attempt is closed; a failure to close it only matters to it.
    discard: (getIt) => unawaited(getIt.reset().catchError((Object _) {})),
    onTimeout: () =>
        logger.log(const LogEntry.warning('The device took too long to read')),
    onReady: (getIt) {
      // Not awaited: the first screen does not wait for the sounds.
      unawaited(getIt<AudioFacade>().preload(effectsOf(getIt)));
      unawaited(getIt<SyncCubit>().start());
    },
  );
  unawaited(boot.start());
  runApp(
    BootApp<GetIt>(
      cubit: boot,
      version: appVersion,
      ready: (context, getIt) => HexaBlockApp(
        withoutSaving: getIt<SaveMode>() == SaveMode.withoutSaving,
        settings: getIt<SettingsCubit>(),
        audio: getIt<AudioFacade>(),
        sync: getIt<SyncCubit>(),
        themes: getIt<ThemeCubit>(),
        avatars: getIt<AvatarCubit>(),
        home: getIt<AppNavigator>().home,
      ),
    ),
  );
}
