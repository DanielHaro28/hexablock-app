import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import 'hexa_star_row.dart';
import 'hexa_stat_chip.dart';

/// One part of the body of a [HexaSheetDialog], such as its stars or its
/// figures (D-227).
///
/// The sheet shows the sections it is given, one under the other, in that
/// order, and knows none of them: it only lays them out. A game picks the
/// sections of the design system below and, if it needs one that is not
/// there, writes its own subclass next to its screen. So a new game adds
/// sections without changing the sheet, nor the game screen, nor the other
/// games (open for extension, closed for change).
///
/// A section only draws what it is given, already in the player's
/// language: it keeps no state and reads no presenter, so it does not tie
/// the sheet to a game.
///
/// [HexaSheetDialog]: the sheet of the victory, `hexa_sheet_dialog.dart`.
abstract class SheetSection extends StatelessWidget {
  /// A section of the sheet.
  const SheetSection({super.key});
}

/// One figure of the sheet: its [label] over its [value].
final class SheetStat {
  /// The figure [value] under [label], such as «MOVIMIENTOS» and «9».
  const SheetStat({required this.label, required this.value, this.valueKey});

  /// What the figure is, already in the player's language.
  final String label;

  /// The figure, already written as the player reads it («1:58», «1120»).
  final String value;

  /// The key of the value, so a test reads it, or `null`.
  final Key? valueKey;
}

/// The figures of the game side by side, each in a card (ScoreCard): the
/// score and the record, the moves and the score, the time and the moves.
///
/// A [chip] under the cards says something about them, such as «¡Nuevo
/// récord!» when the score beats the saved record (D-235).
final class SheetStats extends SheetSection {
  /// The cards of [stats], in this order, with [chip] under them.
  const SheetStats(this.stats, {this.chip, super.key});

  /// The figures, first to last.
  final List<SheetStat> stats;

  /// The chip under the cards, or `null` for none.
  final SheetChip? chip;

  @override
  Widget build(BuildContext context) {
    final cards = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, stat) in stats.indexed) ...[
          if (index > 0) const SizedBox(width: HexaSpacing.s16),
          Expanded(child: _StatCard(stat)),
        ],
      ],
    );
    return switch (chip) {
      final chip? => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          cards,
          const SizedBox(height: HexaSpacing.s12),
          chip,
        ],
      ),
      null => cards,
    };
  }
}

final class _StatCard extends StatelessWidget {
  const _StatCard(this.stat);

  final SheetStat stat;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(HexaRadii.of(context).card),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: HexaSpacing.s16,
          vertical: HexaSpacing.s12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              stat.label,
              style: HexaTypography.label.copyWith(color: colors.inkSoft),
            ),
            Text(stat.value, key: stat.valueKey, style: HexaTypography.title),
          ],
        ),
      ),
    );
  }
}

/// The stars of the game, earned or missed, each with its caption
/// (StarRow, RN-HF-64).
final class SheetStars extends SheetSection {
  /// The stars [earned], captioned by [labels], read as [spoken].
  const SheetStars({
    required this.earned,
    required this.labels,
    required this.spoken,
    super.key,
  });

  /// Whether each star was earned, first to last.
  final List<bool> earned;

  /// The caption of each star.
  final List<String> labels;

  /// What a screen reader says for all the stars.
  final String spoken;

  @override
  Widget build(BuildContext context) =>
      HexaStarRow(earned: earned, labels: labels, label: spoken);
}

/// A figure in a chip, centered, such as the goals met (StatChip).
final class SheetChip extends SheetSection {
  /// A chip that says [text], bordered in [color].
  const SheetChip({required this.text, required this.color, super.key});

  /// What the chip says.
  final String text;

  /// The color of its border: the game's.
  final Color color;

  @override
  Widget build(BuildContext context) => Center(
    child: HexaStatChip(text: text, color: color),
  );
}

/// What the sheet says under the title, centered, in `body` and
/// `ink-soft`, such as what a pause means (the `body` of SheetDialog).
final class SheetBody extends SheetSection {
  /// A paragraph that says [text].
  const SheetBody(this.text, {super.key});

  /// What the paragraph says.
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: HexaTypography.body.copyWith(color: HexaColors.of(context).inkSoft),
  );
}

/// What the player can change without leaving the sheet, such as the
/// sound switches of the pause (NAV-04).
final class SheetControls extends SheetSection {
  /// A section that shows [child].
  const SheetControls(this.child, {super.key});

  /// The controls.
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// One line of text, centered, such as what was missing or the best try
/// of the level (`note` in `ink-soft`).
final class SheetNote extends SheetSection {
  /// A line that says [text].
  const SheetNote(this.text, {super.key});

  /// What the line says.
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: HexaTypography.note.copyWith(color: HexaColors.of(context).inkSoft),
  );
}
