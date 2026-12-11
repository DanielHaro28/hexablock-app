import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import 'component_keys.dart';
import 'grouped_number.dart';
import 'hexa_icon.dart';

/// The jar counter (RN-ECO-40), as the prototype of powers and honey draws
/// it: a pill in `surface` with a 2 dp `butter` border, the jar and the
/// balance in `number-sm`. A [negative] balance (RN-ECO-32) has a `coral`
/// border, and a screen reader hears why honey cannot be spent as soon as
/// it turns negative (RN-ECO-41), on every screen that shows the counter;
/// a screen with room for it also writes it under the counter. The spacing
/// follows the tokens of 4 dp, the nearest to the 6 px of the prototype.
/// It is read, never tapped, and a screen reader says how many jars there
/// are.
class HexaJarCounter extends StatelessWidget {
  /// A counter of [balance] jars.
  const HexaJarCounter({
    required this.balance,
    required this.negative,
    super.key,
  });

  /// The jars of the profile.
  final int balance;

  /// Whether honey cannot be spent: the presenter says so, and the counter
  /// explains it (RN-ECO-41).
  final bool negative;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = HexaColors.of(context);
    final number = groupedNumber(balance, texts.homeNumberGroupSeparator);
    return Semantics(
      label: negative
          ? texts.walletJarsNegative(number)
          : texts.walletJars(number),
      // A balance that turns negative after a sync is announced (RN-ECO-41).
      liveRegion: negative,
      container: true,
      child: ExcludeSemantics(
        child: Container(
          key: ComponentKeys.surface,
          constraints: const BoxConstraints(minHeight: HexaSizes.chip),
          padding: const EdgeInsets.fromLTRB(
            HexaSpacing.s8,
            HexaSpacing.s4,
            HexaSpacing.s12,
            HexaSpacing.s4,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(HexaRadii.of(context).pill),
            border: Border.all(
              color: negative ? colors.coral : colors.butter,
              width: HexaBorders.chip,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const HexaIcon(HexaIconName.jar, size: HexaSizes.chipIcon),
              const SizedBox(width: HexaSpacing.s8),
              Text(number, style: HexaTypography.numberSm),
            ],
          ),
        ),
      ),
    );
  }
}
