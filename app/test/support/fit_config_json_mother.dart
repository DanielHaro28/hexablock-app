import 'dart:convert';
import 'dart:io';

import 'package:hexablock_app/config/hexa_fit_module.dart';

/// The configuration of Hexa Fit, `assets/config/hexa-fit.json`, as JSON
/// (D-176): the file the app ships and broken versions of it. Each method
/// gives a new map. The file is read from the folder the tests run in,
/// `app/`.
abstract final class FitConfigJsonMother {
  /// The configuration file the app ships.
  static Map<String, Object?> shipped() =>
      jsonDecode(File(HexaFitModule.configAsset).readAsStringSync())
          as Map<String, Object?>;

  /// The shipped configuration without its powers.
  static Map<String, Object?> withoutPowers() => shipped()..remove('powers');

  /// The shipped configuration with [seconds] for the Hourglass.
  static Map<String, Object?> withHourglassSeconds(Object? seconds) =>
      shipped()..['powers'] = {'hourglassSeconds': seconds};
}
