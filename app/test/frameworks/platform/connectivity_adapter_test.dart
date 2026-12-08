import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/connectivity_test_api.dart';

/// Whether the device has a network, through `connectivity_plus` (API-08).
void main() {
  group('RN-COM-85', () {
    test('should_be_offline_when_the_device_has_no_connection', () async {
      // Arrange
      final network = ConnectivityTestApi().givenTheDeviceHas([
        ConnectivityResult.none,
      ]);

      // Act
      await network.whenTheNetworkIsChecked();

      // Assert
      network.thenTheDeviceIsOffline();
    });
  });

  group('RN-COM-86', () {
    test('should_be_online_when_the_device_has_mobile_data', () async {
      // Arrange
      final network = ConnectivityTestApi().givenTheDeviceHas([
        ConnectivityResult.mobile,
      ]);

      // Act
      await network.whenTheNetworkIsChecked();

      // Assert
      network.thenTheDeviceIsOnline();
    });

    test('should_be_online_when_any_of_its_connections_is_up', () async {
      // Arrange
      final network = ConnectivityTestApi().givenTheDeviceHas([
        ConnectivityResult.vpn,
        ConnectivityResult.wifi,
      ]);

      // Act
      await network.whenTheNetworkIsChecked();

      // Assert
      network.thenTheDeviceIsOnline();
    });

    test('should_hear_each_change_once_when_the_connections_change_but_not_the_network', () async {
      // Arrange
      final network = ConnectivityTestApi().givenThePlatformReports([
        [ConnectivityResult.none],
        [ConnectivityResult.wifi],
        [ConnectivityResult.wifi, ConnectivityResult.mobile],
        [ConnectivityResult.mobile],
        [ConnectivityResult.none],
      ]);

      // Act
      await network.whenTheChangesAreHeard();

      // Assert
      network.thenTheChangesAre([false, true, false]);
    });
  });

  group('API-08', () {
    test('should_be_online_when_the_platform_cannot_tell', () async {
      // Arrange
      final network = ConnectivityTestApi().givenThePlatformCannotTell();

      // Act
      await network.whenTheNetworkIsChecked();

      // Assert
      network.thenTheDeviceIsOnline();
    });

    test(
      'should_keep_hearing_the_changes_when_the_platform_fails_once',
      () async {
        // Arrange
        final network = ConnectivityTestApi().givenThePlatformReports([
          [ConnectivityResult.none],
          PlatformException(code: 'unavailable'),
          [ConnectivityResult.wifi],
        ]);

        // Act
        await network.whenTheChangesAreHeard();

        // Assert
        network.thenTheChangesAre([false, true]);
      },
    );
  });
}
