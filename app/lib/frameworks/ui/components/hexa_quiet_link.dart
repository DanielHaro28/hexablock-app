import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_typography.dart';

/// A quiet action under the buttons of a sheet, such as «Volver al menú»
/// (`victoria-sort`, `victoria-merge`): only its text, in `body-strong`, on
/// a target of at least 48 dp.
class HexaQuietLink extends StatelessWidget {
  /// A link that says [text] and runs [onTap].
  const HexaQuietLink({required this.text, required this.onTap, super.key});

  /// What the link says.
  final String text;

  /// What tapping it does.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: HexaSizes.touch),
        child: Center(child: Text(text, style: HexaTypography.bodyStrong)),
      ),
    ),
  );
}
