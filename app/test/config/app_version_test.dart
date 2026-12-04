import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/config/app_version.dart';

void main() {
  group('NAV-03', () {
    test('should_match_the_pubspec_version_when_the_settings_show_it', () {
      // Arrange
      final pubspec = File('pubspec.yaml').readAsStringSync();

      // Act
      final declared = RegExp(
        r'^version:\s*([^+\s]+)',
        multiLine: true,
      ).firstMatch(pubspec)?.group(1);

      // Assert
      expect(appVersion, declared);
    });
  });
}
