// Grid layout for Box: column tracks (fr / px / auto), column + row spans, gaps, item alignment.
// A small render object instead of a package: it never asks children for intrinsic sizes, so
// boxes (which use LayoutBuilder) can sit in a grid at any depth.
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

class GridTrack {
  const GridTrack(this.kind, this.value);
  final String kind; // fr | px | auto
  final double value;

  /// "1fr 2fr 100px auto"; empty → `columns` equal columns.
  static List<GridTrack> parse(String template, int columns) {
    final out = <GridTrack>[];
    for (final t in template.trim().split(RegExp(r'\s+'))) {
      if (t == 'auto') {
        out.add(const GridTrack('auto', 0));
      } else if (t.endsWith('fr')) {
        out.add(GridTrack('fr', double.tryParse(t.substring(0, t.length - 2)) ?? 1));
      } else if (t.endsWith('px')) {
        out.add(GridTrack('px', double.tryParse(t.substring(0, t.length - 2)) ?? 0));
      }
    }
    return out.isNotEmpty ? out : List.filled(columns.clamp(1, 12), const GridTrack('fr', 1));
  }
}

/// Where one child sits: start row / column and spans.
class GridCell {
  const GridCell(this.row, this.col, this.rowSpan, this.colSpan);
  final int row, col, rowSpan, colSpan;
}

/// CSS-like auto placement (row by row, optionally dense; or column by column).
List<GridCell> placeGrid(List<(int, int)> spans, int cols, {bool dense = false, bool byColumn = false}) {
  if (byColumn) {
    final rows = math.max(1, (spans.length / cols).ceil());
    return [for (var i = 0; i < spans.length; i++) GridCell(i % rows, i ~/ rows, 1, 1)];
  }
  final taken = <int, Set<int>>{};
  bool free(int r, int c, int w, int h) {
    if (c + w > cols) return false;
    for (var y = r; y < r + h; y++) {
      for (var x = c; x < c + w; x++) {
        if (taken[y]?.contains(x) ?? false) return false;
      }
    }
    return true;
  }

  final out = <GridCell>[];
  var curR = 0, curC = 0;
  for (final (cs, rs) in spans) {
    final w = cs.clamp(1, cols);
    final h = rs.clamp(1, 12);
    var r = dense ? 0 : curR, c = dense ? 0 : curC;
    while (!free(r, c, w, h)) {
      c++;
      if (c + w > cols) {
        c = 0;
        r++;
      }
    }
    for (var y = r; y < r + h; y++) {
      for (var x = c; x < c + w; x++) {
        (taken[y] ??= <int>{}).add(x);
      }
    }
    out.add(GridCell(r, c, h, w));
    curR = r;
    curC = c + w;
  }
  return out;
}

class BoxGrid extends MultiChildRenderObjectWidget {
  const BoxGrid({
    super.key,
    required this.tracks,
    required this.cells,
    required this.aligns,
    this.rowHeight,
    this.colGap = 0,
    this.rowGap = 0,
    required super.children,
  });
  final List<GridTrack> tracks;
  final List<GridCell> cells;
  final List<(String, String)> aligns; // per child: horizontal, vertical (start | center | end | stretch)
  final double? rowHeight;
  final double colGap, rowGap;

  @override
  RenderBoxGrid createRenderObject(BuildContext context) =>
      RenderBoxGrid(tracks, cells, aligns, rowHeight, colGap, rowGap);

  @override
  void updateRenderObject(BuildContext context, RenderBoxGrid r) {
    r
      ..tracks = tracks
      ..cells = cells
      ..aligns = aligns
      ..rowHeight = rowHeight
      ..colGap = colGap
      ..rowGap = rowGap
      ..markNeedsLayout();
  }
}

class _GridData extends ContainerBoxParentData<RenderBox> {}

class RenderBoxGrid extends RenderBox
    with ContainerRenderObjectMixin<RenderBox, _GridData>, RenderBoxContainerDefaultsMixin<RenderBox, _GridData> {
  RenderBoxGrid(this.tracks, this.cells, this.aligns, this.rowHeight, this.colGap, this.rowGap);
  List<GridTrack> tracks;
  List<GridCell> cells;
  List<(String, String)> aligns;
  double? rowHeight;
  double colGap, rowGap;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _GridData) child.parentData = _GridData();
  }

  @override
  void performLayout() {
    final kids = getChildrenAsList();
    final n = math.min(kids.length, cells.length);
    final cols = tracks.length;
    final bounded = constraints.hasBoundedWidth;
    final avail = bounded ? constraints.maxWidth : double.infinity;

    // 1. Column widths: px fixed, auto = widest single-column child, fr share what is left.
    final widths = List<double>.filled(cols, 0);
    final looseCols = <int>{
      for (var i = 0; i < cols; i++)
        if (tracks[i].kind == 'auto' || (tracks[i].kind == 'fr' && !bounded)) i,
    };
    for (var i = 0; i < cols; i++) {
      if (tracks[i].kind == 'px') widths[i] = tracks[i].value;
    }
    for (var k = 0; k < n; k++) {
      final c = cells[k];
      if (c.colSpan == 1 && looseCols.contains(c.col)) {
        kids[k].layout(BoxConstraints(maxWidth: bounded ? avail : double.infinity), parentUsesSize: true);
        widths[c.col] = math.max(widths[c.col], kids[k].size.width);
      }
    }
    if (bounded) {
      final used = widths.fold<double>(0, (a, b) => a + b) + colGap * (cols - 1);
      final frTotal = [for (var i = 0; i < cols; i++) if (tracks[i].kind == 'fr') tracks[i].value].fold<double>(0, (a, b) => a + b);
      final left = math.max(0.0, avail - used);
      for (var i = 0; i < cols; i++) {
        if (tracks[i].kind == 'fr') widths[i] = frTotal == 0 ? 0 : left * tracks[i].value / frTotal;
      }
    }
    final xs = <double>[0];
    for (var i = 0; i < cols; i++) {
      xs.add(xs.last + widths[i] + (i < cols - 1 ? colGap : 0));
    }
    double spanWidth(GridCell c) => xs[c.col + c.colSpan] - xs[c.col] - (c.col + c.colSpan < cols ? colGap : 0);

    // 2. Lay children out in their column span; rows grow to the tallest child.
    final rowsCount = n == 0 ? 0 : [for (var k = 0; k < n; k++) cells[k].row + cells[k].rowSpan].reduce(math.max);
    final heights = List<double>.filled(rowsCount, rowHeight ?? 0);
    for (var k = 0; k < n; k++) {
      final c = cells[k];
      final w = spanWidth(c);
      final stretchX = aligns[k].$1 == 'stretch';
      kids[k].layout(
        BoxConstraints(minWidth: stretchX ? w : 0, maxWidth: w, maxHeight: rowHeight != null ? rowHeight! * c.rowSpan + rowGap * (c.rowSpan - 1) : double.infinity),
        parentUsesSize: true,
      );
      if (rowHeight == null && c.rowSpan == 1) heights[c.row] = math.max(heights[c.row], kids[k].size.height);
    }
    if (rowHeight == null) {
      // Children spanning rows: if taller than their rows, the last row grows.
      for (var k = 0; k < n; k++) {
        final c = cells[k];
        if (c.rowSpan == 1) continue;
        var have = rowGap * (c.rowSpan - 1);
        for (var r = c.row; r < c.row + c.rowSpan; r++) {
          have += heights[r];
        }
        final need = kids[k].size.height - have;
        if (need > 0) heights[c.row + c.rowSpan - 1] += need;
      }
    }
    final ys = <double>[0];
    for (var r = 0; r < rowsCount; r++) {
      ys.add(ys.last + heights[r] + (r < rowsCount - 1 ? rowGap : 0));
    }

    // 3. Stretch vertically, then place within the cell.
    for (var k = 0; k < n; k++) {
      final c = cells[k];
      final w = spanWidth(c);
      final h = ys[c.row + c.rowSpan] - ys[c.row] - (c.row + c.rowSpan < rowsCount ? rowGap : 0);
      final (ax, ay) = aligns[k];
      if (ay == 'stretch' && (kids[k].size.height - h).abs() > 0.5) {
        kids[k].layout(BoxConstraints(minWidth: ax == 'stretch' ? w : 0, maxWidth: w, minHeight: h, maxHeight: h), parentUsesSize: true);
      }
      final s = kids[k].size;
      double off(String a, double space) => a == 'center' ? space / 2 : a == 'end' ? space : 0;
      (kids[k].parentData as _GridData).offset = Offset(xs[c.col] + off(ax, w - s.width), ys[c.row] + off(ay, h - s.height));
    }
    for (var k = n; k < kids.length; k++) {
      kids[k].layout(const BoxConstraints.tightFor(width: 0, height: 0));
    }
    final totalW = cols == 0 ? 0.0 : xs.last;
    size = constraints.constrain(Size(bounded ? math.max(totalW, constraints.minWidth) : totalW, rowsCount == 0 ? 0 : ys.last));
  }

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => defaultHitTestChildren(result, position: position);
}
