import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/settings/settings_cubit.dart';
import 'package:hexablock_app/frameworks/audio/audio_facade.dart';
import 'package:hexablock_app/frameworks/ui/hexablock_app.dart';
import 'package:material_ui/material_ui.dart';

/// The key of the menu a screen is opened over.
const menuKey = ValueKey<String>('test-menu');

/// Opens [screen] as the app does, over a menu, so a test sees the player go
/// back to it.
Future<void> openOverTheMenu(
  WidgetTester tester,
  Widget screen, {
  AudioFacade? audio,
  SettingsCubit? settings,
}) async {
  await tester.pumpWidget(
    HexaBlockApp(
      audio: audio,
      settings: settings,
      home: const SizedBox.expand(key: menuKey),
    ),
  );
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .push(MaterialPageRoute<void>(builder: (_) => screen));
  await tester.pumpAndSettle();
}
