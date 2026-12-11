import '../economy.dart';

/// The economy configuration of this version of the app (RN-ECO-11, 14,
/// RN-POD-10), with an identical copy in the API.
///
/// The file ships with the app: if it does not pass its checks, the
/// adapter throws a [FormatException], a packaging error that the tests
/// catch before a release, like the other configuration files it ships.
abstract interface class IEconomyConfig {
  /// The configuration, already checked.
  Future<EconomyConfig> read();
}
