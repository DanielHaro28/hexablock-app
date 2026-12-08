import 'package:material_ui/material_ui.dart';

import '../../theme/hexa_colors.dart';
import '../../theme/hexa_metrics.dart';
import '../../theme/hexa_radii.dart';
import '../../theme/hexa_typography.dart';
import 'hexa_abi.dart';

/// The bottom sheet of the design system (SheetDialog) over its scrim: the
/// mascot, a title, a body and the actions at full width. It covers whatever
/// is behind it, which neither taps nor screen readers reach meanwhile.
class HexaSheetDialog extends StatelessWidget {
  /// A sheet that asks [title] and offers [actions]; tapping the dimmed
  /// screen calls [onDismiss].
  const HexaSheetDialog({
    required this.title,
    required this.body,
    required this.mascot,
    required this.mascotLabel,
    required this.actions,
    required this.onDismiss,
    this.controls,
    this.notice,
    super.key,
  });

  /// The title of the sheet.
  final String title;

  /// What it says under the title.
  final String body;

  /// How Abi is drawn.
  final AbiPose mascot;

  /// What a screen reader says for Abi.
  final String mascotLabel;

  /// What the player can change without leaving the sheet, between the body
  /// and the actions, or `null`.
  final Widget? controls;

  /// Something that went wrong, announced when it appears, or `null`.
  final String? notice;

  /// The buttons, one per row.
  final List<Widget> actions;

  /// What tapping outside the sheet does.
  final VoidCallback onDismiss;

  /// The handle at the top of the sheet.
  static const handleSize = Size(40, 5);

  @override
  Widget build(BuildContext context) {
    final colors = HexaColors.of(context);
    return BlockSemantics(
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: onDismiss,
              child: ColoredBox(color: colors.scrim),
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
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(HexaRadii.of(context).card),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  // It scrolls on a screen too short for it.
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      HexaSpacing.s24,
                      HexaSpacing.s12,
                      HexaSpacing.s24,
                      HexaSpacing.s32,
                    ),
                    child: _content(colors),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(HexaColors colors) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Center(
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: colors.handle,
            shape: const StadiumBorder(),
          ),
          child: SizedBox.fromSize(size: handleSize),
        ),
      ),
      const SizedBox(height: HexaSpacing.s16),
      Center(
        child: HexaAbi(
          pose: mascot,
          label: mascotLabel,
          size: HexaAbi.dialogSize,
        ),
      ),
      const SizedBox(height: HexaSpacing.s16),
      Text(title, textAlign: TextAlign.center, style: HexaTypography.title),
      const SizedBox(height: HexaSpacing.s8),
      Text(
        body,
        textAlign: TextAlign.center,
        style: HexaTypography.body.copyWith(color: colors.inkSoft),
      ),
      if (controls case final controls?) ...[
        const SizedBox(height: HexaSpacing.s24),
        controls,
        const SizedBox(height: HexaSpacing.s8),
      ],
      if (notice case final notice?) ...[
        const SizedBox(height: HexaSpacing.s12),
        Semantics(
          liveRegion: true,
          child: Text(
            notice,
            textAlign: TextAlign.center,
            style: HexaTypography.bodyStrong,
          ),
        ),
      ],
      for (final action in actions) ...[
        const SizedBox(height: HexaSpacing.s16),
        action,
      ],
    ],
  );
}
