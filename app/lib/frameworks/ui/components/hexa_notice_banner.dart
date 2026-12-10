import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import 'component_keys.dart';
import 'hexa_tappable.dart';

/// A full-width notice banner (`DIS-12`) with at least a [HexaSizes.touch]
/// (`48 dp`) touch target and a single surface/border.
///
/// When [onTap] is provided, it wraps the banner in [HexaTappable] so it is
/// announced as a button; when [onTap] is `null`, it renders as a static
/// non-interactive surface without a disabled dashed border.
final class HexaNoticeBanner extends StatelessWidget {
  /// A notice banner displaying [text], optionally calling [onTap] when tapped.
  const HexaNoticeBanner({
    required this.text,
    this.onTap,
    this.borderColor,
    super.key,
  });

  /// The message shown inside the banner.
  final String text;

  /// Action invoked when tapped, or `null` for a read-only banner.
  final VoidCallback? onTap;

  /// Border color of the banner; defaults to `colors.tileStroke`.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    final radius = BorderRadius.circular(HexaRadii.of(context).chip);
    final stroke = borderColor ?? colors.tileStroke;

    final content = Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: HexaSizes.touch),
      padding: const EdgeInsets.symmetric(
        horizontal: HexaSpacing.s16,
        vertical: HexaSpacing.s8,
      ),
      decoration: BoxDecoration(
        color: onTap == null ? colors.surface : null,
        borderRadius: radius,
        border: Border.all(color: stroke, width: HexaBorders.chip),
      ),
      alignment: Alignment.centerLeft,
      child: Text(text, style: HexaTypography.bodyStrong),
    );

    if (onTap case final onTap?) {
      return HexaTappable(
        onTap: onTap,
        color: colors.surface,
        elevated: false,
        borderRadius: radius,
        child: content,
      );
    }

    return KeyedSubtree(key: ComponentKeys.surface, child: content);
  }
}
