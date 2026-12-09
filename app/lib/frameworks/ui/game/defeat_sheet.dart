import 'package:flutter/widgets.dart';

import '../../l10n/app_localizations.dart';
import '../components/hexa_abi.dart';
import '../components/hexa_pill_button.dart';
import '../components/hexa_quiet_link.dart';
import '../components/hexa_sheet_dialog.dart';
import '../components/sheet_sections.dart';
import 'game_exits.dart';
import 'game_page_keys.dart';

/// The defeat sheet over a game that is over (PRG-02, SheetDialog): Abi
/// with her cup, the [title] and [sections] of the game, why something
/// failed ([notice]), the button that plays again and, as the [GameExits]
/// above the screen allow, the way back to the menu.
///
/// It only shows what it is given, so it knows no variant and no rule.
final class DefeatSheet extends StatelessWidget {
  /// A defeat titled [title], where [retryText] calls [onRetry].
  const DefeatSheet({
    required this.title,
    required this.sections,
    required this.retryText,
    required this.onRetry,
    this.notice,
    super.key,
  });

  /// What the sheet says first, such as "No moves left".
  final String title;

  /// The body of the sheet, top to bottom (D-227).
  final List<SheetSection> sections;

  /// "New game", or "Try again" on a level.
  final String retryText;

  /// Starts a new game of the same game or level.
  final VoidCallback onRetry;

  /// Something that went wrong, or `null` (RNF-35).
  final String? notice;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final toMenu = GameExits.maybeOf(context)?.toMenu;
    return HexaSheetDialog(
      title: title,
      mascot: AbiPose.cup,
      mascotLabel: texts.pauseAbiLabel,
      sections: sections,
      notice: notice,
      actions: [
        HexaPillButton(
          text: retryText,
          onPressed: onRetry,
          key: GamePageKeys.retry,
        ),
        if (toMenu != null)
          HexaQuietLink(
            text: texts.backToMenuAction,
            onTap: toMenu,
            key: GamePageKeys.backToMenu,
          ),
      ],
    );
  }
}
