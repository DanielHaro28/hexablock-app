import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_abi.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_sheet_dialog.dart';
import 'package:hexablock_app/frameworks/ui/game/game_page_keys.dart';

/// What every game screen driver checks on the defeat sheet (PRG-02), the
/// same sheet for every variant.
mixin DefeatSheetSteps {
  /// The tester of the screen.
  WidgetTester get sheetTester;

  Finder get _sheet => find.byKey(GamePageKeys.gameOver);

  Finder _inTheSheet(Finder matching) =>
      find.descendant(of: _sheet, matching: matching);

  /// The sheet says [text].
  void thenTheDefeatSays(String text) {
    expect(_inTheSheet(find.text(text)), findsWidgets);
  }

  /// Abi hugs her cup on the sheet (component Abi).
  void thenAbiHoldsACup() {
    final sheet = sheetTester.widget<HexaSheetDialog>(
      _inTheSheet(find.byType(HexaSheetDialog)),
    );
    expect(sheet.mascot, AbiPose.cup);
  }

  /// The cards of the sheet read [score] and [record].
  void thenTheDefeatCardsRead({required String score, required String record}) {
    expect(_valueOf(GamePageKeys.sheetScore), score);
    expect(_valueOf(GamePageKeys.sheetRecord), record);
  }

  /// The sheet shows no record card.
  void thenTheDefeatShowsNoRecord() {
    expect(_sheet, findsOneWidget);
    expect(find.byKey(GamePageKeys.sheetRecord), findsNothing);
  }

  /// The chip under the cards says the score is a new record (D-235).
  void thenTheDefeatHasTheNewRecordChip() {
    expect(_inTheSheet(find.byKey(GamePageKeys.newRecord)), findsOneWidget);
  }

  /// There is no new record chip.
  void thenTheDefeatHasNoNewRecordChip() {
    expect(_sheet, findsOneWidget);
    expect(find.byKey(GamePageKeys.newRecord), findsNothing);
  }

  /// No defeat sheet covers the game.
  void thenNoDefeatIsShown() {
    expect(_sheet, findsNothing);
  }

  String? _valueOf(Key key) =>
      sheetTester.widget<Text>(_inTheSheet(find.byKey(key))).data;
}
