// Chart and data helpers. A line-by-line mirror of web/src/charts.js: change both together.
import 'dart:math' as math;

/// Categorical colours, in this fixed order (validated for colour-blind separation; never cycle past 8).
const palette = [0xFF257DE0, 0xFFF47230, 0xFF00B894, 0xFFF2A600, 0xFFEE7FAC, 0xFF008A17, 0xFF6A4CE2, 0xFFEC4647];
const _paletteHex = ['#257DE0', '#F47230', '#00B894', '#F2A600', '#EE7FAC', '#008A17', '#6A4CE2', '#EC4647'];
const blueRamp = ['#CCE3FD', '#9DC8F7', '#6AABF1', '#338CED', '#2370CD', '#1757AC', '#0E3D7E'];
const upColor = 0xFF008A17;
const downColor = 0xFFEC4647;
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String paletteHex(int i) => _paletteHex[i % 8];

/// JavaScript's Math.round (halves go up), so both sides round the same.
double jsRound(num x) => (x + 0.5).floorToDouble();

/// "12, 18.5 ,9" → [12, 18.5, 9]; anything that is not a number counts as 0.
List<double> parseNums(String? text) => (text ?? '')
    .split(RegExp(r'[,;\s]+'))
    .where((s) => s.isNotEmpty)
    .map((s) => double.tryParse(s) ?? 0)
    .map((n) => n.isFinite ? n : 0.0)
    .toList();

/// "1,2; 3,4" (or one pair per line) → [[1,2],[3,4]].
List<(double, double)> parsePoints(String? text) => (text ?? '').split(RegExp(r'[;\n]+')).map((p) => p.trim()).where((p) => p.isNotEmpty).map((p) {
      final n = parseNums(p);
      return (n.isNotEmpty ? n[0] : 0.0, n.length > 1 ? n[1] : 0.0);
    }).toList();

/// A number inside text: "₹1,200.50" → 1200.5, "abc" → null.
double? toNum(String? s) {
  final t = (s ?? '').replaceAll(RegExp(r'[^\d.-]'), '');
  if (!RegExp(r'\d').hasMatch(t)) return null;
  final m = RegExp(r'^-?\d*\.?\d*').firstMatch(t)?.group(0) ?? '';
  final n = double.tryParse(m);
  return n != null && n.isFinite ? n : null;
}

String _plain(num n) {
  final r = jsRound(n * 100) / 100;
  if (r == 0) return '0';
  final s = r.toString();
  return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
}

/// Short number for axes and labels: 1250 → 1.3k, 2500000 → 2.5M.
String fmtNum(num n, [String prefix = '', String suffix = '']) {
  final a = n.abs();
  final String s;
  if (a >= 1e9) {
    s = '${_plain(jsRound(n / 1e9 * 10) / 10)}B';
  } else if (a >= 1e6) {
    s = '${_plain(jsRound(n / 1e6 * 10) / 10)}M';
  } else if (a >= 1e4) {
    s = '${_plain(jsRound(n / 1e3 * 10) / 10)}k';
  } else {
    s = _plain(n);
  }
  return '$prefix$s$suffix';
}

class Ticks {
  const Ticks(this.min, this.max, this.step, this.ticks);
  final double min, max, step;
  final List<double> ticks;
}

/// Round axis bounds and ticks around [min, max].
Ticks niceTicks(double min, double max, [int count = 4]) {
  var lo = math.min(min, max), hi = math.max(min, max);
  if (lo == hi) {
    if (hi == 0) {
      hi = 1;
    } else if (hi > 0) {
      lo = 0;
    } else {
      hi = 0;
    }
  }
  final raw = (hi - lo) / count;
  var mag = 1.0;
  while (mag * 10 <= raw) {
    mag *= 10;
  }
  while (mag > raw) {
    mag /= 10;
  }
  final r = raw / mag;
  final step = (r <= 1 ? 1 : r <= 2 ? 2 : r <= 2.5 ? 2.5 : r <= 5 ? 5 : 10) * mag;
  // + 0.0 turns -0.0 into 0.0, which JavaScript prints as 0.
  final start = (lo / step + 1e-9).floorToDouble() * step + 0.0;
  final end = (hi / step - 1e-9).ceilToDouble() * step + 0.0;
  final ticks = <double>[];
  for (var k = 0; start + k * step <= end + step / 2; k++) {
    ticks.add(jsRound((start + k * step) / step) * step + 0.0);
  }
  return Ticks(start, end, step, ticks);
}

class Slice {
  const Slice(this.label, this.value, {this.other = false});
  final String label;
  final double value;
  final bool other;
}

/// Value range for a line / area chart: areas start at 0; a line may start higher when all values are far from 0.
(double, double) lineRange(List<double> values, bool fromZero) {
  if (values.isEmpty) return (0, 1);
  final lo = values.reduce(math.min), hi = values.reduce(math.max);
  if (fromZero || lo < 0) return (math.min(0, lo), math.max(0, hi));
  return lo > hi - lo ? (lo - (hi - lo) * 0.2, hi) : (0, hi);
}

/// Keeps up to [max] items; the rest become one "Other" item (summed).
List<Slice> foldOther(List<Slice> items, [int max = 8, String otherLabel = 'Other']) {
  if (items.length <= max) return items;
  final rest = items.skip(max - 1).fold<double>(0, (s, x) => s + math.max(0, x.value));
  return [...items.take(max - 1), Slice(otherLabel, rest, other: true)];
}

/// Pie slices as fractions of a turn: (start, end, share).
List<(double, double, double)> pieArcs(List<double> values) {
  final total = values.fold<double>(0, (s, v) => s + math.max(0, v));
  var at = 0.0;
  return [
    for (final v in values)
      () {
        final share = total > 0 ? math.max(0, v) / total : 0.0;
        final arc = (at, at + share, share);
        at += share;
        return arc;
      }(),
  ];
}

/// Fritsch–Carlson slopes: a smooth line through the points that never overshoots.
List<double> monotoneTangents(List<double> xs, List<double> ys) {
  final n = xs.length;
  if (n < 2) return [for (final _ in ys) 0.0];
  final d = <double>[];
  for (var i = 0; i < n - 1; i++) {
    final dx = xs[i + 1] - xs[i];
    d.add((ys[i + 1] - ys[i]) / (dx == 0 ? 1 : dx));
  }
  final m = <double>[d[0]];
  for (var i = 1; i < n - 1; i++) {
    m.add(d[i - 1] * d[i] <= 0 ? 0 : (d[i - 1] + d[i]) / 2);
  }
  m.add(d[n - 2]);
  for (var i = 0; i < n - 1; i++) {
    if (d[i] == 0) {
      m[i] = 0;
      m[i + 1] = 0;
      continue;
    }
    final a = m[i] / d[i], b = m[i + 1] / d[i], s = a * a + b * b;
    if (s > 9) {
      final t = 3 / math.sqrt(s);
      m[i] = t * a * d[i];
      m[i + 1] = t * b * d[i];
    }
  }
  return m;
}

class Cell {
  const Cell(this.i, this.x, this.y, this.w, this.h);
  final int i;
  final double x, y, w, h;
}

/// Squarified tree map: rectangles for the positive values, biggest first.
List<Cell> squarify(List<double> values, double x, double y, double w, double h) {
  final order = [for (var i = 0; i < values.length; i++) if (values[i] > 0) (values[i], i)]
    ..sort((a, b) => a.$1 != b.$1 ? b.$1.compareTo(a.$1) : a.$2 - b.$2);
  final total = order.fold<double>(0, (s, o) => s + o.$1);
  final out = <Cell>[];
  if (total <= 0 || w <= 0 || h <= 0) return out;
  final areas = [for (final o in order) o.$1 / total * w * h];
  var rx = x, ry = y, rw = w, rh = h;
  double worst(List<int> row, double side) {
    if (row.isEmpty) return double.infinity;
    var s = 0.0, mx = 0.0, mn = double.infinity;
    for (final k in row) {
      s += areas[k];
      mx = math.max(mx, areas[k]);
      mn = math.min(mn, areas[k]);
    }
    return math.max(side * side * mx / (s * s), s * s / (side * side * mn));
  }

  void place(List<int> row) {
    var s = 0.0;
    for (final k in row) {
      s += areas[k];
    }
    if (rw >= rh) {
      final cw = s / rh;
      var yy = ry;
      for (final k in row) {
        final hh = areas[k] / cw;
        out.add(Cell(order[k].$2, rx, yy, cw, hh));
        yy += hh;
      }
      rx += cw;
      rw -= cw;
    } else {
      final rowH = s / rw;
      var xx = rx;
      for (final k in row) {
        final ww = areas[k] / rowH;
        out.add(Cell(order[k].$2, xx, ry, ww, rowH));
        xx += ww;
      }
      ry += rowH;
      rh -= rowH;
    }
  }

  var row = <int>[];
  var k = 0;
  while (k < areas.length) {
    final side = math.min(rw, rh);
    if (row.isEmpty || worst([...row, k], side) <= worst(row, side)) {
      row.add(k);
      k++;
    } else {
      place(row);
      row = [];
    }
  }
  if (row.isNotEmpty) place(row);
  return out;
}

List<int> _rgb(String h) => [int.parse(h.substring(1, 3), radix: 16), int.parse(h.substring(3, 5), radix: 16), int.parse(h.substring(5, 7), radix: 16)];
String _hex2(num n) => jsRound(n).clamp(0, 255).toInt().toRadixString(16).padLeft(2, '0').toUpperCase();

/// Blend two #RRGGBB colours: t = 0 gives a, t = 1 gives b.
String mix(String a, String b, double t) {
  final x = _rgb(a), y = _rgb(b);
  return '#${_hex2(x[0] + (y[0] - x[0]) * t)}${_hex2(x[1] + (y[1] - x[1]) * t)}${_hex2(x[2] + (y[2] - x[2]) * t)}';
}

/// Colour for an amount between 0 and 1: the blue ramp, or light → dark steps of [base].
String seqColor(double t, [String? base]) {
  final stops = base != null ? [mix(base, '#FFFFFF', 0.82), base, mix(base, '#000000', 0.45)] : blueRamp;
  final u = (t.isFinite ? t : 0.0).clamp(0.0, 1.0).toDouble() * (stops.length - 1);
  final i = math.min(stops.length - 2, u.floor());
  return mix(stops[i], stops[i + 1], u - i);
}

/// Readable text colour on top of a fill (whichever of dark ink or white contrasts more).
String textOn(String fill) {
  final c = _rgb(fill).map((v) {
    final s = v / 255;
    return s <= 0.03928 ? s / 12.92 : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
  }).toList();
  return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2] > 0.2 ? '#0F172A' : '#FFFFFF';
}

int hexArgb(String h) => 0xFF000000 | int.parse(h.substring(1), radix: 16);

/// "a | b | c" → ['a', 'b', 'c'].
List<String> splitRow(String? line) => (line ?? '').split('|').map((s) => s.trim()).toList();

String _at(List<String> r, int c) => c < r.length ? r[c] : '';

/// Row order after sorting by a column; numbers sort as numbers, text without case. Stable.
List<int> sortOrder(List<List<String>> rows, int col, bool asc) {
  final idx = [for (var i = 0; i < rows.length; i++) i];
  final allNum = rows.every((r) => _at(r, col).isEmpty || toNum(_at(r, col)) != null);
  idx.sort((a, b) {
    int c;
    if (allNum) {
      c = (toNum(_at(rows[a], col)) ?? double.negativeInfinity).compareTo(toNum(_at(rows[b], col)) ?? double.negativeInfinity);
    } else {
      c = _at(rows[a], col).toLowerCase().compareTo(_at(rows[b], col).toLowerCase()).sign;
    }
    final r = asc ? c : -c;
    return r != 0 ? r : a - b;
  });
  return idx;
}

class Pivot {
  Pivot(this.rowKeys, this.colKeys, this.cells, this.rowTotals, this.colTotals, this.total);
  final List<String> rowKeys, colKeys;
  final List<List<double?>> cells;
  final List<double?> rowTotals, colTotals;
  final double? total;
}

/// Pivot table: group rows by two columns and combine a value column. Columns are 0-based.
Pivot pivot(List<List<String>> rows, int r, int c, int v, String agg) {
  final rowKeys = <String>[], colKeys = <String>[];
  final bucket = <String, List<double>>{};
  void add(String key, double n) => (bucket[key] ??= []).add(n);
  for (final row in rows) {
    final rk = _at(row, r), ck = _at(row, c);
    if (!rowKeys.contains(rk)) rowKeys.add(rk);
    if (!colKeys.contains(ck)) colKeys.add(ck);
    final n = agg == 'count' ? 1.0 : toNum(_at(row, v));
    if (n == null) continue;
    add('${rowKeys.indexOf(rk)}|${colKeys.indexOf(ck)}', n);
    add('r${rowKeys.indexOf(rk)}', n);
    add('c${colKeys.indexOf(ck)}', n);
    add('all', n);
  }
  double? combine(String key) {
    final list = bucket[key];
    if (list == null || list.isEmpty) return null;
    switch (agg) {
      case 'count':
        return list.length.toDouble();
      case 'avg':
        return list.fold<double>(0, (s, x) => s + x) / list.length;
      case 'min':
        return list.reduce(math.min);
      case 'max':
        return list.reduce(math.max);
      default:
        return list.fold<double>(0, (s, x) => s + x);
    }
  }

  return Pivot(
    rowKeys,
    colKeys,
    [for (var i = 0; i < rowKeys.length; i++) [for (var j = 0; j < colKeys.length; j++) combine('$i|$j')]],
    [for (var i = 0; i < rowKeys.length; i++) combine('r$i')],
    [for (var j = 0; j < colKeys.length; j++) combine('c$j')],
    combine('all'),
  );
}

/// Org chart: who reports to whom, matched by name (case ignored). Loops are broken.
({List<int> roots, List<List<int>> children}) buildTree(List<(String, String)> people) {
  String key(String s) => s.trim().toLowerCase();
  final first = <String, int>{};
  for (var i = 0; i < people.length; i++) {
    final k = key(people[i].$1);
    if (k.isNotEmpty) first.putIfAbsent(k, () => i);
  }
  final parent = [
    for (var i = 0; i < people.length; i++)
      () {
        final b = first[key(people[i].$2)];
        return b == null || b == i ? -1 : b;
      }(),
  ];
  for (var i = 0; i < parent.length; i++) {
    var at = parent[i], steps = 0;
    while (at != -1 && steps <= parent.length) {
      if (at == i) {
        parent[i] = -1;
        break;
      }
      at = parent[at];
      steps++;
    }
  }
  final children = [for (final _ in people) <int>[]];
  final roots = <int>[];
  for (var i = 0; i < parent.length; i++) {
    parent[i] == -1 ? roots.add(i) : children[parent[i]].add(i);
  }
  return (roots: roots, children: children);
}

int _utcDay(int y, int m, int d) => DateTime.utc(y, m, d).millisecondsSinceEpoch ~/ 86400000;

/// "2026-03-15", "15-03-2026" or "15/03/2026" → days since 1 Jan 1970 (UTC), or null.
int? parseDay(String? s) {
  final t = (s ?? '').trim();
  int y, mo, d;
  var m = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(t);
  if (m != null) {
    y = int.parse(m[1]!);
    mo = int.parse(m[2]!);
    d = int.parse(m[3]!);
  } else {
    m = RegExp(r'^(\d{1,2})[-/.](\d{1,2})[-/.](\d{4})$').firstMatch(t);
    if (m == null) return null;
    d = int.parse(m[1]!);
    mo = int.parse(m[2]!);
    y = int.parse(m[3]!);
  }
  final dt = DateTime.utc(y, mo, d);
  if (dt.year != y || dt.month != mo || dt.day != d) return null;
  return _utcDay(y, mo, d);
}

/// Day number → "15 Mar".
String dayLabel(int day) {
  final dt = DateTime.fromMillisecondsSinceEpoch(day * 86400000, isUtc: true);
  return '${dt.day} ${_months[dt.month - 1]}';
}

class GanttLayout {
  const GanttLayout(this.start, this.end, this.spans, this.ticks);
  final int start, end;
  final List<(int, int)?> spans;
  final List<(int, String)> ticks;
}

/// Gantt time range and axis ticks (months, or weeks for short plans).
GanttLayout ganttLayout(List<(String, String)> tasks) {
  final spans = <(int, int)?>[
    for (final t in tasks)
      () {
        final a = parseDay(t.$1), b = parseDay(t.$2);
        if (a == null && b == null) return null;
        final s = a ?? b!, e = b ?? a!;
        return s <= e ? (s, e + 1) : (e, s + 1);
      }(),
  ];
  final ok = spans.whereType<(int, int)>().toList();
  if (ok.isEmpty) return GanttLayout(0, 1, spans, const []);
  final start = ok.map((x) => x.$1).reduce(math.min);
  final end = math.max(start + 7, ok.map((x) => x.$2).reduce(math.max));
  final ticks = <(int, String)>[];
  if (end - start <= 45) {
    for (var d = start; d < end; d += 7) {
      ticks.add((d, dayLabel(d)));
    }
  } else {
    final dt = DateTime.fromMillisecondsSinceEpoch(start * 86400000, isUtc: true);
    var y = dt.year, mo = dt.month - 1 + (dt.day > 1 ? 1 : 0);
    final every = end - start > 400 ? 3 : 1;
    for (;;) {
      if (mo > 11) {
        y += mo ~/ 12;
        mo %= 12;
      }
      final d = _utcDay(y, mo + 1, 1);
      if (d >= end) break;
      ticks.add((d, mo == 0 ? '${_months[0]} $y' : _months[mo]));
      mo += every;
    }
  }
  return GanttLayout(start, end, spans, ticks);
}

class Network {
  const Network(this.names, this.pos, this.links, this.degree, this.hub);
  final List<String> names;
  final List<(double, double)> pos;
  final List<(int, int, bool)> links;
  final List<int> degree;
  final int hub;
}

/// Network graph: names from the node list and from "A - B" / "A -> B" links (spaces around the dash),
/// placed on a circle (a hub goes in the middle).
Network networkLayout(List<String> nodeList, List<String> linkList) {
  final names = <String>[];
  final keyOf = <String, int>{};
  int addName(String raw) {
    final n = raw.trim();
    if (n.isEmpty) return -1;
    return keyOf.putIfAbsent(n.toLowerCase(), () {
      names.add(n);
      return names.length - 1;
    });
  }

  nodeList.forEach(addName);
  final links = <(int, int, bool)>[];
  for (final line in linkList) {
    final directed = RegExp(r'->|→').hasMatch(line);
    final parts = line.split(RegExp(r'\s*(?:->|→)\s*|\s+[-–—]\s+'));
    if (parts.length < 2) continue;
    final a = addName(parts[0]), b = addName(parts[1]);
    if (a < 0 || b < 0 || a == b) continue;
    links.add((a, b, directed));
  }
  final n = names.length;
  final degree = [for (final _ in names) 0];
  for (final l in links) {
    degree[l.$1]++;
    degree[l.$2]++;
  }
  var hub = -1;
  if (n > 3) {
    final top = degree.indexOf(degree.reduce(math.max));
    if (degree[top] >= math.max(3, n / 2)) hub = top;
  }
  final ring = [for (var i = 0; i < n; i++) if (i != hub) i];
  final pos = [for (final _ in names) (0.5, 0.5)];
  for (var k = 0; k < ring.length; k++) {
    final a = -math.pi / 2 + 2 * math.pi * k / ring.length;
    pos[ring[k]] = n == 1 ? (0.5, 0.5) : (0.5 + 0.4 * math.cos(a), 0.5 + 0.4 * math.sin(a));
  }
  return Network(names, pos, links, degree, hub);
}
