import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../adapters/presentation/settings/settings_cubit.dart';
import '../../../../adapters/presentation/settings/settings_state.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/hexa_colors.dart';
import '../../../theme/hexa_metrics.dart';
import '../../../theme/hexa_radii.dart';
import '../../../theme/hexa_shadows.dart';
import '../../../theme/hexa_typography.dart';
import '../../components/hexa_choice_chips.dart';
import '../../components/hexa_icon.dart';
import '../../components/hexa_tappable.dart';
import '../../components/hexa_top_bar.dart';
import 'settings_keys.dart';

/// The settings (NAV-03), as the prototype `Ajustes` draws it.
///
/// Today it works for the language (RN-COM-110): the chips show the language
/// the app speaks and choosing one asks the [SettingsCubit], which the app
/// root listens to, so every text changes at once. The sound switches are
/// drawn off until NAV-02 and the account section is drawn without logic
/// until NAV-06. The cell shape stays out while hexagons are the only shape
/// (DIS-07), and so do «Reduce motion», the music volume (no rule asks for
/// them) and «Symbols on tiles» (D-147).
class SettingsScreen extends StatelessWidget {
  /// The settings screen; [onBack] leaves it and [version] is the version of
  /// the app that the footer shows.
  const SettingsScreen({
    required this.onBack,
    required this.version,
    this.onSignIn,
    super.key,
  });

  /// Leaves the screen.
  final VoidCallback onBack;

  /// The version of the app, as the footer shows it.
  final String version;

  /// Opens the sign in; `null` until NAV-06 brings the account.
  final VoidCallback? onSignIn;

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
                      children: [
                        _SwitchRow(
                          key: SettingsKeys.soundEffects,
                          label: texts.settingsSoundEffects,
                        ),
                        _SwitchRow(
                          key: SettingsKeys.music,
                          label: texts.settingsMusic,
                        ),
                      ],
                    ),
                    const SizedBox(height: HexaSpacing.s16),
                    _Section(
                      title: texts.settingsLanguageSection,
                      children: const [_LanguageChips()],
                    ),
                    const SizedBox(height: HexaSpacing.s16),
                    _Section(
                      key: SettingsKeys.account,
                      title: texts.settingsAccountSection,
                      children: [
                        Text(
                          texts.settingsAccountGuest,
                          style: HexaTypography.body,
                        ),
                        const SizedBox(height: HexaSpacing.s16),
                        _SignInButton(
                          label: texts.settingsSignIn,
                          onTap: onSignIn,
                        ),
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
      buildWhen: (before, after) => before.failure != after.failure,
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
          if (state.failure != null)
            Padding(
              padding: const EdgeInsets.only(top: HexaSpacing.s8),
              child: Text(
                texts.settingsSaveFailed,
                key: SettingsKeys.saveFailed,
                style: HexaTypography.noteStrong,
              ),
            ),
        ],
      ),
    );
  }
}

/// A label and a switch drawn off and disabled: the audio arrives with
/// NAV-02, and a disabled control uses `bg` with a dashed border
/// (README: «Interacción»).
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.label, super.key});

  final String label;

  static const _trackWidth = 64.0;
  static const _trackHeight = 36.0;
  static const _knob = 28.0;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    return Semantics(
      container: true,
      toggled: false,
      enabled: false,
      label: label,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: HexaTypography.body.copyWith(color: colors.inkSoft),
              ),
            ),
            const SizedBox(width: HexaSpacing.s16),
            HexaTappable(
              onTap: null,
              borderRadius: BorderRadius.circular(HexaRadii.of(context).pill),
              child: const SizedBox(
                width: _trackWidth,
                height: _trackHeight,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: EdgeInsets.all((_trackHeight - _knob) / 2),
                    child: _Knob(size: _knob),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Knob extends StatelessWidget {
  const _Knob({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: HexaColors.of(context).surface,
        shape: BoxShape.circle,
        boxShadow: HexaShadows.of(context).soft,
      ),
    ),
  );
}

/// The «Iniciar sesión» button: a pill in `peach`, without an action until
/// NAV-06.
class _SignInButton extends StatelessWidget {
  const _SignInButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  static void _noAction() {}

  @override
  Widget build(BuildContext context) => HexaTappable(
    key: SettingsKeys.signIn,
    onTap: onTap ?? _noAction,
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
