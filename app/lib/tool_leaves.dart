// Productivity and utility apps. Saved on this phone only. Mirrors web/src/ToolLeaves.jsx.
part of 'leaves.dart';

typedef _TlRow = Map<String, dynamic>;

const _tlRed = Color(0xFFDC2626);
const _tlIcons = <String, IconData>{
  'moon': Icons.nightlight_outlined,
  'pen': Icons.edit_note,
  'bag': Icons.work_outline,
  'heart': Icons.favorite_outline,
  'drop': Icons.water_drop_outlined,
  'temple': Icons.account_balance_outlined,
  'building': Icons.apartment,
  'cap': Icons.school_outlined,
  'glasses': Icons.auto_stories_outlined,
  'library': Icons.local_library_outlined,
  'target': Icons.track_changes,
  'globe': Icons.public,
  'news': Icons.newspaper,
  'code': Icons.code,
  'star': Icons.star_border,
  'chat': Icons.chat_bubble_outline,
  'spell': Icons.spellcheck,
  'cards': Icons.style_outlined,
  'clip': Icons.assignment_turned_in_outlined,
  'bolt': Icons.bolt,
  'check': Icons.check_circle_outline,
  'note': Icons.sticky_note_2_outlined,
  'flame': Icons.local_fire_department_outlined,
  'cal': Icons.event_outlined,
  'wallet': Icons.account_balance_wallet_outlined,
  'pie': Icons.pie_chart_outline,
  'doc': Icons.description_outlined,
  'users': Icons.groups_outlined,
  'box': Icons.inventory_2_outlined,
  'receipt': Icons.receipt_long_outlined,
  'board': Icons.view_kanban_outlined,
  'lock': Icons.lock_outline,
  'qr': Icons.qr_code_2,
  'calc': Icons.calculate_outlined,
  'swap': Icons.swap_horiz,
  'clock': Icons.schedule,
  'book': Icons.menu_book_outlined,
  'cart': Icons.shopping_cart_outlined,
  'flag': Icons.flag_outlined,
  'home': Icons.home_work_outlined,
  'music': Icons.piano,
  'trophy': Icons.emoji_events_outlined,
  'play': Icons.play_circle_outline,
  'game': Icons.sports_esports_outlined,
  'film': Icons.movie_creation_outlined,
};

final Map<String, dynamic> _tlAll = (jsonDecode(_tlConfig) as Map).cast<String, dynamic>();
_TlRow _tlPick(String list, String id) {
  final all = [for (final k in _tlAll[list] as List) (k as Map).cast<String, dynamic>()];
  return all.firstWhere((k) => k['id'] == id, orElse: () => all.first);
}

Widget? _toolLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  if (type != 'tlhome' && type != 'tlview') return null;
  final kind = _tlPick('kinds', _s(p, 'look', 'tasks'));
  final design = _tlPick('designs', _s(p, 'design', 'aurora'));
  final stats = type == 'tlview';
  // The community apps keep their own state: what they show lives on the server, not on the phone.
  if (kind['engine'] == 'club') return _Club(key: ValueKey('cb ${kind['id']} ${design['id']}'), env: env, kind: kind, design: design, color: _c(p, 'color') ?? primary, place: _s(p, 'place', ''));
  return _Tool(key: ValueKey('tl $stats ${kind['id']} ${design['id']}'), env: env, kind: kind, design: design, color: _c(p, 'color') ?? primary, place: _s(p, 'place', ''), stats: stats);
}

String _tlDay([int offset = 0]) {
  final n = DateTime.now();
  final d = DateTime(n.year, n.month, n.day + offset);
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

int _tlUntil(Object? day) {
  final d = DateTime.tryParse(_str(day));
  final n = DateTime.now();
  return d == null ? 0 : DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(n.year, n.month, n.day)).inDays;
}

const _tlWeek = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _tlMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
String _tlNice(Object? day) {
  final d = DateTime.tryParse(_str(day));
  return d == null ? '' : '${d.day} ${_tlMonths[d.month - 1]}';
}

String _tlTrim(double v) {
  if (!v.isFinite) return '';
  final r = (v * 1e6).roundToDouble() / 1e6;
  return r == r.roundToDouble() && r.abs() < 1e15 ? r.round().toString() : r.toString();
}

/// ₹1,80,000: the Indian way of grouping.
String _tlMoney(Object? n) {
  final whole = _n(n).round();
  var s = whole.abs().toString();
  if (s.length > 3) {
    var out = s.substring(s.length - 3);
    s = s.substring(0, s.length - 3);
    while (s.length > 2) {
      out = '${s.substring(s.length - 2)},$out';
      s = s.substring(0, s.length - 2);
    }
    s = '$s,$out';
  }
  return '${whole < 0 ? '-' : ''}₹$s';
}

/// Sum with × and ÷ first. Returns '' when it cannot be worked out.
String _tlCalculate(String expr) {
  final parts = RegExp(r'\d*\.?\d+%?|[+\-×÷]').allMatches(expr).map((m) => m[0]!).toList();
  if (parts.isEmpty) return '';
  final values = <double>[];
  final ops = <String>[];
  var sign = 1.0;
  for (final p in parts) {
    if (const ['+', '-', '×', '÷'].contains(p)) {
      if (values.length == ops.length) {
        if (p != '-') return '';
        sign = -sign;
      } else {
        ops.add(p);
      }
    } else {
      final percent = p.endsWith('%');
      final v = double.tryParse(percent ? p.substring(0, p.length - 1) : p) ?? 0;
      values.add(sign * (percent ? v / 100 : v));
      sign = 1;
    }
  }
  if (values.isEmpty) return '';
  if (values.length == ops.length) ops.removeLast();
  final terms = <double>[values.first];
  final plus = <String>[];
  for (var i = 0; i < ops.length; i++) {
    final v = values[i + 1];
    if (ops[i] == '×') {
      terms.last *= v;
    } else if (ops[i] == '÷') {
      terms.last /= v;
    } else {
      plus.add(ops[i]);
      terms.add(v);
    }
  }
  var out = terms.first;
  for (var i = 0; i < plus.length; i++) {
    out = plus[i] == '+' ? out + terms[i + 1] : out - terms[i + 1];
  }
  return _tlTrim(out);
}

class _Tool extends StatefulWidget {
  const _Tool({super.key, required this.env, required this.kind, required this.design, required this.color, required this.place, required this.stats});
  final LeafEnv env;
  final _TlRow kind, design;
  final Color color;
  final String place;
  final bool stats;
  @override
  State<_Tool> createState() => _ToolState();
}

/// What the five designs look like. Shared with the learning apps (edu_leaves.dart).
mixin _TlSkin<T extends StatefulWidget> on State<T> {
  _TlRow get kind;
  _TlRow get d;
  Color get color;
  String get place;
  final boxes = <String, TextEditingController>{};

  bool get dark => d['dark'] == true;
  Color get ink => _kdHex(d['ink']);
  Color get mut => _kdHex(d['mut']);
  Color get line => _kdHex(d['line']);
  Color get panel => _kdHex(d['card']);
  Color get paper => _kdHex(d['surface']);
  Color get soft => color.withValues(alpha: dark ? .18 : .09);
  Color get tone => dark ? Color.lerp(color, Colors.white, .45)! : color;
  Color get deep => Color.lerp(color, const Color(0xFF0B1020), .45)!;
  double get radius => _n(d['radius']);
  double get round => _n(d['btn']);
  String? get serif => d['serif'] == true ? 'serif' : null;
  String get shape => _str(d['list']);

  // ---- pieces ----

  Widget col(List<Widget> children, {double gap = 11}) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: gap), children[i]],
        ],
      );

  TextStyle style(double size, {FontWeight weight = FontWeight.w500, Color? color, bool title = false}) => TextStyle(fontSize: size, fontWeight: weight, color: color ?? ink, height: 1.3, fontFamily: title ? serif : null);
  Widget text(String value, {double size = 13.5, FontWeight weight = FontWeight.w500, Color? color, TextAlign? align, bool title = false}) => Text(value, textAlign: align, style: style(size, weight: weight, color: color, title: title));
  Widget muted(String value) => text(value, size: 11.5, color: mut);
  Widget head(String value) => Padding(padding: const EdgeInsets.only(top: 6), child: text(value, size: 16, weight: FontWeight.w800, title: true));

  Widget box(Widget child, {VoidCallback? onTap, bool row = false, EdgeInsets? pad, Color? fill}) {
    final flat = shape == 'line';
    final r = BorderRadius.circular(flat && row ? 0 : radius);
    final decoration = switch (shape) {
      'line' => row ? BoxDecoration(border: Border(bottom: BorderSide(color: line))) : BoxDecoration(color: fill ?? panel, borderRadius: r, border: Border.all(color: line)),
      'glow' => BoxDecoration(color: fill ?? panel, borderRadius: r, border: Border.all(color: color.withValues(alpha: .4)), boxShadow: [BoxShadow(color: color.withValues(alpha: .14), blurRadius: 18)]),
      'hard' => BoxDecoration(color: fill ?? panel, borderRadius: r, border: Border.all(color: ink, width: 2), boxShadow: [BoxShadow(color: ink, offset: const Offset(4, 4))]),
      'stripe' => BoxDecoration(color: fill ?? panel, borderRadius: r, border: Border.all(color: line)),
      _ => BoxDecoration(color: fill ?? panel, borderRadius: r, border: Border.all(color: line), boxShadow: const [BoxShadow(color: Color(0x10111827), blurRadius: 18, offset: Offset(0, 6))]),
    };
    Widget inner = Padding(padding: pad ?? (flat && row ? const EdgeInsets.symmetric(vertical: 13, horizontal: 2) : const EdgeInsets.all(13)), child: child);
    if (shape == 'stripe') {
      inner = Container(decoration: BoxDecoration(border: Border(left: BorderSide(color: color, width: 5))), child: inner);
    }
    return Padding(
      padding: EdgeInsets.only(right: shape == 'hard' ? 5 : 0),
      child: Container(
        decoration: decoration,
        child: Material(type: MaterialType.transparency, child: ClipRRect(borderRadius: r, child: InkWell(onTap: onTap, child: inner))),
      ),
    );
  }

  Widget button(String label, VoidCallback? onTap, {bool ghost = false, Color? tint, Color? fill, double height = 44, double size = 13, double side = 10, IconData? icon}) {
    final hard = shape == 'hard';
    final r = BorderRadius.circular(round);
    return Material(
      color: fill ?? (ghost ? soft : color),
      shape: RoundedRectangleBorder(borderRadius: r, side: hard ? BorderSide(color: ink, width: 2) : BorderSide.none),
      child: InkWell(
        borderRadius: r,
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: height),
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: side, vertical: 4),
          child: icon != null
              ? Icon(icon, size: size + 3, color: tint ?? (ghost ? (hard ? ink : tone) : Colors.white))
              : Text(label, textAlign: TextAlign.center, style: style(size, weight: FontWeight.w800, color: tint ?? (ghost ? (hard ? ink : tone) : Colors.white))),
        ),
      ),
    );
  }

  Widget small(String label, VoidCallback onTap, {bool ghost = false, Color? fill, Color? tint}) => IntrinsicWidth(child: button(label, onTap, ghost: ghost, fill: fill, tint: tint, height: 32, size: 11.5));

  Widget pills(List<String> list, String value, void Function(String) pick) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.only(bottom: shape == 'hard' ? 3 : 0),
        child: Row(children: [
          for (final x in list) Padding(padding: const EdgeInsets.only(right: 8), child: small(x, () => pick(x), ghost: x != value)),
        ]),
      );

  InputDecoration deco(String hint) {
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(math.min(radius, 14)), borderSide: BorderSide(color: line, width: shape == 'hard' ? 2 : 1.5));
    return InputDecoration(hintText: hint, hintStyle: style(13, color: mut), isDense: true, filled: true, fillColor: panel, border: border, enabledBorder: border);
  }

  TextEditingController ctl(String key, [String start = '']) => boxes.putIfAbsent(key, () => TextEditingController(text: start));

  Widget input(String key, String label, {String type = 'text', String start = '', void Function(String)? changed}) => col([
        muted(label),
        TextField(
          controller: ctl(key, start),
          onChanged: changed,
          maxLines: type == 'long' ? 3 : 1,
          keyboardType: switch (type) { 'number' || 'money' => const TextInputType.numberWithOptions(decimal: true), 'phone' => TextInputType.phone, 'long' => TextInputType.multiline, _ => null },
          style: style(13.5),
          decoration: deco(''),
        ),
      ], gap: 3);

  Widget empty(String message) {
    Widget disc(double size, Color fill, Widget child) => Container(width: size, height: size, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: fill), child: child);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 12),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        disc(
          116,
          color.withValues(alpha: .06),
          disc(
            82,
            soft,
            Transform.rotate(
              angle: -.1,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(math.min(round, 18)), boxShadow: [BoxShadow(color: color.withValues(alpha: .35), blurRadius: 20, offset: const Offset(0, 10))]),
                child: Icon(_tlIcons[_str(kind['icon'])], size: 26, color: Colors.white),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        text(message, size: 13, color: mut, align: TextAlign.center),
      ]),
    );
  }

  Widget bar(double part, {double height = 8}) => ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: LinearProgressIndicator(value: part.clamp(0, 1).toDouble(), minHeight: height, color: color, backgroundColor: soft),
      );

  Widget spread(String a, String b, {double size = 13, Color? second}) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Flexible(child: text(a, size: size)),
        const SizedBox(width: 8),
        text(b, size: size, weight: FontWeight.w800, color: second),
      ]);

  // ---- the header: one shape per design ----

  Widget ringOf(double part, double size, double width, Color track, Color fill, Widget child) => SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          SizedBox(width: size - width, height: size - width, child: CircularProgressIndicator(value: part.clamp(0, 1).toDouble(), strokeWidth: width, strokeCap: StrokeCap.round, color: fill, backgroundColor: track)),
          Padding(padding: EdgeInsets.all(width + 4), child: child),
        ]),
      );

  /// [part] (0 to 1) draws a progress ring beside the big number.
  Widget hero(String value, String label, [List<(String, String)> list = const [], double? part]) {
    final style_ = _str(d['hero']);
    final loud = style_ == 'gradient' || style_ == 'block';
    final block = style_ == 'block';
    final fg = loud ? Colors.white : ink;
    final now = DateTime.now();
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final today = '${days[now.weekday - 1]}, ${now.day} ${_tlMonths[now.month - 1]}';
    final title = Row(children: [
      Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: loud ? Colors.white.withValues(alpha: .2) : soft, borderRadius: BorderRadius.circular(math.min(round, 14)), border: block ? Border.all(color: ink, width: 2) : null),
        child: Icon(_tlIcons[_str(kind['icon'])], size: 21, color: loud ? Colors.white : tone),
      ),
      const SizedBox(width: 11),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          text(place, size: 18, weight: FontWeight.w800, color: fg, title: true),
          text(today, size: 11, color: loud ? Colors.white.withValues(alpha: .82) : mut),
        ]),
      ),
    ]);
    final chips = list.isEmpty
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(children: [
              for (var i = 0; i < list.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                    decoration: BoxDecoration(
                      color: loud ? Colors.white.withValues(alpha: .16) : panel,
                      borderRadius: BorderRadius.circular(math.min(radius, 14)),
                      border: Border.all(color: block ? ink : (loud ? Colors.white.withValues(alpha: .18) : line), width: block ? 2 : 1),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      FittedBox(fit: BoxFit.scaleDown, child: text(list[i].$1, size: 17, weight: FontWeight.w800, color: fg)),
                      text(list[i].$2, size: 10.5, color: fg.withValues(alpha: .78)),
                    ]),
                  ),
                ),
              ],
            ]),
          );
    Widget big(double size, Color c) => FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, maxLines: 1, style: style(size, weight: FontWeight.w800, color: c, title: true)));
    if (style_ == 'ring') {
      return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        title,
        const SizedBox(height: 16),
        Center(
          child: Container(
            decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: color.withValues(alpha: .28), blurRadius: 34)]),
            child: ringOf(
              part ?? 1,
              164,
              12,
              color.withValues(alpha: .2),
              color,
              Column(mainAxisSize: MainAxisSize.min, children: [
                FittedBox(fit: BoxFit.scaleDown, child: text(value, size: 38, weight: FontWeight.w800)),
                text(label, size: 11, color: mut, align: TextAlign.center),
              ]),
            ),
          ),
        ),
        if (chips != null) chips,
      ]);
    }
    Widget body(double size, Color c) => Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                big(size, c),
                text(label, size: 12.5, weight: FontWeight.w600, color: loud ? Colors.white.withValues(alpha: .85) : mut),
              ]),
            ),
            if (part != null) ...[
              const SizedBox(width: 12),
              ringOf(part, 76, 8, loud ? Colors.white.withValues(alpha: .25) : soft, loud ? Colors.white : color, FittedBox(child: text('${(part * 100).round()}%', size: 14.5, weight: FontWeight.w800, color: fg))),
            ],
          ]),
        );
    final column = Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      title,
      body(style_ == 'type' ? 56 : 46, loud ? Colors.white : tone),
      if (chips != null) chips,
    ]);
    if (!loud) {
      final stripe = style_ == 'stripe';
      return Container(
        padding: EdgeInsets.only(top: stripe ? 12 : 0, bottom: 14),
        decoration: BoxDecoration(border: Border(top: stripe ? BorderSide(color: color, width: 6) : BorderSide.none, bottom: BorderSide(color: stripe ? line : ink, width: stripe ? 1 : 2))),
        child: column,
      );
    }
    final r = BorderRadius.circular(block ? 18 : 28);
    return Container(
      margin: EdgeInsets.only(right: block ? 6 : 0, bottom: block ? 4 : 0),
      decoration: BoxDecoration(
        color: block ? color : null,
        gradient: block ? null : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color.lerp(color, Colors.white, .18)!, color, deep]),
        borderRadius: r,
        border: block ? Border.all(color: ink, width: 3) : null,
        boxShadow: [BoxShadow(color: block ? ink : color.withValues(alpha: .3), offset: Offset(block ? 6 : 0, block ? 6 : 14), blurRadius: block ? 0 : 28)],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(block ? 15 : 28),
        child: Stack(children: [
          // The app's own icon, very large, is the header's picture.
          Positioned(right: -26, top: -30, child: Transform.rotate(angle: -.21, child: Icon(_tlIcons[_str(kind['icon'])], size: 150, color: Colors.white.withValues(alpha: .13)))),
          Padding(padding: const EdgeInsets.all(17), child: column),
        ]),
      ),
    );
  }
}

/// Tells the other screen of the app that the saved data changed.
final ValueNotifier<int> _tlChanged = ValueNotifier(0);

class _ToolState extends State<_Tool> with _TlSkin<_Tool> {
  List<_TlRow> rows = [], sales = [];
  _TlRow v = {};
  _TlRow? edit;
  String filter = 'All', day = _tlDay(), armed = '';
  final cart = <String, int>{};
  Timer? tick;
  // The video editor: the clip in hand, the open tool, the export under way and the last MP4.
  int pick = 0;
  String tab = 'Clips', made = '', madeFor = '';
  double? making;
  // The piano: the key that is lit, the song being learnt and the tune being recorded.
  int lit = -1, step = 0, presses = 0, playing = 0;
  String song = '';
  List<List<int>>? recording;
  DateTime recStart = DateTime.now();

  @override
  _TlRow get kind => widget.kind;
  @override
  _TlRow get d => widget.design;
  String get id => _str(kind['id']);
  String get engine => _str(kind['engine']);
  @override
  Color get color => widget.color;
  @override
  String get place => widget.place.isEmpty ? _str(kind['name']) : widget.place;
  List<_TlRow> get fields => [for (final x in kind['fields'] as List? ?? const []) (x as Map).cast<String, dynamic>()];
  List<String> options(String key) => [for (final o in fields.where((x) => x['key'] == key).firstOrNull?['options'] as List? ?? const []) '$o'];
  List<String> get progress => [for (final x in kind['progress'] as List? ?? const []) '$x'];
  String get many => const {'person': 'people', 'entry': 'entries'}[_str(kind['noun'])] ?? '${kind['noun']}s';

  String get rowsKey => 'tool.$id';
  bool get listed => engine == 'list' || engine == 'pos';

  // ---- backup and sync, once signed in ----

  String cloud = 'Backed up to your account';
  Timer? later;
  bool synced = false;

  Future<Map<String, dynamic>> collect(SharedPreferences prefs) async {
    Object read(String key, Object other) {
      try {
        return jsonDecode(prefs.getString(key) ?? '') as Object;
      } catch (_) {
        return other;
      }
    }

    final state = listed ? <String, dynamic>{} : ((read('$rowsKey.state', <String, dynamic>{}) as Map).cast<String, dynamic>()..remove('made'));
    return {'rows': listed ? read(rowsKey, []) : [], 'sales': read('$rowsKey.sales', []), 'state': state};
  }

  Future<void> push(int at) async {
    final prefs = await SharedPreferences.getInstance();
    final all = base64Encode(utf8.encode(jsonEncode(await collect(prefs))));
    final parts = math.max(1, (all.length / 4500).ceil());
    for (var part = 0; part < parts; part++) {
      await AppData.instance.api('backup_put', method: 'POST', body: {'part': part, 'parts': parts, 'at': at, 'data': all.substring(math.min(all.length, part * 4500), math.min(all.length, (part + 1) * 4500))}, quiet: true);
    }
  }

  /// The newer side wins. The first time on a phone, what both have is kept.
  Future<void> syncNow() async {
    final prefs = await SharedPreferences.getInstance();
    final at = prefs.getInt('$rowsKey.at') ?? 0;
    final res = await AppData.instance.api('backup_get', method: 'POST', body: {}, quiet: true);
    final items = (res as Map)['items'] as List? ?? const [];
    Map<String, dynamic>? theirs;
    var theirAt = 0;
    if (items.isNotEmpty) {
      theirs = (jsonDecode(utf8.decode(base64Decode(items.map((x) => (x as Map)['data']).join()))) as Map).cast<String, dynamic>();
      theirAt = _n((items.first as Map)['at']).toInt();
    }
    var now = at > 0 ? at : DateTime.now().millisecondsSinceEpoch;
    Future<void> restore(Map<String, dynamic> data) async {
      await prefs.setString(rowsKey, jsonEncode(data['rows'] ?? []));
      await prefs.setString('$rowsKey.sales', jsonEncode(data['sales'] ?? []));
      await prefs.setString('$rowsKey.state', jsonEncode(data['state'] ?? {}));
    }

    if (theirs != null && !(prefs.getBool('$rowsKey.synced') ?? false)) {
      final mine = await collect(prefs);
      List join(Object? a, Object? b) {
        final first = a as List? ?? const [];
        final have = {for (final r in first) (r as Map)['id']};
        return [...first, ...(b as List? ?? const []).where((r) => !have.contains((r as Map)['id']))];
      }

      now = DateTime.now().millisecondsSinceEpoch;
      await restore({'rows': join(mine['rows'], theirs['rows']), 'sales': join(mine['sales'], theirs['sales']), 'state': {...(theirs['state'] as Map? ?? const {}), ...(mine['state'] as Map)}});
      await push(now);
    } else if (theirs != null && theirAt > at) {
      now = theirAt;
      await restore(theirs);
    } else if (theirs == null || at > theirAt) {
      await push(now);
    }
    await prefs.setInt('$rowsKey.at', now);
    await prefs.setBool('$rowsKey.synced', true);
    _tlChanged.value++;
  }

  Future<void> backing(Future<void> Function() job) async {
    if (mounted) setState(() => cloud = 'Saving…');
    try {
      await job();
      if (mounted) setState(() => cloud = 'Backed up to your account');
    } catch (e) {
      if (mounted) setState(() => cloud = 'Not backed up. It will try again after your next change.');
    }
  }

  bool get online => AppData.instance.hasBackend && AppData.instance.loggedIn;

  void signedIn() {
    if (widget.stats || synced || !online) return;
    synced = true;
    backing(syncNow);
  }

  /// Something was changed on this phone: note when, and copy it up a little later.
  Future<void> touched() async {
    final prefs = await SharedPreferences.getInstance();
    final at = DateTime.now().millisecondsSinceEpoch;
    await prefs.setInt('$rowsKey.at', at);
    if (!online) return;
    later?.cancel();
    later = Timer(const Duration(milliseconds: 2500), () => backing(() => push(at)));
  }

  Future<void> forget() async {
    final prefs = await SharedPreferences.getInstance();
    for (final x in const ['', '.sales', '.state', '.at', '.synced']) {
      await prefs.remove('$rowsKey$x');
    }
    synced = false;
    cart.clear();
    for (final c in boxes.values) {
      c.clear();
    }
    _tlChanged.value++;
  }

  Widget account() => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: box(col([
          text('Backup & sync', size: 13, weight: FontWeight.w800),
          muted(online ? cloud : 'Sign in to keep your data safe and use it on another phone.'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (!online) small('Sign in', () => widget.env.onAction({'type': 'screen', 'screen': 'login'}), ghost: true),
            if (online)
              small('Log out', () => backing(() async {
                    await push(DateTime.now().millisecondsSinceEpoch);
                    await AppData.instance.run({'type': 'logout'});
                    await forget();
                  }), ghost: true),
            if (online)
              small('Delete account', () {
                if (sure('account')) {
                  backing(() async {
                    await AppData.instance.deleteAccount();
                    await forget();
                  });
                }
              }, ghost: true, tint: _tlRed),
          ]),
        ], gap: 8)),
      );

  @override
  void initState() {
    super.initState();
    _tlChanged.addListener(_load);
    AppData.instance.addListener(signedIn);
    _load().then((_) => signedIn());
  }

  @override
  void dispose() {
    _tlChanged.removeListener(_load);
    AppData.instance.removeListener(signedIn);
    later?.cancel();
    tick?.cancel();
    for (final c in boxes.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    List<_TlRow> list(String key) {
      try {
        return [for (final r in jsonDecode(prefs.getString(key) ?? '[]') as List) (r as Map).cast<String, dynamic>()];
      } catch (_) {
        return [];
      }
    }

    _TlRow one = {};
    try {
      one = (jsonDecode(prefs.getString('$rowsKey.state') ?? '{}') as Map).cast<String, dynamic>();
    } catch (_) {/* unreadable: start again */}
    if (!mounted) return;
    setState(() {
      rows = list(rowsKey);
      sales = list('$rowsKey.sales');
      v = one;
    });
    for (final e in boxes.entries) {
      if (e.key.startsWith('v ') && e.value.text.isEmpty) e.value.text = _str(v[e.key.substring(2)]);
    }
    watch();
  }

  Future<void> _keep(String key, Object value) async {
    await (await SharedPreferences.getInstance()).setString(key, jsonEncode(value));
  }

  void saveRows(List<_TlRow> next) {
    setState(() => rows = next);
    _keep(rowsKey, next).then((_) => touched()).then((_) => _tlChanged.value++);
  }

  void set(_TlRow more) {
    setState(() => v = {...v, ...more});
    _keep('$rowsKey.state', v).then((_) => touched());
  }

  void update(String rowId, _TlRow more) => saveRows([for (final r in rows) r['id'] == rowId ? {...r, ...more} : r]);

  /// True on the second tap within a few seconds.
  bool sure(String key) {
    if (armed == key) {
      armed = '';
      return true;
    }
    armed = key;
    Future.delayed(const Duration(seconds: 4), () {
      if (armed == key) armed = '';
    });
    say('Tap again to confirm');
    return false;
  }

  void say(String message) {
    if (mounted) ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(message)));
  }

  void copy(String value) {
    Clipboard.setData(ClipboardData(text: value));
    say('Copied');
  }

  void share(String value) {
    if (shareAvailable) {
      shareText(value);
    } else {
      copy(value);
    }
  }

  // ---- numbers ----

  double totalOf(_TlRow r) {
    final qty = _str(r['qty']).isEmpty ? 1.0 : _n(r['qty']);
    return switch (_str(kind['calc'])) {
      'invoice' => qty * _n(r['rate']) * (1 + _n(r['gst']) / 100),
      'qtyprice' => qty * _n(r['price']),
      _ => _n(r[_str(kind['money'])]),
    };
  }

  List<String> marks(_TlRow r) => [for (final m in r['marks'] as List? ?? const []) '$m'];
  int streak(_TlRow r) {
    final have = marks(r).toSet();
    var at = have.contains(_tlDay()) ? 0 : -1;
    var n = 0;
    while (have.contains(_tlDay(at))) {
      n++;
      at--;
    }
    return n;
  }

  _TlRow att(_TlRow r) => (r['att'] as Map? ?? {}).cast<String, dynamic>();

  String stat(_TlRow x) {
    final today = _tlDay();
    final month = today.substring(0, 7);
    final pos = engine == 'pos';
    final list = pos ? sales : rows;
    final a = _str(x['a']), b = _str(x['b']);
    double sum(Iterable<_TlRow> l, double Function(_TlRow) get) => l.fold(0, (s, r) => s + get(r));
    double total(_TlRow r) => pos ? _n(r['total']) : totalOf(r);
    final todays = list.where((r) => r['date'] == today);
    final months = list.where((r) => _str(r['date']).startsWith(month));
    return switch (_str(x['op'])) {
      'count' => '${rows.length}',
      'open' => '${rows.where((r) => r['done'] != true).length}',
      'done' => '${rows.where((r) => r['done'] == true).length}',
      'today' => '${todays.length}',
      'month' => '${months.length}',
      'sum' => _tlMoney(sum(rows, (r) => _n(r[a]))),
      'sumTotal' => _tlMoney(sum(rows, totalOf)),
      'sumToday' => _tlMoney(sum(todays, total)),
      'sumMonth' => _tlMoney(sum(months, total)),
      'sumWhere' => _tlMoney(sum(rows.where((r) => _str(r[a]) == b), totalOf)),
      'where' => '${rows.where((r) => _str(r[a]) == b).length}',
      'left' => _tlMoney(sum(rows, (r) => _n(r[a])) - sum(rows, (r) => _n(r[b]))),
      'low' => '${rows.where((r) => _n(r[a]) < _n(r[b])).length}',
      'reached' => '${rows.where((r) => _n(r[b]) > 0 && _n(r[a]) >= _n(r[b])).length}',
      'markedToday' => '${rows.where((r) => marks(r).contains(today)).length}',
      'bestStreak' => '${rows.fold<int>(0, (s, r) => math.max(s, streak(r)))}',
      'attend' => '${rows.where((r) => att(r)[today] == a).length}',
      _ => '',
    };
  }

  List<(String, String)> get stats => [for (final x in kind['stats'] as List? ?? const []) (stat((x as Map).cast<String, dynamic>()), _str(x['label']))];

  /// An input whose value is kept, for the calculators and makers.
  Widget kept(String key, String label, {String type = 'text', String start = ''}) => input('v $key', label, type: type, start: _str(v[key]).isEmpty ? start : _str(v[key]), changed: (t) => set({key: t}));

  // ---- add or change a row ----

  void open(_TlRow row) {
    for (final x in fields) {
      final key = _str(x['key']);
      final type = _str(x['type']);
      var value = _str(row[key]);
      if (value.isEmpty && type == 'date') value = kind['days'] == true ? day : _tlDay();
      if (value.isEmpty && type == 'choice') value = options(key).first;
      ctl('f $key').text = value;
    }
    setState(() => edit = row);
  }

  Widget field(_TlRow x) {
    final key = _str(x['key']), label = _str(x['label']), type = _str(x['type']);
    final box_ = ctl('f $key');
    if (type == 'choice') return col([muted(label), pills(options(key), box_.text, (o) => setState(() => box_.text = o))], gap: 3);
    if (type == 'date' || type == 'time') {
      return col([
        muted(label),
        button(type == 'date' ? _tlNice(box_.text) : (box_.text.isEmpty ? 'Pick a time' : box_.text), () async {
          if (type == 'date') {
            final pick = await showDatePicker(context: context, initialDate: DateTime.tryParse(box_.text) ?? DateTime.now(), firstDate: DateTime(2000), lastDate: DateTime(2100));
            if (pick != null && mounted) setState(() => box_.text = '${pick.year}-${pick.month.toString().padLeft(2, '0')}-${pick.day.toString().padLeft(2, '0')}');
          } else {
            final pick = await showTimePicker(context: context, initialTime: TimeOfDay.now());
            if (pick != null && mounted) setState(() => box_.text = '${pick.hour.toString().padLeft(2, '0')}:${pick.minute.toString().padLeft(2, '0')}');
          }
        }, ghost: true),
      ], gap: 3);
    }
    return input('f $key', label, type: type);
  }

  Widget form() {
    final row = edit!;
    final rowId = _str(row['id']);
    return box(col([
      head('${rowId.isEmpty ? 'New' : 'Edit'} ${kind['noun']}'),
      for (final x in fields) field(x),
      button('Save', () {
        final values = <String, dynamic>{for (final x in fields) _str(x['key']): ctl('f ${x['key']}').text.trim()};
        if (_str(values[_str(fields.first['key'])]).isEmpty) {
          say('Write the ${_str(fields.first['label']).toLowerCase()}');
          return;
        }
        saveRows(rowId.isEmpty
            ? [{'date': _tlDay(), ...values, 'id': '${DateTime.now().microsecondsSinceEpoch}'}, ...rows]
            : [for (final r in rows) r['id'] == rowId ? {...r, ...values} : r]);
        setState(() => edit = null);
      }),
      button('Cancel', () => setState(() => edit = null), ghost: true),
      if (rowId.isNotEmpty)
        button('Delete', () {
          if (!sure(rowId)) return;
          saveRows(rows.where((r) => r['id'] != rowId).toList());
          setState(() => edit = null);
        }, ghost: true, tint: _tlRed),
    ], gap: 10));
  }

  // ---- one row ----

  /// Each category of a list has its own colour: High is red, Medium amber, Low green.
  static const _tones = [Color(0xFFEF4444), Color(0xFFF59E0B), Color(0xFF10B981), Color(0xFF3B82F6), Color(0xFF8B5CF6), Color(0xFFEC4899), Color(0xFF14B8A6)];
  Color? toneOf(String key, Object? value) {
    if (!fields.any((x) => x['key'] == key && x['type'] == 'choice')) return null;
    final i = options(key).indexOf(_str(value));
    return i < 0 ? null : _tones[i % _tones.length];
  }

  /// How far along the whole list is (0 to 1), or null for a list that has no "done".
  double? get doneShare {
    if (rows.isEmpty) return null;
    final act = _str(kind['act']);
    if (act == 'check') return rows.where((r) => r['done'] == true).length / rows.length;
    if (act == 'streak') return rows.where((r) => marks(r).contains(_tlDay())).length / rows.length;
    if (progress.length != 2) return null;
    if (_str(kind['money']).isNotEmpty) {
      final want = rows.fold<double>(0, (s, r) => s + _n(r[progress[1]]));
      return want > 0 ? math.min(1, rows.fold<double>(0, (s, r) => s + _n(r[progress[0]])) / want) : null;
    }
    return rows.fold<double>(0, (s, r) => s + (_n(r[progress[1]]) > 0 ? math.min(1, _n(r[progress[0]]) / _n(r[progress[1]])) : 0)) / rows.length;
  }

  Widget chip(String label, Color? tint, IconData? icon) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: (tint ?? mut).withValues(alpha: .12), borderRadius: BorderRadius.circular(99)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (tint != null) Container(width: 6, height: 6, margin: const EdgeInsets.only(right: 4), decoration: BoxDecoration(color: tint, shape: BoxShape.circle)),
          if (icon != null) Padding(padding: const EdgeInsets.only(right: 4), child: Icon(icon, size: 11, color: mut)),
          Flexible(child: text(label, size: 10.5, weight: FontWeight.w700, color: tint ?? mut)),
        ]),
      );

  void redraw() => setState(() {});
  void setDay(String v) => setState(() => day = v);

  Widget entry(_TlRow r) {
    final rowId = _str(r['id']);
    final act = _str(kind['act']);
    final shown = fields.skip(1).where((x) => !const ['status', 'stage'].contains(x['key']) && _str(r[x['key']]).isNotEmpty).toList();
    final sub = progress.isNotEmpty
        ? [if (_str(r['date']).isNotEmpty) chip('by ${_tlNice(r['date'])}', null, Icons.calendar_today_outlined)]
        : [
            for (final x in shown)
              if (!const ['long', 'money', 'number'].contains(x['type']))
                chip(x['type'] == 'date' ? _tlNice(r[x['key']]) : _str(r[x['key']]), toneOf(_str(x['key']), r[x['key']]), switch (_str(x['type'])) { 'date' => Icons.calendar_today_outlined, 'time' => Icons.schedule, _ => null }),
          ];
    final mark = toneOf(_str(kind['filter']), r[kind['filter']]) ?? color;
    final long = shown.where((x) => x['type'] == 'long').firstOrNull;
    final total = _str(kind['money']).isEmpty ? 0.0 : totalOf(r);
    final done = r['done'] == true;
    final today = _tlDay();
    final stages = act == 'stage' ? options(_str(kind['actField'])) : <String>[];
    final current = _str(r[_str(kind['actField'])]);
    final at = stages.isEmpty ? 0 : math.max(0, stages.indexOf(current));
    final until = act == 'countdown' ? _tlUntil(r['date']) : 0;
    final low = act == 'step' && _n(r['qty']) < _n(r['min']);
    return rowLook(
        col([
          Row(children: [
            if (act != 'check' && act != 'countdown')
              Container(
                width: 40,
                height: 40,
                margin: const EdgeInsets.only(right: 11),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: mark.withValues(alpha: .12), borderRadius: BorderRadius.circular(math.min(round, 13))),
                child: act == 'attend' ? text(_str(r['title']).isEmpty ? '?' : _str(r['title']).characters.first.toUpperCase(), size: 16, weight: FontWeight.w800, color: mark) : Icon(_tlIcons[_str(kind['icon'])], size: 20, color: mark),
              ),
            if (act == 'check')
              Padding(
                padding: const EdgeInsets.only(right: 11),
                child: InkWell(
                  onTap: () => update(rowId, {'done': !done}),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(color: done ? color : Colors.transparent, borderRadius: BorderRadius.circular(math.min(round, 28)), border: Border.all(color: done ? color : mark, width: 2.5)),
                    child: done ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                  ),
                ),
              ),
            if (act == 'countdown')
              Container(
                width: 58,
                margin: const EdgeInsets.only(right: 11),
                padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(math.min(radius, 12))),
                child: Column(children: [FittedBox(child: text('${until.abs()}', size: 20, weight: FontWeight.w800, color: tone)), text(until < 0 ? 'days ago' : 'days', size: 9.5, weight: FontWeight.w700, color: tone)]),
              ),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => open(r),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_str(r['title']), style: style(14.5, weight: FontWeight.w800, color: done ? mut : null, title: true).copyWith(decoration: done ? TextDecoration.lineThrough : null)),
                  if (sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 5), child: Wrap(spacing: 6, runSpacing: 4, children: sub)),
                  if (long != null) Text(_str(r[long['key']]), maxLines: 3, overflow: TextOverflow.ellipsis, style: style(11.5, color: mut)),
                ]),
              ),
            ),
            if (total > 0 && progress.isEmpty) Padding(padding: const EdgeInsets.only(left: 8), child: text(_tlMoney(total), size: 14.5, weight: FontWeight.w800)),
          ]),
          if (act == 'step')
            Row(children: [
              Expanded(child: muted('In stock')),
              small('−', () => update(rowId, {'qty': _tlTrim(math.max(0, _n(r['qty']) - 1))}), ghost: true),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: text(_tlTrim(_n(r['qty'])), weight: FontWeight.w800, color: low ? _tlRed : null)),
              small('+', () => update(rowId, {'qty': _tlTrim(_n(r['qty']) + 1)}), ghost: true),
            ]),
          if (low) text('Low stock: order more', size: 11, weight: FontWeight.w800, color: _tlRed),
          if (progress.length == 2) ...growth(r),
          if (act == 'stage')
            Row(children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(99)), child: text(stages[at], size: 11, weight: FontWeight.w800, color: tone)),
              const SizedBox(width: 8),
              Expanded(
                child: Wrap(alignment: WrapAlignment.end, spacing: 6, runSpacing: 6, children: [
              if (id == 'invoice')
                small('Share', () => share('Invoice for ${r['title']}\n${_str(r['item'])} x ${_str(r['qty']).isEmpty ? '1' : r['qty']} @ ${_tlMoney(r['rate'])}\nGST ${_tlTrim(_n(r['gst']))}%\nTotal: ${_tlMoney(total)}\n${stages[at]}'), ghost: true),
              if (at < stages.length - 1 && stages[at] != 'Won') small('Move to ${stages[at + 1]}', () => update(rowId, {_str(kind['actField']): stages[at + 1]})),
                ]),
              ),
            ]),
          if (act == 'streak')
            Row(children: [
              for (var n = -6; n <= 0; n++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 5),
                    child: Builder(builder: (_) {
                      final date = _tlDay(n);
                      final on = marks(r).contains(date);
                      return InkWell(
                        onTap: () => update(rowId, {'marks': on ? marks(r).where((m) => m != date).toList() : [...marks(r), date]}),
                        child: Container(
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: on ? color : Colors.transparent, borderRadius: BorderRadius.circular(math.min(round, 10)), border: Border.all(color: n == 0 ? color : line, width: n == 0 ? 2 : 1)),
                          child: text(_tlWeek[DateTime.parse(date).weekday - 1][0], size: 11, weight: FontWeight.w800, color: on ? Colors.white : mut),
                        ),
                      );
                    }),
                  ),
                ),
              Icon(Icons.local_fire_department_outlined, size: 17, color: tone),
              text('${streak(r)}', weight: FontWeight.w800, color: tone),
            ]),
          if (act == 'attend')
            Row(children: [
              Expanded(
                child: Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final (mark, label) in const [('P', 'Present'), ('A', 'Absent'), ('H', 'Half day')])
                    small(label, () => update(rowId, {'att': {...att(r), today: mark}}), ghost: att(r)[today] != mark, fill: att(r)[today] == mark && mark == 'A' ? _tlRed : null),
                ]),
              ),
              const SizedBox(width: 6),
              muted(att(r).isEmpty ? '' : '${(att(r).values.fold<double>(0, (s, m) => s + (m == 'P' ? 1 : m == 'H' ? .5 : 0)) / att(r).length * 100).round()}%'),
            ]),
        ], gap: 8),
        rows.indexOf(r));
  }

  List<Widget> growth(_TlRow r) {
    final has = _n(r[progress[0]]), want = _n(r[progress[1]]);
    final money = _str(kind['money']).isNotEmpty || _str(r['unit']) == '₹';
    String show(double n) => money ? _tlMoney(n) : '${_tlTrim(n)} ${_str(r['unit'])}';
    final add = ctl('add ${r['id']}');
    return [
      spread('${show(has)} of ${show(want)}', '${want > 0 ? (has / want * 100).round() : 0}%', size: 12, second: _str(kind['money']).isNotEmpty && has > want ? _tlRed : tone),
      bar(want > 0 ? has / want : 0),
      Row(children: [
        Expanded(child: TextField(controller: add, keyboardType: const TextInputType.numberWithOptions(decimal: true), style: style(13), decoration: deco(_str(kind['money']).isNotEmpty ? 'Add an expense' : 'Add progress'))),
        const SizedBox(width: 8),
        small('Add', () {
          final n = double.tryParse(add.text.trim()) ?? 0;
          if (n == 0) return;
          update(_str(r['id']), {_str(kind['actField']): _tlTrim(has + n)});
          add.clear();
        }, ghost: true),
      ]),
    ];
  }

  // ---- notes: cards, and a full page to write on ----

  static const _shades = [null, Color(0xFFF59E0B), Color(0xFF10B981), Color(0xFF3B82F6), Color(0xFFEC4899), Color(0xFF8B5CF6)];
  int shadeOf(_TlRow r) => _n(r['shade']).toInt().clamp(0, _shades.length - 1);
  Color tint(int i) => _shades[i] == null ? panel : Color.alphaBlend(_shades[i]!.withValues(alpha: dark ? .26 : .16), panel);

  void openNote(_TlRow r) {
    ctl('n title').text = _str(r['title']);
    ctl('n note').text = _str(r['note']);
    setState(() => edit = r);
  }

  /// Every change is saved at once; a note with nothing written is not kept.
  void changeNote([_TlRow more = const {}]) {
    final next = <String, dynamic>{...edit!, ...more, 'title': ctl('n title').text, 'note': ctl('n note').text};
    edit = next;
    final blank = _str(next['title']).trim().isEmpty && _str(next['note']).trim().isEmpty;
    final had = rows.any((r) => r['id'] == next['id']);
    if (blank) {
      if (had) {
        saveRows(rows.where((r) => r['id'] != next['id']).toList());
      } else {
        setState(() {});
      }
      return;
    }
    saveRows(had ? [for (final r in rows) r['id'] == next['id'] ? next : r] : [next, ...rows]);
  }

  Widget noteCard(_TlRow r) {
    final corner = BorderRadius.circular(math.min(radius, 16));
    final title = _str(r['title']), body = _str(r['note']);
    return Material(
      color: tint(shadeOf(r)),
      shape: RoundedRectangleBorder(borderRadius: corner, side: BorderSide(color: line)),
      child: InkWell(
        borderRadius: corner,
        onTap: () => openNote(r),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: col([
            if (r['pinned'] == true) text('PINNED', size: 9.5, weight: FontWeight.w800, color: tone),
            if (title.isNotEmpty) Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: style(14, weight: FontWeight.w800, title: true)),
            if (body.isNotEmpty) Text(body, maxLines: 6, overflow: TextOverflow.ellipsis, style: style(12, color: mut)),
            text([_str(r['tag']), _tlNice(r['date'])].where((s) => s.isNotEmpty).join(' · '), size: 10.5, color: mut),
          ], gap: 6),
        ),
      ),
    );
  }

  Widget noteEditor() {
    final r = edit!;
    final body = ctl('n note').text.trim();
    final words = body.isEmpty ? 0 : body.split(RegExp(r'\s+')).length;
    final whole = [ctl('n title').text, ctl('n note').text].where((s) => s.trim().isNotEmpty).join('\n\n');
    void done() => setState(() => edit = null);
    Widget field(String key, String hint, TextStyle look, {int? lines = 1, int? atLeast}) => TextField(
          controller: ctl(key),
          onChanged: (_) => changeNote(),
          maxLines: lines,
          minLines: atLeast,
          keyboardType: lines == 1 ? null : TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          style: look,
          decoration: InputDecoration.collapsed(hintText: hint, hintStyle: look.copyWith(color: mut)),
        );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && mounted) done();
      },
      child: col([
        Row(children: [
          small('Done', done, ghost: true),
          const Spacer(),
          small(r['pinned'] == true ? 'Unpin' : 'Pin', () => changeNote({'pinned': r['pinned'] != true}), ghost: true),
          const SizedBox(width: 6),
          small('Share', () {
            if (whole.isNotEmpty) share(whole);
          }, ghost: true),
          const SizedBox(width: 6),
          small('Delete', () {
            if (!sure('${r['id']}')) return;
            saveRows(rows.where((x) => x['id'] != r['id']).toList());
            done();
          }, ghost: true, tint: _tlRed),
        ]),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(color: tint(shadeOf(r)), borderRadius: BorderRadius.circular(math.min(radius, 18)), border: Border.all(color: line)),
          child: col([
            field('n title', 'Title', style(21, weight: FontWeight.w800, title: true), lines: null),
            muted('${_tlNice(r['date'])} · $words ${words == 1 ? 'word' : 'words'}'),
            field('n note', 'Start writing...', style(14.5).copyWith(height: 1.65), lines: null, atLeast: 14),
          ], gap: 8),
        ),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final t in options('tag')) small(t, () => changeNote({'tag': t}), ghost: r['tag'] != t)]),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (var i = 0; i < _shades.length; i++)
            GestureDetector(
              onTap: () => changeNote({'shade': i}),
              child: Container(width: 30, height: 30, decoration: BoxDecoration(shape: BoxShape.circle, color: _shades[i] ?? panel, border: Border.all(color: shadeOf(r) == i ? ink : mut, width: shadeOf(r) == i ? 3 : 1))),
            ),
        ]),
      ], gap: 10),
    );
  }

  List<Widget> notesView() {
    if (edit != null) return [noteEditor()];
    final tags = options('tag');
    final q = ctl('q').text.toLowerCase();
    final found = rows.where((r) => (filter == 'All' || r['tag'] == filter) && '${r['title']} ${r['note']} ${r['tag']}'.toLowerCase().contains(q));
    final shown = [...found.where((r) => r['pinned'] == true), ...found.where((r) => r['pinned'] != true)];
    return [
      toolTop(_TlTopModel(
        big: '${rows.length}',
        label: rows.length == 1 ? 'note' : 'notes',
        find: 'Search notes',
        choices: [for (final t in ['All', ...tags]) (t, 0, filter == t, () => setState(() => filter = t))],
      )),
      button('+ New note', () => openNote({'id': '${DateTime.now().microsecondsSinceEpoch}', 'title': '', 'note': '', 'tag': filter == 'All' ? tags.first : filter, 'date': _tlDay(), 'pinned': false, 'shade': 0})),
      if (shown.isEmpty) empty(rows.isEmpty ? 'No notes yet. Write your first one.' : 'Nothing matches here'),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var side = 0; side < 2; side++) ...[
          if (side > 0) const SizedBox(width: 10),
          Expanded(child: col([for (var i = side; i < shown.length; i += 2) noteCard(shown[i])], gap: 10)),
        ],
      ]),
    ];
  }

  // ---- list and till ----

  List<Widget> listView() {
    if (edit != null) return [form()];
    final act = _str(kind['act']);
    final choices = _str(kind['filter']).isEmpty ? <String>[] : options(_str(kind['filter']));
    final q = ctl('q').text.toLowerCase();
    final shown = rows.where((r) => (filter == 'All' || r[kind['filter']] == filter) && (kind['days'] != true || r['date'] == day) && r.values.join(' ').toLowerCase().contains(q)).toList();
    if (kind['days'] == true) shown.sort((a, b) => _str(a['time']).compareTo(_str(b['time'])));
    if (act == 'countdown') shown.sort((a, b) => _str(a['date']).compareTo(_str(b['date'])));
    if (act == 'check') shown.sort((a, b) => (a['done'] == true ? 1 : 0) - (b['done'] == true ? 1 : 0));
    final next = act == 'countdown' ? shown.where((r) => _tlUntil(r['date']) >= 0).firstOrNull : null;
    final numbers = stats;
    final quick = ctl('quick');
    void addQuick() {
      if (quick.text.trim().isEmpty) return;
      saveRows([{'id': '${DateTime.now().microsecondsSinceEpoch}', 'title': quick.text.trim(), 'list': filter == 'All' ? 'Personal' : filter, 'date': _tlDay()}, ...rows]);
      quick.clear();
    }

    return [
      toolTop(_TlTopModel(
        big: next != null ? (_tlUntil(next['date']) == 0 ? 'Today' : '${_tlUntil(next['date'])}') : numbers.isEmpty ? null : numbers.first.$1,
        label: next != null ? '${_tlUntil(next['date']) == 0 ? '' : 'days to '}${next['title']}' : numbers.isEmpty ? '' : numbers.first.$2,
        stats: next != null || numbers.isEmpty ? const [] : numbers.skip(1).toList(),
        part: next != null ? null : doneShare,
        days: kind['days'] == true,
        find: kind['search'] == true ? 'Search $many' : null,
        choices: [for (final x in choices.isEmpty ? const <String>[] : ['All', ...choices]) (x, rows.where((r) => x == 'All' || r[kind['filter']] == x).length, x == filter, () => setState(() => filter = x))],
      )),
      if (id == 'todo')
        Row(children: [
          Expanded(child: TextField(controller: quick, onSubmitted: (_) => addQuick(), style: style(13.5), decoration: deco('Add and press enter'))),
          const SizedBox(width: 8),
          small('+', addQuick),
        ]),
      if (shown.isEmpty) empty(rows.isEmpty ? 'No $many yet. Add your first one.' : 'Nothing matches here'),
      if (shown.isNotEmpty) toolRows([for (final r in shown) entry(r)]),
      Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(round), boxShadow: shape == 'hard' ? [BoxShadow(color: ink, offset: const Offset(4, 4))] : [BoxShadow(color: color.withValues(alpha: .32), blurRadius: 24, offset: const Offset(0, 12))]),
        child: button('+  Add ${kind['noun']}', () => open({}), height: 52, size: 14),
      ),
    ];
  }

  List<Widget> posView() {
    if (edit != null) return [form()];
    final lines = [for (final r in rows) if ((cart[r['id']] ?? 0) > 0) (r, cart[r['id']]!)];
    final total = lines.fold<double>(0, (s, l) => s + _n(l.$1['price']) * l.$2);
    final q = ctl('q').text.toLowerCase();
    final shown = rows.where((r) => _str(r['title']).toLowerCase().contains(q)).toList();
    Widget product(_TlRow r) {
      final count = cart[r['id']] ?? 0;
      return box(
        Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          text(_str(r['title']), weight: FontWeight.w800),
          Row(children: [
            Expanded(child: text(_tlMoney(r['price']), weight: FontWeight.w800, color: tone)),
            if (count > 0) Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99)), child: text('$count', size: 11, weight: FontWeight.w800, color: Colors.white)),
          ]),
        ]),
        onTap: () => setState(() => cart[_str(r['id'])] = count + 1),
      );
    }

    return [
      toolTop(_TlTopModel(big: _tlMoney(total), label: total > 0 ? 'current bill' : 'tap products to bill', stats: stats.take(2).toList(), find: 'Search products')),
      if (shown.isEmpty) empty('No products yet. Add your first one.'),
      for (var i = 0; i < shown.length; i += 2)
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: product(shown[i])),
            const SizedBox(width: 10),
            Expanded(child: i + 1 < shown.length ? product(shown[i + 1]) : const SizedBox()),
          ]),
        ),
      if (lines.isNotEmpty)
        box(col([
          for (final (r, count) in lines)
            Row(children: [
              Expanded(child: text('${r['title']} × $count', size: 13)),
              text(_tlMoney(_n(r['price']) * count), size: 13, weight: FontWeight.w800),
              const SizedBox(width: 8),
              small('−', () => setState(() => cart[_str(r['id'])] = count - 1), ghost: true),
            ]),
          button('Charge ${_tlMoney(total)}', () {
            sales = [{'id': '${DateTime.now().microsecondsSinceEpoch}', 'date': _tlDay(), 'total': total, 'lines': lines.map((l) => '${l.$1['title']} x ${l.$2}').join(', ')}, ...sales];
            _keep('$rowsKey.sales', sales).then((_) => touched()).then((_) => _tlChanged.value++);
            setState(cart.clear);
            say('Bill saved');
          }),
          button('Share bill', () => share('$place\n${lines.map((l) => '${l.$1['title']} x ${l.$2} = ${_tlMoney(_n(l.$1['price']) * l.$2)}').join('\n')}\nTotal: ${_tlMoney(total)}'), ghost: true),
        ], gap: 7)),
      button('+ Add product', () => open({}), ghost: true),
      if (rows.isNotEmpty) pills([for (final r in rows) 'Edit ${r['title']}'], '', (x) => open(rows.firstWhere((r) => 'Edit ${r['title']}' == x))),
    ];
  }

  List<Widget> statsView() {
    final numbers = stats;
    final chart = _str(kind['chart']);
    final money = _str(kind['money']).isNotEmpty;
    final by = <String, double>{};
    for (final r in rows) {
      final key = _str(r[chart]);
      if (chart.isEmpty || key.isEmpty) continue;
      by[key] = (by[key] ?? 0) + (progress.isNotEmpty ? _n(r[progress[0]]) : money ? totalOf(r) : 1);
    }
    final groups = (by.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).take(6).toList();
    final top = groups.fold<double>(1, (s, e) => math.max(s, e.value));
    Widget number((String, String) n, double size, Color c) => box(Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          FittedBox(fit: BoxFit.scaleDown, child: text(n.$1, size: size, weight: FontWeight.w800, color: c)),
          muted(n.$2),
        ]));
    final label = _str(fields.where((x) => x['key'] == chart).firstOrNull?['label']).toLowerCase();
    return [
      text('Insights', size: 24, weight: FontWeight.w800, title: true),
      if (numbers.isNotEmpty) number(numbers.first, 34, tone),
      if (numbers.length > 1)
        Row(children: [
          for (var i = 1; i < numbers.length; i++) ...[if (i > 1) const SizedBox(width: 10), Expanded(child: number(numbers[i], 21, ink))],
        ]),
      if (groups.isNotEmpty) head('By ${label.isEmpty ? 'group' : label}'),
      if (groups.isNotEmpty)
        box(col([
          for (var i = 0; i < groups.length; i++)
            Builder(builder: (_) {
              final e = groups[i];
              final dot = toneOf(chart, e.key) ?? _tones[(i + 3) % _tones.length];
              return col([
                Row(children: [
                  Container(width: 9, height: 9, margin: const EdgeInsets.only(right: 8), decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
                  Expanded(child: text(e.key, size: 12.5)),
                  text(money ? _tlMoney(e.value) : _tlTrim(e.value), size: 12.5, weight: FontWeight.w800),
                ]),
                ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(value: (e.value / top).clamp(0, 1).toDouble(), minHeight: 10, color: dot, backgroundColor: dot.withValues(alpha: .14))),
              ], gap: 5);
            }),
        ], gap: 12)),
      if (engine == 'pos') head('Recent bills'),
      if (engine == 'pos' && sales.isEmpty) muted('Bills you charge show here.'),
      if (engine == 'pos')
        for (final s in sales.take(20))
          box(Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(_str(s['lines']), size: 12.5), muted(_tlNice(s['date']))])),
            text(_tlMoney(s['total']), weight: FontWeight.w800),
          ]), row: true),
      if (kind['act'] == 'check' && rows.any((r) => r['done'] == true))
        button('Clear finished', () {
          if (sure('clear')) saveRows(rows.where((r) => r['done'] != true).toList());
        }, ghost: true),
    ];
  }

  // ---- calculators and makers ----

  Widget title() => toolTop(const _TlTopModel());

  /// A block on the app's own colour, with its icon very large behind.
  Widget painted(Widget child, {EdgeInsets pad = const EdgeInsets.all(18)}) {
    final block = _str(d['hero']) == 'block';
    final r = math.min(radius + 6, 28).toDouble();
    return Container(
      margin: EdgeInsets.only(right: block ? 5 : 0, bottom: block ? 3 : 0),
      decoration: BoxDecoration(
        color: block ? color : null,
        gradient: block ? null : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color.lerp(color, Colors.white, .18)!, color, deep]),
        borderRadius: BorderRadius.circular(r),
        border: block ? Border.all(color: ink, width: 3) : null,
        boxShadow: [BoxShadow(color: block ? ink : color.withValues(alpha: .28), offset: Offset(block ? 5 : 0, block ? 5 : 14), blurRadius: block ? 0 : 28)],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(block ? r - 3 : r),
        child: Stack(children: [
          Positioned(left: -28, bottom: -36, child: Transform.rotate(angle: -.21, child: Icon(_tlIcons[_str(kind['icon'])], size: 140, color: Colors.white.withValues(alpha: .13)))),
          Padding(padding: pad, child: child),
        ]),
      ),
    );
  }

  Widget screen(String top, String big, [Widget? under]) => toolScreen(top, big, under);

  Widget legend(String label, String value, [Color? dot]) => Row(children: [
        if (dot != null) Container(width: 9, height: 9, margin: const EdgeInsets.only(right: 8), decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
        Expanded(child: text(label, size: 13)),
        text(value, size: 13, weight: FontWeight.w800),
      ]);

  List<Widget> calcView() {
    final expr = _str(v['expr']);
    final history = [for (final h in v['history'] as List? ?? const []) '$h'];
    void press(String key) {
      if (key == 'C') {
        set({'expr': ''});
      } else if (key == '⌫') {
        if (expr.isNotEmpty) set({'expr': expr.substring(0, expr.length - 1)});
      } else if (key == '=') {
        final out = _tlCalculate(expr);
        if (out.isNotEmpty) set({'expr': out, 'history': ['$expr = $out', ...history].take(5).toList()});
      } else if (expr.length < 60) {
        set({'expr': '$expr$key'});
      }
    }

    const keys = ['C', '⌫', '%', '÷', '7', '8', '9', '×', '4', '5', '6', '-', '1', '2', '3', '+', '00', '0', '.', '='];
    final out = _tlCalculate(expr);
    return [
      screen(expr, out.isEmpty ? '0' : out, const SizedBox(height: 28)),
      for (var i = 0; i < keys.length; i += 4)
        Row(children: [
          for (var j = i; j < i + 4; j++) ...[
            if (j > i) const SizedBox(width: 9),
            Expanded(
              child: button(keys[j], () => press(keys[j]),
                  ghost: !const ['÷', '×', '-', '+', '='].contains(keys[j]), fill: RegExp(r'[0-9.]').hasMatch(keys[j]) ? panel : null, tint: RegExp(r'[0-9.]').hasMatch(keys[j]) ? ink : null, height: 60, size: 20, icon: keys[j] == '⌫' ? Icons.backspace_outlined : null),
            ),
          ],
        ]),
      if (history.isNotEmpty) box(col([muted('History'), for (final h in history) text(h, size: 13, align: TextAlign.right)], gap: 6)),
    ];
  }

  List<Widget> convertView() {
    final all = (_tlAll['units'] as Map).cast<String, dynamic>();
    final group = all.containsKey(v['group']) ? _str(v['group']) : 'Length';
    final table = (all[group] as Map).cast<String, dynamic>();
    final units = table.keys.toList();
    final from = units.contains(v['from']) ? _str(v['from']) : units[0];
    final to = units.contains(v['to']) ? _str(v['to']) : units[1];
    final value = double.tryParse(v.containsKey('value') ? _str(v['value']) : '1') ?? 0;
    double result;
    if (group == 'Temperature') {
      final c = from == 'Fahrenheit' ? (value - 32) * 5 / 9 : from == 'Kelvin' ? value - 273.15 : value;
      result = to == 'Fahrenheit' ? c * 9 / 5 + 32 : to == 'Kelvin' ? c + 273.15 : c;
    } else {
      result = value * _n(table[from]) / _n(table[to]);
    }
    final amount = ctl('v value', v.containsKey('value') ? _str(v['value']) : '1');
    return [
      pills(all.keys.toList(), group, (g) => set({'group': g})),
      box(col([
        muted('From $from'),
        TextField(controller: amount, onChanged: (t) => set({'value': t}), keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true), style: style(38, weight: FontWeight.w800, title: true), decoration: const InputDecoration.collapsed(hintText: '0')),
        pills(units, from, (u) => set({'from': u})),
      ], gap: 8)),
      Center(
        child: Material(
          color: color,
          shape: CircleBorder(side: BorderSide(color: paper, width: 4)),
          child: InkWell(customBorder: const CircleBorder(), onTap: () => set({'from': to, 'to': from}), child: const SizedBox(width: 50, height: 50, child: Icon(Icons.swap_vert, color: Colors.white))),
        ),
      ),
      screen('To $to', _tlTrim(result)),
      pills(units, to, (u) => set({'to': u})),
    ];
  }

  List<Widget> passwordView() {
    final length = v['length'] is num ? (v['length'] as num).toInt() : 14;
    final upper = v['upper'] != false, numbers = v['numbers'] != false, symbols = v['symbols'] != false;
    final made = _str(v['made']);
    void make(int n, bool u, bool d_, bool s) {
      final groups = ['abcdefghijkmnopqrstuvwxyz', if (u) 'ABCDEFGHJKLMNPQRSTUVWXYZ', if (d_) '23456789', if (s) r'!@#$%&*?-_+='];
      final random = math.Random.secure();
      final all = groups.join();
      final out = [for (final g in groups) g[random.nextInt(g.length)]];
      while (out.length < n) {
        out.add(all[random.nextInt(all.length)]);
      }
      out.shuffle(random);
      // The password itself is not saved: only the choices.
      setState(() => v = {...v, 'length': n, 'upper': u, 'numbers': d_, 'symbols': s, 'made': out.join()});
      _keep('$rowsKey.state', {...v}..remove('made'));
    }

    final strength = length >= 14 && numbers && symbols ? 'Very strong' : length >= 12 ? 'Strong' : length >= 10 ? 'Fair' : 'Weak';
    final bars = made.isEmpty ? 0 : const ['Weak', 'Fair', 'Strong', 'Very strong'].indexOf(strength) + 1;
    Widget toggle(String sample, String label, bool on, VoidCallback tap) => InkWell(
          onTap: tap,
          child: Row(children: [
            Container(width: 40, height: 34, alignment: Alignment.center, decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(10)), child: text(sample, size: 11.5, weight: FontWeight.w800, color: tone)),
            const SizedBox(width: 12),
            Expanded(child: text(label, weight: FontWeight.w700)),
            Switch(value: on, onChanged: (_) => tap(), activeTrackColor: color, activeThumbColor: Colors.white),
          ]),
        );
    return [
      screen(
        made.isEmpty ? 'Tap Generate' : strength,
        made.isEmpty ? '••••••••••' : made,
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Row(children: [
            for (var n = 1; n <= 4; n++) Expanded(child: Container(height: 6, margin: const EdgeInsets.only(right: 5), decoration: BoxDecoration(color: Colors.white.withValues(alpha: n <= bars ? 1 : .28), borderRadius: BorderRadius.circular(6)))),
          ]),
        ),
      ),
      box(col([
        Row(children: [Expanded(child: text('Length', weight: FontWeight.w700)), text('$length', size: 26, weight: FontWeight.w800, color: tone)]),
        Slider(value: length.toDouble(), min: 8, max: 32, divisions: 24, activeColor: color, onChanged: (n) => make(n.round(), upper, numbers, symbols)),
      ], gap: 0)),
      box(col([
        toggle('A-Z', 'Capital letters', upper, () => make(length, !upper, numbers, symbols)),
        toggle('0-9', 'Numbers', numbers, () => make(length, upper, !numbers, symbols)),
        toggle('!@#', 'Symbols', symbols, () => make(length, upper, numbers, !symbols)),
      ], gap: 4)),
      Row(children: [
        Expanded(child: button(made.isEmpty ? 'Generate' : 'New one', () => make(length, upper, numbers, symbols), height: 50, size: 14)),
        if (made.isNotEmpty) ...[const SizedBox(width: 10), Expanded(child: button('Copy', () => copy(made), ghost: true, height: 50, size: 14))],
      ]),
      text('Passwords are made on your phone and never sent anywhere.', size: 11.5, color: mut, align: TextAlign.center),
    ];
  }

  List<Widget> qrView() {
    final type = _str(v['qrType']).isEmpty ? 'Link or text' : _str(v['qrType']);
    final data = switch (type) {
      'UPI' => _str(v['upi']).isEmpty ? '' : 'upi://pay?pa=${Uri.encodeComponent(_str(v['upi']))}&pn=${Uri.encodeComponent(_str(v['payee']))}${_n(v['amount']) > 0 ? '&am=${_tlTrim(_n(v['amount']))}' : ''}&cu=INR',
      'Wi-Fi' => _str(v['ssid']).isEmpty ? '' : 'WIFI:T:WPA;S:${v['ssid']};P:${_str(v['wifi'])};;',
      'Phone' => _str(v['phone']).isEmpty ? '' : 'tel:${v['phone']}',
      _ => _str(v['text']),
    };
    return [
      painted(
        Column(mainAxisSize: MainAxisSize.min, children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: buildQrWidget(data: data, size: 184, fg: Colors.black, bg: Colors.white),
            ),
          ),
          const SizedBox(height: 12),
          text(data.isEmpty ? 'Type below to make your code' : data, size: 12, color: Colors.white, align: TextAlign.center),
        ]),
        pad: const EdgeInsets.all(20),
      ),
      Row(children: [
        for (final (value, label) in const [('Link or text', 'Link'), ('UPI', 'UPI'), ('Wi-Fi', 'Wi-Fi'), ('Phone', 'Phone')]) ...[
          if (value != 'Link or text') const SizedBox(width: 7),
          Expanded(child: button(label, () => set({'qrType': value}), ghost: value != type, height: 40, size: 12, side: 2)),
        ],
      ]),
      box(col([
        if (type == 'Link or text') kept('text', 'Link or text'),
        if (type == 'UPI') kept('upi', 'UPI ID'),
        if (type == 'UPI') kept('payee', 'Name'),
        if (type == 'UPI') kept('amount', 'Amount (optional)', type: 'number'),
        if (type == 'Wi-Fi') kept('ssid', 'Wi-Fi name'),
        if (type == 'Wi-Fi') kept('wifi', 'Wi-Fi password'),
        if (type == 'Phone') kept('phone', 'Mobile number', type: 'phone'),
        if (data.isNotEmpty) button('Share the text', () => share(data), ghost: true),
      ], gap: 10)),
    ];
  }

  static const _minutes = {'Focus': 25, 'Short break': 5, 'Long break': 15};
  String get mode => _minutes.containsKey(v['mode']) ? _str(v['mode']) : 'Focus';
  int get left {
    final end = _n(v['end']).toInt();
    if (end > 0) return math.max(0, ((end - DateTime.now().millisecondsSinceEpoch) / 1000).ceil());
    return v['left'] is num ? (v['left'] as num).toInt() : _minutes[mode]! * 60;
  }

  /// The pomodoro redraws every half second while it runs, and moves on when it ends.
  void watch() {
    tick?.cancel();
    if (engine != 'pomodoro' || _n(v['end']) <= 0) return;
    tick = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!mounted) return;
      if (left > 0) {
        setState(() {});
        return;
      }
      tick?.cancel();
      final today = _tlDay();
      final done = v['day'] == today ? _n(v['count']).toInt() : 0;
      final next = mode == 'Focus' ? ((done + 1) % 4 == 0 ? 'Long break' : 'Short break') : 'Focus';
      SystemSound.play(SystemSoundType.alert);
      HapticFeedback.vibrate();
      say('$mode finished');
      set({'end': 0, 'left': null, 'day': today, 'count': mode == 'Focus' ? done + 1 : done, 'mode': next});
    });
  }

  List<Widget> pomodoroView() {
    final running = _n(v['end']) > 0;
    final seconds = left;
    final done = v['day'] == _tlDay() ? _n(v['count']).toInt() : 0;
    return [
      pills(_minutes.keys.toList(), mode, (m) {
        tick?.cancel();
        set({'mode': m, 'end': 0, 'left': null});
      }),
      Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: color.withValues(alpha: .18), blurRadius: 40)]),
          child: ringOf(
            seconds / (_minutes[mode]! * 60),
            246,
            16,
            soft,
            color,
            FittedBox(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                text('${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}', size: 58, weight: FontWeight.w800, title: true),
                muted(mode),
              ]),
            ),
          ),
        ),
      ),
      Row(children: [
        Expanded(
          flex: 2,
          child: button(running ? 'Pause' : 'Start', () {
            if (running) {
              tick?.cancel();
              set({'end': 0, 'left': seconds});
            } else {
              set({'end': DateTime.now().millisecondsSinceEpoch + seconds * 1000, 'left': null});
              watch();
            }
          }, height: 54, size: 16),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: button('Reset', () {
            tick?.cancel();
            set({'end': 0, 'left': null});
          }, ghost: true, height: 54),
        ),
      ]),
      box(col([
        Row(children: [Expanded(child: text('Focus sessions today', weight: FontWeight.w700)), text('$done', size: 24, weight: FontWeight.w800, color: tone)]),
        Row(children: [
          for (var n = 0; n < 4; n++) Expanded(child: Container(height: 8, margin: const EdgeInsets.only(right: 8), decoration: BoxDecoration(color: n < (done % 4 == 0 ? (done > 0 ? 4 : 0) : done % 4) ? color : soft, borderRadius: BorderRadius.circular(8)))),
        ]),
        muted('Every fourth session earns a long break.'),
      ], gap: 8)),
    ];
  }

  List<Widget> emiView() {
    String value(String key, String start) => v.containsKey(key) ? _str(v[key]) : start;
    final amount = double.tryParse(value('amount', '500000')) ?? 0;
    final rate = (double.tryParse(value('rate', '9.5')) ?? 0) / 1200;
    final months = ((double.tryParse(value('years', '5')) ?? 0) * 12).round();
    var emi = 0.0;
    if (amount > 0 && months > 0) {
      final grow = math.pow(1 + rate, months).toDouble();
      emi = rate > 0 ? amount * rate * grow / (grow - 1) : amount / months;
    }
    final total = emi * months;
    const gold = Color(0xFFF59E0B);
    Widget slide(String key, String label, String start, double min, double max, String Function(double) shown) {
      final now = double.tryParse(value(key, start)) ?? 0;
      final typed = ctl('v $key', value(key, start));
      return col([
        Row(children: [
          Expanded(child: text(label, weight: FontWeight.w700)),
          SizedBox(width: 124, child: TextField(controller: typed, onChanged: (t) => set({key: t}), textAlign: TextAlign.right, keyboardType: const TextInputType.numberWithOptions(decimal: true), style: style(13.5, weight: FontWeight.w800, color: tone), decoration: deco(''))),
        ]),
        Slider(
          value: now.clamp(min, max).toDouble(),
          min: min,
          max: max,
          activeColor: color,
          onChanged: (n) {
            final next = key == 'rate' ? _tlTrim((n * 10).roundToDouble() / 10) : _tlTrim(key == 'amount' ? (n / 10000).roundToDouble() * 10000 : n.roundToDouble());
            typed.text = next;
            set({key: next});
          },
        ),
        muted(shown(now)),
      ], gap: 2);
    }

    final part = total > 0 ? amount / total : 0.0;
    return [
      screen('Monthly EMI', _tlMoney(emi), text('for $months months', size: 12, color: Colors.white.withValues(alpha: .85), align: TextAlign.right)),
      box(col([
        slide('amount', 'Loan amount', '500000', 10000, 10000000, _tlMoney),
        slide('rate', 'Interest % a year', '9.5', 1, 30, (n) => '${_tlTrim(n)}% a year'),
        slide('years', 'Years', '5', 1, 30, (n) => '${_tlTrim(n)} years'),
      ], gap: 14)),
      box(Row(children: [
        ringOf(part, 96, 14, gold, color, FittedBox(child: text('${(part * 100).round()}%', size: 14, weight: FontWeight.w800))),
        const SizedBox(width: 16),
        Expanded(child: col([legend('Loan', _tlMoney(amount), color), legend('Interest', _tlMoney(total - amount), gold), legend('Total', _tlMoney(total))], gap: 8)),
      ])),
    ];
  }

  List<Widget> resumeView() {
    final cv = (v['cv'] as Map? ?? {}).cast<String, dynamic>();
    final editing = v['editing'] != false || _str(cv['title']).isEmpty;
    if (editing) {
      Widget head(String name) => Row(children: [
            Container(width: 5, height: 16, margin: const EdgeInsets.only(right: 8), decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5))),
            text(name, size: 13.5, weight: FontWeight.w800),
          ]);
      Widget group(String name, List<String> keys) => box(col([
            head(name),
            for (final x in fields)
              if (keys.contains(x['key'])) input('cv ${x['key']}', _str(x['label']), type: _str(x['type']), start: _str(cv[x['key']])),
          ], gap: 10));
      return [
        group('About you', const ['title', 'role', 'summary']),
        group('Contact', const ['phone', 'email', 'city']),
        group('Work and study', const ['experience', 'education', 'skills']),
        button('Show my resume', () {
          final next = <String, dynamic>{for (final x in fields) _str(x['key']): ctl('cv ${x['key']}').text.trim()};
          if (_str(next['title']).isEmpty) {
            say('Write your name');
            return;
          }
          set({'cv': next, 'editing': false});
        }),
      ];
    }
    List<String> lines(String key, [String by = '\n']) => _str(cv[key]).split(by).map((x) => x.trim()).where((x) => x.isNotEmpty).toList();
    final contact = ['phone', 'email', 'city'].map((k) => _str(cv[k])).where((x) => x.isNotEmpty).join(' · ');
    Widget head(String name) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(children: [
            Container(width: 5, height: 16, margin: const EdgeInsets.only(right: 8), decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5))),
            text(name, size: 13.5, weight: FontWeight.w800),
          ]),
        );
    Widget section(String name, List<String> list) => col([
          head(name),
          for (final x in list) Container(padding: const EdgeInsets.only(left: 11), decoration: BoxDecoration(border: Border(left: BorderSide(color: line, width: 2))), child: text(x, size: 12.5)),
        ], gap: 5);
    final plain = [_str(cv['title']), _str(cv['role']), contact, '', _str(cv['summary']), '', 'EXPERIENCE', ...lines('experience'), '', 'EDUCATION', ...lines('education'), '', 'SKILLS', _str(cv['skills'])].join('\n');
    final name = _str(cv['title']);
    return [
      painted(Row(children: [
        Container(width: 52, height: 52, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .22)), child: text(name.isEmpty ? '?' : name.characters.first.toUpperCase(), size: 22, weight: FontWeight.w800, color: Colors.white)),
        const SizedBox(width: 13),
        Expanded(child: col([text(name, size: 21, weight: FontWeight.w800, color: Colors.white, title: true), text(_str(cv['role']), size: 13, color: Colors.white)], gap: 0)),
      ])),
      box(col([
        muted(contact),
        if (_str(cv['summary']).isNotEmpty) text(_str(cv['summary']), size: 12.5),
        if (lines('experience').isNotEmpty) section('Experience', lines('experience')),
        if (lines('education').isNotEmpty) section('Education', lines('education')),
        if (lines('skills', ',').isNotEmpty) head('Skills'),
        if (lines('skills', ',').isNotEmpty) Wrap(spacing: 6, runSpacing: 6, children: [for (final x in lines('skills', ',')) chip(x, tone, null)]),
      ], gap: 8)),
      Row(children: [
        Expanded(child: button('Edit', () => set({'editing': true}))),
        const SizedBox(width: 10),
        Expanded(child: button('Share', () => share(plain), ghost: true)),
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final children = widget.stats
        ? statsView()
        : switch (engine) {
            'list' => id == 'notes' ? notesView() : listView(),
            'pos' => posView(),
            // It has its own header: the home screen's title, or the open project's name.
            'video' => videoView(),
            'rent' => rentView(),
            'piano' => pianoView(),
            _ => [
                title(),
                ...switch (engine) {
                  'calc' => calcView(),
                  'convert' => convertView(),
                  'password' => passwordView(),
                  'qr' => qrView(),
                  'pomodoro' => pomodoroView(),
                  'emi' => emiView(),
                  _ => resumeView(),
                },
              ],
          };
    return col([...children, if (!widget.stats && AppData.instance.hasServer) account()]);
  }
}
