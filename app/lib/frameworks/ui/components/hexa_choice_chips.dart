import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import 'component_keys.dart';
import 'hexa_icon.dart';
import 'hexa_tappable.dart';

/// One option of a [HexaChoiceChips].
final class HexaChoice<T> {
  /// An option that [value] stands for, drawn as [label].
  const HexaChoice({required this.value, required this.label});

  /// What choosing this option means.
  final T value;

  /// The text of the chip.
  final String label;
}

/// A short row from which the player picks one option (component
/// ChoiceChips): the language and the cell shape in the settings, the level
/// filter of the leaderboard.
///
/// Each chip is 48 high with padding 0 16, `radius-chip` and `body-strong`.
/// Unselected, it is `surface` with a 2 dp `ink-soft` border. Selected, it is
/// `primary` (lilac) with a 2 dp `ink` border and a check: the selection is
/// told by fill, border and icon, never by colour alone. When [locked], every
/// chip turns `bg` with a dashed `ink-soft` border and [lockedNote] says why
/// beside a lock. The row scrolls sideways and never wraps a label, unless
/// [wrap] asks for it.
class HexaChoiceChips<T> extends StatelessWidget {
  /// The [options], with [value] selected; [onChange] receives the one the
  /// player taps.
  const HexaChoiceChips({
    required this.options,
    required this.value,
    required this.onChange,
    this.label,
    this.locked = false,
    this.lockedNote,
    this.wrap = false,
    super.key,
  });

  /// What the player can pick.
  final List<HexaChoice<T>> options;

  /// The option selected now.
  final T value;

  /// Called with the option the player taps.
  final ValueChanged<T> onChange;

  /// The name of the group, for a screen reader. It is spoken, not drawn:
  /// the section that holds the chips draws its own heading.
  final String? label;

  /// Whether the whole group cannot change right now.
  final bool locked;

  /// Why it cannot change, shown while [locked].
  final String? lockedNote;

  /// Whether the chips wrap onto more lines instead of scrolling.
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    final chips = [
      for (final option in options)
        _Chip(
          key: ComponentKeys.chip(option.value),
          label: option.label,
          selected: option.value == value,
          locked: locked,
          onTap: () => onChange(option.value),
        ),
    ];
    final row = wrap
        ? Wrap(
            spacing: HexaSpacing.s8,
            runSpacing: HexaSpacing.s8,
            children: chips,
          )
        : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            // Room for the focus ring of the first and last chip.
            padding: const EdgeInsets.symmetric(vertical: HexaSpacing.s8),
            child: Row(
              children: [
                for (var i = 0; i < chips.length; i++) ...[
                  if (i > 0) const SizedBox(width: HexaSpacing.s8),
                  chips[i],
                ],
              ],
            ),
          );
    return Semantics(
      container: true,
      label: label,
      inMutuallyExclusiveGroup: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          row,
          if (locked && lockedNote != null) ...[
            const SizedBox(height: HexaSpacing.s8),
            Row(
              key: ComponentKeys.chipsNote,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const HexaIcon(HexaIconName.lock, size: 18),
                const SizedBox(width: HexaSpacing.s8),
                Expanded(
                  child: Text(
                    lockedNote!,
                    style: HexaTypography.noteStrong.copyWith(
                      color: colors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.locked,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    final radius = BorderRadius.circular(HexaRadii.of(context).chip);
    final textColor = locked ? colors.inkSoft : colors.ink;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: HexaSizes.touch),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: HexaSpacing.s16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              HexaIcon(HexaIconName.check, size: 18, color: textColor),
              const SizedBox(width: HexaSpacing.s8),
            ],
            Flexible(
              child: Text(
                label,
                style: HexaTypography.bodyStrong.copyWith(color: textColor),
              ),
            ),
          ],
        ),
      ),
    );
    // A locked chip is a disabled tappable: `bg` with a dashed `ink-soft`
    // border. Otherwise the border says if it is selected.
    final tappable = HexaTappable(
      onTap: locked ? null : onTap,
      borderRadius: radius,
      color: selected ? colors.lilac : colors.surface,
      elevated: false,
      child: locked
          ? content
          : DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: selected ? colors.ink : colors.inkSoft,
                  width: HexaBorders.chip,
                ),
              ),
              child: content,
            ),
    );
    // One node for the screen reader: a button that says its label and
    // whether it is the selected one of the group.
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: tappable,
      ),
    );
  }
}
