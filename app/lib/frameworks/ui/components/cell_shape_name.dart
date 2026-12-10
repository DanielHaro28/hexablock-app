import '../../l10n/app_localizations.dart';

/// The name of the cell shape whose topology id is [id] (RN-TOP-30), or the
/// id itself for a shape without a name yet.
String cellShapeName(AppLocalizations texts, String id) => switch (id) {
  'hex' => texts.shapeHexagons,
  'square' => texts.shapeSquares,
  'triangle' => texts.shapeTriangles,
  'cube' => texts.shapeCubes,
  _ => id,
};
