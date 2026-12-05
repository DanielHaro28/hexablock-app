import 'dart:convert';

/// [json] as it comes back from the text the device keeps, with the types
/// `jsonDecode` gives.
Map<String, Object?> asSaved(Map<String, Object?> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, Object?>;
