import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/gateways/api_client.dart';
import 'package:hexablock_app/config/dependencies.dart';
import 'package:hexablock_app/config/open_app.dart';
import 'package:hexablock_app/frameworks/network/dio_api_client.dart';
import 'package:hexablock_app/frameworks/network/offline_api_client.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Opening the app over a database file, as `main` does it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1): the real `registerDependencies` and the real
/// read of the device.
final class OpenAppTestApi {
  OpenAppTestApi() {
    TestWidgetsFlutterBinding.ensureInitialized();
    final directory = Directory.systemTemp.createTempSync('hexablock_boot');
    _file = File('${directory.path}/hexablock.sqlite');
    addTearDown(() async {
      try {
        directory.deleteSync(recursive: true);
      } on FileSystemException {
        // Windows may still hold the file of a database that did not open.
      }
    });
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  }

  late final File _file;
  final _progress = <double>[];
  String _baseUrl = '';
  GetIt? _app;
  Object? _error;

  /// Configures the API base URL used when opening the app.
  OpenAppTestApi givenApiBaseUrl(String baseUrl) {
    _baseUrl = baseUrl;
    return this;
  }

  /// The database of the device is not a database any more.
  OpenAppTestApi givenTheDatabaseIsDamaged() {
    _file.writeAsBytesSync(List.filled(4096, 7));
    return this;
  }

  /// Opening the app already failed because the database is damaged.
  Future<OpenAppTestApi> givenOpeningPreviouslyFailed() async {
    givenTheDatabaseIsDamaged();
    await whenTheAppIsOpened();
    thenItCannotReadTheDevice();
    return this;
  }

  /// The app is opened.
  Future<void> whenTheAppIsOpened() => _open(withoutSaving: false);

  /// The player retries opening the app in without-saving mode.
  Future<void> whenTheAppIsOpenedWithoutSaving() => _open(withoutSaving: true);

  Future<void> _open({required bool withoutSaving}) async {
    _app = null;
    _error = null;
    _progress.clear();
    try {
      final app = await openApp(
        rootBundle,
        logger: FakeLogger(),
        report: (progress, [_]) => _progress.add(progress),
        register: (getIt, bundle) => registerDependencies(
          getIt,
          bundle,
          databaseExecutor: NativeDatabase(_file),
          logger: FakeLogger(),
          sessions: InMemorySessionStore(),
          connectivity: FakeConnectivity(),
          baseUrl: _baseUrl,
          withoutSaving: withoutSaving,
        ),
      );
      _app = app;
      addTearDown(app.reset);
    } on Object catch (error) {
      _error = error;
    }
  }

  /// The app opened with the guest of the device, after it said how far it
  /// was.
  Future<void> thenTheAppOpens() async {
    expect(_error, isNull);
    final app = _app ?? fail('The app did not open');
    final profile = await app<IProfileRepository>().active();
    expect(profile.id, ProfileId.guest);
    expect(_progress.last, 1);
  }

  /// The app did not open because the device cannot be read.
  void thenItCannotReadTheDevice() {
    expect(_app, isNull);
    expect(_error, isA<PersistenceException>());
  }

  /// The damaged file is exactly as it was: nothing wrote over it.
  void thenTheDatabaseWasNotTouched() {
    expect(_file.readAsBytesSync(), List.filled(4096, 7));
  }

  /// The app wired the online [DioApiClient] for network requests.
  void thenTheOnlineApiClientIsActive() => _expectApiClient<DioApiClient>();

  /// The app wired the [OfflineApiClient] so no network requests are sent.
  void thenTheOfflineApiClientIsActive() =>
      _expectApiClient<OfflineApiClient>();

  void _expectApiClient<T extends ApiClient>() {
    expect(_error, isNull);
    final app = _app ?? fail('The app did not open');
    expect(app<ApiClient>(), isA<T>());
  }
}
