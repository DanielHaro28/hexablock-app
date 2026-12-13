import 'package:material_ui/material_ui.dart';

import '../../theme/app_motion.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';

/// The loading bar (component HoneyProgressBar): a `butter` fill over `track`
/// with an `ink` border, which is what gives it contrast. Each step moves in
/// 180 ms, and jumps with «Reducir movimiento».
class HexaProgressBar extends StatelessWidget {
  /// A bar filled [value] out of 1, which a screen reader says as [label].
  const HexaProgressBar({required this.value, required this.label, super.key});

  /// How much is done, from 0 to 1.
  final double value;

  /// What a screen reader says.
  final String label;

  /// Its width in the design system.
  static const double width = 200;

  /// Its height in the design system.
  static const double height = 8;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    final radius = BorderRadius.circular(height);
    return Semantics(
      label: label,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: colors.track, borderRadius: radius),
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: colors.ink, width: HexaBorders.progress),
        ),
        clipBehavior: Clip.antiAlias,
        alignment: AlignmentDirectional.centerStart,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: value.clamp(0.0, 1.0)),
          duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
              ? Duration.zero
              : AppMotion.loadingStep,
          curve: Curves.easeOut,
          builder: (context, filled, _) => FractionallySizedBox(
            widthFactor: filled,
            heightFactor: 1,
            child: ColoredBox(color: colors.butter),
          ),
        ),
      ),
    );
  }
}
