import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_colors.dart';
import 'package:hexablock_app/frameworks/theme/hexa_metrics.dart';
import 'package:hexablock_app/frameworks/ui/components/component_keys.dart';
import 'package:hexablock_app/frameworks/ui/components/hexa_choice_chips.dart';
import 'package:material_ui/material_ui.dart';

import 'component_driver.dart';

/// A row of chips as the player sees and touches it (component
/// ChoiceChips).
///
/// The row offers «Hexágonos» and «Cuadrados» (`hex` and `square`), with
/// `hex` selected. `given…` sets how it is used; `when…` taps and presses;
/// `then…` checks what the player sees and what the screen was told.
final class ChoiceChipsDriver extends ComponentDriver {
  /// A driver of a row with two chips, none locked.
  ChoiceChipsDriver(super.tester);

  static const _hex = 'hex';
  static const _square = 'square';

  bool _locked = false;
  bool _wrap = false;
  double _width = 390;
  String _value = _hex;
  final _chosen = <String>[];

  /// The whole group cannot change right now, and [note] says why.
  ChoiceChipsDriver givenItIsLockedBecause(String note) {
    _locked = true;
    _note = note;
    return this;
  }

  String? _note;

  /// The chips wrap onto more lines instead of scrolling.
  ChoiceChipsDriver givenTheChipsWrap() {
    _wrap = true;
    return this;
  }

  /// The row has only [width] to live in.
  ChoiceChipsDriver givenAWidthOf(double width) {
    _width = width;
    return this;
  }

  @override
  Widget build() => SizedBox(
    width: _width,
    child: StatefulBuilder(
      builder: (context, setState) => HexaChoiceChips<String>(
        label: 'Figura',
        options: const [
          HexaChoice(value: _hex, label: 'Hexágonos'),
          HexaChoice(value: _square, label: 'Cuadrados'),
        ],
        value: _value,
        locked: _locked,
        lockedNote: _note,
        wrap: _wrap,
        onChange: (value) => setState(() {
          _value = value;
          _chosen.add(value);
        }),
      ),
    ),
  );

  /// The player taps «Cuadrados».
  Future<void> whenThePlayerTapsTheSquares() => _tap(_square);

  /// The player taps «Hexágonos», the selected one.
  Future<void> whenThePlayerTapsTheHexagons() => _tap(_hex);

  /// The player moves to «Cuadrados» with the keyboard and presses enter.
  Future<void> whenThePlayerChoosesTheSquaresWithTheKeyboard() async {
    await show();
    await press(LogicalKeyboardKey.tab);
    await press(LogicalKeyboardKey.tab);
    await press(LogicalKeyboardKey.enter);
  }

  /// «Cuadrados» is the selected chip and «Hexágonos» is not.
  void thenTheSquaresAreSelected() {
    _expectSelected(_square, isSelected: true);
    _expectSelected(_hex, isSelected: false);
  }

  /// «Hexágonos» is the selected chip and «Cuadrados» is not.
  void thenTheHexagonsAreSelected() {
    _expectSelected(_hex, isSelected: true);
    _expectSelected(_square, isSelected: false);
  }

  /// The selected chip is lilac with an `ink` border and a check; the other
  /// one is `surface` with an `ink-soft` border and no check.
  void thenTheSelectionShowsInFillBorderAndCheck() {
    final colors = HexaColors.crema;
    expect(_fill(_hex), colors.lilac);
    expect(_border(_hex), colors.ink);
    expect(_hasCheck(_hex), isTrue);
    expect(_fill(_square), colors.surface);
    expect(_border(_square), colors.inkSoft);
    expect(_hasCheck(_square), isFalse);
  }

  /// Each chip is at least 48 dp high (touch minimum, RNF-51).
  void thenEveryChipIsATouchTarget() {
    for (final value in [_hex, _square]) {
      expect(
        tester.getSize(find.byKey(ComponentKeys.chip(value))).height,
        greaterThanOrEqualTo(HexaSizes.touch),
        reason: value,
      );
    }
  }

  /// The screen was told the player chose [values], in that order.
  void thenTheScreenWasToldTheyChose(List<String> values) {
    expect(_chosen, values);
  }

  /// The screen was told nothing.
  void thenTheScreenWasToldNothing() {
    expect(_chosen, isEmpty);
  }

  /// The lock note shows [note] beside a lock.
  void thenTheNoteSays(String note) {
    final row = find.byKey(ComponentKeys.chipsNote);
    expect(find.descendant(of: row, matching: find.text(note)), findsOneWidget);
    expect(
      find.descendant(of: row, matching: find.byKey(ComponentKeys.icon)),
      findsOneWidget,
    );
  }

  /// There is no lock note.
  void thenThereIsNoNote() {
    expect(find.byKey(ComponentKeys.chipsNote), findsNothing);
  }

  /// Every chip is drawn as locked: `bg` fill, `ink-soft` text.
  void thenEveryChipIsDrawnLocked() {
    for (final value in [_hex, _square]) {
      expect(_fill(value), HexaColors.crema.bg, reason: value);
      expect(
        tester.widget<Text>(_labelOf(value)).style?.color,
        HexaColors.crema.inkSoft,
        reason: value,
      );
    }
  }

  /// The two chips are on different lines.
  void thenTheChipsAreOnTwoLines() {
    expect(
      tester.getTopLeft(find.byKey(ComponentKeys.chip(_square))).dy,
      greaterThan(tester.getTopLeft(find.byKey(ComponentKeys.chip(_hex))).dy),
    );
  }

  /// The row scrolls sideways and keeps the chips on one line.
  void thenTheRowScrollsSideways() {
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(ComponentKeys.chip(_square))).dy,
      tester.getTopLeft(find.byKey(ComponentKeys.chip(_hex))).dy,
    );
  }

  /// The label of «Hexágonos» is on one line, however narrow the row.
  void thenNoLabelIsCut() {
    expect(tester.takeException(), isNull);
  }

  /// A screen reader reads the group and each chip with its selection.
  Future<void> thenAScreenReaderReadsTheSelection() => withScreenReader(() {
    expect(
      tester.getSemantics(find.byKey(ComponentKeys.chip(_hex))),
      isSemantics(label: 'Hexágonos', isSelected: true, isButton: true),
    );
    expect(
      tester.getSemantics(find.byKey(ComponentKeys.chip(_square))),
      isNot(isSemantics(isSelected: true)),
    );
  });

  /// A screen reader reads the chips as disabled.
  Future<void> thenAScreenReaderReadsThemAsDisabled() => withScreenReader(() {
    expect(
      tester.getSemantics(find.byKey(ComponentKeys.chip(_square))),
      isSemantics(label: 'Cuadrados', hasEnabledState: true, isEnabled: false),
    );
  });

  Future<void> _tap(String value) async {
    await show();
    await tester.tap(find.byKey(ComponentKeys.chip(value)));
    await tester.pumpAndSettle();
  }

  void _expectSelected(String value, {required bool isSelected}) {
    final chip = tester.getSemantics(find.byKey(ComponentKeys.chip(value)));
    expect(
      chip,
      isSelected
          ? isSemantics(isSelected: true)
          : isNot(isSemantics(isSelected: true)),
      reason: value,
    );
  }

  Finder _labelOf(String value) => find.descendant(
    of: find.byKey(ComponentKeys.chip(value)),
    matching: find.byType(Text),
  );

  Color? _fill(String value) {
    final surface = find.descendant(
      of: find.byKey(ComponentKeys.chip(value)),
      matching: find.byKey(ComponentKeys.surface),
    );
    final decoration = tester.widget<DecoratedBox>(surface).decoration;
    return (decoration as BoxDecoration).color;
  }

  Color? _border(String value) {
    for (final box in tester.widgetList<DecoratedBox>(
      find.descendant(
        of: find.byKey(ComponentKeys.chip(value)),
        matching: find.byType(DecoratedBox),
      ),
    )) {
      final decoration = box.decoration;
      if (decoration is BoxDecoration && decoration.border is Border) {
        return (decoration.border! as Border).top.color;
      }
    }
    return null;
  }

  bool _hasCheck(String value) => find
      .descendant(
        of: find.byKey(ComponentKeys.chip(value)),
        matching: find.byKey(ComponentKeys.icon),
      )
      .evaluate()
      .isNotEmpty;
}
