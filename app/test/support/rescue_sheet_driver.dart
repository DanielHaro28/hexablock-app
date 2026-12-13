import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/l10n/app_localizations.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_abi.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_power_bar.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_sheet_dialog.dart';
import 'package:hexablock_app/frameworks/ui/game/game_page_keys.dart';
import 'package:hexablock_app/frameworks/ui/game/powers_ranking_notice.dart';
import 'package:hexablock_app/frameworks/ui/game/rescue_sheet.dart';
import 'package:material_ui/material_ui.dart';

import 'component_driver.dart';

/// The rescue of a game and the notice of the ranking, as the player reads
/// them (RN-POD-20 to 22, 31, D-176).
final class RescueSheetDriver extends ComponentDriver {
  /// A driver of the sheet on the screen of [tester].
  RescueSheetDriver(super.tester);

  final _powers = <PowerChoice>[];
  final _tapped = <String>[];
  int _finished = 0;
  bool _showsNotice = false;

  /// The player can use the rescue power [id], named [name].
  RescueSheetDriver givenTheRescuePower(String id, {String name = 'Bomba'}) {
    _powers.add(
      PowerChoice(id: id, name: name, units: 1, price: 35, available: true),
    );
    return this;
  }

  /// The end sheet of a game that used a power (RN-POD-31).
  RescueSheetDriver givenTheGameUsedPowers() {
    _showsNotice = true;
    return this;
  }

  @override
  Widget build() => Builder(
    builder: (context) => Localizations.override(
      context: context,
      locale: const Locale('es'),
      delegates: AppLocalizations.localizationsDelegates,
      child: Builder(
        builder: (context) => _showsNotice
            ? HexaSheetDialog(
                title: 'Fin',
                mascot: AbiPose.cup,
                mascotLabel: 'Abi',
                sections: [powersRankingNotice(AppLocalizations.of(context))],
                actions: const [],
              )
            : RescueSheet(
                powers: _powers,
                usesLeft: 3,
                maxUses: 3,
                onPower: _tapped.add,
                onFinish: () => _finished++,
              ),
      ),
    ),
  );

  /// The player taps the rescue power [id].
  Future<void> whenThePlayerTaps(String id) async {
    await show();
    await tester.tap(find.byKey(ComponentKeys.powerButton(id)));
    await tester.pump();
  }

  /// The player ends the game.
  Future<void> whenThePlayerEndsTheGame() async {
    await show();
    await tester.tap(find.byKey(GamePageKeys.finishRescue));
    await tester.pump();
  }

  /// The sheet shows [text].
  void thenItShows(String text) => expect(find.text(text), findsOneWidget);

  /// The sheet asked for these powers.
  void thenThePowersAskedAre(List<String> ids) => expect(_tapped, ids);

  /// The game was ended [times] times.
  void thenTheGameWasEnded(int times) => expect(_finished, times);
}
