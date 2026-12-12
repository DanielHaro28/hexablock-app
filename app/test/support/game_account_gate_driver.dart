import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/theme/hexa_theme.dart';
import 'package:hexablock_app/frameworks/ui/game/game_account_gate.dart';
import 'package:hexablock_app/frameworks/ui/game/game_exits.dart';
import 'package:material_ui/material_ui.dart';

/// Exercises the game while the account return check is pending.
final class GameAccountGateDriver {
  GameAccountGateDriver(this.tester);

  final WidgetTester tester;
  final _answer = Completer<bool>();
  bool _childDuringCheck = false;
  bool _childAfterBack = false;
  bool _gameAfterBack = false;
  bool _childAfterAnswer = false;
  int _pauses = 0;

  Future<GameAccountGateDriver> givenTheGameIsOpen() async {
    await tester.pumpWidget(
      MaterialApp(
        theme: HexaTheme.crema(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) => GameExits(
                  toSignIn: () async {},
                  toMenu: () => Navigator.of(context).pop(),
                  child: GameAccountGate(
                    pause: () async {
                      _pauses++;
                    },
                    canReturn: () => _answer.future,
                    child: Builder(
                      builder: (context) => Scaffold(
                        key: const ValueKey('game'),
                        body: TextButton(
                          key: const ValueKey('child'),
                          onPressed: () => GameAccountGate.open(context),
                          child: const Text('Account'),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            child: const Text('Home'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    return this;
  }

  Future<void> whenTheAccountCheckFinishes(bool canReturn) async {
    await tester.tap(find.byKey(const ValueKey('child')));
    await tester.pump();
    await tester.pump();
    _childDuringCheck = find
        .byKey(const ValueKey('child'))
        .evaluate()
        .isNotEmpty;
    await tester.binding.handlePopRoute();
    await tester.pump();
    _childAfterBack = find.byKey(const ValueKey('child')).evaluate().isNotEmpty;
    _gameAfterBack = find.text('Home').evaluate().isEmpty;
    _answer.complete(canReturn);
    await tester.pump();
    _childAfterAnswer = find
        .byKey(const ValueKey('child'))
        .evaluate()
        .isNotEmpty;
    await tester.pumpAndSettle();
  }

  void thenTheGameReturns() {
    expect(_pauses, 1);
    expect(_childDuringCheck, isFalse);
    expect(_childAfterBack, isFalse);
    expect(_gameAfterBack, isTrue);
    expect(find.byKey(const ValueKey('child')), findsOneWidget);
  }

  void thenTheGameStaysHiddenAndGoesHome() {
    expect(_pauses, 1);
    expect(_childDuringCheck, isFalse);
    expect(_childAfterBack, isFalse);
    expect(_gameAfterBack, isTrue);
    expect(_childAfterAnswer, isFalse);
    expect(find.byKey(const ValueKey('child')), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  }
}
