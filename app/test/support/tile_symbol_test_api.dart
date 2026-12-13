import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexablock_app/adapters/mappers/contract_values.dart';
import 'package:hexablock_app/adapters/presentation/game/coord_key_codec.dart';
import 'package:hexablock_app/adapters/presentation/game/game_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/hexa_lines/lines_presentation_models.dart';
import 'package:hexablock_app/adapters/presentation/hexa_sort/sort_presentation_models.dart';
import 'package:hexablock_app/frameworks/theme/app_sizes.dart';
import 'package:hexablock_app/frameworks/theme/hexa_colors.dart';
import 'package:hexablock_app/frameworks/ui/board/board_geometry.dart';
import 'package:hexablock_app/frameworks/ui/board/board_surface.dart';
import 'package:hexablock_app/frameworks/ui/board/cells_painter.dart';
import 'package:hexablock_app/frameworks/ui/board/tile_symbol_painter.dart';
import 'package:hexablock_app/frameworks/ui/hexa_fit/fit_cell_painter.dart';
import 'package:hexablock_app/frameworks/ui/hexa_lines/lines_cell_painter.dart';
import 'package:hexablock_app/frameworks/ui/hexa_sort/sort_animation_painter.dart';
import 'package:hexablock_app/frameworks/ui/hexa_sort/sort_cell_painter.dart';
import 'package:hexablock_app/frameworks/ui/hexa_sort/sort_disc_painter.dart';
import 'package:hexablock_app/frameworks/ui/hexa_sort/sort_move_timeline.dart';
import 'package:hexablock_app/frameworks/ui/topologies/hex_layout.dart';
import 'package:hexablock_app/frameworks/ui/topologies/keyed_topology_layout.dart';

/// Testing API of the tile symbols: what each color draws on a cell
/// (RNF-51, D-147). The pictures are read pixel by pixel.
final class TileSymbolTestApi {
  static const int _side = 120;
  static const double _symbolSize = 40;
  static const Offset _middle = Offset(_side / 2, _side / 2);

  /// A pointy hexagon that fills most of the picture.
  static const List<Offset> _hexagon = [
    Offset(60, 10),
    Offset(103, 35),
    Offset(103, 85),
    Offset(60, 110),
    Offset(17, 85),
    Offset(17, 35),
  ];

  static final _codec = CoordKeyCodec<HexCoord>(
    (cell) => HexCoord(cell[0], cell[1]),
    (coord) => [coord.q, coord.r],
  );

  TileSymbolPainter _symbolPainter = const TileSymbolPainter(visible: true);
  Uint32List? _picture;
  Offset _animatedCenter = Offset.zero;
  double _animatedCellHeight = 0;
  final Map<String, TileSymbol?> _symbols = {};
  final List<Uint32List> _pictures = [];

  /// The player chose to hide the symbols.
  TileSymbolTestApi givenTheSymbolsAreHidden() {
    _symbolPainter = const TileSymbolPainter(visible: false);
    return this;
  }

  /// Asks which symbol each of [colorNames] has.
  void whenAskingTheSymbolsOf(List<String> colorNames) {
    for (final name in colorNames) {
      _symbols[name] = TileSymbolPainter.symbolOf(name);
    }
  }

  /// Asks which symbol each color a level may name has.
  void whenAskingTheSymbolsOfTheContractColors() =>
      whenAskingTheSymbolsOf(contractColors.toList());

  /// Draws alone the symbol of each of [colorNames].
  Future<void> whenDrawingTheSymbolsOf(List<String> colorNames) async {
    for (final name in colorNames) {
      _pictures.add(
        await _render(
          (canvas) => _symbolPainter.paint(
            canvas,
            center: _middle,
            size: _symbolSize,
            colorName: name,
            ink: HexaColors.crema.ink,
          ),
        ),
      );
    }
  }

  /// Draws a Hexa Lines cell of the color [colorName], or empty if `null`.
  Future<void> whenDrawingALinesCell(String? colorName) async {
    _picture = await _render(
      (canvas) =>
          LinesCellPainter(HexaColors.crema, _symbolPainter).paintPolygon(
            canvas,
            _hexagon,
            _outline(),
            colorName == null ? null : LinesColorVisual(colorName),
          ),
    );
  }

  /// Draws a Hexa Fit cell covered by a piece of the color [colorName], or
  /// empty if `null`.
  Future<void> whenDrawingAFitCell(String? colorName) async {
    _picture = await _render(
      (canvas) =>
          FitCellPainter(
            [colorName ?? ''],
            HexaColors.crema,
            _symbolPainter,
          ).paintPolygon(
            canvas,
            _hexagon,
            _outline(),
            colorName == null ? null : 0,
          ),
    );
  }

  /// Draws a Hexa Sort stack of one tile of [colorName], as on the board.
  Future<void> whenDrawingASortStack(String colorName) async {
    _picture = await _render(
      (canvas) =>
          SortCellPainter(HexaColors.crema, _symbolPainter).paintPolygon(
            canvas,
            _hexagon,
            _outline(),
            SortStackVisual([SortTileColorVisual(colorName)]),
          ),
    );
  }

  /// Draws a Hexa Sort stack of one tile of [colorName], as in the tray.
  Future<void> whenDrawingAFlatSortStack(String colorName) async {
    _picture = await _render(
      (canvas) => SortCellPainter(HexaColors.crema, _symbolPainter).paintCell(
        canvas,
        _outline(),
        SortStackVisual([SortTileColorVisual(colorName)]),
      ),
    );
  }

  /// Draws the start of the flight of a [colorName] tile between two stacks.
  Future<void> whenDrawingAFlyingSortTile(String colorName) async {
    const from = '[0,0]';
    const to = '[1,0]';
    final color = SortTileColorVisual(colorName);
    await _renderSortAnimation(
      cells: const [from, to],
      before: {
        from: SortStackVisual([color, color]),
        to: SortStackVisual([color]),
      },
      after: {
        from: SortStackVisual([color]),
        to: SortStackVisual([color, color]),
      },
      event: SortStackTransferredVisual(from, to, color, 1),
    );
  }

  /// Draws the start of a completed goal of [colorName] leaving the board.
  Future<void> whenDrawingACompletedSortGoal(String colorName) async {
    const cell = '[0,0]';
    final color = SortTileColorVisual(colorName);
    await _renderSortAnimation(
      cells: const [cell],
      before: {
        cell: SortStackVisual([color, color]),
      },
      after: const {},
      event: SortGoalCompletedVisual(cell, color, 2),
    );
  }

  /// [colorName] has [symbol], or none if `null`.
  void thenTheSymbolIs(String colorName, TileSymbol? symbol) {
    expect(_symbols[colorName], symbol, reason: colorName);
  }

  /// Every color asked about has a symbol and no two share it.
  void thenEveryColorHasItsOwnSymbol() {
    expect(_symbols.values, isNot(contains(null)));
    expect(_symbols.values.toSet(), hasLength(_symbols.length));
  }

  /// Every picture drawn has something and no two are the same.
  void thenEverySymbolLooksDifferent() {
    for (final picture in _pictures) {
      expect(picture.any((pixel) => pixel != 0), isTrue);
    }
    final shapes = {for (final picture in _pictures) picture.join(',')};
    expect(shapes, hasLength(_pictures.length));
  }

  /// Nothing was drawn.
  void thenNothingIsDrawn() {
    expect(_pictures.single.every((pixel) => pixel == 0), isTrue);
  }

  /// The upper middle of the hexagon, where the symbol of a stack goes, is
  /// one plain color.
  void thenTheStackShowsNoSymbol() {
    expect(_colorsIn(const Rect.fromLTRB(48, 30, 72, 48)), 1);
  }

  /// The upper middle of the hexagon, where the symbol of a stack goes, is
  /// not one plain color.
  void thenTheStackShowsASymbol() {
    expect(_colorsIn(const Rect.fromLTRB(48, 30, 72, 48)), greaterThan(1));
  }

  /// The middle of the hexagon is not one plain color.
  void thenTheCellShowsASymbol() {
    expect(_colorsIn(const Rect.fromLTRB(45, 45, 75, 75)), greaterThan(1));
  }

  /// The middle of the hexagon is one plain color.
  void thenTheCellIsPlain() {
    expect(_colorsIn(const Rect.fromLTRB(45, 45, 75, 75)), 1);
  }

  /// The top disc the animation started on, the second of its stack, shows a
  /// symbol.
  void thenTheAnimatedTileShowsASymbol() {
    final height =
        _animatedCellHeight * AppSizes.sortSymbolRiseShare +
        SortDiscPainter.layerOffset(1, _animatedCellHeight);
    final at = _animatedCenter - Offset(0, height);
    expect(_colorsIn(Rect.fromCircle(center: at, radius: 5)), greaterThan(1));
  }

  Future<void> _renderSortAnimation({
    required List<String> cells,
    required Map<String, SortStackVisual> before,
    required Map<String, SortStackVisual> after,
    required SortEventVisual event,
  }) async {
    final geometry = BoardGeometry.fit(
      KeyedTopologyLayout(const HexLayout(), _codec),
      cells,
      const Size.square(_side * 1.0),
      verticalScale: AppSizes.sortVerticalScale,
    );
    BoardSurface<String, SortStackVisual> surface(
      Map<String, SortStackVisual> stacks,
    ) => BoardSurface.fromEntries(cells, (cell) => stacks[cell]);
    final timeline = SortMoveTimeline.of(surface(before), surface(after), [
      VariantEventViewModel<SortEventVisual>(event),
    ]);
    _animatedCenter = geometry.centerOf(cells.first);
    _animatedCellHeight = SortDiscPainter.polygonBounds(
      geometry.polygonOf(cells.first, gap: CellsPainter.gap),
    ).height;
    _picture = await _render(
      (canvas) => SortAnimationPainter(
        geometry: geometry,
        timeline: timeline!,
        progress: 0,
        cellPainter: SortCellPainter(HexaColors.crema, _symbolPainter),
        colors: HexaColors.crema,
        symbols: _symbolPainter,
      ).paint(canvas, const Size.square(_side * 1.0)),
    );
  }

  Path _outline() => Path()..addPolygon(_hexagon, true);

  int _colorsIn(Rect area) {
    final colors = <int>{};
    for (var y = area.top.toInt(); y < area.bottom; y++) {
      for (var x = area.left.toInt(); x < area.right; x++) {
        colors.add(_picture![y * _side + x]);
      }
    }
    return colors.length;
  }

  Future<Uint32List> _render(void Function(Canvas canvas) draw) async {
    final recorder = PictureRecorder();
    draw(Canvas(recorder));
    final picture = recorder.endRecording();
    final image = await picture.toImage(_side, _side);
    final bytes = await image.toByteData();
    image.dispose();
    picture.dispose();
    return Uint32List.fromList(bytes!.buffer.asUint32List());
  }
}
