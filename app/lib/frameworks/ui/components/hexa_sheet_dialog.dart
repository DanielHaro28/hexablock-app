import 'package:material_ui/material_ui.dart';

import '../../theme/app_sizes.dart';
import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import 'hexa_abi.dart';
import 'sheet_sections.dart';

/// The bottom sheet of the design system (SheetDialog) over its scrim: the
/// victory of a game (PRG-01), its pause and the confirmation to leave it
/// (NAV-04), and its defeat (PRG-02).
///
/// Abi in [mascot] on top, then the [title], the [sections] it is given, in
/// order (D-227), the [notice] if something went wrong, and the [actions],
/// at most two full-width PillButtons and one quiet link. `surface`, with
/// the top corners of a card, a handle and a gap of 16 between its parts;
/// it scrolls when the screen is short. It covers whatever is behind it,
/// which neither taps nor screen readers reach meanwhile.
class HexaSheetDialog extends StatelessWidget {
  /// A sheet titled [title], with [sections] and [actions].
  const HexaSheetDialog({
    required this.title,
    required this.mascot,
    required this.mascotLabel,
    required this.actions,
    this.sections = const [],
    this.notice,
    this.onDismiss,
    super.key,
  });

  /// What the sheet says first, such as «¡Nivel superado!» or «Pausa».
  final String title;

  /// How Abi looks: celebrating for a victory, with the cup for a pause.
  final AbiPose mascot;

  /// What a screen reader says for Abi.
  final String mascotLabel;

  /// The body, top to bottom (D-227): the sheet knows none of them.
  final List<SheetSection> sections;

  /// Something that went wrong, announced when it appears, or `null`.
  final String? notice;

  /// The buttons, top to bottom.
  final List<Widget> actions;

  /// What tapping the dimmed screen does, or `null` if it does nothing.
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    final corner = Radius.circular(HexaRadii.of(context).card);
    final scrim = ColoredBox(color: colors.scrim);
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
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: HexaTypography.title,
        ),
      ),
      ...sections,
      if (notice case final notice?)
        Semantics(
          liveRegion: true,
          child: Text(
            notice,
            textAlign: TextAlign.center,
            style: HexaTypography.bodyStrong,
          ),
        ),
      ...actions,
    ];
    return BlockSemantics(
      child: Stack(
        children: [
          Positioned.fill(
            // The scrim takes the taps itself, so without [onDismiss] they
            // still never reach the game.
            child: onDismiss == null
                ? scrim
                : GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTap: onDismiss,
                    child: scrim,
                  ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: title,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.only(
                    topLeft: corner,
                    topRight: corner,
                  ),
                ),
                child: SafeArea(
                  top: false,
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
                            decoration: ShapeDecoration(
                              color: colors.handle,
                              shape: const StadiumBorder(),
                            ),
                            child: SizedBox.fromSize(
                              size: AppSizes.sheetHandle,
                            ),
                          ),
                        ),
                        for (final part in parts) ...[
                          const SizedBox(height: HexaSpacing.s16),
                          part,
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
