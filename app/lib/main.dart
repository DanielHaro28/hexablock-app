import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import 'adapters/presentation/avatar/avatar_cubit.dart';
import 'adapters/presentation/settings/settings_cubit.dart';
import 'adapters/presentation/sync/sync_cubit.dart';
import 'adapters/presentation/theme/theme_cubit.dart';
import 'config/dependencies.dart';
import 'config/signed_in_account.dart';
import 'frameworks/audio/audio_facade.dart';
import 'frameworks/platform/error_handlers.dart';
import 'frameworks/platform/platform_logger.dart';
import 'frameworks/ui/hexablock_app.dart';
import 'frameworks/ui/navigation/app_navigator.dart';

/// Composition root (layer 4, ARQ-03 §6).
///
/// It sends the errors outside the use cases to the log first (D-163), so
/// a failure while starting is logged too. Then it registers the
/// topologies, the variant modules and the navigator, starts the sync of
/// the progress, which sends the queue each time the network comes back
/// without making the game wait (API-08, RN-COM-86), and opens the home
/// screen (NAV-01).
Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final logger = PlatformLogger(verbose: kDebugMode);
  installErrorHandlers(logger, binding.platformDispatcher, verbose: kDebugMode);
  final getIt = GetIt.instance;
  await registerDependencies(getIt, rootBundle, logger: logger);
  // The language the player chose, before the first frame (RN-COM-110).
  final settings = getIt<SettingsCubit>();
  await settings.load();
  // The theme of the active profile, before the first frame (RN-TND-20).
  final themes = getIt<ThemeCubit>();
  await themes.load();
  final avatars = getIt<AvatarCubit>();
  await avatars.load();
  // The account that signed in before the app closed, so the settings
  // offer to sign it out (API-07, D-238).
  await getIt<SignedInAccount>().load();
  final audio = getIt<AudioFacade>();
  // Not awaited: the first screen does not wait for the sounds.
  unawaited(audio.preload(effectsOf(getIt)));
  final sync = getIt<SyncCubit>();
  unawaited(sync.start());
  runApp(
    HexaBlockApp(
      settings: settings,
      audio: audio,
      sync: sync,
      themes: themes,
      avatars: avatars,
      home: getIt<AppNavigator>().home,
    ),
  );
}
