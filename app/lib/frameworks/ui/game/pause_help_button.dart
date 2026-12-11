import 'package:flutter/widgets.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_typography.dart';
import '../components/hexa_icon.dart';
import '../components/hexa_round_icon_button.dart';
import 'game_page_keys.dart';

/// The «?» of the pause sheet (NAV-05): a round button with its name under
/// it, as the sound switches beside it.
final class PauseHelpButton extends StatelessWidget {
  /// A button that does [onPressed].
  const PauseHelpButton({required this.onPressed, super.key});

  /// Opens "How to play".
  final VoidCallback onPressed;

  static const _width = 88.0;

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context).howToPlayTitle;
    return SizedBox(
      width: _width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          HexaRoundIconButton(
            key: GamePageKeys.pauseHelp,
            icon: HexaIconName.help,
            label: label,
            onPressed: onPressed,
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
