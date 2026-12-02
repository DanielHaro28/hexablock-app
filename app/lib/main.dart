import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';

import 'config/dependencies.dart';
import 'frameworks/platform/error_handlers.dart';
import 'frameworks/platform/platform_logger.dart';
import 'frameworks/ui/hexablock_app.dart';
import 'frameworks/ui/navigation/app_navigator.dart';

/// Composition root (layer 4, ARQ-03 §6).
///
/// It sends the errors outside the use cases to the log first (D-163), so
/// a failure while starting is logged too. Then it registers the
/// topologies, the variant modules and the navigator, and opens the home
/// screen (NAV-01).
Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final logger = PlatformLogger(verbose: kDebugMode);
  installErrorHandlers(logger, binding.platformDispatcher, verbose: kDebugMode);
  final getIt = GetIt.instance;
  await registerDependencies(getIt, rootBundle, logger: logger);
  runApp(HexaBlockApp(home: getIt<AppNavigator>().home));
}
