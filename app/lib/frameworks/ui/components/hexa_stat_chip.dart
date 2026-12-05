import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import 'component_keys.dart';
import 'hexa_icon.dart';

/// One figure in a chip, such as the level, the goals or the stars
/// (component StatChip). It is read, never tapped.
///
/// `surface` with a 2 dp border in the [color] of the figure, at least 40
/// high, with its text in `body-strong`, which may wrap.
class HexaStatChip extends StatelessWidget {
  /// A chip that says [text], bordered in [color].
  const HexaStatChip({
    required this.text,
    required this.color,
    this.icon,
    super.key,
  });

  /// The figure.
  final String text;

  /// The color of the figure: the game's, for the main chip.
  final Color color;

  /// An icon before the text, or `null` for none.
  final HexaIconName? icon;

  /// The size of its icon.
  static const double iconSize = 18;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    return Container(
      key: ComponentKeys.surface,
      constraints: const BoxConstraints(minHeight: HexaSizes.chip),
      padding: const EdgeInsets.symmetric(horizontal: HexaSpacing.s16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(HexaRadii.of(context).chip),
        border: Border.all(color: color, width: HexaBorders.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon case final icon?) ...[
            HexaIcon(icon, size: iconSize),
            const SizedBox(width: HexaSpacing.s8),
          ],
          Flexible(child: Text(text, style: HexaTypography.bodyStrong)),
        ],
      ),
    );
  }
}
