import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../adapters/presentation/settings/settings_cubit.dart';
import '../../../adapters/presentation/settings/settings_state.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_typography.dart';
import '../components/hexa_icon.dart';
import '../components/hexa_tappable.dart';
import 'game_page_keys.dart';

/// The sound effects and the music of the pause sheet, as the prototype
/// `PausaLines` draws them: two round switches with their name under them,
/// each one on its own (RN-COM-111).
final class PauseSoundSwitches extends StatelessWidget {
  /// The switches over [settings].
  const PauseSoundSwitches({required this.settings, super.key});

  /// What the player chose, and where a tap changes it.
  final SettingsCubit settings;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return BlocBuilder<SettingsCubit, SettingsState>(
      bloc: settings,
      builder: (context, state) => Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RoundSwitch(
            semanticsKey: GamePageKeys.pauseSound,
            label: texts.pauseSoundLabel,
            on: state.settings.soundEffectsOn,
            onIcon: HexaIconName.sound,
            offIcon: HexaIconName.soundOff,
            onTap: settings.toggleSoundEffects,
          ),
          const SizedBox(width: HexaSpacing.s16),
          _RoundSwitch(
            semanticsKey: GamePageKeys.pauseMusic,
            label: texts.settingsMusic,
            on: state.settings.musicOn,
            onIcon: HexaIconName.music,
            offIcon: HexaIconName.musicOff,
            onTap: settings.toggleMusic,
          ),
        ],
      ),
    );
  }
}

/// A circle and its name. On, a raised `surface` circle; off, a flat `bg`
/// one with a border and a crossed icon, so the state does not depend on the
/// color alone.
final class _RoundSwitch extends StatelessWidget {
  const _RoundSwitch({
    required this.semanticsKey,
    required this.label,
    required this.on,
    required this.onIcon,
    required this.offIcon,
    required this.onTap,
  });

  /// The key of the node a screen reader reads, so a test reads it too.
  final Key semanticsKey;
  final String label;
  final bool on;
  final HexaIconName onIcon;
  final HexaIconName offIcon;
  final VoidCallback onTap;

  static const _width = 88.0;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    final circle = BorderRadius.circular(HexaSizes.button / 2);
    return SizedBox(
      width: _width,
      child: Column(
        children: [
          // One node for the screen reader: the state and the name from
          // here, the tap and the focus from the control itself.
          MergeSemantics(
            child: Semantics(
              key: semanticsKey,
              toggled: on,
              label: label,
              child: SizedBox.square(
                dimension: HexaSizes.button,
                child: HexaTappable(
                  onTap: onTap,
                  borderRadius: circle,
                  elevated: on,
                  color: on ? colors.surface : colors.bg,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: circle,
                      border: on
                          ? null
                          : Border.all(
                              color: colors.tileStroke,
                              width: HexaBorders.chip,
                            ),
                    ),
                    child: Center(child: HexaIcon(on ? onIcon : offIcon)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: HexaSpacing.s8),
          ExcludeSemantics(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: HexaTypography.note,
            ),
          ),
        ],
      ),
    );
  }
}
