// Charts and data components: bar, line, area, pie, scatter, radar, funnel, heatmap, tree map, gauge, candlestick,
// data table, pivot table, kanban, gantt, org chart, workflow and network graph.
// Props and defaults match shared/components.js; the web look is in web/src/ChartLeaves.jsx and the maths in charts.dart.
part of 'leaves.dart';

const _ink = Color(0xFF0F172A), _ink2 = Color(0xFF64748B), _gridC = Color(0xFFE2E8F0), _surface = Colors.white;

Widget? _chartLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  final color = _c(p, 'color') ?? primary;
  switch (type) {
    case 'barchart':
      return _barChart(p, color);
    case 'linechart':
      return _lineChart(p, color, area: false);
    case 'areachart':
      return _lineChart(p, color, area: true);
    case 'piechart':
      return _pieChart(p, color);
    case 'scatterchart':
      return _scatterChart(p, color);
    case 'radarchart':
      return _radarChart(p, color);
    case 'funnelchart':
      return _funnelChart(p, color);
    case 'heatmap':
      return _heatmap(p);
    case 'treemap':
      return _treemap(p);
    case 'gauge':
      return _gauge(p, color);
    case 'candlestick':
      return _candlestick(p);
    case 'datatable':
      return _DataTableLeaf(p: p, color: color);
    case 'pivottable':
      return _pivotTable(p, color);
    case 'kanban':
      return _Kanban(p: p, color: color);
    case 'gantt':
      return _gantt(p, color);
    case 'orgchart':
      return _orgChart(p, env, color);
    case 'workflow':
      return _workflow(p, color);
    case 'networkgraph':
      return _networkGraph(p, color);
  }
  return null;
}

Color _hx(String h) => Color(hexArgb(h));
String _hexOf(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
Color _seriesColor(int i, int n, Color color) => n == 1 ? color : Color(palette[i % 8]);
String _short(String s, int n) => s.length > n ? '${s.substring(0, n - 1)}…' : s;

/// One line of text on the canvas, vertically centred on [at].
void _txt(Canvas c, String s, Offset at, {double size = 10, Color color = _ink2, TextAlign align = TextAlign.left, FontWeight? weight, double? maxWidth}) {
  final tp = TextPainter(
    text: TextSpan(text: s, style: TextStyle(fontSize: size, color: color, fontWeight: weight)),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth ?? double.infinity);
  final dx = align == TextAlign.center ? at.dx - tp.width / 2 : align == TextAlign.right ? at.dx - tp.width : at.dx;
  tp.paint(c, Offset(dx, at.dy - tp.height / 2));
}

typedef _Tip = (Offset, String, List<(String, String, Color?)>);

/// Title, legend, the drawing (tap shows values), and a Table view of the same numbers.
class _ChartShell extends StatefulWidget {
  const _ChartShell({
    required this.title,
    required this.height,
    required this.painter,
    required this.table,
    this.legend = const [],
    this.hit,
    this.tip,
    this.label = 'Chart',
    this.below,
  });
  final String title;
  final double height;
  final CustomPainter Function(int? hi) painter;
  final (List<String>, List<List<String>>) table;
  final List<(String, Color, bool)> legend;
  final int? Function(Offset p, Size s)? hit;
  final _Tip? Function(int hi, Size s)? tip;
  final String label;
  final Widget Function(int? hi, ValueChanged<int?> setHi)? below;

  @override
  State<_ChartShell> createState() => _ChartShellState();
}

class _ChartShellState extends State<_ChartShell> {
  int? hi;
  bool asTable = false;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text(w.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink))),
        ChoiceChip(
          label: Text(asTable ? 'Chart' : 'Table', style: const TextStyle(fontSize: 12)),
          selected: asTable,
          visualDensity: VisualDensity.compact,
          showCheckmark: false,
          onSelected: (v) => setState(() => asTable = v),
        ),
      ]),
      if (w.legend.length > 1 && !asTable)
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 6),
          child: Wrap(spacing: 12, runSpacing: 4, children: [
            for (final (name, c, hollow) in w.legend)
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 10, height: 10, decoration: BoxDecoration(color: hollow ? _surface : c, border: hollow ? Border.all(color: c, width: 2) : null, borderRadius: BorderRadius.circular(3))),
                const SizedBox(width: 6),
                Text(name, style: const TextStyle(fontSize: 12, color: Color(0xFF334155))),
              ]),
          ]),
        ),
      if (asTable)
        _MiniTable(head: w.table.$1, rows: w.table.$2)
      else
        LayoutBuilder(builder: (context, box) {
          final size = Size(box.maxWidth, w.height);
          final tip = hi != null ? w.tip?.call(hi!, size) : null;
          return Semantics(
            label: w.label,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: w.hit == null ? null : (d) => setState(() => hi = w.hit!(d.localPosition, size)),
              child: SizedBox(
                width: size.width,
                height: size.height,
                child: Stack(clipBehavior: Clip.none, children: [
                  CustomPaint(size: size, painter: w.painter(hi)),
                  if (tip != null) _tipAt(tip, size),
                ]),
              ),
            ),
          );
        }),
      if (w.below != null) w.below!(hi, (v) => setState(() => hi = v)),
    ]);
  }
}

Widget _tipAt(_Tip tip, Size size) {
  final (at, head, lines) = tip;
  final right = at.dx > size.width * .6;
  final box = Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
    decoration: BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: _gridC),
      boxShadow: const [BoxShadow(color: Color(0x240F172A), blurRadius: 18, offset: Offset(0, 6))],
    ),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (head.isNotEmpty) Text(head, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _ink)),
      for (final (name, val, c) in lines)
        Row(mainAxisSize: MainAxisSize.min, children: [
          if (c != null) ...[Container(width: 9, height: 9, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2))), const SizedBox(width: 6)],
          if (name.isNotEmpty) ...[Text(name, style: const TextStyle(fontSize: 12, color: _ink2)), const SizedBox(width: 8)],
          Text(val, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _ink)),
        ]),
    ]),
  );
  final top = (at.dy - 24).clamp(-8.0, math.max(-8.0, size.height - 40)).toDouble();
  return right ? Positioned(right: size.width - at.dx + 10, top: top, child: IgnorePointer(child: box)) : Positioned(left: at.dx + 10, top: top, child: IgnorePointer(child: box));
}

class _MiniTable extends StatelessWidget {
  const _MiniTable({required this.head, required this.rows});
  final List<String> head;
  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    const pad = EdgeInsets.symmetric(horizontal: 10, vertical: 8);
    return Container(
      decoration: BoxDecoration(border: Border.all(color: _gridC), borderRadius: BorderRadius.circular(10)),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          border: const TableBorder(horizontalInside: BorderSide(color: Color(0xFFF1F5F9))),
          children: [
            TableRow(
              decoration: const BoxDecoration(color: Color(0xFFF8FAFC)),
              children: [for (final h in head) Padding(padding: pad, child: Text(h, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF475569))))],
            ),
            for (final r in rows)
              TableRow(children: [
                for (var j = 0; j < head.length; j++)
                  Padding(padding: pad, child: Text(j < r.length ? r[j] : '', style: TextStyle(fontSize: 13, fontWeight: j == 0 ? FontWeight.w600 : null, color: _ink))),
              ]),
          ],
        ),
      ),
    );
  }
}

/* ---------- cartesian helpers ---------- */

class _Axis {
  _Axis(this.t, this.top, this.bottom, this.left, this.labels);
  final Ticks t;
  final double top, bottom, left;
  final List<String> labels;
  double y(double v) => bottom - (v - t.min) / (t.max - t.min == 0 ? 1 : t.max - t.min) * (bottom - top);
}

_Axis _axisFor(double min, double max, double top, double bottom, String pre, String suf, {Ticks? ticks}) {
  final t = ticks ?? niceTicks(min, max);
  final labels = [for (final k in t.ticks) fmtNum(k, pre, suf)];
  final left = 8 + labels.map((l) => l.length).fold<int>(0, (a, b) => a > b ? a : b) * 6.0;
  return _Axis(t, top, bottom, left, labels);
}

void _paintGrid(Canvas c, _Axis ax, double right) {
  for (var i = 0; i < ax.t.ticks.length; i++) {
    final k = ax.t.ticks[i];
    final y = ax.y(k);
    c.drawLine(Offset(ax.left, y), Offset(right, y), Paint()..color = k == 0 && ax.t.min < 0 ? const Color(0xFF94A3B8) : _gridC);
    _txt(c, ax.labels[i], Offset(ax.left - 6, y), align: TextAlign.right);
  }
}

void _paintXLabels(Canvas c, List<String> labels, double Function(int) x, double y) {
  final every = (labels.length / 8).ceil().clamp(1, 1000);
  for (var i = 0; i < labels.length; i += every) {
    _txt(c, _short(labels[i], 8), Offset(x(i), y), align: TextAlign.center);
  }
}

/// Bar with a 4px rounded data end, square at the baseline.
RRect _bar(Rect r, {required bool vertical, required bool positive, bool round = true}) {
  final rad = round ? Radius.circular(math.min(4, math.min(r.width, r.height) / 2)) : Radius.zero;
  if (vertical) {
    return positive ? RRect.fromRectAndCorners(r, topLeft: rad, topRight: rad) : RRect.fromRectAndCorners(r, bottomLeft: rad, bottomRight: rad);
  }
  return positive ? RRect.fromRectAndCorners(r, topRight: rad, bottomRight: rad) : RRect.fromRectAndCorners(r, topLeft: rad, bottomLeft: rad);
}

typedef _Series = (String, List<double>);

List<_Series> _seriesOf(Map<String, dynamic> p) => [for (final s in _objs(p, 'series')) (_s(s, 'name'), parseNums(_s(s, 'values')))];

(List<String>, List<List<String>>) _tableOf(List<String> labels, List<_Series> list, String pre, String suf) => (
      ['', for (final s in list) s.$1],
      [
        for (var i = 0; i < labels.length; i++) [labels[i], for (final s in list) i < s.$2.length ? fmtNum(s.$2[i], pre, suf) : ''],
      ],
    );

double _at(List<double> l, int i) => i < l.length ? l[i] : 0;

Widget _emptyChart(String title, double h, String msg) => _ChartShell(
      title: title,
      height: h,
      table: (const [''], const []),
      painter: (_) => _FnPainter((c, s) => _txt(c, msg, Offset(s.width / 2, s.height / 2), align: TextAlign.center, size: 12)),
    );

class _FnPainter extends CustomPainter {
  _FnPainter(this.fn);
  final void Function(Canvas, Size) fn;
  @override
  void paint(Canvas canvas, Size size) => fn(canvas, size);
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/* ---------- bar ---------- */

Widget _barChart(Map<String, dynamic> p, Color color) {
  final labels = _strs(p, 'labels', const []);
  final list = _seriesOf(p);
  final h = _d(p, 'height', 240);
  final pre = _s(p, 'prefix'), suf = _s(p, 'suffix');
  final title = _s(p, 'title');
  final n = labels.length, s = list.length;
  if (n == 0 || s == 0) return _emptyChart(title, h, 'Add labels and values');
  final stacked = _b(p, 'stacked', false) && s > 1;
  final horiz = _b(p, 'horizontal', false);
  final showValues = _b(p, 'showValues', false);
  double val(int si, int i) => _at(list[si].$2, i);
  var min = 0.0, max = 0.0;
  for (var i = 0; i < n; i++) {
    if (stacked) {
      var pos = 0.0, neg = 0.0;
      for (var si = 0; si < s; si++) {
        final x = val(si, i);
        x >= 0 ? pos += x : neg += x;
      }
      max = math.max(max, pos);
      min = math.min(min, neg);
    } else {
      for (var si = 0; si < s; si++) {
        max = math.max(max, val(si, i));
        min = math.min(min, val(si, i));
      }
    }
  }
  int lastWhere(int i, bool Function(double) test) {
    var at = -1;
    for (var si = 0; si < s; si++) {
      if (test(val(si, i))) at = si;
    }
    return at;
  }

  final colors = [for (var i = 0; i < s; i++) _seriesColor(i, s, color)];
  final lw = math.min(90.0, 10 + labels.map((l) => l.length).fold<int>(0, (a, b) => a > b ? a : b) * 6.0);
  // geometry shared by painting, tapping and the tooltip
  ({double left, double right, double top, double bottom, double band, double inner, double bar, _Axis? ax, Ticks? t}) geo(Size sz) {
    if (!horiz) {
      const top = 12.0;
      final bottom = sz.height - 22;
      final ax = _axisFor(min, max, top, bottom, pre, suf);
      final right = sz.width - 6;
      final band = (right - ax.left) / n;
      final inner = band * (s > 1 && !stacked ? .8 : .6);
      return (left: ax.left, right: right, top: top, bottom: bottom, band: band, inner: inner, bar: stacked ? inner : (inner - 2 * (s - 1)) / s, ax: ax, t: ax.t);
    }
    final t = niceTicks(min, max);
    const top = 4.0;
    final bottom = sz.height - 20;
    final band = (bottom - top) / n;
    final inner = band * (s > 1 && !stacked ? .8 : .6);
    return (left: lw, right: sz.width - 14, top: top, bottom: bottom, band: band, inner: inner, bar: stacked ? inner : (inner - 2 * (s - 1)) / s, ax: null, t: t);
  }

  return _ChartShell(
    title: title,
    height: h,
    legend: [for (var i = 0; i < s; i++) (list[i].$1, colors[i], false)],
    table: _tableOf(labels, list, pre, suf),
    label: 'Bar chart${title.isEmpty ? '' : ': $title'}',
    hit: (o, sz) {
      final g = geo(sz);
      final i = horiz ? ((o.dy - g.top) / g.band).floor() : ((o.dx - g.left) / g.band).floor();
      return i >= 0 && i < n ? i : null;
    },
    tip: (i, sz) {
      final g = geo(sz);
      final at = horiz ? Offset((g.left + g.right) / 2, g.top + g.band * (i + .5)) : Offset(g.left + g.band * (i + .5), (g.top + g.bottom) / 2);
      return (at, labels[i], [for (var si = 0; si < s; si++) (s > 1 ? list[si].$1 : '', fmtNum(val(si, i), pre, suf), s > 1 ? colors[si] : null)]);
    },
    painter: (hi) => _FnPainter((c, sz) {
      final g = geo(sz);
      final t = g.t!;
      double vx(double v) => g.left + (v - t.min) / (t.max - t.min == 0 ? 1 : t.max - t.min) * (g.right - g.left);
      if (horiz) {
        for (final k in t.ticks) {
          c.drawLine(Offset(vx(k), g.top), Offset(vx(k), g.bottom), Paint()..color = k == 0 && t.min < 0 ? const Color(0xFF94A3B8) : _gridC);
          _txt(c, fmtNum(k, pre, suf), Offset(vx(k), sz.height - 6), align: TextAlign.center);
        }
      } else {
        _paintGrid(c, g.ax!, g.right);
      }
      for (var i = 0; i < n; i++) {
        final dim = hi != null && hi != i;
        var pos = 0.0, neg = 0.0;
        final lastPos = stacked ? lastWhere(i, (x) => x > 0) : -1, lastNeg = stacked ? lastWhere(i, (x) => x < 0) : -1;
        final start = (horiz ? g.top : g.left) + g.band * i + (g.band - g.inner) / 2;
        for (var si = 0; si < s; si++) {
          final x = val(si, i);
          final paint = Paint()..color = colors[si].withValues(alpha: dim ? .35 : 1);
          double from = 0, to = x;
          var round = true;
          if (stacked) {
            from = x >= 0 ? pos : neg;
            to = from + x;
            x >= 0 ? pos = to : neg = to;
            round = si == (x >= 0 ? lastPos : lastNeg);
          }
          final gap = stacked && from != 0 ? 2.0 : 0.0; // surface gap between stacked segments
          final off = stacked ? 0.0 : si * (g.bar + 2);
          Rect r;
          if (horiz) {
            final a = vx(from) + (x >= 0 ? gap : -gap), b = vx(to);
            r = Rect.fromLTRB(math.min(a, b), start + off, math.max(a, b), start + off + g.bar);
          } else {
            final a = g.ax!.y(from) - (x >= 0 ? gap : -gap), b = g.ax!.y(to);
            r = Rect.fromLTRB(start + off, math.min(a, b), start + off + g.bar, math.max(a, b));
          }
          c.drawRRect(_bar(r, vertical: !horiz, positive: x >= 0, round: round), paint);
          if (showValues && !stacked && !horiz) {
            _txt(c, fmtNum(x, pre, suf), Offset(r.center.dx, x >= 0 ? r.top - 7 : r.bottom + 7), align: TextAlign.center, color: _ink, weight: FontWeight.w600, size: s > 2 ? 8 : 10);
          }
        }
        if (showValues && (stacked || (horiz && s == 1))) {
          final end = stacked ? pos : val(0, i);
          if (horiz) {
            _txt(c, fmtNum(end, pre, suf), Offset(vx(end) + 4, start + g.inner / 2), color: _ink, weight: FontWeight.w600);
          } else {
            _txt(c, fmtNum(end, pre, suf), Offset(start + g.inner / 2, g.ax!.y(end) - 7), align: TextAlign.center, color: _ink, weight: FontWeight.w600);
          }
        }
        if (horiz) _txt(c, _short(labels[i], 13), Offset(g.left - 6, g.top + g.band * (i + .5)), align: TextAlign.right);
      }
      if (!horiz) _paintXLabels(c, labels, (i) => g.left + g.band * (i + .5), sz.height - 6);
    }),
  );
}

/* ---------- line / area ---------- */

Path _curve(List<double> xs, List<double> ys, bool smooth, {Path? into}) {
  final path = into ?? Path();
  if (xs.isEmpty) return path;
  into == null ? path.moveTo(xs[0], ys[0]) : path.lineTo(xs[0], ys[0]);
  if (!smooth || xs.length < 3) {
    for (var i = 1; i < xs.length; i++) {
      path.lineTo(xs[i], ys[i]);
    }
    return path;
  }
  final m = monotoneTangents(xs, ys);
  for (var i = 0; i < xs.length - 1; i++) {
    final dx = (xs[i + 1] - xs[i]) / 3;
    path.cubicTo(xs[i] + dx, ys[i] + m[i] * dx, xs[i + 1] - dx, ys[i + 1] - m[i + 1] * dx, xs[i + 1], ys[i + 1]);
  }
  return path;
}

Widget _lineChart(Map<String, dynamic> p, Color color, {required bool area}) {
  final labels = _strs(p, 'labels', const []);
  final list = _seriesOf(p);
  final h = _d(p, 'height', 220);
  final pre = _s(p, 'prefix'), suf = _s(p, 'suffix');
  final title = _s(p, 'title');
  final n = labels.length, s = list.length;
  if (n == 0 || s == 0) return _emptyChart(title, h, 'Add labels and values');
  final stacked = area && _b(p, 'stacked', true) && s > 1;
  final smooth = _b(p, 'smooth', true);
  final dots = !area && _b(p, 'dots', true);
  final cum = [
    for (var si = 0; si < s; si++) [for (var i = 0; i < n; i++) 0.0],
  ];
  for (var i = 0; i < n; i++) {
    var run = 0.0;
    for (var si = 0; si < s; si++) {
      run = stacked ? run + _at(list[si].$2, i) : _at(list[si].$2, i);
      cum[si][i] = run;
    }
  }
  final (min, max) = lineRange([for (final r in cum) ...r], area);
  final colors = [for (var i = 0; i < s; i++) _seriesColor(i, s, color)];
  ({_Axis ax, double right, List<double> xs, double step}) geo(Size sz) {
    final ax = _axisFor(min, max, 12, sz.height - 22, pre, suf);
    final right = sz.width - 10;
    double xAt(int i) => n == 1 ? (ax.left + right) / 2 : ax.left + (right - ax.left) * i / (n - 1);
    return (ax: ax, right: right, xs: [for (var i = 0; i < n; i++) xAt(i)], step: n > 1 ? (right - ax.left) / (n - 1) : right - ax.left);
  }

  return _ChartShell(
    title: title,
    height: h,
    legend: [for (var i = 0; i < s; i++) (list[i].$1, colors[i], false)],
    table: _tableOf(labels, list, pre, suf),
    label: '${area ? 'Area' : 'Line'} chart${title.isEmpty ? '' : ': $title'}',
    hit: (o, sz) {
      final g = geo(sz);
      return n == 1 ? 0 : ((o.dx - g.ax.left) / g.step).round().clamp(0, n - 1);
    },
    tip: (i, sz) {
      final g = geo(sz);
      return (Offset(g.xs[i], g.ax.top + 24), labels[i], [for (var si = 0; si < s; si++) (s > 1 ? list[si].$1 : '', fmtNum(_at(list[si].$2, i), pre, suf), s > 1 ? colors[si] : null)]);
    },
    painter: (hi) => _FnPainter((c, sz) {
      final g = geo(sz);
      final ax = g.ax;
      _paintGrid(c, ax, g.right);
      if (hi != null) {
        final dash = Paint()..color = const Color(0xFF94A3B8);
        for (var y = ax.top; y < ax.bottom; y += 6) {
          c.drawLine(Offset(g.xs[hi], y), Offset(g.xs[hi], math.min(y + 3, ax.bottom)), dash);
        }
      }
      for (var si = s - 1; si >= 0; si--) {
        final ys = [for (final v in cum[si]) ax.y(v)];
        final line = _curve(g.xs, ys, smooth);
        if (area) {
          final base = stacked && si > 0 ? [for (final v in cum[si - 1]) ax.y(v)] : [for (final _ in g.xs) ax.y(math.max(0, ax.t.min))];
          final fill = _curve(g.xs.reversed.toList(), base.reversed.toList(), smooth, into: Path.from(line))..close();
          c.drawPath(fill, Paint()..color = colors[si].withValues(alpha: stacked ? .85 : .18));
          if (stacked) c.drawPath(fill, Paint()..style = PaintingStyle.stroke..color = _surface..strokeWidth = 1);
        }
        c.drawPath(
          line,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeJoin = StrokeJoin.round
            ..strokeCap = StrokeCap.round
            ..color = stacked ? Color.lerp(colors[si], Colors.black, .15)! : colors[si],
        );
      }
      if (dots || hi != null) {
        for (var si = 0; si < s; si++) {
          for (var i = 0; i < n; i++) {
            if (!dots && hi != i) continue;
            final o = Offset(g.xs[i], ax.y(cum[si][i]));
            final r = hi == i ? 5.0 : 4.0;
            c.drawCircle(o, r + 2, Paint()..color = _surface);
            c.drawCircle(o, r, Paint()..color = colors[si]);
          }
        }
      }
      _paintXLabels(c, labels, (i) => g.xs[i], sz.height - 6);
    }),
  );
}

/* ---------- pie ---------- */

Widget _pieChart(Map<String, dynamic> p, Color color) {
  final pre = _s(p, 'prefix'), suf = _s(p, 'suffix');
  final title = _s(p, 'title');
  final items = foldOther([for (final x in _objs(p, 'slices')) Slice(_s(x, 'label'), math.max(0, _d(x, 'value', 0)))]);
  final arcs = pieArcs([for (final x in items) x.value]);
  final total = items.fold<double>(0, (t, x) => t + x.value);
  final h = _d(p, 'height', 220);
  final donut = _b(p, 'donut', true);
  final fills = [for (var i = 0; i < items.length; i++) items[i].other ? const Color(0xFF94A3B8) : items.length == 1 ? color : Color(palette[i])];
  String pct(double sh) => '${_plain1(sh * 100)}%';
  ({Offset c, double r}) geo(Size sz) => (c: Offset(sz.width / 2, sz.height / 2), r: math.min(sz.height / 2 - 6, 100.0));
  return _ChartShell(
    title: title,
    height: h,
    table: (['', 'Value', '%'], [for (var i = 0; i < items.length; i++) [items[i].label, fmtNum(items[i].value, pre, suf), pct(arcs[i].$3)]]),
    label: 'Pie chart${title.isEmpty ? '' : ': $title'}, total ${fmtNum(total, pre, suf)}',
    hit: (o, sz) {
      final g = geo(sz);
      final d = o - g.c;
      final dist = d.distance;
      if (dist > g.r + 6 || (donut && dist < g.r * .6)) return null;
      var f = math.atan2(d.dx, -d.dy) / (2 * math.pi);
      if (f < 0) f += 1;
      for (var i = 0; i < arcs.length; i++) {
        if (f >= arcs[i].$1 && f < arcs[i].$2) return i;
      }
      return null;
    },
    tip: (i, sz) {
      final g = geo(sz);
      final mid = (arcs[i].$1 + arcs[i].$2) / 2 * 2 * math.pi;
      return (g.c + Offset(math.sin(mid), -math.cos(mid)) * g.r * .7, items[i].label, [('', '${fmtNum(items[i].value, pre, suf)} · ${pct(arcs[i].$3)}', null)]);
    },
    painter: (hi) => _FnPainter((c, sz) {
      final g = geo(sz);
      if (total <= 0) {
        c.drawCircle(g.c, g.r, Paint()..color = _gridC);
      } else {
        for (var i = 0; i < items.length; i++) {
          if (arcs[i].$3 <= 0) continue;
          final r = hi == i ? g.r + 4 : g.r;
          final rect = Rect.fromCircle(center: g.c, radius: r);
          final a0 = -math.pi / 2 + arcs[i].$1 * 2 * math.pi, sweep = math.min(arcs[i].$3, .99999) * 2 * math.pi;
          final path = Path();
          if (donut) {
            path.arcTo(rect, a0, sweep, true);
            path.arcTo(Rect.fromCircle(center: g.c, radius: g.r * .6), a0 + sweep, -sweep, false);
            path.close();
          } else {
            path.moveTo(g.c.dx, g.c.dy);
            path.arcTo(rect, a0, sweep, false);
            path.close();
          }
          c.drawPath(path, Paint()..color = fills[i].withValues(alpha: hi == null || hi == i ? 1 : .45));
          c.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = _surface..strokeJoin = StrokeJoin.round);
        }
      }
      if (donut) {
        _txt(c, _s(p, 'centerText'), g.c - const Offset(0, 8), align: TextAlign.center, size: 11);
        _txt(c, fmtNum(total, pre, suf), g.c + const Offset(0, 12), align: TextAlign.center, size: 20, color: _ink, weight: FontWeight.w700);
      }
    }),
    below: (hi, setHi) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(children: [
        for (var i = 0; i < items.length; i++)
          InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: () => setHi(hi == i ? null : i),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Row(children: [
                Container(width: 10, height: 10, decoration: BoxDecoration(color: fills[i], borderRadius: BorderRadius.circular(3))),
                const SizedBox(width: 8),
                Expanded(child: Text(items[i].label, style: TextStyle(fontSize: 13, color: _ink, fontWeight: hi == i ? FontWeight.w700 : null))),
                Text(_b(p, 'percent', true) ? pct(arcs[i].$3) : fmtNum(items[i].value, pre, suf), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink)),
              ]),
            ),
          ),
      ]),
    ),
  );
}

String _plain1(double n) => fmtNum(jsRound(n * 10) / 10);

/* ---------- scatter ---------- */

Widget _scatterChart(Map<String, dynamic> p, Color color) {
  final h = _d(p, 'height', 240);
  final pre = _s(p, 'prefix'), suf = _s(p, 'suffix');
  final title = _s(p, 'title');
  final xl = _s(p, 'xLabel'), yl = _s(p, 'yLabel');
  final groups = [for (final g in _objs(p, 'groups').take(3)) (_s(g, 'name'), parsePoints(_s(g, 'points')))];
  final all = [for (final g in groups) ...g.$2];
  final s = groups.length;
  final flat = [for (var gi = 0; gi < s; gi++) for (var i = 0; i < groups[gi].$2.length; i++) (gi, groups[gi].$2[i])];
  final xt = niceTicks(math.min(0, all.fold(0.0, (m, q) => math.min(m, q.$1))), math.max(1, all.fold(1.0, (m, q) => math.max(m, q.$1))));
  ({_Axis ax, double left, double right, double Function(double) x}) geo(Size sz) {
    final ax = _axisFor(math.min(0, all.fold(0.0, (m, q) => math.min(m, q.$2))), math.max(1, all.fold(1.0, (m, q) => math.max(m, q.$2))), 24, sz.height - 34, pre, suf);
    final left = ax.left + 4, right = sz.width - 10;
    return (ax: ax, left: left, right: right, x: (v) => left + (v - xt.min) / (xt.max - xt.min == 0 ? 1 : xt.max - xt.min) * (right - left));
  }

  return _ChartShell(
    title: title,
    height: h,
    legend: [for (var i = 0; i < s; i++) (groups[i].$1, _seriesColor(i, s, color), false)],
    table: (['', xl.isEmpty ? 'x' : xl, yl.isEmpty ? 'y' : yl], [for (final (gi, q) in flat) [groups[gi].$1, fmtNum(q.$1), fmtNum(q.$2, pre, suf)]]),
    label: 'Scatter chart${title.isEmpty ? '' : ': $title'}',
    hit: (o, sz) {
      final g = geo(sz);
      int? best;
      var bd = 18.0;
      for (var k = 0; k < flat.length; k++) {
        final d = (Offset(g.x(flat[k].$2.$1), g.ax.y(flat[k].$2.$2)) - o).distance;
        if (d < bd) {
          bd = d;
          best = k;
        }
      }
      return best;
    },
    tip: (k, sz) {
      final g = geo(sz);
      final (gi, q) = flat[k];
      return (Offset(g.x(q.$1), g.ax.y(q.$2)), s > 1 ? groups[gi].$1 : '', [(xl.isEmpty ? 'x' : xl, fmtNum(q.$1), null), (yl.isEmpty ? 'y' : yl, fmtNum(q.$2, pre, suf), null)]);
    },
    painter: (hi) => _FnPainter((c, sz) {
      final g = geo(sz);
      final ax = g.ax;
      for (var i = 0; i < ax.t.ticks.length; i++) {
        final y = ax.y(ax.t.ticks[i]);
        c.drawLine(Offset(g.left, y), Offset(g.right, y), Paint()..color = _gridC);
        _txt(c, ax.labels[i], Offset(g.left - 6, y), align: TextAlign.right);
      }
      for (final k in xt.ticks) {
        _txt(c, fmtNum(k), Offset(g.x(k), ax.bottom + 12), align: TextAlign.center);
      }
      if (xl.isNotEmpty) _txt(c, xl, Offset((g.left + g.right) / 2, sz.height - 6), align: TextAlign.center, weight: FontWeight.w600);
      if (yl.isNotEmpty) _txt(c, yl, const Offset(4, 8), weight: FontWeight.w600);
      for (var k = 0; k < flat.length; k++) {
        final (gi, q) = flat[k];
        final o = Offset(g.x(q.$1), ax.y(q.$2));
        final r = hi == k ? 6.5 : 4.5;
        c.drawCircle(o, r + 2, Paint()..color = _surface);
        c.drawCircle(o, r, Paint()..color = _seriesColor(gi, s, color).withValues(alpha: hi != null && hi != k ? .5 : .9));
      }
    }),
  );
}

/* ---------- radar ---------- */

Widget _radarChart(Map<String, dynamic> p, Color color) {
  final h = _d(p, 'height', 260);
  final pre = _s(p, 'prefix'), suf = _s(p, 'suffix');
  final title = _s(p, 'title');
  final axes = _strs(p, 'labels', const []).take(12).toList();
  final list = _seriesOf(p).take(3).toList();
  final n = axes.length, s = list.length;
  if (n < 3) return _emptyChart(title, h, 'Add at least 3 axes');
  final top = _d(p, 'max', 10) > 0 ? _d(p, 'max', 10) : niceTicks(0, math.max(1, [for (final x in list) ...x.$2.take(n)].fold(1.0, math.max))).max;
  final colors = [for (var i = 0; i < s; i++) _seriesColor(i, s, color)];
  ({Offset Function(int, double) pt, Offset c}) geo(Size sz) {
    final c = Offset(sz.width / 2, sz.height / 2 + 4);
    final r = math.min(sz.height / 2 - 26, 96.0);
    return (c: c, pt: (i, f) => c + Offset(math.sin(2 * math.pi * i / n), -math.cos(2 * math.pi * i / n)) * r * f);
  }

  return _ChartShell(
    title: title,
    height: h,
    legend: [for (var i = 0; i < s; i++) (list[i].$1, colors[i], false)],
    table: _tableOf(axes, list, pre, suf),
    label: 'Radar chart${title.isEmpty ? '' : ': $title'}',
    hit: (o, sz) {
      final g = geo(sz);
      final d = o - g.c;
      if (d.distance < 10) return null;
      var f = math.atan2(d.dx, -d.dy) / (2 * math.pi);
      if (f < 0) f += 1;
      return (f * n).round() % n;
    },
    tip: (i, sz) => (geo(sz).pt(i, 1), axes[i], [for (var si = 0; si < s; si++) (s > 1 ? list[si].$1 : '', fmtNum(_at(list[si].$2, i), pre, suf), s > 1 ? colors[si] : null)]),
    painter: (hi) => _FnPainter((c, sz) {
      final g = geo(sz);
      final grid = Paint()
        ..style = PaintingStyle.stroke
        ..color = _gridC;
      for (final f in [.25, .5, .75, 1.0]) {
        c.drawPath(Path()..addPolygon([for (var i = 0; i < n; i++) g.pt(i, f)], true), grid);
      }
      for (var i = 0; i < n; i++) {
        c.drawLine(g.c, g.pt(i, 1), grid);
        final l = g.pt(i, 1.14);
        _txt(c, _short(axes[i], 10), l, align: (l.dx - g.c.dx).abs() < 4 ? TextAlign.center : l.dx > g.c.dx ? TextAlign.left : TextAlign.right);
      }
      for (var si = 0; si < s; si++) {
        final pts = [for (var i = 0; i < n; i++) g.pt(i, (_at(list[si].$2, i) / top).clamp(0, 1.1).toDouble())];
        final path = Path()..addPolygon(pts, true);
        c.drawPath(path, Paint()..color = colors[si].withValues(alpha: .15));
        c.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..strokeJoin = StrokeJoin.round..color = colors[si]);
        for (var i = 0; i < n; i++) {
          c.drawCircle(pts[i], (hi == i ? 5 : 3.5) + 1.5, Paint()..color = _surface);
          c.drawCircle(pts[i], hi == i ? 5 : 3.5, Paint()..color = colors[si]);
        }
      }
    }),
  );
}

/* ---------- funnel ---------- */

Widget _funnelChart(Map<String, dynamic> p, Color color) {
  final pre = _s(p, 'prefix'), suf = _s(p, 'suffix');
  final title = _s(p, 'title');
  final stages = [for (final x in _objs(p, 'stages')) (_s(x, 'label'), math.max(0.0, _d(x, 'value', 0)))];
  final n = stages.length;
  final first = n > 0 ? stages[0].$2 : 0.0;
  final max = stages.fold(1.0, (m, x) => math.max(m, x.$2));
  const rowH = 46.0;
  String pct(double v) => first > 0 ? '${_plain1(v / first * 100)}%' : '';
  return _ChartShell(
    title: title,
    height: math.max(46, n * rowH),
    table: (['', 'Value', '% of first'], [for (final x in stages) [x.$1, fmtNum(x.$2, pre, suf), pct(x.$2)]]),
    label: 'Funnel chart${title.isEmpty ? '' : ': $title'}',
    hit: (o, sz) {
      final i = (o.dy / rowH).floor();
      return i >= 0 && i < n ? i : null;
    },
    tip: (i, sz) => (
      Offset(sz.width / 2, i * rowH + 30),
      stages[i].$1,
      [
        ('', fmtNum(stages[i].$2, pre, suf), null),
        if (i > 0 && stages[i - 1].$2 > 0) ('From previous', '${_plain1(stages[i].$2 / stages[i - 1].$2 * 100)}%', null),
      ],
    ),
    painter: (hi) => _FnPainter((c, sz) {
      for (var i = 0; i < n; i++) {
        final (label, v) = stages[i];
        final w = math.max(6.0, (sz.width - 8) * v / max);
        final fill = seqColor(1 - i / math.max(1, n - 1) * .55, _hexOf(color));
        final a = hi == null || hi == i ? 1.0 : .5;
        final text = '$label · ${fmtNum(v, pre, suf)}${_b(p, 'percent', true) && i > 0 ? ' (${pct(v)})' : ''}';
        _txt(c, text, Offset(sz.width / 2, i * rowH + 9), align: TextAlign.center, size: 12, weight: FontWeight.w600, color: _ink.withValues(alpha: a), maxWidth: sz.width - 8);
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH((sz.width - w) / 2, i * rowH + 19, w, rowH - 23), const Radius.circular(4)), Paint()..color = _hx(fill).withValues(alpha: a));
      }
    }),
  );
}

/* ---------- heatmap ---------- */

Widget _heatmap(Map<String, dynamic> p) {
  final pre = _s(p, 'prefix'), suf = _s(p, 'suffix');
  final title = _s(p, 'title');
  final base = _c(p, 'color') == null ? null : _hexOf(_c(p, 'color')!);
  final cols = _strs(p, 'columns', const []);
  final rows = [for (final r in _objs(p, 'rows')) (_s(r, 'label'), parseNums(_s(r, 'values')))];
  final all = [for (final r in rows) ...r.$2.take(cols.length)];
  final min = all.isEmpty ? 0.0 : all.reduce(math.min), max = all.isEmpty ? 1.0 : all.reduce(math.max);
  final lw = math.min(84.0, 10 + rows.map((r) => r.$1.length).fold<int>(0, (a, b) => a > b ? a : b) * 6.0);
  ({double cw, double ch}) geo(Size sz) {
    final cw = (sz.width - lw) / math.max(1, cols.length);
    return (cw: cw, ch: math.min(36.0, math.max(22.0, cw * .8)));
  }

  final chGuess = math.min(36.0, math.max(22.0, (320 - lw) / math.max(1, cols.length) * .8));
  final legend = Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(children: [
      Text(fmtNum(min, pre, suf), style: const TextStyle(fontSize: 11, color: _ink2)),
      const SizedBox(width: 8),
      Expanded(
        child: Container(
          height: 8,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(4), gradient: LinearGradient(colors: [for (final t in [0.0, .25, .5, .75, 1.0]) _hx(seqColor(t, base))])),
        ),
      ),
      const SizedBox(width: 8),
      Text(fmtNum(max, pre, suf), style: const TextStyle(fontSize: 11, color: _ink2)),
    ]),
  );
  int? cellAt(Offset o, Size sz) {
    final g = geo(sz);
    final j = ((o.dx - lw) / g.cw).floor(), i = ((o.dy - 18) / g.ch).floor();
    return i >= 0 && i < rows.length && j >= 0 && j < cols.length && o.dx >= lw ? i * 1000 + j : null;
  }

  return _ChartShell(
    title: title,
    height: 18 + rows.length * chGuess,
    table: (['', ...cols], [for (final r in rows) [r.$1, for (var j = 0; j < cols.length; j++) j < r.$2.length ? fmtNum(r.$2[j], pre, suf) : '']]),
    label: 'Heatmap${title.isEmpty ? '' : ': $title'}',
    hit: cellAt,
    tip: (k, sz) {
      final g = geo(sz);
      final i = k ~/ 1000, j = k % 1000;
      return (Offset(lw + g.cw * (j + .5), 18 + g.ch * (i + .5)), '${rows[i].$1} · ${cols[j]}', [('', fmtNum(_at(rows[i].$2, j), pre, suf), null)]);
    },
    below: (_, __) => legend,
    painter: (hi) => _FnPainter((c, sz) {
      final g = geo(sz);
      for (var j = 0; j < cols.length; j++) {
        _txt(c, _short(cols[j], 6), Offset(lw + g.cw * (j + .5), 8), align: TextAlign.center);
      }
      for (var i = 0; i < rows.length; i++) {
        _txt(c, _short(rows[i].$1, 12), Offset(lw - 6, 18 + g.ch * (i + .5)), align: TextAlign.right);
        for (var j = 0; j < cols.length; j++) {
          final has = j < rows[i].$2.length;
          final q = has ? rows[i].$2[j] : 0.0;
          final fill = has ? seqColor((q - min) / (max - min == 0 ? 1 : max - min), base) : '#F1F5F9';
          final r = RRect.fromRectAndRadius(Rect.fromLTWH(lw + g.cw * j + 1, 18 + g.ch * i + 1, g.cw - 2, g.ch - 2), const Radius.circular(3));
          c.drawRRect(r, Paint()..color = _hx(fill));
          if (hi == i * 1000 + j) c.drawRRect(r, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = _ink);
          if (_b(p, 'showValues', true) && has && g.cw > 26) {
            _txt(c, fmtNum(q), r.center, align: TextAlign.center, size: 9.5, weight: FontWeight.w600, color: _hx(textOn(fill)));
          }
        }
      }
    }),
  );
}

/* ---------- tree map ---------- */

Widget _treemap(Map<String, dynamic> p) {
  final pre = _s(p, 'prefix'), suf = _s(p, 'suffix');
  final title = _s(p, 'title');
  final base = _c(p, 'color') == null ? null : _hexOf(_c(p, 'color')!);
  final items = [for (final x in _objs(p, 'items')) (_s(x, 'label'), math.max(0.0, _d(x, 'value', 0)))];
  final max = items.fold(1.0, (m, x) => math.max(m, x.$2));
  final total = items.fold(0.0, (t, x) => t + x.$2);
  List<Cell> cells(Size sz) => squarify([for (final x in items) x.$2], 0, 0, sz.width, sz.height);
  String pct(double v) => total > 0 ? '${_plain1(v / total * 100)}%' : '';
  return _ChartShell(
    title: title,
    height: _d(p, 'height', 240),
    table: (['', 'Value', '%'], [for (final x in items) [x.$1, fmtNum(x.$2, pre, suf), pct(x.$2)]]),
    label: 'Tree map${title.isEmpty ? '' : ': $title'}',
    hit: (o, sz) {
      for (final k in cells(sz)) {
        if (Rect.fromLTWH(k.x, k.y, k.w, k.h).contains(o)) return k.i;
      }
      return null;
    },
    tip: (i, sz) {
      final k = cells(sz).where((x) => x.i == i).firstOrNull;
      if (k == null) return null;
      return (Offset(k.x + k.w / 2, k.y + k.h / 2), items[i].$1, [('', '${fmtNum(items[i].$2, pre, suf)} · ${pct(items[i].$2)}', null)]);
    },
    painter: (hi) => _FnPainter((c, sz) {
      for (final k in cells(sz)) {
        final fill = seqColor(.3 + .7 * items[k.i].$2 / max, base);
        final ink = _hx(textOn(fill));
        final a = hi == null || hi == k.i ? 1.0 : .55;
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(k.x + 1, k.y + 1, math.max(0, k.w - 2), math.max(0, k.h - 2)), const Radius.circular(4)), Paint()..color = _hx(fill).withValues(alpha: a));
        if (k.w > 46 && k.h > 30) {
          _txt(c, items[k.i].$1, Offset(k.x + 7, k.y + 14), size: 11.5, weight: FontWeight.w600, color: ink, maxWidth: k.w - 12);
          _txt(c, fmtNum(items[k.i].$2, pre, suf), Offset(k.x + 7, k.y + 28), size: 10.5, color: ink.withValues(alpha: .85), maxWidth: k.w - 12);
        }
      }
    }),
  );
}

/* ---------- gauge ---------- */

const _good = Color(0xFF0AAC23), _warn = Color(0xFFFBB315), _crit = Color(0xFFDC3C3D);

Widget _gauge(Map<String, dynamic> p, Color color) {
  final min = _d(p, 'min', 0);
  final max = _d(p, 'max', 100) > min ? _d(p, 'max', 100) : min + 1;
  final v = _d(p, 'value', 72);
  final f = ((v - min) / (max - min)).clamp(0.0, 1.0);
  final pre = _s(p, 'prefix'), suf = _s(p, 'suffix', '%');
  final bands = _b(p, 'bands', false), reverse = _b(p, 'reverse', false);
  final zones = reverse ? [_good, _warn, _crit] : [_crit, _warn, _good];
  final zone = f < 1 / 3 ? 0 : f < 2 / 3 ? 1 : 2;
  final zoneName = (reverse ? ['Good', 'Watch', 'High'] : ['Low', 'Watch', 'Good'])[zone];
  return Semantics(
    label: '${_s(p, 'label')}: ${fmtNum(v, pre, suf)} of ${fmtNum(max, pre, suf)}${bands ? ', $zoneName' : ''}',
    child: ExcludeSemantics(
      child: Column(children: [
        SizedBox(
          height: bands ? 176 : 150,
          width: double.infinity,
          child: CustomPaint(
            painter: _FnPainter((c, sz) {
              final center = Offset(sz.width / 2, 120);
              const r = 92.0, th = 16.0;
              final rect = Rect.fromCircle(center: center, radius: r);
              Paint stroke(Color col) => Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = th
                ..color = col;
              if (bands) {
                for (var z = 0; z < 3; z++) {
                  c.drawArc(rect, math.pi + (z / 3 + .006) * math.pi, (1 / 3 - .012) * math.pi, false, stroke(zones[z]));
                }
                final needle = center + Offset(-math.cos(math.pi * f), -math.sin(math.pi * f)) * (r - th / 2 - 8);
                c.drawLine(center, needle, Paint()..strokeWidth = 3..strokeCap = StrokeCap.round..color = _ink);
                c.drawCircle(center, 6, Paint()..color = _ink);
              } else {
                c.drawArc(rect, math.pi, math.pi, false, stroke(_gridC));
                if (f > 0) c.drawArc(rect, math.pi, math.pi * f, false, stroke(color));
              }
              _txt(c, fmtNum(v, pre, suf), Offset(center.dx, bands ? center.dy + 40 : center.dy - 18), align: TextAlign.center, size: 28, weight: FontWeight.w800, color: _ink);
              _txt(c, fmtNum(min, pre, suf), Offset(center.dx - r, center.dy + 14), align: TextAlign.center);
              _txt(c, fmtNum(max, pre, suf), Offset(center.dx + r, center.dy + 14), align: TextAlign.center);
            }),
          ),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Flexible(child: Text(_s(p, 'label'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: _ink2))),
          if (bands)
            Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: zones[zone].withValues(alpha: .14), borderRadius: BorderRadius.circular(99)),
              child: Text('● $zoneName', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _ink)),
            ),
        ]),
      ]),
    ),
  );
}

/* ---------- candlestick ---------- */

Widget _candlestick(Map<String, dynamic> p) {
  final pre = _s(p, 'prefix', '₹');
  final title = _s(p, 'title');
  final cs = [for (final k in _objs(p, 'candles')) (label: _s(k, 'label'), o: _d(k, 'open', 0), h: _d(k, 'high', 0), l: _d(k, 'low', 0), c: _d(k, 'close', 0))];
  final n = cs.length;
  final ticks = n > 0
      ? () {
          final (lo, hi) = lineRange([for (final k in cs) ...[k.h, k.l, k.o, k.c]], false);
          return niceTicks(lo, hi);
        }()
      : niceTicks(0, 1);
  ({_Axis ax, double right, double band}) geo(Size sz) {
    final ax = _axisFor(0, 0, 10, sz.height - 22, pre, '', ticks: ticks);
    final right = sz.width - 6;
    return (ax: ax, right: right, band: (right - ax.left) / math.max(1, n));
  }

  return _ChartShell(
    title: title,
    height: _d(p, 'height', 240),
    legend: const [('Up (filled)', Color(upColor), false), ('Down (hollow)', Color(downColor), true)],
    table: (['', 'Open', 'High', 'Low', 'Close'], [for (final k in cs) [k.label, fmtNum(k.o, pre), fmtNum(k.h, pre), fmtNum(k.l, pre), fmtNum(k.c, pre)]]),
    label: 'Candlestick chart${title.isEmpty ? '' : ': $title'}',
    hit: (o, sz) {
      final g = geo(sz);
      final i = ((o.dx - g.ax.left) / g.band).floor();
      return i >= 0 && i < n ? i : null;
    },
    tip: (i, sz) {
      final g = geo(sz);
      final k = cs[i];
      return (Offset(g.ax.left + g.band * (i + .5), g.ax.y(k.h)), k.label, [('Open', fmtNum(k.o, pre), null), ('High', fmtNum(k.h, pre), null), ('Low', fmtNum(k.l, pre), null), ('Close', fmtNum(k.c, pre), null)]);
    },
    painter: (hi) => _FnPainter((c, sz) {
      final g = geo(sz);
      final ax = g.ax;
      _paintGrid(c, ax, g.right);
      final bw = (g.band * .6).clamp(3.0, 16.0);
      for (var i = 0; i < n; i++) {
        final k = cs[i];
        final up = k.c >= k.o;
        final col = Color(up ? upColor : downColor).withValues(alpha: hi == null || hi == i ? 1 : .4);
        final x = ax.left + g.band * (i + .5);
        c.drawLine(Offset(x, ax.y(k.h)), Offset(x, ax.y(k.l)), Paint()..strokeWidth = 1.5..color = col);
        final top = ax.y(math.max(k.o, k.c)), hgt = math.max(1.5, (ax.y(k.o) - ax.y(k.c)).abs());
        final body = RRect.fromRectAndRadius(Rect.fromLTWH(x - bw / 2, top, bw, hgt), const Radius.circular(1.5));
        c.drawRRect(body, Paint()..color = up ? col : _surface);
        c.drawRRect(body, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = col);
      }
      _paintXLabels(c, [for (final k in cs) k.label], (i) => ax.left + g.band * (i + .5), sz.height - 6);
    }),
  );
}

/* ---------- data table ---------- */

class _DataTableLeaf extends StatefulWidget {
  const _DataTableLeaf({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_DataTableLeaf> createState() => _DataTableLeafState();
}

class _DataTableLeafState extends State<_DataTableLeaf> {
  String q = '';
  int? sortCol;
  bool asc = true;
  int page = 0;

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final cols = _strs(p, 'columns', const []);
    final rows = [for (final r in _strs(p, 'rows', const [])) splitRow(r)];
    if (cols.isEmpty) return const SizedBox.shrink();
    final query = q.trim().toLowerCase();
    var order = sortCol != null ? sortOrder(rows, sortCol!, asc) : [for (var i = 0; i < rows.length; i++) i];
    if (query.isNotEmpty) order = order.where((i) => rows[i].any((c) => c.toLowerCase().contains(query))).toList();
    final size = _d(p, 'pageSize', 10).round() > 0 ? _d(p, 'pageSize', 10).round() : math.max(1, order.length);
    final pages = math.max(1, (order.length / size).ceil());
    final pg = math.min(page, pages - 1);
    final shown = order.skip(pg * size).take(size).toList();
    final numRe = RegExp(r'^[-+₹$€£]?\s?[\d,.]+%?$');
    final numeric = [for (var j = 0; j < cols.length; j++) rows.isNotEmpty && rows.every((r) => j >= r.length || r[j].isEmpty || numRe.hasMatch(r[j]))];
    final sortable = _b(p, 'sortable', true);
    final striped = _b(p, 'striped', true);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_s(p, 'title').isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_s(p, 'title'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
      if (_b(p, 'search', true))
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: TextField(
            onChanged: (v) => setState(() {
              q = v;
              page = 0;
            }),
            decoration: _deco('', hint: 'Search…', prefix: const Icon(Icons.search)).copyWith(isDense: true),
          ),
        ),
      Container(
        decoration: BoxDecoration(border: Border.all(color: _gridC), borderRadius: BorderRadius.circular(10)),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: const WidgetStatePropertyAll(Color(0xFFF8FAFC)),
            headingRowHeight: 42,
            dataRowMinHeight: 38,
            dataRowMaxHeight: 52,
            horizontalMargin: 12,
            columnSpacing: 20,
            sortColumnIndex: sortCol,
            sortAscending: asc,
            columns: [
              for (var j = 0; j < cols.length; j++)
                DataColumn(
                  numeric: numeric[j],
                  label: Text(cols[j], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF475569))),
                  onSort: !sortable
                      ? null
                      : (i, a) => setState(() {
                            asc = sortCol == i ? !asc : true;
                            sortCol = i;
                            page = 0;
                          }),
                ),
            ],
            rows: [
              for (var k = 0; k < shown.length; k++)
                DataRow(
                  color: WidgetStatePropertyAll(striped && k.isOdd ? const Color(0xFFF8FAFC) : null),
                  cells: [for (var j = 0; j < cols.length; j++) DataCell(Text(j < rows[shown[k]].length ? rows[shown[k]][j] : '', style: const TextStyle(fontSize: 13, fontFeatures: [FontFeature.tabularFigures()])))],
                ),
            ],
          ),
        ),
      ),
      if (shown.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('No matching rows', textAlign: TextAlign.center, style: TextStyle(color: _ink2))),
      if (pages > 1)
        Row(children: [
          Expanded(child: Text('${pg * size + 1}–${math.min(order.length, pg * size + size)} of ${order.length}', style: const TextStyle(fontSize: 12, color: _ink2))),
          IconButton(tooltip: 'Previous page', onPressed: pg == 0 ? null : () => setState(() => page = pg - 1), icon: const Icon(Icons.chevron_left)),
          IconButton(tooltip: 'Next page', onPressed: pg >= pages - 1 ? null : () => setState(() => page = pg + 1), icon: const Icon(Icons.chevron_right)),
        ]),
    ]);
  }
}

/* ---------- pivot ---------- */

Widget _pivotTable(Map<String, dynamic> p, Color color) {
  final pre = _s(p, 'prefix'), suf = _s(p, 'suffix');
  final cols = _strs(p, 'columns', const []);
  final rows = [for (final r in _strs(p, 'rows', const [])) splitRow(r)];
  final agg = _s(p, 'agg', 'sum');
  final rb = _d(p, 'rowBy', 1).round() - 1, cb = _d(p, 'colBy', 2).round() - 1, vb = _d(p, 'valueBy', 3).round() - 1;
  final pv = pivot(rows, rb, cb, vb, agg);
  String fmt(double? n) => n == null ? '–' : agg == 'count' ? n.round().toString() : fmtNum(n, pre, suf);
  final vals = [for (final r in pv.cells) ...r.whereType<double>()];
  final min = vals.isEmpty ? 0.0 : vals.reduce(math.min), max = vals.isEmpty ? 1.0 : vals.reduce(math.max);
  Color? shade(double? n) => _b(p, 'heat', true) && n != null ? _hx(mix('#FFFFFF', _hexOf(color), .08 + .42 * ((n - min) / (max - min == 0 ? 1 : max - min)))) : null;
  String colName(int i) => i >= 0 && i < cols.length ? cols[i] : '';
  const aggNames = {'sum': 'Sum', 'count': 'Count', 'avg': 'Average', 'min': 'Lowest', 'max': 'Highest'};
  final totals = _b(p, 'totals', true);
  const pad = EdgeInsets.symmetric(horizontal: 10, vertical: 8);
  Widget cell(String t, {bool bold = false, bool right = true, Color? bg}) => Container(
        color: bg,
        padding: pad,
        alignment: right ? Alignment.centerRight : Alignment.centerLeft,
        child: Text(t, style: TextStyle(fontSize: 13, fontWeight: bold ? FontWeight.w700 : null, fontFeatures: const [FontFeature.tabularFigures()])),
      );
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    if (_s(p, 'title').isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_s(p, 'title'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
    Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text('${aggNames[agg]}${agg != 'count' ? ' of ${colName(vb).isEmpty ? 'column ${vb + 1}' : colName(vb)}' : ''}', style: const TextStyle(fontSize: 12, color: _ink2)),
    ),
    Container(
      decoration: BoxDecoration(border: Border.all(color: _gridC), borderRadius: BorderRadius.circular(10)),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          border: const TableBorder(horizontalInside: BorderSide(color: Color(0xFFF1F5F9))),
          children: [
            TableRow(decoration: const BoxDecoration(color: Color(0xFFF8FAFC)), children: [
              cell('${colName(rb)} ╲ ${colName(cb)}', bold: true, right: false),
              for (final k in pv.colKeys) cell(k, bold: true),
              if (totals) cell('Total', bold: true),
            ]),
            for (var i = 0; i < pv.rowKeys.length; i++)
              TableRow(children: [
                cell(pv.rowKeys[i], bold: true, right: false),
                for (final n in pv.cells[i]) cell(fmt(n), bg: shade(n)),
                if (totals) cell(fmt(pv.rowTotals[i]), bold: true),
              ]),
            if (totals)
              TableRow(decoration: const BoxDecoration(color: Color(0xFFF8FAFC)), children: [
                cell('Total', bold: true, right: false),
                for (final n in pv.colTotals) cell(fmt(n), bold: true),
                cell(fmt(pv.total), bold: true),
              ]),
          ],
        ),
      ),
    ),
  ]);
}

/* ---------- kanban ---------- */

class _Kanban extends StatefulWidget {
  const _Kanban({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_Kanban> createState() => _KanbanState();
}

class _KanbanState extends State<_Kanban> {
  List<(String, List<String>)>? cols;
  int? over;

  List<(String, List<String>)> get data => cols ?? [for (final c in _objs(widget.p, 'columns')) (_s(c, 'title'), [..._strs(c, 'cards', const [])])];

  @override
  void didUpdateWidget(covariant _Kanban old) {
    super.didUpdateWidget(old);
    if (old.p['columns'] != widget.p['columns']) cols = null;
  }

  void _move(int from, int i, int to) {
    if (from == to) return;
    final next = [for (final c in data) (c.$1, [...c.$2])];
    next[to].$2.add(next[from].$2.removeAt(i));
    setState(() {
      cols = next;
      over = null;
    });
  }

  Future<void> _moveSheet(int from, int i) async {
    final d = data;
    final to = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('Move "${d[from].$2[i]}" to', style: Theme.of(ctx).textTheme.titleMedium)),
          for (var k = 0; k < d.length; k++)
            if (k != from) ListTile(leading: Icon(Icons.circle, size: 12, color: Color(palette[k % 8])), title: Text(d[k].$1), onTap: () => Navigator.of(ctx).pop(k)),
        ]),
      ),
    );
    if (to != null) _move(from, i, to);
  }

  @override
  Widget build(BuildContext context) {
    final d = data;
    final canMove = _b(widget.p, 'move', true);
    Widget card(String text, {double opacity = 1}) => Opacity(
          opacity: opacity,
          child: Container(
            width: 186,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: _surface, borderRadius: BorderRadius.circular(10), boxShadow: const [BoxShadow(color: Color(0x140F172A), blurRadius: 2, offset: Offset(0, 1))]),
            child: Text(text, style: const TextStyle(fontSize: 13, color: _ink)),
          ),
        );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var ci = 0; ci < d.length; ci++)
          DragTarget<(int, int)>(
            onWillAcceptWithDetails: (det) {
              setState(() => over = ci);
              return det.data.$1 != ci;
            },
            onLeave: (_) => setState(() => over = null),
            onAcceptWithDetails: (det) => _move(det.data.$1, det.data.$2, ci),
            builder: (context, _, __) => Container(
              width: 210,
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: over == ci ? widget.color : Colors.transparent, width: 1.5),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: Color(palette[ci % 8]))),
                  const SizedBox(width: 6),
                  Expanded(child: Text(d[ci].$1, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    decoration: BoxDecoration(color: _surface, borderRadius: BorderRadius.circular(99)),
                    child: Text('${d[ci].$2.length}', style: const TextStyle(fontSize: 12, color: _ink2)),
                  ),
                ]),
                for (var i = 0; i < d[ci].$2.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: !canMove
                        ? card(d[ci].$2[i])
                        : LongPressDraggable<(int, int)>(
                            data: (ci, i),
                            feedback: Material(color: Colors.transparent, child: Transform.rotate(angle: .03, child: card(d[ci].$2[i]))),
                            childWhenDragging: card(d[ci].$2[i], opacity: .35),
                            child: Semantics(
                              hint: 'Long press to drag, tap to move',
                              child: GestureDetector(onTap: () => _moveSheet(ci, i), child: card(d[ci].$2[i])),
                            ),
                          ),
                  ),
                if (d[ci].$2.isEmpty)
                  Container(
                    width: 186,
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFCBD5E1))),
                    child: Text(canMove ? 'Drop cards here' : 'No cards', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                  ),
              ]),
            ),
          ),
      ]),
    );
  }
}

/* ---------- gantt ---------- */

Widget _gantt(Map<String, dynamic> p, Color color) {
  final tasks = _objs(p, 'tasks');
  final g = ganttLayout([for (final t in tasks) (_s(t, 'start'), _s(t, 'end'))]);
  final days = g.end - g.start;
  final pxDay = (240 / days).clamp(4.0, 24.0); // a plan of up to ~2 months fits the phone; longer ones scroll
  final width = days * pxDay;
  final today = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 86400000;
  const rowH = 34.0, headH = 26.0;
  final light = Color.lerp(color, Colors.white, .62)!;
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    if (_s(p, 'title').isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_s(p, 'title'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
    Container(
      decoration: BoxDecoration(border: Border.all(color: _gridC), borderRadius: BorderRadius.circular(10)),
      clipBehavior: Clip.antiAlias,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 92,
          decoration: const BoxDecoration(border: Border(right: BorderSide(color: _gridC))),
          child: Column(children: [
            Container(height: headH, color: const Color(0xFFF8FAFC)),
            for (final t in tasks)
              Container(
                height: rowH,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFF1F5F9)))),
                child: Text(_s(t, 'name'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
              ),
          ]),
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: width,
              height: headH + tasks.length * rowH,
              child: Stack(children: [
                Positioned(left: 0, right: 0, top: 0, height: headH, child: Container(color: const Color(0xFFF8FAFC))),
                for (final (day, label) in g.ticks) ...[
                  Positioned(left: (day - g.start) * pxDay + 4, top: 6, child: Text(label, style: const TextStyle(fontSize: 10.5, color: _ink2))),
                  Positioned(left: (day - g.start) * pxDay, top: headH, bottom: 0, child: Container(width: 1, color: const Color(0xFFF1F5F9))),
                ],
                for (var i = 0; i < tasks.length; i++)
                  if (g.spans[i] == null)
                    Positioned(left: 8, top: headH + i * rowH + 9, child: const Text('Check the dates', style: TextStyle(fontSize: 11, color: Color(0xFFDC2626))))
                  else
                    () {
                      final sp = g.spans[i]!;
                      final w = math.max(6.0, (sp.$2 - sp.$1) * pxDay);
                      final done = _d(tasks[i], 'progress', 0).clamp(0, 100).round();
                      return Positioned(
                        left: (sp.$1 - g.start) * pxDay,
                        top: headH + i * rowH + 7,
                        child: Semantics(
                          label: '${_s(tasks[i], 'name')}: ${_s(tasks[i], 'start')} to ${_s(tasks[i], 'end')}, $done% done',
                          child: Container(
                            width: w,
                            height: 20,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(color: light, borderRadius: BorderRadius.circular(5)),
                            child: Stack(children: [
                              FractionallySizedBox(widthFactor: done / 100, heightFactor: 1, child: ColoredBox(color: color)),
                              if (w > 34)
                                Padding(
                                  padding: const EdgeInsets.only(left: 6),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text('$done%', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: done > 55 ? _hx(textOn(_hexOf(color))) : _ink)),
                                  ),
                                ),
                            ]),
                          ),
                        ),
                      );
                    }(),
                if (_b(p, 'today', true) && today >= g.start && today <= g.end)
                  Positioned(
                    left: (today - g.start) * pxDay,
                    top: 0,
                    bottom: 0,
                    child: Column(children: [
                      Container(color: _surface, padding: const EdgeInsets.symmetric(horizontal: 2), child: const Text('Today', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: _ink))),
                      Expanded(child: Container(width: 2, color: _ink)),
                    ]),
                  ),
              ]),
            ),
          ),
        ),
      ]),
    ),
  ]);
}

/* ---------- org chart ---------- */

class _OrgLines extends CustomPainter {
  _OrgLines({required this.first, required this.last});
  final bool first, last;
  @override
  void paint(Canvas c, Size s) {
    final paint = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeWidth = 1.5;
    final mid = s.width / 2;
    if (!first) c.drawLine(Offset(0, .75), Offset(mid, .75), paint);
    if (!last) c.drawLine(Offset(mid, .75), Offset(s.width, .75), paint);
    c.drawLine(Offset(mid, 0), Offset(mid, s.height), paint);
  }

  @override
  bool shouldRepaint(covariant _OrgLines old) => old.first != first || old.last != last;
}

Widget _orgChart(Map<String, dynamic> p, LeafEnv env, Color color) {
  final people = _objs(p, 'people');
  final tree = buildTree([for (final x in people) (_s(x, 'name'), _s(x, 'boss'))]);
  Widget card(int i) => ClipRRect(borderRadius: BorderRadius.circular(10), child: Container(
        constraints: const BoxConstraints(minWidth: 120, maxWidth: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: _surface,
          border: Border(top: BorderSide(color: color, width: 3), left: const BorderSide(color: _gridC), right: const BorderSide(color: _gridC), bottom: const BorderSide(color: _gridC)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _personPic(people[i], env, _s(people[i], 'name'), 36, color),
          const SizedBox(width: 8),
          Flexible(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(_s(people[i], 'name'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              if (_s(people[i], 'role').isNotEmpty) Text(_s(people[i], 'role'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: _ink2)),
            ]),
          ),
        ]),
      ));
  Widget node(int i, {bool? first, bool? last}) {
    final kids = tree.children[i];
    final body = Column(mainAxisSize: MainAxisSize.min, children: [
      card(i),
      if (kids.isNotEmpty) ...[
        Container(width: 1.5, height: 18, color: const Color(0xFFCBD5E1)),
        Row(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          for (var k = 0; k < kids.length; k++) node(kids[k], first: k == 0, last: k == kids.length - 1),
        ]),
      ],
    ]);
    if (first == null) return Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: body);
    return IntrinsicWidth(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(height: 18, child: CustomPaint(painter: _OrgLines(first: first, last: last!))),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: Center(child: body)),
      ]),
    );
  }

  return SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final r in tree.roots) node(r)]),
    ),
  );
}

/* ---------- workflow ---------- */

Widget _workflow(Map<String, dynamic> p, Color color) {
  final steps = _objs(p, 'steps');
  final onColor = _hx(textOn(_hexOf(color)));
  Widget nodeOf(Map<String, dynamic> s) {
    final kind = _s(s, 'kind', 'step');
    final round = kind == 'start' || kind == 'end';
    final text = Column(crossAxisAlignment: round ? CrossAxisAlignment.center : CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(_s(s, 'title'), textAlign: round ? TextAlign.center : TextAlign.left, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: round ? onColor : _ink)),
      if (_s(s, 'text').isNotEmpty) Text(_s(s, 'text'), style: TextStyle(fontSize: 11.5, color: (round ? onColor : _ink).withValues(alpha: .8))),
    ]);
    final box = Container(
      constraints: const BoxConstraints(minWidth: 150, maxWidth: 220),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: round
          ? BoxDecoration(color: color, borderRadius: BorderRadius.circular(99))
          : kind == 'decision'
              ? BoxDecoration(color: const Color(0xFFFFFBEB), borderRadius: BorderRadius.circular(14), border: Border.all(color: color, width: 2))
              : BoxDecoration(color: _surface, border: Border(left: BorderSide(color: color, width: 4), top: const BorderSide(color: _gridC), right: const BorderSide(color: _gridC), bottom: const BorderSide(color: _gridC))),
      child: kind == 'decision'
          ? Row(mainAxisSize: MainAxisSize.min, children: [
              Transform.rotate(
                angle: math.pi / 4,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5)),
                  alignment: Alignment.center,
                  child: Transform.rotate(angle: -math.pi / 4, child: Text('?', style: TextStyle(fontWeight: FontWeight.w800, color: onColor, fontSize: 13))),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(child: text),
            ])
          : text,
    );
    return round || kind == 'decision' ? box : ClipRRect(borderRadius: BorderRadius.circular(10), child: box);
  }

  return Column(children: [
    for (var i = 0; i < steps.length; i++) ...[
      if (i > 0)
        Padding(
          padding: const EdgeInsets.only(left: 30),
          child: SizedBox(
            height: 24,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.arrow_downward, size: 18, color: Color(0xFF94A3B8)),
              if (_s(steps[i - 1], 'kind') == 'decision') const Text('Yes', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF008A17))),
            ]),
          ),
        ),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Flexible(child: nodeOf(steps[i])),
        if (_s(steps[i], 'kind') == 'decision' && _s(steps[i], 'no').isNotEmpty) ...[
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 120),
            child: Text.rich(
              TextSpan(children: [
                const TextSpan(text: '→ '),
                const TextSpan(text: 'No ', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFDC3C3D))),
                TextSpan(text: _s(steps[i], 'no')),
              ]),
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
            ),
          ),
        ],
      ]),
    ],
  ]);
}

/* ---------- network ---------- */

Widget _networkGraph(Map<String, dynamic> p, Color color) {
  final net = networkLayout(_strs(p, 'nodes', const []), _strs(p, 'links', const []));
  final title = _s(p, 'title');
  Offset at(int i, Size sz) => Offset(10 + net.pos[i].$1 * (sz.width - 20), 6 + net.pos[i].$2 * (sz.height - 26));
  double rad(int i) => 7 + math.min(8, net.degree[i] * 1.5);
  final light = Color.lerp(color, Colors.white, .25)!;
  return _ChartShell(
    title: title,
    height: _d(p, 'height', 280),
    table: (['From', 'To'], [for (final (a, b, d) in net.links) [net.names[a], '${d ? '→ ' : ''}${net.names[b]}']]),
    label: 'Network of ${net.names.length} points and ${net.links.length} links',
    hit: (o, sz) {
      int? best;
      var bd = double.infinity;
      for (var i = 0; i < net.names.length; i++) {
        final d = (at(i, sz) - o).distance;
        if (d < rad(i) + 10 && d < bd) {
          bd = d;
          best = i;
        }
      }
      return best;
    },
    tip: (i, sz) => (at(i, sz), net.names[i], [('Links', '${net.degree[i]}', null)]),
    painter: (hi) => _FnPainter((c, sz) {
      bool near(int i) => hi == null || i == hi || net.links.any((l) => (l.$1 == hi && l.$2 == i) || (l.$2 == hi && l.$1 == i));
      for (final (a, b, d) in net.links) {
        final p1 = at(a, sz), p2 = at(b, sz);
        final on = hi == null || a == hi || b == hi;
        final dir = (p2 - p1) / math.max(1, (p2 - p1).distance);
        final end = d ? p2 - dir * (rad(b) + 2) : p2;
        final paint = Paint()
          ..color = (on && hi != null ? color : const Color(0xFF94A3B8)).withValues(alpha: on ? 1 : .25)
          ..strokeWidth = on && hi != null ? 2 : 1.25;
        c.drawLine(p1, end, paint);
        if (d) {
          final n = Offset(-dir.dy, dir.dx);
          c.drawPath(Path()..addPolygon([end, end - dir * 7 + n * 3.5, end - dir * 7 - n * 3.5], true), Paint()..color = paint.color);
        }
      }
      for (var i = 0; i < net.names.length; i++) {
        final o = at(i, sz);
        final a = near(i) ? 1.0 : .3;
        c.drawCircle(o, rad(i) + 2, Paint()..color = _surface.withValues(alpha: a));
        c.drawCircle(o, rad(i), Paint()..color = (i == net.hub ? color : light).withValues(alpha: a));
        _txt(c, _short(net.names[i], 12), o + Offset(0, rad(i) + 10), align: TextAlign.center, color: _ink.withValues(alpha: a), weight: i == hi ? FontWeight.w700 : FontWeight.w500);
      }
    }),
  );
}
