import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../adapters/presentation/account/sign_out_cubit.dart';
import '../../../../adapters/presentation/account/sign_out_state.dart';
import '../../../../adapters/presentation/avatar/avatar_cubit.dart';
import '../../../../adapters/presentation/cosmetic/cosmetic_state.dart';
import '../../../../adapters/presentation/settings/settings_cubit.dart';
import '../../../../adapters/presentation/settings/settings_state.dart';
import '../../../../adapters/presentation/theme/theme_cubit.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/avatar_drawings.dart';
import '../../../theme/hexa_colors.dart';
import '../../../theme/hexa_metrics.dart';
import '../../../theme/hexa_radii.dart';
import '../../../theme/hexa_shadows.dart';
import '../../../theme/hexa_typography.dart';
import '../../components/cell_shape_name.dart';
import '../../components/failure_text.dart';
import '../../components/hexa_choice_chips.dart';
import '../../components/hexa_icon.dart';
import '../../components/hexa_quiet_link.dart';
import '../../components/hexa_tappable.dart';
import '../../components/hexa_top_bar.dart';
import 'settings_keys.dart';

/// The settings (NAV-02, NAV-03), as the prototype `Ajustes` draws them.
///
/// It works for the audio and the language. The two switches turn the sound
/// effects and the music on or off separately (RN-COM-111). The chips show
/// the language the app speaks and choosing one asks the [SettingsCubit],
/// which the app root listens to, so every text changes at once
/// (RN-COM-110). «Accesibilidad» shows or hides the symbols on the tiles
/// (RN-COM-117). The account section invites the guest to sign in, and under
/// it to create an account (NAV-06, D-284); with an account signed in, it
/// shows «Sesión iniciada como» with its display name instead, and no longer offers to sign in, since another account signs in
/// only after this one signs out (API-02, D-237). Next to it, «Cerrar
/// sesión» asks the [SignOutCubit] above the screen; once it worked the
/// guest plays again and [signedInAs] comes back `null` (API-07,
/// RN-COM-89); if it did not, the failure shows under it.
///
/// With more than one of [shapes], a section lets the player choose the cell
/// shape, locked while a game is in progress (RN-TOP-30, 31); with only one
/// it stays out (DIS-07). So do «Reduce motion» and the music volume: no rule
/// asks for them.
class SettingsScreen extends StatelessWidget {
  /// The settings screen; [onBack] leaves it and [version] is the version of
  /// the app that the footer shows. With [signedInAs], a [SignOutCubit] must
  /// be above it.
  const SettingsScreen({
    required this.onBack,
    required this.version,
    this.onSignIn,
    this.onCreateAccount,
    this.signedInAs,
    this.shapes = const [],
    this.themesOn = false,
    this.avatarsOn = false,
    super.key,
  });

  /// Leaves the screen.
  final VoidCallback onBack;

  /// The version of the app, as the footer shows it.
  final String version;

  /// Opens the account screen to sign in (API-02); `null` disables the
  /// button.
  final VoidCallback? onSignIn;

  /// Opens the account screen to create an account (API-01); `null` disables
  /// the link.
  final VoidCallback? onCreateAccount;

  /// The display name of the account signed in, or `null` for the guest.
  final String? signedInAs;

  /// The topology ids of the cell shapes the app offers, the default one
  /// first.
  final List<String> shapes;

  /// Whether the player can choose the theme (RN-TND-20); with it, a
  /// [ThemeCubit] must be above the screen.
  final bool themesOn;

  /// Whether the player can choose the avatar (RN-TND-21); with it, an
  /// [AvatarCubit] must be above the screen.
  final bool avatarsOn;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = HexaColors.of(context);
    return ColoredBox(
      color: colors.bg,
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HexaTopBar(
                key: SettingsKeys.topBar,
                title: texts.settingsTitle,
                leading: HexaTopBarAction(
                  icon: HexaIconName.back,
                  label: texts.navigationBack,
                  onPressed: onBack,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  HexaSpacing.s16,
                  0,
                  HexaSpacing.s16,
                  HexaSpacing.s24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Section(
                      title: texts.settingsSoundSection,
                      children: const [_SoundSwitches()],
                    ),
                    const SizedBox(height: HexaSpacing.s16),
                    _Section(
                      title: texts.settingsLanguageSection,
                      children: const [_LanguageChips()],
                    ),
                    const SizedBox(height: HexaSpacing.s16),
                    _Section(
                      title: texts.settingsAccessibilitySection,
                      children: const [_TileSymbolChips()],
                    ),
                    if (themesOn) ...[
                      const SizedBox(height: HexaSpacing.s16),
                      _Section(
                        key: SettingsKeys.theme,
                        title: texts.settingsThemeSection,
                        children: const [_ThemeChips()],
                      ),
                    ],
                    if (shapes.length > 1) ...[
                      const SizedBox(height: HexaSpacing.s16),
                      _Section(
                        title: texts.settingsCellShapeSection,
                        children: [_CellShapeChips(shapes: shapes)],
                      ),
                    ],
                    const SizedBox(height: HexaSpacing.s16),
                    _Section(
                      key: SettingsKeys.account,
                      title: texts.settingsAccountSection,
                      children: [
                        if (signedInAs case final name?)
                          _Account(
                            text: texts.settingsSignedInAs(name),
                            name: name,
                          )
                        else ...[
                          Text(
                            texts.settingsAccountGuest,
                            style: HexaTypography.body,
                          ),
                          const SizedBox(height: HexaSpacing.s16),
                          _SignInButton(
                            label: texts.settingsSignIn,
                            onTap: onSignIn,
                          ),
                          const SizedBox(height: HexaSpacing.s8),
                          Center(
                            child: HexaQuietLink(
                              key: SettingsKeys.createAccount,
                              text: texts.settingsCreateAccount,
                              onTap: onCreateAccount,
                            ),
                          ),
                        ],
                        if (avatarsOn) ...const [
                          SizedBox(height: HexaSpacing.s16),
                          _AvatarChips(),
                        ],
                      ],
                    ),
                    const SizedBox(height: HexaSpacing.s16),
                    Text(
                      texts.settingsVersion(version),
                      key: SettingsKeys.version,
                      textAlign: TextAlign.center,
                      style: HexaTypography.note.copyWith(
                        color: colors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A card with a heading: «SONIDO», «IDIOMA», «CUENTA».
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children, super.key});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(HexaRadii.of(context).card),
        boxShadow: HexaShadows.of(context).soft,
      ),
      child: Padding(
        padding: const EdgeInsets.all(HexaSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: HexaTypography.label.copyWith(color: colors.inkSoft),
              ),
            ),
            const SizedBox(height: HexaSpacing.s8),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// The language chips: they show the language the app speaks now and ask
/// the cubit for the one the player taps (RN-COM-110).
class _LanguageChips extends StatelessWidget {
  const _LanguageChips();

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final spoken =
        AppLanguage.fromCode(Localizations.localeOf(context).languageCode) ??
        AppLanguage.en;
    return BlocBuilder<SettingsCubit, SettingsState>(
      buildWhen: (before, after) =>
          before.failure != after.failure ||
          before.failedChange != after.failedChange,
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HexaChoiceChips<AppLanguage>(
            key: SettingsKeys.languageChips,
            label: texts.settingsLanguageSection,
            options: [
              HexaChoice(value: AppLanguage.es, label: texts.languageNameEs),
              HexaChoice(value: AppLanguage.en, label: texts.languageNameEn),
            ],
            value: spoken,
            onChange: context.read<SettingsCubit>().chooseLanguage,
          ),
          if (state.failedChange is LanguageChange) const _SaveFailure(),
        ],
      ),
    );
  }
}

/// «Símbolos en las fichas»: whether each tile color also shows its symbol
/// (RN-COM-117, RNF-51).
class _TileSymbolChips extends StatelessWidget {
  const _TileSymbolChips();

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(texts.settingsTileSymbols, style: HexaTypography.body),
          const SizedBox(height: HexaSpacing.s8),
          HexaChoiceChips<bool>(
            key: SettingsKeys.tileSymbolChips,
            label: texts.settingsTileSymbols,
            options: [
              HexaChoice(value: true, label: texts.settingsShow),
              HexaChoice(value: false, label: texts.settingsHide),
            ],
            value: state.settings.tileSymbolsOn,
            onChange: (on) =>
                context.read<SettingsCubit>().chooseTileSymbols(on: on),
          ),
          if (state.failedChange is TileSymbolsChange) const _SaveFailure(),
        ],
      ),
    );
  }
}

/// The theme chips: the default theme, which is always there, and the ones
/// in the inventory (RN-TND-20).
class _ThemeChips extends StatelessWidget {
  const _ThemeChips();

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    return BlocBuilder<ThemeCubit, CosmeticState>(
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HexaChoiceChips<String>(
            key: SettingsKeys.themeChips,
            label: texts.settingsThemeSection,
            options: [
              HexaChoice(value: '', label: texts.themeDefaultName),
              for (final item in state.choice.owned)
                HexaChoice(
                  value: item.id,
                  label: item.name[language] ?? item.name['en'] ?? item.id,
                ),
            ],
            value: state.choice.selected?.id ?? '',
            onChange: (id) =>
                context.read<ThemeCubit>().choose(id.isEmpty ? null : id),
          ),
          if (state.failed) const _SaveFailure(),
        ],
      ),
    );
  }
}

/// The avatar of the profile (RN-TND-21): its drawing, and the chips with
/// the ones in the inventory and no avatar.
class _AvatarChips extends StatelessWidget {
  const _AvatarChips();

  static const _drawing = 72.0;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    return BlocBuilder<AvatarCubit, CosmeticState>(
      builder: (context, state) {
        final selected = state.choice.selected;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(texts.settingsAvatarSection, style: HexaTypography.bodyStrong),
            const SizedBox(height: HexaSpacing.s8),
            if (selected != null &&
                avatarAssets.containsKey(selected.look)) ...[
              Center(
                child: SvgPicture.asset(
                  avatarAssets[selected.look]!,
                  key: SettingsKeys.avatar,
                  width: _drawing,
                  height: _drawing,
                  semanticsLabel:
                      selected.name[language] ?? selected.name['en'],
                ),
              ),
              const SizedBox(height: HexaSpacing.s8),
            ],
            HexaChoiceChips<String>(
              key: SettingsKeys.avatarChips,
              label: texts.settingsAvatarSection,
              options: [
                HexaChoice(value: '', label: texts.avatarNone),
                for (final item in state.choice.owned)
                  HexaChoice(
                    value: item.id,
                    label: item.name[language] ?? item.name['en'] ?? item.id,
                  ),
              ],
              value: selected?.id ?? '',
              onChange: (id) =>
                  context.read<AvatarCubit>().choose(id.isEmpty ? null : id),
            ),
            if (state.failed) const _SaveFailure(),
          ],
        );
      },
    );
  }
}

/// The cell shape chips (RN-TOP-30): locked, with the reason, while a game
/// is in progress (RN-TOP-31). Until the shape is read they cannot be
/// tapped.
class _CellShapeChips extends StatelessWidget {
  const _CellShapeChips({required this.shapes});

  final List<String> shapes;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        final choice = state.cellShape;
        final chosen = choice?.id;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HexaChoiceChips<String>(
              key: SettingsKeys.cellShapeChips,
              label: texts.settingsCellShapeSection,
              options: [
                for (final id in shapes)
                  HexaChoice(value: id, label: cellShapeName(texts, id)),
              ],
              value: chosen != null && shapes.contains(chosen)
                  ? chosen
                  : shapes.first,
              locked: choice?.locked ?? true,
              lockedNote: (choice?.locked ?? false)
                  ? texts.settingsCellShapeLocked
                  : null,
              onChange: context.read<SettingsCubit>().chooseCellShape,
            ),
            if (state.failedChange is CellShapeChange) const _SaveFailure(),
          ],
        );
      },
    );
  }
}

/// The switches of the sound effects and the music: each one shows what the
/// settings say and asks the [SettingsCubit] for the opposite (RN-COM-111).
class _SoundSwitches extends StatelessWidget {
  const _SoundSwitches();

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        final cubit = context.read<SettingsCubit>();
        final settings = state.settings;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SwitchRow(
              key: SettingsKeys.soundEffects,
              label: texts.settingsSoundEffects,
              on: settings.soundEffectsOn,
              onTap: cubit.toggleSoundEffects,
            ),
            ColoredBox(
              color: HexaColors.of(context).track,
              child: const SizedBox(height: _dividerHeight),
            ),
            _SwitchRow(
              key: SettingsKeys.music,
              label: texts.settingsMusic,
              on: settings.musicOn,
              onTap: cubit.toggleMusic,
            ),
            if (_isAboutSound(state.failedChange)) const _SaveFailure(),
          ],
        );
      },
    );
  }
}

/// The height of the line between the two switches.
const _dividerHeight = 1.0;

/// Whether [change] is made with one of the sound switches. The `switch` is
/// exhaustive, so a new change has to say where its failure shows.
bool _isAboutSound(SettingsChange? change) => switch (change) {
  SoundEffectsChange() || MusicChange() => true,
  LanguageChange() || TileSymbolsChange() || CellShapeChange() || null => false,
};

/// The note that a change could not be kept, under its control; a screen
/// reader announces it.
class _SaveFailure extends StatelessWidget {
  const _SaveFailure();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: HexaSpacing.s8),
    child: Semantics(
      liveRegion: true,
      child: Text(
        AppLocalizations.of(context).settingsSaveFailed,
        key: SettingsKeys.saveFailed,
        style: HexaTypography.noteStrong,
      ),
    ),
  );
}

/// A label and its switch, as the prototype `Ajustes` draws them: the whole
/// row is the control. On, the track is `mint` and the knob shows a check;
/// off, the knob moves back and shows a muted speaker, so the state does not
/// depend on the color alone.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.on,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool on;
  final VoidCallback onTap;

  static const _trackWidth = 64.0;
  static const _trackHeight = 36.0;
  static const _trackBorder = 1.5;
  static const _knob = 28.0;
  static const _knobIcon = 16.0;
  static const _minHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    final pill = BorderRadius.circular(HexaRadii.of(context).pill);
    // One node for the screen reader: the state and the label from here, the
    // tap and the keyboard focus from the control itself.
    return MergeSemantics(
      child: Semantics(
        toggled: on,
        label: label,
        child: HexaTappable(
          onTap: onTap,
          elevated: false,
          borderRadius: BorderRadius.circular(HexaRadii.of(context).card),
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _minHeight),
              child: Row(
                children: [
                  Expanded(child: Text(label, style: HexaTypography.body)),
                  const SizedBox(width: HexaSpacing.s16),
                  Container(
                    width: _trackWidth,
                    height: _trackHeight,
                    padding: const EdgeInsets.all(
                      (_trackHeight - _knob) / 2 - _trackBorder,
                    ),
                    alignment: on
                        ? AlignmentDirectional.centerEnd
                        : AlignmentDirectional.centerStart,
                    decoration: BoxDecoration(
                      color: on ? colors.mint : colors.cellEmpty,
                      borderRadius: pill,
                      border: Border.all(
                        color: colors.tileStroke,
                        width: _trackBorder,
                      ),
                    ),
                    child: SizedBox.square(
                      dimension: _knob,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          shape: BoxShape.circle,
                          boxShadow: HexaShadows.of(context).soft,
                        ),
                        child: Center(
                          child: HexaIcon(
                            on ? HexaIconName.check : HexaIconName.soundOff,
                            size: _knobIcon,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The account signed in, as `ajustes.png` draws it: «Sesión iniciada como
/// **Ana**» and, at the end of the row, the «Cerrar sesión» link, with the
/// failure of the last sign-out under them (API-07). The text goes down a
/// line before the link is squeezed.
class _Account extends StatelessWidget {
  const _Account({required this.text, required this.name});

  final String text;
  final String name;

  @override
  Widget build(BuildContext context) => BlocBuilder<SignOutCubit, SignOutState>(
    builder: (context, state) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _SignedInAs(text: text, name: name),
            ),
            const SizedBox(width: HexaSpacing.s8),
            // Disabled while it signs out, so the player sees the tap.
            _SignOutLink(
              onTap: state.signingOut
                  ? null
                  : context.read<SignOutCubit>().signOut,
            ),
          ],
        ),
        if (state.failure case final failure?)
          Padding(
            padding: const EdgeInsets.only(top: HexaSpacing.s8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                failureText(AppLocalizations.of(context), failure),
                key: SettingsKeys.signOutFailed,
                style: HexaTypography.noteStrong,
              ),
            ),
          ),
      ],
    ),
  );
}

/// «Cerrar sesión»: an underlined `body-strong` link with no fill, as tall
/// as a touch target.
class _SignOutLink extends StatelessWidget {
  const _SignOutLink({required this.onTap});

  /// What a tap does; `null` disables it.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => HexaTappable(
    key: SettingsKeys.signOut,
    onTap: onTap,
    elevated: false,
    borderRadius: BorderRadius.circular(HexaRadii.of(context).pill),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: HexaSizes.touch),
      child: Center(
        widthFactor: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: HexaSpacing.s4),
          child: Text(
            AppLocalizations.of(context).settingsSignOut,
            style: HexaTypography.bodyStrong.copyWith(
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ),
    ),
  );
}

/// «Sesión iniciada como **Ana**»: [text], in `body`, with [name] in
/// `body-strong` wherever the language puts it.
class _SignedInAs extends StatelessWidget {
  const _SignedInAs({required this.text, required this.name});

  final String text;
  final String name;

  @override
  Widget build(BuildContext context) {
    final at = text.lastIndexOf(name);
    return Text.rich(
      key: SettingsKeys.signedInAs,
      at < 0
          ? TextSpan(text: text)
          : TextSpan(
              children: [
                TextSpan(text: text.substring(0, at)),
                TextSpan(text: name, style: HexaTypography.bodyStrong),
                TextSpan(text: text.substring(at + name.length)),
              ],
            ),
      style: HexaTypography.body,
    );
  }
}

/// The «Iniciar sesión» button: a pill in `peach` that opens the account
/// screen (API-02), disabled while [onTap] is `null`.
class _SignInButton extends StatelessWidget {
  const _SignInButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => HexaTappable(
    key: SettingsKeys.signIn,
    onTap: onTap,
    borderRadius: BorderRadius.circular(HexaRadii.of(context).pill),
    color: HexaColors.of(context).peach,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: HexaSizes.button),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: HexaSpacing.s24,
            vertical: HexaSpacing.s8,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: HexaTypography.subtitle,
          ),
        ),
      ),
    ),
  );
}
