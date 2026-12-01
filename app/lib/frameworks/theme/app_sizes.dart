/// The spacing, corner and line tokens of the design (D-66). Like the
/// colors, they live in the theme so the interface stories (T-05) adjust
/// them in one place.
abstract final class AppSizes {
  /// Between elements inside a panel, such as two tray slots.
  static const double gapSmall = 8;

  /// Inside a panel, between its edge and its content.
  static const double gapMedium = 12;

  /// Around a screen and between its slots.
  static const double gapLarge = 16;

  /// The corners of a tray slot.
  static const double radiusSmall = 16;

  /// The corners of a panel.
  static const double radiusLarge = 24;

  /// The border of the board panel.
  static const double borderWidth = 2;

  /// The colored dot next to a game's name.
  static const double accentDot = 12;

  /// The side of the stack the Hexa Sort tray offers (page 34 of the
  /// design).
  static const double trayStack = 96;

  /// The height written on a Hexa Sort stack, as a share of the cell's
  /// height.
  static const double stackHeightShare = 0.4;

  /// The outline of a Hexa Sort stack (`stack-stroke`, 1.5 px).
  static const double stackStrokeWidth = 1.5;

  /// How far above the finger a dragged piece goes, in cells, so the finger
  /// does not hide it (HL-02, page 24 of the design).
  static const double dragLiftCells = 1.5;

  /// The size of a cell of a piece, as the distance from its center to its
  /// corners, before the board is laid out (HL-02).
  static const double fallbackCellScale = 16;

  /// The dashes of the outline of an empty tray slot while its piece is
  /// dragged (page 24 of the design).
  static const double dashLength = 6;

  /// The gaps between those dashes.
  static const double dashGap = 4;
}
