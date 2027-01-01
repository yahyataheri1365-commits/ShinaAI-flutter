// The clinic / doctor app components, driven by shared/clinicViews.js. Mirrors web/src/ClinicLeaves.jsx.
part of 'leaves.dart';

typedef _HxRow = Map<String, dynamic>;

const _hxFlowLists = {'appt_list', 'rx_list', 'vital_list', 'laborder_list', 'bill_list', 'family_list', 'member_list', 'stock_list'};
const _hxSlots = ['10:00', '10:30', '11:00', '11:30', '12:00', '12:30', '17:00', '17:30', '18:00', '18:30', '19:00', '19:30'];
const _hxRed = Color(0xFFE8365A);
const _hxGreen = Color(0xFF12A36B);
const _hxAmber = Color(0xFFD07F00);
const _hxTones = {'Done': _hxGreen, 'Paid': _hxGreen, 'Available': _hxGreen, 'Report ready': _hxGreen, 'With doctor': Color(0xFF1F5EFF), 'Booked': _hxAmber, 'Waiting': _hxAmber, 'Unpaid': _hxAmber, 'Cancelled': _hxRed, 'On leave': _hxRed, 'Low': _hxRed};
final _hxSkins = {
  for (final k in _kindsOf('clinic')) k.id: (hero: k.hero, soft: k.c('soft'), card: k.c('card'), ink: k.c('ink'), mut: k.c('mut'), line: k.c('line')),
  'care': (hero: [Color(0xFF0B2A8F), Color(0xFF1F5EFF), Color(0xFF38BDF8)], soft: Color(0xFFEAF1FF), card: Color(0xFFFFFFFF), ink: Color(0xFF0C1633), mut: Color(0xFF6B7694), line: Color(0xFFE7EBF5)),
  'calm': (hero: [Color(0xFF043B37), Color(0xFF0B8A7A), Color(0xFF5EDBB8)], soft: Color(0xFFE0F5F1), card: Color(0xFFFFFFFF), ink: Color(0xFF072B27), mut: Color(0xFF607C78), line: Color(0xFFDFEDEA)),
  'night': (hero: [Color(0xFF1B1F4D), Color(0xFF4650C8), Color(0xFF8B5CF6)], soft: Color(0xFF1F2547), card: Color(0xFF151A30), ink: Color(0xFFEEF0FF), mut: Color(0xFF8E96BC), line: Color(0xFF252B47)),
};
const _hxRoles = {'user': 'Patient', 'doctor': 'Doctor', 'reception': 'Reception', 'admin': 'Clinic owner'};
const _hxIcons = {
  'cal': Icons.calendar_today_outlined, 'steth': Icons.medical_services_outlined, 'user': Icons.person_outline, 'clock': Icons.schedule, 'file': Icons.description_outlined,
  'pill': Icons.medication_outlined, 'flask': Icons.science_outlined, 'heart': Icons.favorite_border, 'chart': Icons.bar_chart, 'bill': Icons.receipt_long_outlined,
  'dumb': Icons.fitness_center, 'qr': Icons.qr_code_2, 'food': Icons.restaurant_outlined, 'card': Icons.credit_card, 'flame': Icons.local_fire_department_outlined,
  'drop': Icons.water_drop_outlined, 'bell': Icons.notifications_none, 'chat': Icons.chat_bubble_outline, 'box': Icons.inventory_2_outlined,
  'gift': Icons.card_giftcard,
  'bed': Icons.bed_outlined,
  'key': Icons.key_outlined,
  'out': Icons.logout,
  'walk': Icons.directions_walk, 'phone': Icons.call_outlined, 'team': Icons.group_outlined, 'star': Icons.star_border_rounded,
};
const _hxLinks = {
  'user': [('appts', 'My appointments', 'cal'), ('family', 'Family', 'team'), ('bills', 'Bills', 'bill'), ('clinic', 'Our clinic', 'phone')],
  'doctor': [('appts', 'Appointments', 'cal'), ('records', 'Prescriptions', 'file')],
  'reception': [('bills', 'Bills', 'bill'), ('stock', 'Pharmacy stock', 'pill')],
  'admin': [('reports', 'Reports', 'chart'), ('doctors_admin', 'Manage doctors', 'steth'), ('stock', 'Pharmacy stock', 'pill'), ('clinic', 'Clinic details', 'phone')],
};
const _hxCommon = ['Paracetamol 650', 'Cetirizine 10', 'Azithromycin 500', 'Pantoprazole 40', 'ORS', 'Vitamin D3'];
// Drawn portraits: skin, hair, coat, long hair.
const _hxFaces = [
  (Color(0xFFFFD9C7), Color(0xFF3B2A20), Color(0xFF1F5EFF), true),
  (Color(0xFFF2C29B), Color(0xFF20242C), Color(0xFF0B8A7A), false),
  (Color(0xFFE8B08A), Color(0xFF4A2C1D), Color(0xFF8B5CF6), true),
  (Color(0xFFC68B66), Color(0xFF14161B), Color(0xFFE0763A), false),
];

final Map<String, dynamic> _hxData = jsonDecode(_clConfig) as Map<String, dynamic>;
_HxRow? _hxViewOf(String id) => (_hxData['views'] as Map)[id] as _HxRow?;

/// What was picked on the way to booking or to writing a prescription.
String _hxDoctor = '';
_HxRow? _hxAppt;

Widget? _clinicLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  if (type != 'hxhome' && type != 'hxview') return null;
  final view = type == 'hxhome' ? 'home' : _s(p, 'view', 'doctors');
  return _Clinic(key: ValueKey('hx $view'), view: view, look: _s(p, 'look', 'care'), env: env, color: _c(p, 'color') ?? primary, place: _s(p, 'place', ''));
}

String _hxFill(Object? template, _HxRow row) {
  final slot = RegExp(r'\{(\w+)\}');
  return _str(template)
      .split('\n')
      .map((line) => line.split(' · ').where((part) {
            final keys = slot.allMatches(part).map((m) => m[1]!).toList();
            return keys.isEmpty || keys.any((k) => _str(row[k]).isNotEmpty);
          }).join(' · ').replaceAllMapped(slot, (m) {
            final v = _str(row[m[1]]);
            return RegExp(r'^\d{4}-\d\d-\d\d$').hasMatch(v) ? _hxNice(v) : v;
          }))
      .where((l) => l.trim().isNotEmpty && l.trim() != 'warn below')
      .join('\n');
}

String _hxDay(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String _hxClock() {
  final d = DateTime.now();
  return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

String _hxNice(Object? day) {
  final d = DateTime.tryParse(_str(day));
  if (d == null) return _str(day);
  const week = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const month = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${week[d.weekday - 1]}, ${d.day} ${month[d.month - 1]}';
}

/// After the last slot of the evening, booking opens on tomorrow.
DateTime _hxFirstDay() => _hxClock().compareTo(_hxSlots.last) >= 0 ? DateTime.now().add(const Duration(days: 1)) : DateTime.now();
String _hxMoney(Object? n) => '₹${_n(n).round()}';

/// "Paracetamol | After food | 1-0-1" per line.
List<({String name, String how, List<bool> dose})> _hxMeds(Object? text) => [
      for (final line in _str(text).split('\n'))
        if (line.split('|').first.trim().isNotEmpty)
          () {
            final p = line.split('|').map((x) => x.trim()).toList();
            final d = (p.length > 2 ? p[2] : '').split('-');
            return (name: p[0], how: p.length > 1 ? p[1] : '', dose: [for (var i = 0; i < 3; i++) i < d.length && d[i].trim() == '1']);
          }(),
    ];

class _HxFace extends CustomPainter {
  const _HxFace(this.face);
  final (Color, Color, Color, bool) face;
  @override
  void paint(Canvas canvas, Size size) {
    final (skin, hair, coat, long) = face;
    canvas.scale(size.width / 60);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 60, 60), Paint()..color = coat.withValues(alpha: 0.14));
    if (long) {
      canvas.drawPath(Path()..moveTo(14, 44)..cubicTo(12, 20, 18, 10, 30, 10)..cubicTo(42, 10, 48, 20, 46, 44)..close(), Paint()..color = hair);
    }
    canvas.drawPath(Path()..moveTo(8, 60)..cubicTo(10, 46, 19, 41, 30, 41)..cubicTo(41, 41, 50, 46, 52, 60)..close(), Paint()..color = coat);
    canvas.drawPath(Path()..moveTo(23, 42)..lineTo(30, 52)..lineTo(37, 42)..close(), Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(30, 27), 11.5, Paint()..color = skin);
    canvas.drawPath(
        Path()..moveTo(18, 26)..cubicTo(18, 16, 24, 11, 30, 11)..cubicTo(38, 11, 43, 16, 42, 26)..cubicTo(36, 25, 32, 22, 29, 18)..cubicTo(27, 23, 23, 25, 18, 26)..close(), Paint()..color = hair);
    canvas.drawCircle(const Offset(26, 29), 1.3, Paint()..color = const Color(0xFF222222));
    canvas.drawCircle(const Offset(35, 29), 1.3, Paint()..color = const Color(0xFF222222));
    canvas.drawPath(Path()..moveTo(27, 34)..quadraticBezierTo(30, 36.5, 33, 34), Paint()
      ..color = const Color(0xFF8A4B3A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_HxFace old) => old.face != face;
}

class _HxLine extends CustomPainter {
  const _HxLine(this.points, this.color, this.dot);
  final List<double> points;
  final Color color, dot;
  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final top = points.reduce(math.max), low = points.reduce(math.min);
    final xy = [
      for (var i = 0; i < points.length; i++) Offset(6 + i * (size.width - 12) / math.max(1, points.length - 1), size.height - 12 - (points[i] - low) / math.max(1, top - low) * (size.height - 24)),
    ];
    final line = Path()..moveTo(xy.first.dx, xy.first.dy);
    for (final p in xy.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }
    final area = Path.from(line)
      ..lineTo(xy.last.dx, size.height)
      ..lineTo(xy.first.dx, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = color.withValues(alpha: 0.13));
    canvas.drawPath(line, Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round);
    for (final p in xy) {
      canvas.drawCircle(p, 4.5, Paint()..color = color);
      canvas.drawCircle(p, 2.5, Paint()..color = dot);
    }
  }

  @override
  bool shouldRepaint(_HxLine old) => true;
}

class _Clinic extends StatefulWidget {
  const _Clinic({super.key, required this.view, required this.look, required this.env, required this.color, this.place = ''});
  final String view, look, place;
  final LeafEnv env;
  final Color color;
  @override
  State<_Clinic> createState() => _ClinicState();
}

class _ClinicState extends State<_Clinic> {
  final data = <String, List<_HxRow>>{};
  final boxes = <String, TextEditingController>{};
  final chosen = <String, String>{}; // dropdowns
  final meds = <({String name, TextEditingController how, List<bool> dose})>[];
  _HxRow? me, result;
  Map<String, dynamic>? asking; // the action whose questions are open
  String askingRow = '', chip = '', search = '', armed = '', day = _hxDay(_hxFirstDay()), slot = '';
  bool adding = false, busy = false, ready = false, loading = false, again = false, mineFilled = false;
  int seen = -1;

  String get view => widget.view;
  Color get color => widget.color;
  /// Text on the accent colour and on the hero card; the gym's lime needs dark text.
  Color get onAccent => Colors.white;
  Color get onHero => Colors.white;
  List<Widget> get listHead => const [];
  ({List<Color> hero, Color soft, Color card, Color ink, Color mut, Color line}) get skin => _hxSkins[widget.look] ?? _hxSkins['care']!;
  _HxRow get config => _hxViewOf(view) ?? const {};
  String get role => _str(me?['role']).isEmpty ? 'user' : _str(me?['role']);
  List<_HxRow> rows(String name) => data[name] ?? const [];
  String box(String k) => boxes[k]?.text.trim() ?? '';

  @override
  void initState() {
    super.initState();
    AppData.instance.addListener(_load);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    AppData.instance.removeListener(_load);
    for (final c in boxes.values) {
      c.dispose();
    }
    for (final m in meds) {
      m.how.dispose();
    }
    super.dispose();
  }

  Future<List<_HxRow>> fetch(String name) async {
    final app = AppData.instance;
    if (_hxFlowLists.contains(name)) {
      final res = await app.api(name, method: 'POST', body: {}, quiet: true);
      return [for (final r in (res as Map)['items'] as List? ?? const []) (r as Map).cast<String, dynamic>()];
    }
    final params = {'limit': '200', if (name == 'ticket_list') 'day': view == 'book' ? day : _hxDay(DateTime.now())};
    return (await app.page(name, params)).items;
  }

  List<String> get needs => switch (view) {
        'home' => ['appt_list', 'doctor_list', if (role == 'user') 'rx_list', if (role == 'reception' || role == 'admin') 'bill_list'],
        'doctors' || 'walkin' => ['doctor_list'],
        'book' => ['doctor_list', 'ticket_list', 'family_list'],
        'queue' => ['ticket_list', 'appt_list'],
        'records' || 'medicines' => ['rx_list'],
        'vitals' => ['vital_list'],
        'reports' => ['appt_list', 'bill_list'],
        'write' || 'profile' => [],
        _ => config.isEmpty ? [] : [_str(config['api'])],
      };

  Future<void> _load() async {
    final app = AppData.instance;
    if (!mounted || !app.hasBackend || !app.loggedIn) return;
    if (loading) {
      again = true;
      return;
    }
    if (!again && seen == app.version) return;
    seen = app.version;
    loading = true;
    again = false;
    try {
      try {
        final res = await app.api('me', method: 'POST', body: {}, quiet: true);
        me = ((res as Map)['me'] as Map?)?.cast<String, dynamic>();
      } on DataError catch (_) {}
      await Future.wait(needs.map((name) async {
        try {
          data[name] = await fetch(name);
        } on DataError catch (_) {
          data[name] ??= [];
        }
      }));
    } finally {
      loading = false;
    }
    if (!mounted) return;
    if (view == 'profile' && !mineFilled && me != null) {
      for (final k in ['name', 'phone', 'blood', 'dob', 'allergies']) {
        boxes.putIfAbsent(k, TextEditingController.new).text = _str(me?[k]);
      }
      mineFilled = true;
    }
    setState(() => ready = true);
    if (again) _load();
  }

  Future<void> refresh(String name) async {
    try {
      final list = await fetch(name);
      if (mounted) setState(() => data[name] = list);
    } on DataError catch (_) {}
  }

  // ---- actions ----

  void go(String screen) => widget.env.onAction({'type': 'screen', 'screen': screen});

  void say(String text, [bool bad = false]) {
    if (!mounted || text.isEmpty) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(text), backgroundColor: bad ? _hxRed : null));
  }

  Future<void> act(Future<String> Function() job) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      say(await job());
    } on DataError catch (e) {
      say(e.message, true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<Map<String, dynamic>> call(String name, Map<String, dynamic> body, {String method = 'POST', String? id}) async {
    final res = await AppData.instance.api(name, method: method, body: body, id: id);
    return res is Map ? res.cast<String, dynamic>() : {};
  }

  /// True on the second tap within a few seconds.
  bool confirm(String id) {
    if (armed == id) {
      armed = '';
      return true;
    }
    armed = id;
    Future.delayed(const Duration(seconds: 4), () {
      if (armed == id) armed = '';
    });
    say('Tap again to confirm');
    return false;
  }

  void clear() {
    for (final c in boxes.values) {
      c.clear();
    }
    chosen.clear();
    adding = false;
    asking = null;
  }

  String value(_HxRow f) => f['type'] == 'choice' ? chosen[_str(f['k'])] ?? '' : box(_str(f['k']));

  void run(_HxRow a, _HxRow row, [Map<String, dynamic> extra = const {}]) => act(() async {
        final send = {for (final e in (a['send'] as Map? ?? const {}).entries) '${e.key}': _hxFill(e.value, row)};
        final res = await call(_str(a['api']), {...send, ...extra}, method: a['put'] == true ? 'PUT' : 'POST', id: a['put'] == true ? _str(row['id']) : null);
        clear();
        return _str(res['message']).isEmpty ? 'Saved' : _str(res['message']);
      });

  void press(_HxRow a, _HxRow row) {
    if (a['open'] != null) {
      widget.env.onAction({'type': 'url', 'url': _str(row[a['open']])});
    } else if (a['write'] == true) {
      _hxAppt = row;
      go('write');
    } else if (a['del'] != null) {
      if (confirm('${a['del']}${row['id']}')) {
        act(() async {
          if (a['post'] == true) {
            await call(_str(a['del']), {'id': _str(row['id'])});
          } else {
            await call(_str(a['del']), {}, method: 'DELETE', id: _str(row['id']));
          }
          return 'Deleted';
        });
      }
    } else if (a['ask'] != null) {
      setState(() {
        clear();
        asking = a;
        askingRow = _str(row['id']);
        if (a['fill'] == true) {
          for (final f in a['ask'] as List) {
            final k = _str((f as Map)['k']);
            if (f['type'] == 'choice') {
              chosen[k] = _str(row[k]);
            } else {
              boxes.putIfAbsent(k, TextEditingController.new).text = _str(row[k]);
            }
          }
        }
      });
    } else {
      run(a, row);
    }
  }

  void add() => act(() async {
        final form = config['form'] as Map;
        final body = <String, dynamic>{for (final f in form['fields'] as List) _str((f as Map)['k']): value(f.cast<String, dynamic>())};
        final res = await call(_str(form['api']), body);
        clear();
        return _str(res['message']).isEmpty ? 'Added' : _str(res['message']);
      });

  // ---- pieces ----

  Widget col(List<Widget> children, {double gap = 10}) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: gap), children[i]],
        ],
      );

  Widget text(String v, {double size = 13.5, FontWeight weight = FontWeight.w500, Color? ink, TextAlign? align}) =>
      Text(v, textAlign: align, style: TextStyle(fontSize: size, fontWeight: weight, color: ink ?? skin.ink, height: 1.4));

  Widget sub(String v, {TextAlign? align}) => text(v, size: 11.5, ink: skin.mut, align: align);
  Widget head(String v) => Padding(padding: const EdgeInsets.only(top: 6), child: text(v, size: 14.5, weight: FontWeight.w800));

  Widget card(Widget child, {VoidCallback? onTap, EdgeInsets pad = const EdgeInsets.all(14), Color? edge}) {
    final r = BorderRadius.circular(20);
    return Container(
      decoration: BoxDecoration(borderRadius: r, boxShadow: [BoxShadow(color: widget.look == 'night' ? const Color(0x55000000) : const Color(0x14142D78), blurRadius: 24, offset: const Offset(0, 9))]),
      child: Material(
        color: skin.card,
        shape: RoundedRectangleBorder(borderRadius: r, side: BorderSide(color: edge ?? skin.line, width: edge == null ? 1 : 2)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: pad, child: child)),
      ),
    );
  }

  Widget circle(double size) => Container(width: size, height: size, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x1AFFFFFF)));

  Widget hero(String small, String title, [List<Widget> extra = const [], bool center = false]) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(colors: skin.hero, begin: Alignment.topLeft, end: Alignment.bottomRight),
          boxShadow: const [BoxShadow(color: Color(0x40142882), blurRadius: 28, offset: Offset(0, 14))],
        ),
        child: Stack(children: [
          Positioned(right: -48, top: -66, child: circle(160)),
          Positioned(right: 40, bottom: -52, child: circle(90)),
          Padding(
            padding: const EdgeInsets.all(19),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: center ? CrossAxisAlignment.center : CrossAxisAlignment.start, children: [
              text(small.toUpperCase(), size: 11, ink: onHero.withValues(alpha: 0.75), weight: FontWeight.w700),
              const SizedBox(height: 5),
              text(title, size: 21, weight: FontWeight.w800, ink: onHero, align: center ? TextAlign.center : TextAlign.start),
              ...extra,
              const SizedBox(width: double.infinity),
            ]),
          ),
        ]),
      );

  Widget button(String label, VoidCallback? onTap, {bool ghost = false, Color? ink, double height = 44}) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(15));
    final child = Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5));
    final size = Size(0, height);
    const pad = EdgeInsets.symmetric(horizontal: 14);
    return ghost
        ? OutlinedButton(onPressed: busy ? null : onTap, style: OutlinedButton.styleFrom(foregroundColor: ink ?? skin.ink, backgroundColor: skin.card, side: BorderSide(color: skin.line, width: 1.5), shape: shape, minimumSize: size, padding: pad), child: child)
        : FilledButton(
            onPressed: busy ? null : onTap,
            style: FilledButton.styleFrom(backgroundColor: ink ?? color, foregroundColor: onAccent, shape: shape, minimumSize: size, padding: pad, elevation: onTap == null ? 0 : 5, shadowColor: color.withValues(alpha: 0.45)),
            child: child,
          );
  }

  Widget chips(List<(String, String)> items, String picked, void Function(String) pick) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final (v, label) in items) Padding(padding: const EdgeInsets.only(right: 8), child: button(label, () => setState(() => pick(v)), ghost: picked != v, height: 36)),
        ]),
      );

  Widget icon(String name, [double size = 44]) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: skin.soft, borderRadius: BorderRadius.circular(size * 0.34)),
        child: Icon(_hxIcons[name] ?? Icons.description_outlined, size: size * 0.5, color: color),
      );

  Widget face(Object? name, [double size = 50]) => ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.34),
        child: CustomPaint(size: Size(size, size), painter: _HxFace(_hxFaces[_str(name).codeUnits.fold<int>(0, (s, c) => s + c) % 4])),
      );

  Widget empty(String name, String message) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(children: [icon(name, 62), const SizedBox(height: 10), sub(message, align: TextAlign.center)]),
      );

  OutlineInputBorder border() => OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: skin.line));

  InputDecoration deco(String hint) => InputDecoration(hintText: hint, hintStyle: TextStyle(color: skin.mut, fontSize: 13), isDense: true, filled: true, fillColor: skin.card, border: border(), enabledBorder: border());

  Widget field(String k, String hint, {int lines = 1, bool number = false, ValueChanged<String>? onChanged}) => TextField(
        controller: boxes.putIfAbsent(k, TextEditingController.new),
        maxLines: lines,
        onChanged: onChanged,
        keyboardType: number ? TextInputType.number : null,
        style: TextStyle(fontSize: 13, color: skin.ink),
        decoration: deco(hint),
      );

  Widget dropdown(String k, String label, List<(String, String)> options, [VoidCallback? after]) => DropdownButtonFormField<String>(
        key: ValueKey('$k ${chosen[k]} ${options.length}'),
        initialValue: options.any((o) => o.$1 == chosen[k]) ? chosen[k] : null,
        isExpanded: true,
        dropdownColor: skin.card,
        decoration: deco(label),
        hint: Text(label, style: TextStyle(fontSize: 13, color: skin.mut)),
        items: [for (final o in options) DropdownMenuItem(value: o.$1, child: Text(o.$2, style: TextStyle(fontSize: 13, color: skin.ink)))],
        onChanged: (v) => setState(() {
          chosen[k] = v ?? '';
          after?.call();
        }),
      );

  Widget input(_HxRow f) {
    final k = _str(f['k']), type = _str(f['type']), label = _str(f['label']);
    if (type == 'choice') return dropdown(k, label, [for (final o in f['options'] as List) ('$o', '$o')]);
    return field(k, type == 'date' ? '$label (YYYY-MM-DD)' : label, lines: type == 'long' ? 3 : 1, number: type == 'number');
  }

  Widget badge(String label, Color tone) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: tone.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(99)),
        child: Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: tone)),
      );

  Widget line(Widget lead, String title, String below, [Widget? end]) => Row(children: [
        lead,
        const SizedBox(width: 12),
        Expanded(child: col([text(title, size: 14, weight: FontWeight.w800), if (below.isNotEmpty) sub(below)], gap: 1)),
        if (end != null) end,
      ]);

  Widget grid(List<Widget> children, int across, {double gap = 10, double? height}) => LayoutBuilder(builder: (context, b) {
        final width = (b.maxWidth - gap * (across - 1)) / across;
        return Wrap(spacing: gap, runSpacing: gap, children: [for (final c in children) SizedBox(width: width, height: height, child: c)]);
      });

  Widget stats(List<(String, String)> items) => grid([
        for (final (v, label) in items) card(col([text(v, size: 21, weight: FontWeight.w800), sub(label)], gap: 0)),
      ], 2);

  Widget medRows(List<({String name, String how, List<bool> dose})> list) => col([
        for (final m in list)
          Row(children: [
            icon('pill', 38),
            const SizedBox(width: 11),
            Expanded(child: col([text(m.name, size: 13, weight: FontWeight.w800), if (m.how.isNotEmpty) sub(m.how)], gap: 0)),
            for (var i = 0; i < 3; i++)
              Container(
                width: 20,
                height: 20,
                margin: const EdgeInsets.only(left: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: m.dose[i] ? color : skin.line, borderRadius: BorderRadius.circular(7)),
                child: Text(const ['M', 'A', 'N'][i], style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: m.dose[i] ? Colors.white : skin.mut)),
              ),
          ]),
      ]);

  Widget prescription(_HxRow rx) => card(col([
        line(face(rx['doctorname'], 44), _str(rx['doctorname']), '${_str(rx['name'])} · ${_hxNice(rx['day'])}', Text('℞', style: TextStyle(fontSize: 32, color: color, fontStyle: FontStyle.italic))),
        text('Diagnosis: ${_str(rx['diagnosis'])}', size: 13, weight: FontWeight.w700),
        if (_hxMeds(rx['medicines']).isNotEmpty) Divider(height: 1, color: skin.line),
        medRows(_hxMeds(rx['medicines'])),
        if (_str(rx['advice']).isNotEmpty) sub(_str(rx['advice'])),
        if (_str(rx['follow']).isNotEmpty) sub('Come again on ${_hxNice(rx['follow'])}'),
      ]));

  // ---- screens ----

  Widget home() {
    final appts = rows('appt_list'), doctors = rows('doctor_list'), bills = rows('bill_list');
    final now = _hxDay(DateTime.now());
    final todays = appts.where((a) => a['day'] == now && a['status'] != 'Cancelled').toList();
    final coming = appts.where((a) => _str(a['day']).compareTo(now) >= 0 && a['status'] == 'Waiting').toList()..sort((a, b) => '${a['day']} ${a['slot']}'.compareTo('${b['day']} ${b['slot']}'));
    final next = coming.firstOrNull;
    num paid = 0;
    for (final b in bills.where((b) => b['day'] == now && b['status'] == 'Paid')) {
      paid += _n(b['total']);
    }
    int count(String s) => todays.where((a) => a['status'] == s).length;
    final first = _str(me?['name']).split(' ').first;
    final tiles = ((_hxData['tiles'] as Map)[role] ?? (_hxData['tiles'] as Map)['user']) as List;
    final mine = _hxMeds(rows('rx_list').firstOrNull?['medicines']).take(2).toList();
    Widget white(String label, String to) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: FilledButton(onPressed: () => go(to), style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF0B2A6F)), child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5))),
        );
    final kind = role == 'user' ? _kindOf('clinic', widget.look) : null;
    return col([
      if (kind == null) col([text('Hi, ${first.isEmpty ? 'there' : first}', size: 19, weight: FontWeight.w800), sub(role == 'user' ? 'How are you feeling today?' : _hxRoles[role] ?? '')], gap: 0),
      if (kind != null)
        _kindTop(kind, accent: color, name: first.isEmpty ? 'there' : first, onProfile: () => go('profile'), place: widget.place.isEmpty ? kind.s('name') : widget.place, listTitle: 'Our doctors', onCta: () => go('doctors'), note: next == null ? null : (title: 'Token ${next['token']} with ${next['doctorname']}', sub: 'Tap to track your turn', onTap: () => go('queue')), rows: [for (final r in doctors) (title: _str(r['name']), sub: _str(r['speciality']), price: _hxMoney(r['fee']), photo: '', onTap: () => go('doctors'))])
      else if (role == 'user')
        hero(next != null ? 'Upcoming visit' : 'Need a doctor?', next != null ? '${next['doctorname']} · ${next['day'] == now ? 'Today' : _hxNice(next['day'])} ${next['slot']}' : 'Book in under a minute', [
          text(next != null ? 'Your token is ${next['token']}' : 'No more waiting in line', size: 12.5, ink: Colors.white),
          white(next != null ? 'Track my turn' : 'Book appointment', next != null ? 'queue' : 'doctors'),
        ])
      else ...[
        hero('Today', '${todays.length} ${todays.length == 1 ? 'appointment' : 'appointments'} · ${count('Done')} done', [
          text('${count('Waiting')} waiting', size: 12.5, ink: Colors.white),
          white(role == 'doctor' ? 'Call next patient' : '+ New walk-in', role == 'doctor' ? 'queue' : 'walkin'),
        ]),
        stats(role == 'doctor'
            ? [('${count('Waiting')}', 'Waiting'), ('${count('Done')}', 'Seen'), ('${count('With doctor')}', 'With you'), ('${todays.length}', 'Total')]
            : [('${todays.length}', 'Appointments'), (_hxMoney(paid), 'Collected today'), ('${doctors.where((d) => d['status'] != 'On leave').length}', 'Doctors in'), ('${bills.where((b) => b['status'] != 'Paid').length}', 'Unpaid bills')]),
      ],
      head(role == 'user' ? 'Quick actions' : 'Manage'),
      grid([
        for (final id in tiles)
          () {
            final v = (_hxViewOf('$id') ?? (_hxData['screens'] as Map)['$id']) as Map?;
            return card(
              Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                icon(_str(v?['icon']), 40),
                const SizedBox(height: 6),
                Text(_str(v?['title']), maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: skin.ink, height: 1.2)),
              ]),
              onTap: () => go('$id'),
              pad: const EdgeInsets.all(3),
            );
          }(),
      ], 4, gap: 9, height: 98),
      if (mine.isNotEmpty) ...[head('Your medicines'), card(medRows(mine))],
      if (role == 'user' && doctors.isNotEmpty) head('Our doctors'),
      if (role == 'user')
        for (final d in doctors.take(3))
          card(line(face(d['name']), _str(d['name']), '${_str(d['speciality'])} · ★ ${_str(d['rating']).isEmpty ? '5.0' : _str(d['rating'])}', badge('Book', color)), onTap: () {
            _hxDoctor = _str(d['id']);
            go('book');
          }),
    ]);
  }

  Widget doctors() {
    final all = rows('doctor_list');
    final kinds = {for (final d in all) if (_str(d['speciality']).isNotEmpty) _str(d['speciality'])};
    final shown = all.where((d) => (chip.isEmpty || d['speciality'] == chip) && '${d['name']} ${d['speciality']}'.toLowerCase().contains(search.toLowerCase())).toList();
    return col([
      TextField(onChanged: (v) => setState(() => search = v), decoration: deco('Search name or speciality'), style: TextStyle(fontSize: 13, color: skin.ink)),
      chips([('', 'All'), for (final k in kinds) (k, k)], chip, (v) => chip = v),
      if (ready && shown.isEmpty) empty('steth', 'No doctors found'),
      for (final d in shown)
        card(line(
          face(d['name'], 56),
          _str(d['name']),
          '${[_str(d['speciality']), _str(d['experience'])].where((x) => x.isNotEmpty).join(' · ')}\n★ ${_str(d['rating']).isEmpty ? '5.0' : _str(d['rating'])} · ${_hxMoney(d['fee'])} fee',
          d['status'] == 'On leave'
              ? badge('On leave', _hxRed)
              : button('Book', () {
                  _hxDoctor = _str(d['id']);
                  go('book');
                }),
        )),
    ]);
  }

  Widget book() {
    final doctors = rows('doctor_list');
    chosen.putIfAbsent('doctor', () => _hxDoctor);
    final doctor = doctors.where((d) => d['id'] == chosen['doctor']).firstOrNull;
    if (result != null) {
      return col([
        const SizedBox(height: 14),
        Center(
          child: Container(
            width: 92,
            height: 92,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [_hxGreen, Color(0xFF4EE0A3)]), boxShadow: [BoxShadow(color: Color(0x2412A36B), spreadRadius: 14)]),
            child: const Icon(Icons.check_rounded, size: 50, color: Colors.white),
          ),
        ),
        const SizedBox(height: 8),
        text('Appointment booked', size: 20, weight: FontWeight.w800, align: TextAlign.center),
        sub('${_str(doctor?['name'])}\n${_hxNice(day)}, $slot', align: TextAlign.center),
        card(col([sub('Your token number', align: TextAlign.center), text('${result!['token']}', size: 46, weight: FontWeight.w800, ink: color, align: TextAlign.center)], gap: 0)),
        button('Track my turn', () => go('queue')),
        button('My appointments', () => go('appts'), ghost: true),
      ]);
    }
    final today = _hxDay(DateTime.now());
    final taken = {for (final t in rows('ticket_list')) if (t['doctor'] == chosen['doctor'] && t['status'] != 'Cancelled') _str(t['slot'])};
    const week = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final step = doctor == null ? 1 : slot.isEmpty ? 2 : 3;
    return col([
      Row(children: [
        for (var i = 1; i <= 3; i++) Expanded(child: Container(height: 5, margin: const EdgeInsets.only(right: 6), decoration: BoxDecoration(color: i <= step ? color : skin.line, borderRadius: BorderRadius.circular(9)))),
      ]),
      dropdown('doctor', 'Choose a doctor', [for (final d in doctors) if (d['status'] != 'On leave') (_str(d['id']), '${d['name']} · ${_str(d['speciality'])}')], () => slot = ''),
      if (doctor != null) card(line(face(doctor['name']), _str(doctor['name']), _str(doctor['timing']))),
      head('Date'),
      Row(children: [
        for (var i = 0; i < 6; i++)
          () {
            final d = _hxFirstDay().add(Duration(days: i));
            final v = _hxDay(d);
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: button('${week[d.weekday - 1]}\n${d.day}', () {
                  setState(() {
                    day = v;
                    slot = '';
                  });
                  refresh('ticket_list');
                }, ghost: day != v, height: 54),
              ),
            );
          }(),
      ]),
      for (final (label, from) in const [('Morning', 0), ('Evening', 6)]) ...[
        head(label),
        grid([
          for (final t in _hxSlots.skip(from).take(6))
            button(t, taken.contains(t) || (day == today && t.compareTo(_hxClock()) <= 0) ? null : () => setState(() => slot = t), ghost: slot != t),
        ], 3, gap: 8),
      ],
      head('Who is it for?'),
      chips([('', 'Myself'), for (final f in rows('family_list')) (_str(f['name']), _str(f['relation']).isEmpty ? _str(f['name']) : '${f['name']} (${f['relation']})')], chosen['who'] ?? '', (v) => chosen['who'] = v),
      field('problem', 'What is the problem?', lines: 3),
      if (doctor != null) card(Row(children: [Expanded(child: text('Pay at clinic', size: 16, weight: FontWeight.w800)), text(_hxMoney(doctor['fee']), size: 16, weight: FontWeight.w800)])),
      button(
        doctor == null ? 'Choose a doctor' : slot.isEmpty ? 'Pick a time' : 'Confirm appointment',
        doctor == null || slot.isEmpty
            ? null
            : () => act(() async {
                  final res = await call('book', {'doctor': chosen['doctor'], 'day': day, 'slot': slot, 'problem': box('problem'), 'forwhom': chosen['who'] ?? ''});
                  _hxDoctor = '';
                  if (mounted) setState(() => result = res);
                  return _str(res['message']);
                }),
        height: 52,
      ),
    ]);
  }

  Widget queue() {
    final tickets = rows('ticket_list'), appts = rows('appt_list');
    final today = _hxDay(DateTime.now());
    final own = appts.where((a) => a['patient'] == me?['uid'] && a['day'] == today && (a['status'] == 'Waiting' || a['status'] == 'With doctor')).firstOrNull;
    final names = <String, String>{for (final t in tickets) _str(t['doctor']): _str(t['doctorname'])};
    final picked = chosen['queue'] ?? (role == 'user' ? _str(own?['doctor']) : '');
    final current = names.containsKey(picked) ? picked : names.keys.firstOrNull ?? '';
    final list = tickets.where((t) => t['doctor'] == current && t['status'] != 'Cancelled').toList()..sort((a, b) => _n(a['token']).compareTo(_n(b['token'])));
    final inside = list.where((t) => t['status'] == 'With doctor').firstOrNull;
    final waiting = list.where((t) => t['status'] == 'Waiting').toList();
    final mine = own == null ? null : list.where((t) => t['token'] == own['token'] && t['doctor'] == own['doctor']).firstOrNull;
    final ahead = mine == null ? waiting.length : waiting.where((t) => _n(t['token']) < _n(mine['token'])).length;
    final done = list.where((t) => t['status'] == 'Done').length;
    final number = role == 'user' && mine != null ? _str(mine['token']) : _str(inside?['token'] ?? waiting.firstOrNull?['token'] ?? '–');
    _HxRow? apptOf(_HxRow t) => appts.where((a) => a['ticket'] == t['id']).firstOrNull;
    return col([
      if (names.length > 1) chips([for (final e in names.entries) (e.key, e.value)], current, (v) => chosen['queue'] = v),
      Center(
        child: SizedBox(
          width: 190,
          height: 190,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox(width: 180, height: 180, child: CircularProgressIndicator(value: list.isEmpty ? 0.04 : math.max(0.04, done / list.length), strokeWidth: 16, color: color, backgroundColor: skin.line, strokeCap: StrokeCap.round)),
            Column(mainAxisSize: MainAxisSize.min, children: [text(number, size: 44, weight: FontWeight.w800, ink: color), sub(role == 'user' && mine != null ? 'your token' : 'now serving')]),
          ]),
        ),
      ),
      stats([(_str(inside?['token'] ?? '–'), 'With the doctor'), ('$ahead', mine != null ? 'Ahead of you' : 'Waiting'), ('~${ahead * 10} min', 'Expected wait'), ('$done', 'Seen today')]),
      if (role != 'user')
        button('Call next token', () => act(() async {
              final now = inside == null ? null : apptOf(inside);
              if (now != null) await call('appt_status', {'id': now['id'], 'status': 'Done'});
              final next = waiting.isEmpty ? null : apptOf(waiting.first);
              if (next == null) return 'No one is waiting';
              await call('appt_status', {'id': next['id'], 'status': 'With doctor'});
              return 'Token ${waiting.first['token']} called';
            }), height: 50),
      if (ready && list.isEmpty) empty('clock', 'Nobody is waiting today'),
      for (final t in list.where((t) => t['status'] != 'Done'))
        card(
          line(icon(t['status'] == 'With doctor' ? 'steth' : 'user'), 'Token ${t['token']}${mine?['id'] == t['id'] ? ' · You' : ''}', _str(t['slot']).isEmpty ? 'Walk-in' : _str(t['slot']), badge(_str(t['status']), _hxTones[t['status']] ?? color)),
          edge: mine?['id'] == t['id'] ? color : null,
        ),
    ]);
  }

  Widget records() {
    final shown = rows('rx_list').where((r) => r.values.join(' ').toLowerCase().contains(search.toLowerCase())).toList();
    return col([
      if (rows('rx_list').length > 3) TextField(onChanged: (v) => setState(() => search = v), decoration: deco('Search patient or problem'), style: TextStyle(fontSize: 13, color: skin.ink)),
      if (ready && shown.isEmpty) empty('file', 'Prescriptions show here after a visit'),
      for (final r in shown) prescription(r),
    ]);
  }

  Widget medicines() {
    final rx = rows('rx_list').firstOrNull;
    final list = _hxMeds(rx?['medicines']);
    return col([
      hero('From your last prescription', list.isEmpty ? 'No medicines now' : '${list.length} medicines', [if (rx != null) text('${rx['doctorname']} · ${_hxNice(rx['day'])}', size: 12.5, ink: Colors.white)]),
      if (ready && list.isEmpty) empty('pill', 'Your medicines show here after a visit'),
      for (final (i, label) in const [(0, 'Morning'), (1, 'Afternoon'), (2, 'Night')])
        if (list.any((m) => m.dose[i])) card(col([text(label, weight: FontWeight.w800), medRows(list.where((m) => m.dose[i]).toList())])),
    ]);
  }

  Widget vitals() {
    final all = rows('vital_list');
    List<double> series(String k) {
      final list = [for (final r in all.reversed) double.tryParse(k == 'bp' ? _str(r[k]).split('/').first : _str(r[k])) ?? 0].where((v) => v > 0).toList();
      return list.length > 8 ? list.sublist(list.length - 8) : list;
    }

    return col([
      for (final (k, label, unit, tone) in [('bp', 'Blood pressure', '', color), ('sugar', 'Blood sugar', 'mg/dL', const Color(0xFFE08A00)), ('weight', 'Weight', 'kg', _hxGreen)])
        if (series(k).isNotEmpty)
          card(col([
            sub(label),
            text('${_str(all.firstWhere((r) => _str(r[k]).isNotEmpty && _str(r[k]) != '0', orElse: () => {})[k])} $unit', size: 26, weight: FontWeight.w800),
            SizedBox(height: 90, child: CustomPaint(painter: _HxLine(series(k), tone, skin.card))),
          ], gap: 4)),
      if (ready && all.isEmpty) empty('heart', 'Add your first reading'),
      if (adding)
        card(col([
          field('bp', 'Blood pressure (120/80)'),
          field('sugar', 'Sugar (mg/dL)', number: true),
          field('weight', 'Weight (kg)', number: true),
          field('temp', 'Temperature (°F)', number: true),
          button('Save reading', () => act(() async {
                final res = await call('vital_add', {'bp': box('bp'), 'sugar': box('sugar'), 'weight': box('weight'), 'temp': box('temp')});
                clear();
                return _str(res['message']);
              })),
        ], gap: 8))
      else
        button('+ Add reading', () => setState(() {
              clear();
              adding = true;
            })),
    ]);
  }

  void addMed(String name) {
    if (name.trim().isEmpty || meds.any((m) => m.name == name.trim())) return;
    setState(() => meds.add((name: name.trim(), how: TextEditingController(text: 'After food'), dose: [true, false, true])));
  }

  Widget write() {
    final a = _hxAppt;
    if (a == null) return col([empty('file', 'Choose an appointment first'), button('Go to appointments', () => go('appts'))]);
    return col([
      card(line(face(a['name'], 46), _str(a['forwhom']).isEmpty ? _str(a['name']) : '${a['name']} · ${a['forwhom']}', ['Token ${a['token']}', _str(a['problem'])].where((x) => x.isNotEmpty).join(' · '))),
      field('diagnosis', 'Diagnosis', onChanged: (_) => setState(() {})),
      head('Medicines'),
      chips([for (final c in _hxCommon) (c, '+ $c')], '-', addMed),
      Row(children: [
        Expanded(child: field('other', 'Other medicine')),
        const SizedBox(width: 8),
        button('Add', () {
          addMed(box('other'));
          boxes['other']?.clear();
        }, ghost: true),
      ]),
      for (final m in meds)
        card(col([
          Row(children: [
            Expanded(child: text(m.name, weight: FontWeight.w800)),
            TextButton(onPressed: () => setState(() => meds.remove(m)), child: const Text('Remove', style: TextStyle(color: _hxRed, fontWeight: FontWeight.w800))),
          ]),
          TextField(controller: m.how, decoration: deco('How to take'), style: TextStyle(fontSize: 13, color: skin.ink)),
          Row(children: [
            for (final (i, label) in const [(0, 'Morning'), (1, 'Afternoon'), (2, 'Night')])
              Expanded(child: Padding(padding: const EdgeInsets.only(right: 6), child: button(label, () => setState(() => m.dose[i] = !m.dose[i]), ghost: !m.dose[i], height: 36))),
          ]),
        ], gap: 8)),
      field('advice', 'Advice', lines: 2),
      field('follow', 'Follow-up date (YYYY-MM-DD)'),
      button(
        'Save and finish visit',
        box('diagnosis').isEmpty
            ? null
            : () => act(() async {
                  final lines = meds.map((m) => '${m.name} | ${m.how.text.replaceAll('|', ' ')} | ${m.dose.map((d) => d ? 1 : 0).join('-')}').join('\n');
                  final res = await call('rx_add', {'appt': a['id'], 'diagnosis': box('diagnosis'), 'medicines': lines, 'advice': box('advice'), 'follow': box('follow')});
                  _hxAppt = null;
                  go('appts');
                  return _str(res['message']);
                }),
        height: 50,
      ),
    ]);
  }

  Widget walkin() => col([
        hero('Walk-in patient', 'Give a token in seconds'),
        field('name', 'Patient name'),
        field('phone', 'Mobile (optional)', number: true),
        dropdown('doctor', 'Choose a doctor', [for (final d in rows('doctor_list')) (_str(d['id']), '${d['name']} · ${_str(d['speciality'])}')]),
        field('problem', 'Problem'),
        button('Give token', () => act(() async {
              final res = await call('walkin', {'name': box('name'), 'phone': box('phone'), 'doctor': chosen['doctor'] ?? '', 'problem': box('problem'), 'day': _hxDay(DateTime.now()), 'slot': ''});
              clear();
              return 'Token ${res['token']} given';
            }), height: 50),
        button('See the queue', () => go('queue'), ghost: true),
      ]);

  Widget reports() {
    final appts = rows('appt_list').where((a) => a['status'] != 'Cancelled').toList(), bills = rows('bill_list');
    final month = _hxDay(DateTime.now()).substring(0, 7);
    num sum(Iterable<_HxRow> list) => list.fold<num>(0, (s, r) => s + _n(r['total']));
    final paid = bills.where((b) => b['status'] == 'Paid' && _str(b['day']).startsWith(month));
    final due = bills.where((b) => b['status'] != 'Paid').toList();
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final week = [
      for (var i = 0; i < 7; i++)
        () {
          final d = DateTime.now().subtract(Duration(days: 6 - i));
          return (letters[d.weekday - 1], appts.where((a) => a['day'] == _hxDay(d)).length);
        }(),
    ];
    final top = week.fold<int>(1, (m, w) => math.max(m, w.$2));
    final byDoctor = <String, int>{};
    for (final a in appts) {
      byDoctor[_str(a['doctorname'])] = (byDoctor[_str(a['doctorname'])] ?? 0) + 1;
    }
    return col([
      hero('Collected this month', _hxMoney(sum(paid)), [text('${_hxMoney(sum(due))} still to be paid', size: 12.5, ink: Colors.white)]),
      stats([
        ('${appts.where((a) => _str(a['day']).startsWith(month)).length}', 'Visits this month'),
        ('${appts.where((a) => a['day'] == _hxDay(DateTime.now())).length}', 'Today'),
        ('${due.length}', 'Unpaid bills'),
        ('${appts.map((a) => _str(a['patient']).isEmpty ? a['name'] : a['patient']).toSet().length}', 'Patients'),
      ]),
      head('Visits in the last 7 days'),
      card(SizedBox(
        height: 120,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final (label, v) in week)
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                if (v > 0) sub('$v'),
                Container(height: 4 + v / top * 72, margin: const EdgeInsets.symmetric(horizontal: 4), decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), gradient: LinearGradient(colors: skin.hero, begin: Alignment.topCenter, end: Alignment.bottomCenter))),
                sub(label),
              ]),
            ),
        ]),
      )),
      head('By doctor'),
      for (final e in byDoctor.entries) card(line(face(e.key, 40), e.key, '', text('${e.value} visits', weight: FontWeight.w800))),
    ]);
  }

  Widget profile() => col([
        hero(_hxRoles[role] ?? '', _str(me?['name']).isEmpty ? 'My profile' : _str(me?['name']), [text(_str(me?['email']), size: 12, ink: Colors.white70)], true),
        for (final (to, label, name) in _hxLinks[role] ?? _hxLinks['user']!)
          card(Row(children: [icon(name, 38), const SizedBox(width: 12), Expanded(child: text(label, weight: FontWeight.w700)), text('›', size: 18, ink: color)]), onTap: () => go(to)),
        head('My details'),
        field('name', 'Name'),
        field('phone', 'Mobile', number: true),
        field('blood', 'Blood group'),
        field('dob', 'Date of birth'),
        field('allergies', 'Allergies'),
        button('Save', () => act(() async => _str((await call('me_save', {for (final k in ['name', 'phone', 'blood', 'dob', 'allergies']) k: box(k)}))['message']))),
        button('Log out', () async {
          await AppData.instance.run({'type': 'logout'});
          go('login');
        }, ghost: true),
        button('Delete my account', () {
          if (confirm('account')) {
            act(() async {
              await AppData.instance.deleteAccount();
              go('login');
              return '';
            });
          }
        }, ghost: true, ink: _hxRed),
      ]);

  Widget list() {
    final all = rows(_str(config['api']));
    final group = config['chips'] as Map?;
    final shown = all.where((r) => (chip.isEmpty || r[group?['field']] == chip) && (search.isEmpty || r.values.join(' ').toLowerCase().contains(search.toLowerCase()))).toList();
    final form = config['form'] as Map?;
    bool allowed(_HxRow a, _HxRow row) {
      final needs = a['only'] as Map?, unless = a['unless'] as Map?;
      return (a['roles'] as List).contains(role) &&
          (needs == null || needs.entries.every((e) => row[e.key] == e.value)) &&
          !(unless != null && unless.entries.every((e) => row[e.key] == e.value)) &&
          !(a['open'] != null && _str(row[a['open']]).isEmpty);
    }

    return col([
      ...listHead,
      if (group != null) chips([('', 'All'), for (final v in group['values'] as List) ('$v', '$v')], chip, (v) => chip = v),
      if (form != null && (form['roles'] as List).contains(role) && !(form['single'] == true && all.isNotEmpty))
        if (adding)
          card(col([
            for (final f in form['fields'] as List) input((f as Map).cast<String, dynamic>()),
            Row(children: [Expanded(child: button('Save', add)), const SizedBox(width: 8), button('Cancel', () => setState(clear), ghost: true)]),
          ], gap: 8))
        else
          button('+ Add new', () => setState(() {
                clear();
                adding = true;
              })),
      if (config['find'] == true || all.length > 6) TextField(onChanged: (v) => setState(() => search = v), decoration: deco('Search'), style: TextStyle(fontSize: 13, color: skin.ink)),
      if (!ready && AppData.instance.hasBackend) empty('clock', 'Loading') else if (shown.isEmpty) empty(_str(config['icon']), _str(config['empty'] ?? 'Nothing here yet')),
      for (final row in shown)
        () {
          final low = config['low'] == true && _n(row['qty']) < _n(row['low']);
          final raw = _str(config['badge']);
          final label = low ? 'Low' : raw.isEmpty ? '' : _hxFill('{$raw}', row);
          final actions = [for (final a in config['actions'] as List? ?? const []) if (allowed((a as Map).cast<String, dynamic>(), row)) a.cast<String, dynamic>()];
          final open = asking != null && askingRow == _str(row['id']);
          final portrait = config['person'] == true || view == 'appts' || view == 'family' || view == 'doctors_admin';
          return card(col([
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              portrait ? face(view == 'appts' ? row['doctorname'] : row['name'], 46) : icon(_str(config['icon'])),
              const SizedBox(width: 12),
              Expanded(
                child: col([
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: text(_hxFill(config['head'], row), size: 14, weight: FontWeight.w800)),
                    if (label.isNotEmpty) badge(label == 'user' ? _str(config['userBadge'] ?? 'patient') : label, _hxTones[label] ?? color),
                  ]),
                  sub(_hxFill(config['sub'], row)),
                ], gap: 2),
              ),
            ]),
            if (actions.isNotEmpty && !open)
              Wrap(spacing: 8, runSpacing: 6, children: [
                for (var i = 0; i < actions.length; i++)
                  if (actions[i]['del'] != null)
                    TextButton(onPressed: () => press(actions[i], row), child: const Text('Delete', style: TextStyle(color: _hxRed, fontWeight: FontWeight.w800, fontSize: 12.5)))
                  else
                    button(_str(actions[i]['label']), () => press(actions[i], row), ghost: i > 0),
              ]),
            if (open) ...[
              for (final f in asking!['ask'] as List) input((f as Map).cast<String, dynamic>()),
              Row(children: [
                Expanded(
                  child: button(_str(asking!['label']), () {
                    final a = asking!;
                    run(a, row, {for (final f in a['ask'] as List) _str((f as Map)['k']): value(f.cast<String, dynamic>())});
                  }),
                ),
                const SizedBox(width: 8),
                button('Cancel', () => setState(clear), ghost: true),
              ]),
            ],
          ]));
        }(),
    ]);
  }

  @override
  Widget build(BuildContext context) => switch (view) {
        'home' => home(),
        'doctors' => doctors(),
        'book' => book(),
        'queue' => queue(),
        'records' => records(),
        'medicines' => medicines(),
        'vitals' => vitals(),
        'write' => write(),
        'walkin' => walkin(),
        'reports' => reports(),
        'profile' => profile(),
        _ => config.isEmpty ? const SizedBox.shrink() : list(),
      };
}
