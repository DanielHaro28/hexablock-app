import 'dart:convert';

import 'package:flutter/services.dart';

/// An asset bundle in memory for the tests (D-56): it serves [files], by
/// path, and the manifest that lists them, as a built app does.
///
/// It lives here and not in `hexa_test_support`, which is pure Dart and
/// cannot depend on Flutter.
final class FakeAssetBundle extends CachingAssetBundle {
  /// A bundle with [files], each path mapped to its text.
  FakeAssetBundle(Map<String, String> files) : _files = Map.of(files);

  static const _manifest = 'AssetManifest.bin';

  final Map<String, String> _files;

  @override
  Future<ByteData> load(String key) async {
    if (key == _manifest) {
      return const StandardMessageCodec().encodeMessage({
        for (final path in _files.keys)
          path: [
            {'asset': path},
          ],
      })!;
    }
    final text = _files[key];
    if (text == null) throw StateError('no asset $key');
    return ByteData.sublistView(utf8.encode(text));
  }
}
