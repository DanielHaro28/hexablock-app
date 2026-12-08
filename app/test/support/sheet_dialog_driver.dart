import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_colors.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_abi.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_icon.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_pill_button.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_sheet_dialog.dart';
import 'package:hexablock_app/frameworks/ui/components/sheet_sections.dart';
import 'package:material_ui/material_ui.dart';

import 'component_driver.dart';

/// The victory sheet as the player reads it (SheetDialog, PRG-01).
///
/// `given…` add the sections a game would give, in order; with none, the
/// sheet shows only its title and its action.
final class SheetDialogDriver extends ComponentDriver {
  /// A driver of a sheet titled «¡Nivel superado!».
  SheetDialogDriver(super.tester);

  final _sections = <SheetSection>[];
  int _actionRuns = 0;
  int _tapsBehind = 0;
  int _dismissals = 0;
  bool _dismissible = false;
  double _textScale = 1;

  /// Tapping the dimmed screen closes the sheet, as the pause does
  /// (D-217).
  SheetDialogDriver givenItClosesFromOutside() {
    _dismissible = true;
    return this;
  }

  /// The sheet shows the stars [earned], with their [labels] and the
  /// sentence a screen reader says, [spoken] (RN-HF-64).
  SheetDialogDriver givenTheStars({
    required List<bool> earned,
    required List<String> labels,
    required String spoken,
  }) {
    _sections.add(SheetStars(earned: earned, labels: labels, spoken: spoken));
    return this;
  }

  /// The sheet shows a chip that says [text].
  SheetDialogDriver givenTheChip(String text) {
    _sections.add(SheetChip(text: text, color: HexaColors.crema.gameSort));
    return this;
  }

  /// The sheet shows [stats], label to value, side by side, and under them
  /// a chip that says [chip], if given (D-235).
  SheetDialogDriver givenTheStats(Map<String, String> stats, {String? chip}) {
    _sections.add(
      SheetStats(
        [
          for (final MapEntry(:key, :value) in stats.entries)
            SheetStat(label: key, value: value),
        ],
        chip: chip == null
            ? null
            : SheetChip(text: chip, color: HexaColors.crema.gameMerge),
      ),
    );
    return this;
  }

  /// The sheet is shown on a narrow phone, 360 dp wide (RNF-51).
  SheetDialogDriver givenANarrowPhone() {
    tester.view
      ..devicePixelRatio = 3
      ..physicalSize = const Size(360 * 3, 740 * 3);
    addTearDown(tester.view.reset);
    return this;
  }

  /// The player reads at [scale] times the normal text size.
  SheetDialogDriver givenATextScaleOf(double scale) {
    _textScale = scale;
    return this;
  }

  /// The sheet shows a line that says [text].
  SheetDialogDriver givenTheNote(String text) {
    _sections.add(SheetNote(text));
    return this;
  }

  /// A game gives the sheet a section that only it knows, which says
  /// [text] (D-227).
  SheetDialogDriver givenASectionOfItsOwn(String text) {
    _sections.add(_SectionOfAGame(text));
    return this;
  }

  /// The sheet over a screen that counts the taps it gets.
  @override
  Widget build() => Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(_textScale)),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _tapsBehind++,
          ),
          HexaSheetDialog(
            title: '¡Nivel superado!',
            mascot: AbiPose.celebrate,
            mascotLabel: 'Abi, la abejita, celebrando',
            sections: _sections,
            onDismiss: _dismissible ? () => _dismissals++ : null,
            actions: [
              HexaPillButton(
                text: 'Siguiente nivel',
                onPressed: () => _actionRuns++,
              ),
            ],
          ),
        ],
      ),
    ),
  );

  /// Everything the sheet shows fits: no text or card overflows.
  void thenEverythingFits() {
    expect(tester.takeException(), isNull);
  }

  /// The player taps the dimmed screen, above the sheet.
  Future<void> whenThePlayerTapsTheDimmedScreen() async {
    await show();
    await tester.tapAt(const Offset(8, 8));
    await tester.pump();
  }

  /// The screen behind the sheet got no tap.
  void thenNothingBehindWasTapped() {
    expect(_tapsBehind, 0);
  }

  /// The sheet was asked to close [times] times.
  void thenItWasClosed(int times) {
    expect(_dismissals, times);
  }

  /// The player taps the action of the sheet.
  Future<void> whenThePlayerTapsTheAction() async {
    await show();
    await tester.tap(find.text('Siguiente nivel'));
    await tester.pump();
  }

  /// The stars are drawn earned or missed as [earned] says, in order.
  void thenTheStarsAre(List<bool> earned) {
    expect([
      for (var index = 0; index < earned.length; index++)
        tester.widget<HexaIcon>(find.byKey(ComponentKeys.star(index))).name ==
            HexaIconName.starFilled,
    ], earned);
  }

  /// The sheet shows [text].
  void thenItShows(String text) {
    expect(find.text(text), findsOneWidget);
  }

  /// The sheet shows [texts] in this order: each one under the one before,
  /// or beside it on its right.
  void thenTheTextsReadInOrder(List<String> texts) {
    final positions = [
      for (final text in texts) tester.getTopLeft(find.text(text)),
    ];
    for (var index = 1; index < positions.length; index++) {
      final before = positions[index - 1];
      final after = positions[index];
      expect(
        after.dy > before.dy || (after.dy == before.dy && after.dx > before.dx),
        isTrue,
        reason: '«${texts[index]}» comes after «${texts[index - 1]}»',
      );
    }
  }

  /// A screen reader says [label] for the stars.
  Future<void> thenAScreenReaderReads(String label) => withScreenReader(() {
    expect(find.bySemanticsLabel(label), findsOneWidget);
  });

  /// The action ran [times] times.
  void thenTheActionRan(int times) {
    expect(_actionRuns, times);
  }
}

/// A section that no game of the app has: the sheet shows it as it is.
final class _SectionOfAGame extends SheetSection {
  const _SectionOfAGame(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(text);
}
