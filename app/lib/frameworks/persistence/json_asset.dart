import 'dart:convert';

import 'package:flutter/services.dart';

/// The JSON object of [asset] in [bundle], or a [FormatException] if it is
/// not one: a bundled file is checked when the app is built, so a broken
/// one is a broken build.
Future<Map<String, Object?>> readJsonAsset(
  AssetBundle bundle,
  String asset,
) async => switch (jsonDecode(await bundle.loadString(asset))) {
  final Map<String, Object?> json => json,
  _ => throw FormatException('expected a JSON object', asset),
};
