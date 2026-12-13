import 'package:flutter/widgets.dart';

import '../../../adapters/presentation/hexa_fit/fit_presentation_models.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_typography.dart';
import '../components/hexa_stat_chip.dart';
import 'fit_keys.dart';
import 'fit_modifier_icon.dart';

/// What the modifiers of the level mean, one line each with its icon (RN-HF-100
/// to 102, T-35).
final class FitModifierNotices extends StatelessWidget {
  /// The notices of the [modifiers] of a level.
  const FitModifierNotices(this.modifiers, {super.key});

  /// The modifiers some piece of the level has.
  final Set<FitModifierVisual> modifiers;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Column(
      children: [
        for (final modifier in FitModifierVisual.values)
          if (modifiers.contains(modifier))
            Padding(
              key: FitKeys.notice(modifier),
              padding: const EdgeInsets.only(top: HexaSpacing.s8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FitModifierIcon(modifier, size: HexaStatChip.iconSize),
                  const SizedBox(width: HexaSpacing.s8),
                  Flexible(
                    child: Text(switch (modifier) {
                      FitModifierVisual.anchored => texts.fitNoticeAnchored,
                      FitModifierVisual.spare => texts.fitNoticeSpare,
                      FitModifierVisual.noRotate => texts.fitNoticeNoRotate,
                    }, style: HexaTypography.bodyStrong),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
