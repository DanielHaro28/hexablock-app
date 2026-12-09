import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_typography.dart';
import 'component_keys.dart';
import 'hexa_icon.dart';

/// Stars earned or missed, each with its caption (component StarRow).
///
/// One star per value of [earned], in order, so independent stars, such as
/// those of Hexa Fit (RN-HF-62), are never a count. An earned star is
/// filled and a missed one is only its outline in `ink-soft`: the
/// difference is the shape, not only the color. A screen reader says
/// [label], one sentence for the whole row, instead of each star.
class HexaStarRow extends StatelessWidget {
  /// The stars [earned], captioned by [labels] when given (one per star).
  const HexaStarRow({
    required this.earned,
    required this.label,
    this.labels = const [],
    this.size = victorySize,
    this.gap = HexaSpacing.s16,
    super.key,
  }) : assert(
         labels.length == 0 || labels.length == earned.length,
         'one caption per star',
       );

  /// The size of a star on the victory sheet.
  static const double victorySize = 32;

  /// The size of a star under a level of the level selection.
  static const double levelSize = 16;

  /// Whether each star was earned, first to last.
  final List<bool> earned;

  /// The caption under each star, or none.
  final List<String> labels;

  /// What a screen reader says for the row, such as «2 de 3 estrellas; te
  /// faltó la de tiempo».
  final String label;

  /// The width and height of each star.
  final double size;

  /// The space between one star and the next.
  final double gap;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    return Semantics(
      label: label,
      container: true,
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, isEarned) in earned.indexed)
            Flexible(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: gap / 2),
                child: Column(
                  children: [
                    HexaIcon(
                      isEarned ? HexaIconName.starFilled : HexaIconName.star,
                      size: size,
                      color: isEarned ? null : colors.inkSoft,
                      key: ComponentKeys.star(index),
                    ),
                    if (labels.isNotEmpty) ...[
                      const SizedBox(height: HexaSpacing.s4),
                      Text(
                        labels[index],
                        textAlign: TextAlign.center,
                        style: isEarned
                            ? HexaTypography.noteStrong.copyWith(
                                color: colors.ink,
                              )
                            : HexaTypography.note.copyWith(
                                color: colors.inkSoft,
                              ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
