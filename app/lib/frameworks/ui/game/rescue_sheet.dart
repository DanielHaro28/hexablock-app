import 'package:flutter/widgets.dart';

import '../../l10n/app_localizations.dart';
import '../components/hexa_abi.dart';
import '../components/hexa_pill_button.dart';
import '../components/hexa_power_bar.dart';
import '../components/hexa_sheet_dialog.dart';
import '../components/sheet_sections.dart';
import 'game_page_keys.dart';

/// The rescue of a game that would be over (RN-POD-20): the rescue powers
/// the player can use, or end the game (RN-POD-22).
///
/// It only shows what it is given, so it knows no variant and no rule.
final class RescueSheet extends StatelessWidget {
  /// A rescue with [powers], where [onFinish] ends the game.
  const RescueSheet({
    required this.powers,
    required this.usesLeft,
    required this.maxUses,
    required this.onPower,
    required this.onFinish,
    this.balance,
    this.notice,
    this.onShop,
    super.key,
  });

  /// The rescue powers of the variant.
  final List<PowerChoice> powers;

  /// The uses left in this game.
  final int usesLeft;

  /// The uses a game allows.
  final int maxUses;

  /// What tapping a power does.
  final ValueChanged<String> onPower;

  /// Ends the game with the score it has.
  final VoidCallback onFinish;

  /// The jars of the profile, or `null` to draw no counter.
  final int? balance;

  /// Something that went wrong, or `null` (RNF-35).
  final String? notice;

  /// Opens the shop, for a power that cannot be paid (RN-POD-11).
  final VoidCallback? onShop;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return HexaSheetDialog(
      title: texts.rescueTitle,
      mascot: AbiPose.cup,
      mascotLabel: texts.pauseAbiLabel,
      sections: [
        SheetBody(texts.rescueBody),
        SheetControls(
          HexaPowerBar(
            powers: powers,
            usesLeft: usesLeft,
            maxUses: maxUses,
            balance: balance,
            onPower: onPower,
            onShop: onShop,
          ),
        ),
      ],
      notice: notice,
      actions: [
        HexaPillButton(
          key: GamePageKeys.finishRescue,
          text: texts.rescueFinishAction,
          variant: HexaPillVariant.secondary,
          onPressed: onFinish,
        ),
      ],
    );
  }
}
