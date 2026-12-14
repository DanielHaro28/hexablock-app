import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:material_ui/material_ui.dart';

import '../../adapters/presentation/avatar/avatar_cubit.dart';
import '../../adapters/presentation/cosmetic/cosmetic_state.dart';
import '../../adapters/presentation/settings/settings_cubit.dart';
import '../../adapters/presentation/settings/settings_state.dart';
import '../../adapters/presentation/sync/sync_cubit.dart';
import '../../adapters/presentation/theme/theme_cubit.dart';
import '../audio/audio_facade.dart';
import '../audio/audio_scope.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_sizes.dart';
import '../theme/hexa_colors.dart';
import '../theme/hexa_theme.dart';
import 'board/tile_symbol_scope.dart';
import 'without_saving.dart';

/// Root widget of the app.
///
/// It sets the localized texts (es and en, RNF-50) and the theme built from
/// the design system tokens (D-148, D-152), and shows [home] as the first
/// route. Material comes from `material_ui` (D-148); the screens only use the
/// components of the design system, never Material widgets directly.
///
/// The language is the one the player chose in the [settings], and it changes
/// without restarting when they choose another (RN-COM-110). Until they
/// choose, the app follows the device: Spanish or English if the device uses
/// one of them, English otherwise.
class HexaBlockApp extends StatelessWidget {
  /// The app showing [home], in the language of [settings] if it is given,
  /// with the sound of [audio] if it is given, and the sync state of [sync].
  const HexaBlockApp({
    required this.home,
    this.settings,
    this.audio,
    this.sync,
    this.themes,
    this.avatars,
    this.language,
    this.withoutSaving = false,
    super.key,
  });

  /// The first screen.
  final Widget home;

  /// The language to use when no [settings] are given, such as while the app
  /// is opening; `null` follows the device.
  final AppLanguage? language;

  /// Whether the app plays without saving (RN-COM-114), which the screens
  /// read with [WithoutSaving].
  final bool withoutSaving;

  /// What the player chose in the settings; without it the app follows the
  /// device.
  final SettingsCubit? settings;

  /// The audio of the app; without it the app is silent.
  final AudioFacade? audio;

  /// The sync presenter of the app; without it no sync notice is shown.
  final SyncCubit? sync;

  /// The theme presenter of the app; without it the app is in «Crema».
  final ThemeCubit? themes;

  /// The avatar presenter of the app; the screens that offer avatars need
  /// it.
  final AvatarCubit? avatars;

  /// The app's texts and Material's, from `material_ui`: not the legacy
  /// ones that the generated `AppLocalizations.localizationsDelegates`
  /// lists, which only serve `package:flutter/material.dart` (D-148).
  static const localizationsDelegates = [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  @override
  Widget build(BuildContext context) =>
      WithoutSaving(active: withoutSaving, child: _root(context));

  Widget _root(BuildContext context) {
    final child = switch (audio) {
      null => _localized(context),
      final audio => AudioScope(
        audio: audio,
        settings: settings,
        child: _localized(context),
      ),
    };
    final synced = switch (sync) {
      null => child,
      final sync => BlocProvider.value(value: sync, child: child),
    };
    final themed = switch (themes) {
      null => synced,
      final themes => BlocProvider.value(value: themes, child: synced),
    };
    return switch (avatars) {
      null => themed,
      final avatars => BlocProvider.value(value: avatars, child: themed),
    };
  }

  Widget _localized(BuildContext context) {
    final cubit = settings;
    if (cubit == null) return _app(context, language);
    return BlocProvider.value(
      value: cubit,
      child: BlocBuilder<SettingsCubit, SettingsState>(
        buildWhen: (before, after) =>
            before.settings.language != after.settings.language ||
            before.settings.tileSymbolsOn != after.settings.tileSymbolsOn,
        // Above the Navigator, so every screen and whatever floats over it
        // draws the tiles the same way (RN-COM-117).
        builder: (context, state) => TileSymbolScope(
          visible: state.settings.tileSymbolsOn,
          child: _app(context, state.settings.language),
        ),
      ),
    );
  }

  Widget _app(BuildContext context, AppLanguage? chosen) {
    final cubit = themes;
    if (cubit == null) return _material(chosen, null);
    return BlocBuilder<ThemeCubit, CosmeticState>(
      bloc: cubit,
      buildWhen: (before, after) =>
          before.choice.selected?.look != after.choice.selected?.look,
      builder: (context, state) =>
          _material(chosen, state.choice.selected?.look),
    );
  }

  Widget _material(AppLanguage? chosen, String? look) => MaterialApp(
    onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
    localizationsDelegates: localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: chosen == null ? null : Locale(chosen.name),
    // The language of the device, when the player chose none (RN-COM-110):
    // only its first language counts, so a device in French with Spanish
    // second still gets English.
    localeListResolutionCallback: (locales, supported) =>
        Locale(AppLanguage.ofSystem(locales?.firstOrNull?.languageCode).name),
    theme: HexaTheme.of(look),
    scrollBehavior: const _HexaScrollBehavior(),
    debugShowCheckedModeBanner: false,
    // The Material of every screen, above the Navigator: without it Flutter
    // draws texts in its red, yellow underlined warning style. It gives the
    // theme's text style (`ink`) to the routes and what floats over them.
    builder: (context, navigator) => AnnotatedRegion<SystemUiOverlayStyle>(
      // The icons of the status bar stay readable on a dark theme.
      value: Theme.of(context).brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Material(
        color: HexaColors.of(context).bg,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final child = navigator ?? const SizedBox.shrink();
            if (constraints.maxWidth <= AppSizes.desktopShellBreakpoint) {
              return child;
            }
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppSizes.maxAppWidth,
                ),
                child: child,
              ),
            );
          },
        ),
      ),
    ),
    // A route as home: the Navigator brings the Overlay that a
    // dragged piece floats on (HL-02).
    home: home,
  );
}

/// Enables drag-to-scroll with mouse and trackpad as well as touch (WEB-01).
final class _HexaScrollBehavior extends MaterialScrollBehavior {
  const _HexaScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };
}
