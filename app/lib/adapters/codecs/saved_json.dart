import 'package:hexa_engine/hexa_engine.dart';

/// Reading the JSON of a saved game: what does not have the expected shape
/// or is refused by the domain is a [FormatException] that repeats nothing
/// of what was read.
Never invalidSavedGame() => throw const FormatException('invalid saved game');

/// What [read] returns; anything it throws means the saved game is not
/// valid, whether the JSON or a constructor of the domain refused it.
T readSaved<T>(T Function() read) {
  try {
    return read();
  } catch (_) {
    invalidSavedGame();
  }
}

/// [json] as an integer.
int readInt(Object? json) => switch (json) {
  final int value => value,
  _ => invalidSavedGame(),
};

/// [json] as a text.
String readText(Object? json) => switch (json) {
  final String value => value,
  _ => invalidSavedGame(),
};

/// [json] as a list.
List<Object?> readList(Object? json) => switch (json) {
  final List<Object?> value => value,
  _ => invalidSavedGame(),
};

/// The generator with the state written in [json], which then draws what it
/// would have drawn (RN-COM-42). Its state is never zero.
Xorshift32 readRandom(Object? json) => switch (json) {
  final int state when state != 0 => Xorshift32(state),
  _ => invalidSavedGame(),
};
