import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import 'hexa_tappable.dart';

/// A quiet action under the buttons of a sheet, such as «Volver al menú»
/// (`victoria-sort`, `victoria-merge`): only its text, in `body-strong`, on
/// a target of at least 48 dp.
///
/// It has no fill nor shadow, but it answers like every tappable of the
/// design system ([HexaTappable]): pressed, it moves down 2 dp; reached
/// with the keyboard, it shows the focus ring and runs with enter; and a
/// tap sounds like a click (README, «Interacción»; RNF-51).
class HexaQuietLink extends StatelessWidget {
  /// A link that says [text] and runs [onTap].
  const HexaQuietLink({required this.text, required this.onTap, super.key});

  /// What the link says.
  final String text;

  /// What tapping it does; `null` disables it, drawn as every disabled
  /// tappable.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => HexaTappable(
    onTap: onTap,
    elevated: false,
    borderRadius: BorderRadius.circular(HexaRadii.of(context).chip),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: HexaSizes.touch),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: HexaSpacing.s16),
        child: Center(child: Text(text, style: HexaTypography.bodyStrong)),
      ),
    ),
  );
}
