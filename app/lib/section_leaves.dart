// "Page sections" components: hero, alert, call to action, feature grid, profile card, checklist,
// social links, timetable, ticker. Mirrors web/src/SectionLeaves.jsx.
part of 'leaves.dart';

Widget? _sectionLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  final color = _c(p, 'color') ?? primary;
  switch (type) {
    case 'hero':
      return _Hero(p: p, env: env, color: color);
    case 'alertbox':
      return _AlertBox(p: p);
    case 'cta':
      return _Cta(p: p, env: env, color: color);
    case 'featuregrid':
      return _FeatureGrid(p: p, color: color);
    case 'profilecard':
      return _ProfileCard(p: p, env: env, color: color);
    case 'checklist':
      return _Checklist(p: p, color: color);
    case 'socialbar':
      return _SocialBar(p: p);
    case 'schedule':
      return _Schedule(p: p, color: color);
    case 'ticker':
      return _Ticker(p: p, color: color);
    case 'datacards':
      return _DataCards(p: p, env: env, color: color);
    default:
      return null;
  }
}

const _muted = Color(0xFF64748B);

CrossAxisAlignment _crossOf(String a) => a == 'center' ? CrossAxisAlignment.center : a == 'end' ? CrossAxisAlignment.end : CrossAxisAlignment.start;

Widget _pillButton(String label, Color bg, Color fg, VoidCallback onTap, {bool outlined = false, bool full = false}) {
  final b = outlined
      ? OutlinedButton(style: OutlinedButton.styleFrom(foregroundColor: fg, side: BorderSide(color: fg.withValues(alpha: .85), width: 1.5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12)), onPressed: onTap, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)))
      : FilledButton(style: FilledButton.styleFrom(backgroundColor: bg, foregroundColor: fg, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12)), onPressed: onTap, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)));
  return full ? SizedBox(width: double.infinity, child: b) : b;
}

/* Hero banner */
class _Hero extends StatelessWidget {
  const _Hero({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final height = _d(p, 'height', 220);
    final centre = _s(p, 'align', 'left') == 'center';
    final fg = _c(p, 'textColor') ?? Colors.white;
    final btn = _s(p, 'button');
    final hasImg = _s(p, 'srcUpload').isNotEmpty || _s(p, 'src').startsWith('http');
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: height,
        child: Stack(fit: StackFit.expand, children: [
          Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, color.withValues(alpha: .6)]))),
          if (hasImg) pictureOf(p, env, height: height, width: double.infinity),
          Container(color: const Color(0xFF0F172A).withValues(alpha: (_d(p, 'overlay', 35) / 100).clamp(0.0, 0.9))),
          Padding(
            padding: EdgeInsets.all(height <= 200 ? 16 : 20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: centre ? CrossAxisAlignment.center : CrossAxisAlignment.start,
              children: [
                Text(_s(p, 'title'), maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: centre ? TextAlign.center : TextAlign.left, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.15, color: fg)),
                if (_s(p, 'subtitle').isNotEmpty)
                  Padding(padding: const EdgeInsets.only(top: 8), child: Text(_s(p, 'subtitle'), maxLines: height <= 200 ? 1 : 2, overflow: TextOverflow.ellipsis, textAlign: centre ? TextAlign.center : TextAlign.left, style: TextStyle(fontSize: 14, height: 1.4, color: fg.withValues(alpha: .92)))),
                if (btn.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 14), child: _pillButton(btn, Colors.white, color, () => _fireAction(env, p['action']))),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

/* Alert / notice */
class _AlertBox extends StatefulWidget {
  const _AlertBox({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_AlertBox> createState() => _AlertBoxState();
}

class _AlertBoxState extends State<_AlertBox> {
  bool open = true;
  @override
  Widget build(BuildContext context) {
    if (!open) return const SizedBox.shrink();
    final p = widget.p;
    const kinds = {
      'info': [Color(0xFFEFF6FF), Color(0xFF1D4ED8), Color(0xFFBFDBFE), 'i'],
      'success': [Color(0xFFECFDF5), Color(0xFF047857), Color(0xFFA7F3D0), '✓'],
      'warning': [Color(0xFFFFFBEB), Color(0xFFB45309), Color(0xFFFDE68A), '!'],
      'error': [Color(0xFFFEF2F2), Color(0xFFB91C1C), Color(0xFFFECACA), '✕'],
    };
    final k = kinds[_s(p, 'kind', 'info')] ?? kinds['info']!;
    final fg = k[1] as Color;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: k[0] as Color, borderRadius: BorderRadius.circular(12), border: Border.all(color: k[2] as Color)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 20, height: 20, alignment: Alignment.center, decoration: BoxDecoration(color: fg, shape: BoxShape.circle), child: Text(k[3] as String, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800, height: 1))),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (_s(p, 'title').isNotEmpty) Text(_s(p, 'title'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: fg)),
            Text(_s(p, 'message'), style: TextStyle(fontSize: 13, height: 1.45, color: fg)),
          ]),
        ),
        if (_b(p, 'dismissible', true))
          GestureDetector(onTap: () => setState(() => open = false), child: Padding(padding: const EdgeInsets.only(left: 8), child: Text('✕', style: TextStyle(fontSize: 16, color: fg)))),
      ]),
    );
  }
}

/* Call to action */
class _Cta extends StatelessWidget {
  const _Cta({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final to = _c(p, 'colorTo');
    final b1 = _s(p, 'button');
    final b2 = _s(p, 'button2');
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: to == null ? color : null,
        gradient: to == null ? null : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, to]),
      ),
      child: Column(children: [
        Text(_s(p, 'title'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1.2, color: Colors.white)),
        if (_s(p, 'subtitle').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_s(p, 'subtitle'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, height: 1.45, color: Color(0xEBFFFFFF)))),
        if (b1.isNotEmpty || b2.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
              if (b1.isNotEmpty) _pillButton(b1, Colors.white, color, () => _fireAction(env, p['action'])),
              if (b2.isNotEmpty) _pillButton(b2, Colors.transparent, Colors.white, () => _fireAction(env, p['action2']), outlined: true),
            ]),
          ),
      ]),
    );
  }
}

/* Feature grid */
class _FeatureGrid extends StatelessWidget {
  const _FeatureGrid({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final cols = _s(p, 'columns', '2') == '1' ? 1 : 2;
    final items = _objs(p, 'items');
    Widget tile(Map<String, dynamic> it) {
      final icon = Container(
        width: 40, height: 40,
        decoration: BoxDecoration(color: color.withValues(alpha: .1), borderRadius: BorderRadius.circular(12)),
        child: Icon(navIcons[_s(it, 'icon', 'star')] ?? Icons.star_outline, color: color, size: 20),
      );
      final text = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_s(it, 'title'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _ink)),
        if (_s(it, 'text').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(_s(it, 'text'), style: const TextStyle(fontSize: 12, height: 1.4, color: _muted))),
      ]);
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: _appCardDec(),
        child: cols == 1
            ? Row(children: [icon, const SizedBox(width: 10), Expanded(child: text)])
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [icon, const SizedBox(height: 10), text]),
      );
    }

    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += cols) {
      rows.add(Padding(
        padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var j = 0; j < cols; j++) ...[
              if (j > 0) const SizedBox(width: 10),
              Expanded(child: i + j < items.length ? tile(items[i + j]) : const SizedBox.shrink()),
            ],
          ]),
        ),
      ));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (_s(p, 'title').isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(_s(p, 'title'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _ink))),
      ...rows,
    ]);
  }
}

/* Profile card */
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final name = _s(p, 'name');
    final initials = name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(2).map((w) => w[0].toUpperCase()).join();
    final hasPhoto = _s(p, 'srcUpload').isNotEmpty || _s(p, 'src').startsWith('http');
    final stats = _objs(p, 'stats');
    final btn = _s(p, 'button');
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _appCardDec(),
      child: Column(children: [
        Container(
          width: 72, height: 72, clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: color.withValues(alpha: .13), shape: BoxShape.circle),
          alignment: Alignment.center,
          child: hasPhoto ? pictureOf(p, env, height: 72, width: 72) : Text(initials, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: color)),
        ),
        const SizedBox(height: 8),
        Text(name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _ink)),
        if (_s(p, 'role').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(_s(p, 'role'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: _muted))),
        if (_s(p, 'bio').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_s(p, 'bio'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, height: 1.45, color: Color(0xFF475569)))),
        if (stats.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 12), padding: const EdgeInsets.only(top: 12),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFE2E8F0)))),
            child: Wrap(alignment: WrapAlignment.center, spacing: 22, runSpacing: 8, children: [
              for (var i = 0; i < stats.length; i++)
                Padding(
                  padding: EdgeInsets.zero,
                  child: Column(children: [
                    Text(_s(stats[i], 'value'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _ink)),
                    Text(_s(stats[i], 'label'), style: const TextStyle(fontSize: 11, color: _muted)),
                  ]),
                ),
            ]),
          ),
        if (btn.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 14), child: _pillButton(btn, color, Colors.white, () => _fireAction(env, p['action']), full: true)),
      ]),
    );
  }
}

/* Checklist */
class _Checklist extends StatefulWidget {
  const _Checklist({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_Checklist> createState() => _ChecklistState();
}

class _ChecklistState extends State<_Checklist> {
  late List<bool> done;
  @override
  void initState() {
    super.initState();
    done = _objs(widget.p, 'items').map((e) => _b(e, 'done', false)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final items = _objs(p, 'items');
    final count = done.where((d) => d).length;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _appCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (_s(p, 'title').isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_s(p, 'title'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink))),
        if (_b(p, 'showProgress', true) && items.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: count / items.length, minHeight: 6, backgroundColor: const Color(0xFFE2E8F0), color: widget.color)),
              Padding(padding: const EdgeInsets.only(top: 4), child: Text('$count of ${items.length} done', style: const TextStyle(fontSize: 11, color: _muted))),
            ]),
          ),
        for (var i = 0; i < items.length; i++)
          InkWell(
            onTap: () => setState(() => done[i] = !done[i]),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(border: i == 0 ? null : const Border(top: BorderSide(color: Color(0xFFF1F5F9)))),
              child: Row(children: [
                Container(
                  width: 20, height: 20, alignment: Alignment.center,
                  decoration: BoxDecoration(color: done[i] ? widget.color : Colors.white, borderRadius: BorderRadius.circular(6), border: Border.all(color: done[i] ? widget.color : const Color(0xFFCBD5E1), width: 2)),
                  child: done[i] ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(_s(items[i], 'text'), style: TextStyle(fontSize: 14, color: done[i] ? const Color(0xFF94A3B8) : _ink, decoration: done[i] ? TextDecoration.lineThrough : null))),
              ]),
            ),
          ),
      ]),
    );
  }
}

/* Social links */
class _SocialBar extends StatelessWidget {
  const _SocialBar({required this.p});
  final Map<String, dynamic> p;
  static const nets = <String, List<Object>>{
    'instagram': [Color(0xFFE1306C), 'IG'],
    'facebook': [Color(0xFF1877F2), 'f'],
    'x': [Color(0xFF0F172A), '𝕏'],
    'youtube': [Color(0xFFFF0000), '▶'],
    'linkedin': [Color(0xFF0A66C2), 'in'],
    'whatsapp': [Color(0xFF25D366), 'WA'],
    'telegram': [Color(0xFF229ED9), '✈'],
    'website': [Color(0xFF475569), '🌐'],
  };
  @override
  Widget build(BuildContext context) {
    final align = _s(p, 'align', 'center');
    final round = _s(p, 'shape', 'circle') != 'rounded';
    return Column(crossAxisAlignment: _crossOf(align), children: [
      if (_s(p, 'title').isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_s(p, 'title'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569)))),
      Wrap(spacing: 10, runSpacing: 10, alignment: align == 'center' ? WrapAlignment.center : align == 'end' ? WrapAlignment.end : WrapAlignment.start, children: [
        for (final it in _objs(p, 'items'))
          Builder(builder: (context) {
            final n = nets[_s(it, 'network', 'website')] ?? nets['website']!;
            final url = _s(it, 'url');
            return GestureDetector(
              onTap: url.startsWith('http') ? () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication) : null,
              child: Container(
                width: 40, height: 40, alignment: Alignment.center,
                decoration: BoxDecoration(color: n[0] as Color, shape: round ? BoxShape.circle : BoxShape.rectangle, borderRadius: round ? null : BorderRadius.circular(12)),
                child: Text(n[1] as String, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
              ),
            );
          }),
      ]),
    ]);
  }
}

/* Timetable / schedule */
class _Schedule extends StatelessWidget {
  const _Schedule({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final groups = <MapEntry<String, List<Map<String, dynamic>>>>[];
    for (final it in _objs(p, 'items')) {
      final day = _s(it, 'day');
      if (groups.isNotEmpty && groups.last.key == day) {
        groups.last.value.add(it);
      } else {
        groups.add(MapEntry(day, [it]));
      }
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _appCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (_s(p, 'title').isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(_s(p, 'title'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink))),
        for (var g = 0; g < groups.length; g++) ...[
          Padding(padding: EdgeInsets.only(top: g == 0 ? 4 : 12), child: Text(groups[g].key.toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: .6, color: color))),
          for (var i = 0; i < groups[g].value.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(border: i == 0 ? null : const Border(top: BorderSide(color: Color(0xFFF1F5F9)))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 68, child: Text(_s(groups[g].value[i], 'time'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _muted))),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_s(groups[g].value[i], 'title'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _ink)),
                    if (_s(groups[g].value[i], 'place').isNotEmpty) Text(_s(groups[g].value[i], 'place'), style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                  ]),
                ),
              ]),
            ),
        ],
      ]),
    );
  }
}

/* Scrolling ticker */
class _Ticker extends StatefulWidget {
  const _Ticker({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_Ticker> createState() => _TickerState();
}

class _TickerState extends State<_Ticker> with SingleTickerProviderStateMixin {
  late final AnimationController ctrl = AnimationController(vsync: this);

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _s(widget.p, 'text');
    final fg = _c(widget.p, 'textColor') ?? Colors.white;
    final style = TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg);
    final tp = TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr)..layout();
    final unit = tp.width + 60; // one copy of the text plus its gap
    final speed = _d(widget.p, 'speed', 40).clamp(10, 120);
    final ms = (unit / speed * 1000).round().clamp(1000, 600000);
    if (ctrl.duration?.inMilliseconds != ms) {
      ctrl.duration = Duration(milliseconds: ms);
      ctrl.repeat();
    }
    return Container(
      height: 36,
      decoration: BoxDecoration(color: widget.color, borderRadius: BorderRadius.circular(10)),
      clipBehavior: Clip.antiAlias,
      child: AnimatedBuilder(
        animation: ctrl,
        builder: (context, _) => OverflowBox(
          alignment: Alignment.centerLeft, minWidth: 0, maxWidth: double.infinity,
          child: Transform.translate(
            offset: Offset(-unit * ctrl.value, 0),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (var i = 0; i < 12; i++) Padding(padding: const EdgeInsets.only(right: 60), child: Text(text, style: style, maxLines: 1, softWrap: false)),
            ]),
          ),
        ),
      ),
    );
  }
}

/* ---------- Data cards (any API). Mirrors web/src/dataTemplate.js + DataCards.jsx ---------- */

dynamic _pick(dynamic item, String path) {
  dynamic cur = item;
  for (final seg in path.split('.')) {
    if (cur == null) return null;
    if (cur is List) {
      final i = int.tryParse(seg);
      cur = i != null && i >= 0 && i < cur.length ? cur[i] : null;
    } else if (cur is Map) {
      cur = cur[seg];
    } else {
      return null;
    }
  }
  return cur;
}

String _show(dynamic v) {
  if (v == null || v is Map || v is List) return '';
  if (v is num) return v == v.roundToDouble() ? v.toInt().toString() : (((v * 100).round()) / 100).toString();
  return '$v';
}

String _fillTpl(String tpl, dynamic item) {
  if (tpl.isEmpty) return '';
  var holes = 0, filled = 0;
  final out = tpl.replaceAllMapped(RegExp(r'\{([^{}]+)\}'), (m) {
    holes++;
    final parts = m[1]!.split('|').map((s) => s.trim()).toList();
    final raw = _pick(item, parts[0]);
    var text = _show(raw);
    final n = raw is num ? raw : num.tryParse(text);
    if (parts.length > 1 && text.isNotEmpty) {
      switch (parts[1]) {
        case 'round':
          if (n != null) text = n.round().toString();
          break;
        case 'fix1':
          if (n != null) text = n.toStringAsFixed(1);
          break;
        case 'fix2':
          if (n != null) text = n.toStringAsFixed(2);
          break;
        case 'upper':
          text = text.toUpperCase();
          break;
        case 'lower':
          text = text.toLowerCase();
          break;
      }
    }
    if (text.isNotEmpty) filled++;
    return text;
  });
  if (holes > 0 && filled == 0) return '';
  if (holes == filled) return out.trim();
  return out.replaceAll(RegExp(r'(\s*[·•|,/]\s*){2,}'), ' · ').replaceAll(RegExp(r'^[\s·•|,/]+|[\s·•|,/]+$'), '');
}

String _safeUrl(String s) => RegExp(r'^https?://', caseSensitive: false).hasMatch(s) ? s : '';

List<Map<String, dynamic>>? _itemsOf(dynamic data, String path) {
  dynamic cur = data;
  final p = path.trim();
  if (p.isNotEmpty) {
    for (final seg in p.split('.')) {
      cur = cur is Map ? cur[seg] : null;
    }
  }
  if (cur is! List) return null;
  return cur.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
}

final Map<String, (DateTime, dynamic)> _dataCardsCache = {};

class _DataCards extends StatefulWidget {
  const _DataCards({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_DataCards> createState() => _DataCardsState();
}

class _DataCardsState extends State<_DataCards> {
  List<Map<String, dynamic>>? live;
  String status = 'loading'; // loading | live | sample
  String q = '';

  List<Map<String, dynamic>> get sample {
    try {
      final v = jsonDecode(_s(widget.p, 'sample'));
      if (v is List) return v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
    } catch (_) {}
    return const [];
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final url = _safeUrl(_s(widget.p, 'url'));
    if (url.isEmpty) {
      status = 'sample';
      return;
    }
    final hit = _dataCardsCache[url];
    dynamic data;
    if (hit != null && DateTime.now().difference(hit.$1).inSeconds < 60) {
      data = hit.$2;
    } else {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
      try {
        final req = await client.getUrl(Uri.parse(url));
        final res = await req.close().timeout(const Duration(seconds: 10));
        final body = await res.transform(utf8.decoder).join();
        if (res.statusCode < 200 || res.statusCode >= 300) throw const HttpException('HTTP error');
        data = jsonDecode(body);
        _dataCardsCache[url] = (DateTime.now(), data);
      } catch (_) {
        if (mounted) setState(() => status = 'sample');
        return;
      } finally {
        client.close(force: true);
      }
    }
    final list = _itemsOf(data, _s(widget.p, 'itemsPath'));
    if (mounted) {
      setState(() {
        live = list;
        status = list == null ? 'sample' : 'live';
      });
    }
  }

  void _open(Map<String, dynamic> item) {
    final p = widget.p;
    final link = _safeUrl(_fillTpl(_s(p, 'linkTpl'), item));
    if (link.isNotEmpty) {
      widget.env.onAction({'type': 'url', 'url': link});
    } else {
      _fireAction(widget.env, p['action']);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final all = live ?? sample;
    final needle = q.trim().toLowerCase();
    final limit = _d(p, 'limit', 10).round();
    final rows = (needle.isEmpty ? all : all.where((it) => jsonEncode(it).toLowerCase().contains(needle)).toList()).take(limit).toList();
    final layout = _s(p, 'layout', 'grid2');
    final title = _s(p, 'title');

    Widget body;
    if (rows.isEmpty) {
      body = Container(
        padding: const EdgeInsets.all(20),
        alignment: Alignment.center,
        decoration: BoxDecoration(border: Border.all(color: const Color(0xFFCBD5E1)), borderRadius: BorderRadius.circular(12)),
        child: Text(_s(p, 'emptyText', 'Nothing to show'), style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8))),
      );
    } else if (layout == 'list') {
      body = Column(children: [for (final it in rows) Padding(padding: const EdgeInsets.only(bottom: 10), child: _card(it, list: true))]);
    } else if (layout == 'shelf') {
      body = SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final it in rows) Padding(padding: const EdgeInsets.only(right: 10), child: SizedBox(width: 150, child: _card(it)))]),
        ),
      );
    } else {
      final cols = layout == 'grid3' ? 3 : 2;
      final lines = <Widget>[];
      for (var i = 0; i < rows.length; i += cols) {
        lines.add(Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var j = 0; j < cols; j++) ...[
                if (j > 0) const SizedBox(width: 10),
                Expanded(child: i + j < rows.length ? _card(rows[i + j]) : const SizedBox.shrink()),
              ],
            ]),
          ),
        ));
      }
      body = Column(children: lines);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (title.isNotEmpty || status != 'live')
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink))),
            if (status != 'live') Text(status == 'loading' ? 'loading…' : 'sample data', style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
          ]),
        ),
      if (_b(p, 'searchBox', false))
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(
            onChanged: (v) => setState(() => q = v),
            decoration: InputDecoration(hintText: 'Search…', isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE2E8F0)))),
          ),
        ),
      body,
    ]);
  }

  Widget _card(Map<String, dynamic> item, {bool list = false}) {
    final p = widget.p;
    final color = widget.color;
    final tpl = _s(p, 'imageTpl');
    final img = _safeUrl(_fillTpl(tpl, item));
    final badge = _fillTpl(_s(p, 'badgeTpl'), item);
    final title = _fillTpl(_s(p, 'titleTpl'), item);
    final sub = _fillTpl(_s(p, 'subtitleTpl'), item);
    final meta = _fillTpl(_s(p, 'metaTpl'), item);
    final value = _fillTpl(_s(p, 'valueTpl'), item);
    final old = _fillTpl(_s(p, 'oldValueTpl'), item);
    final rating = _fillTpl(_s(p, 'ratingTpl'), item);
    final btn = _s(p, 'button');
    final h = _d(p, 'imageHeight', 130);

    Widget? picture;
    if (tpl.isNotEmpty) {
      final pill = badge.isEmpty
          ? null
          : Positioned(
              top: 8, left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99)),
                child: Text(badge, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
              ),
            );
      final inner = Stack(fit: StackFit.expand, children: [
        img.isEmpty
            ? Container(color: const Color(0xFFE2E8F0))
            : CachedNetworkImage(imageUrl: img, fit: BoxFit.cover, placeholder: (_, __) => Container(color: const Color(0xFFE2E8F0)), errorWidget: (_, __, ___) => Container(color: const Color(0xFFE2E8F0))),
        if (pill != null) pill,
      ]);
      picture = SizedBox(width: list ? h : null, height: h, child: inner);
    }

    final text = Padding(
      padding: const EdgeInsets.all(10),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (picture == null && badge.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99)),
            child: Text(badge, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
          ),
        if (title.isNotEmpty) Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink, height: 1.3)),
        if (sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: _muted, height: 1.35))),
        if (meta.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text(meta, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)))),
        if (value.isNotEmpty || old.isNotEmpty || rating.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Wrap(spacing: 6, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.end, children: [
              if (value.isNotEmpty) Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _ink)),
              if (old.isNotEmpty) Text(old, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8), decoration: TextDecoration.lineThrough)),
              if (rating.isNotEmpty) Text('★ $rating', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFB45309))),
            ]),
          ),
        if (btn.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 7),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
              child: Text(btn, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ),
      ]),
    );

    return InkWell(
      onTap: () => _open(item),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: _appCardDec().copyWith(borderRadius: BorderRadius.circular(14)),
        child: list
            ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [if (picture != null) picture, Expanded(child: text)])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [if (picture != null) picture, text]),
      ),
    );
  }
}
