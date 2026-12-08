import 'package:material_ui/material_ui.dart';

import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import 'hexa_abi.dart';
import 'sheet_sections.dart';

/// The sheet over a game for its victory (component SheetDialog, PRG-01),
/// and later its defeat and pause.
///
/// Abi in [mascot] on top, then the [title], the [sections] the game gives,
/// in order, and the [actions], at most two full-width PillButtons and one
/// quiet link. `surface`, with the top corners of a card, a handle and a
/// gap of 16 between its parts; it scrolls when the screen is short.
class HexaSheetDialog extends StatelessWidget {
  /// A sheet titled [title], with [sections] and [actions].
  const HexaSheetDialog({
    required this.title,
    required this.mascot,
    required this.mascotLabel,
    required this.actions,
    this.sections = const [],
    super.key,
  });

  /// What the sheet says first, such as «¡Nivel superado!».
  final String title;

  /// How Abi looks: celebrating for a victory.
  final AbiPose mascot;

  /// What a screen reader says for Abi.
  final String mascotLabel;

  /// The body, top to bottom (D-227): the sheet knows none of them.
  final List<SheetSection> sections;

  /// The buttons, top to bottom.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    final corner = Radius.circular(HexaRadii.of(context).card);
    final parts = [
      Center(
        child: HexaAbi(
          pose: mascot,
          label: mascotLabel,
          size: HexaAbi.dialogSize,
        ),
      ),
      Semantics(
        header: true,
        liveRegion: true,
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: HexaTypography.title,
        ),
      ),
      ...sections,
      ...actions,
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.only(topLeft: corner, topRight: corner),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          HexaSpacing.s24,
          HexaSpacing.s12,
          HexaSpacing.s24,
          HexaSpacing.s32,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.handle,
                  borderRadius: BorderRadius.circular(HexaSpacing.s4),
                ),
                child: SizedBox.fromSize(size: AppSizes.sheetHandle),
              ),
            ),
            for (final part in parts) ...[
              const SizedBox(height: HexaSpacing.s16),
              part,
            ],
          ],
        ),
      ),
    );
  }
}
