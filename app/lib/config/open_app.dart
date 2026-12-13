import 'dart:async';

import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';

import '../adapters/presentation/avatar/avatar_cubit.dart';
import '../adapters/presentation/boot/boot_cubit.dart';
import '../adapters/presentation/settings/settings_cubit.dart';
import '../adapters/presentation/theme/theme_cubit.dart';
import 'dependencies.dart';
import 'signed_in_account.dart';

/// Registers the dependencies of the app in [getIt], reading from [bundle].
typedef AppRegistration = Future<void> Function(
  GetIt getIt,
  AssetBundle bundle,
);

/// One attempt to open the app (PRG-05): registers its dependencies, reads
/// the data of the device and loads what the first screen shows, saying how
/// far it is to [report].
///
/// It gives a container of its own, so trying again starts from nothing. If
/// anything cannot be read, it closes what it opened and throws.
Future<GetIt> openApp(
  AssetBundle bundle, {
  required ILogger logger,
  required BootReport report,
  AppRegistration? register,
  bool withoutSaving = false,
}) async {
  final getIt = GetIt.asNewInstance();
  try {
    await (register?.call(getIt, bundle) ??
        registerDependencies(
          getIt,
          bundle,
          logger: logger,
          withoutSaving: withoutSaving,
        ));
    report(0.4);
    final read = getIt<AspectChain>().wrap(
      ReadDeviceDataUseCase(
        getIt<ISettingsRepository>(),
        getIt<IProfileRepository>(),
        getIt<IProgressRepository>(),
        getIt<ISavedGameIndex>(),
        getIt<IThemeRepository>(),
      ),
      name: 'ReadDeviceData',
    );
    final settings = switch (await read.execute(())) {
      Right(:final value) => value,
      Left() => throw const PersistenceException(),
    };
    report(0.6, settings.language);
    // The language, the theme and the avatar the player chose, before the
    // first screen (RN-COM-110, RN-TND-20), and the account that signed in,
    // so the settings offer to sign it out (API-07, D-238).
    await getIt<SettingsCubit>().load();
    report(0.7);
    await getIt<ThemeCubit>().load();
    report(0.8);
    await getIt<AvatarCubit>().load();
    report(0.9);
    await getIt<SignedInAccount>().load();
    report(1);
    return getIt;
  } catch (error, stackTrace) {
    logger.log(
      LogEntry(
        LogLevel.warning,
        'The app could not open',
        {'errorType': '${error.runtimeType}'},
        error,
        stackTrace,
      ),
    );
    // Not awaited: closing a database that did not open must not delay the
    // read error.
    unawaited(getIt.reset().catchError((Object _) {}));
    rethrow;
  }
}
