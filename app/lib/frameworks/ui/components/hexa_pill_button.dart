import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import 'hexa_icon.dart';
import 'hexa_tappable.dart';

/// The role of a [HexaPillButton]: at most one of each together.
enum HexaPillVariant {
  /// The main action: `primary` (lilac).
  primary,

  /// The other action: `secondary` (peach).
  secondary,
}

/// The main action of a screen or a sheet (component PillButton).
///
/// A pill at least 56 high and 120 wide, with its text in `subtitle`. The
/// text wraps and the button grows rather than cutting it, since English can
/// run longer. Its states are those of [HexaTappable].
class HexaPillButton extends StatelessWidget {
  /// A button that says [text].
  const HexaPillButton({
    required this.text,
    required this.onPressed,
    this.variant = HexaPillVariant.primary,
    this.icon,
    super.key,
  });

  /// What it says.
  final String text;

  /// What a tap does; `null` disables the button.
  final VoidCallback? onPressed;

  /// Its role, which gives its color.
  final HexaPillVariant variant;

  /// An icon before the text, or `null` for none.
  final HexaIconName? icon;

  /// The narrowest a pill gets.
  static const double minWidth = 120;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    final ink = onPressed == null ? colors.inkSoft : colors.ink;
    return HexaTappable(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(HexaRadii.of(context).pill),
      color: switch (variant) {
        HexaPillVariant.primary => colors.primary,
        HexaPillVariant.secondary => colors.secondary,
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: minWidth,
          minHeight: HexaSizes.button,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: HexaSpacing.s24,
            vertical: HexaSpacing.s8,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon case final icon?) ...[
                HexaIcon(icon, color: ink),
                const SizedBox(width: HexaSpacing.s8),
              ],
              Flexible(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: HexaTypography.subtitle.copyWith(color: ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
