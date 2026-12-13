import 'dart:ui';

/// Sizes of the screens that the design system does not define yet.
///
/// Spacing, radii and borders are tokens in `HexaSpacing`, `HexaRadii` and
/// `HexaBorders` (D-152). These stay here until the game screens follow the
/// design system: the TopBar has no accent dot, and the system lifts a
/// dragged piece 48 dp and grows it 15 % (HL-02 uses cells).
abstract final class AppSizes {
  /// The colored dot next to a game's name.
  static const double accentDot = 12;

  /// The side of the stack the Hexa Sort tray offers (page 34 of the
  /// design).
  static const double trayStack = 96;

  /// A slot of the tray of Hexa Fit (component PieceTray).
  static const fitSlot = Size(104, 96);

  /// How much of its slot a piece of Hexa Fit may take.
  static const double fitPieceShare = 0.7;

  /// The height written on a Hexa Sort stack, as a share of the cell's
  /// height.
  static const double stackHeightShare = 0.4;

  /// The symbol of a tile color, as a share of the cell's shortest side, and
  /// how faded its ink is (design system, «Símbolos»; RNF-51).
  static const double tileSymbolShare = 0.34;
  static const double tileSymbolOpacity = 0.5;

  /// On a Hexa Sort stack the symbol shares the top disc with the height:
  /// its size, how far it sits above the middle and how far the height sits
  /// below, all as shares of the cell's height.
  static const double sortSymbolShare = 0.3;
  static const double sortSymbolRiseShare = 0.2;
  static const double sortHeightDropShare = 0.1;

  /// The outline of a Hexa Sort stack (`stack-stroke`, 1.5 px).
  static const double stackStrokeWidth = 1.5;

  /// From the center of a level to the center of the next one in the level
  /// selection: 80 to a side and 84 up (`niveles-sort`).
  static const levelStep = Size(80, 84);

  /// The dots that join the levels of the level selection.
  static const double levelDotRadius = 1.5;

  /// From one of those dots to the next.
  static const double levelDotGap = 9;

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

  /// The handle on top of a sheet (SheetDialog: 40 × 5).
  static const sheetHandle = Size(40, 5);

  /// Under this screen height the power bar takes a single row, so the
  /// board stays large enough (RNF-51).
  static const double powerBarShortScreen = 760;

  /// How much larger the board gets when a power is used (RN-POD-42).
  static const double powerPulseSwell = 0.03;

  /// The stroke of the Bee Eye mark and of the dark edge under it
  /// (RN-HF-91).
  static const double eyeMarkStroke = 3;
  static const double eyeMarkEdge = 5;

  /// Peak pixel offset of a blocked-swipe micro-nudge.
  static const double nudgeDistance = 10;

  /// Peak scale of a merge pop (`1.0 -> 1.18 -> 1.0`).
  static const double mergePopScale = 1.18;

  /// Peak scale of a placement snap/pop on the board.
  static const double placePopScale = 1.08;

  /// Peak scale of a score marker bump when its value increases.
  static const double scoreBumpScale = 1.10;

  /// Relative vertical slide offset when an end-of-game sheet enters.
  static const double sheetSlideOffset = 0.08;

  /// Vertical foreshortening factor for an inclined 2.5D board.
  static const double sortVerticalScale = 0.78;

  /// Thickness of a 3D stack disc, as a share of the cell's height.
  static const double sortDiscThicknessShare = 0.14;

  /// Vertical step between stacked 3D discs, as a share of the cell's height.
  static const double sortLayerStepShare = 0.11;

  /// Peak parabolic arc height of a flying tile, as a share of the cell's
  /// height.
  static const double sortArcHeightShare = 1.15;

  /// Initial vertical drop distance of a placed stack, as a share of the
  /// cell's height.
  static const double sortPlaceDropShare = 0.55;

  /// Upward lift of a completed block before fading out, as a share of the
  /// cell's height.
  static const double sortGoalLiftShare = 0.75;

  /// HSL lightness reduction for the side face of a 3D disc (~18%).
  static const double sortSideDarken = 0.18;

  /// Stack height from which vertical layer spacing compresses smoothly.
  static const int sortCompressionStart = 8;

  /// Subtle squash factor when a placed stack or flying tile lands.
  static const double sortLandingSquash = 0.08;

  /// Base opacity of the ground shadow beneath 3D stacks and flying discs.
  static const double sortShadowOpacity = 0.14;

  /// Viewport width above which the app centers itself inside [maxAppWidth]
  /// (WEB-01), keeping mobile and tablet layouts full-bleed.
  static const double desktopShellBreakpoint = 840;

  /// Maximum width of the centered app shell on wide desktop/browser viewports
  /// (WEB-01), preserving mobile proportions without duplicating screens.
  static const double maxAppWidth = 520;
}
