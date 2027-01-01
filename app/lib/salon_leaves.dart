// The salon / spa app components, driven by shared/salonViews.js. Mirrors web/src/SalonLeaves.jsx.
part of 'leaves.dart';

typedef _SlRow = Map<String, dynamic>;

const _slFlowLists = {'book_list', 'leave_list'};
const _slSlots = ['10:00', '10:45', '11:30', '12:15', '13:00', '14:00', '14:45', '15:30', '16:15', '17:00', '17:45', '18:30', '19:15'];
const _slInk = Color(0xFF1F1418);
const _slMuted = Color(0xFF8B7A80);
const _slLine = Color(0xFFF0E4E2);
const _slRed = Color(0xFFDC2626);
const _slGreen = Color(0xFF15803D);
const _slAmber = Color(0xFFB45309);
const _slTones = {'Done': _slGreen, 'Approved': _slGreen, 'Available': _slGreen, 'In chair': Color(0xFF1D4ED8), 'Waiting': _slAmber, 'New': _slAmber, 'Cancelled': _slRed, 'Rejected': _slRed, 'On leave': _slRed, 'Low': _slRed};
final _slSkins = {
  for (final k in _kindsOf('salon')) k.id: (hero: k.hero, tint: k.c('soft'), radius: 18.0),
  'rose': (hero: [Color(0xFF3B1426), Color(0xFF8E3B5E), Color(0xFFD98C8C)], tint: Color(0xFFF9E9EE), radius: 22.0),
  'noir': (hero: [Color(0xFF0B0A0C), Color(0xFF2A2418), Color(0xFFA07D22)], tint: Color(0xFFF8EFD6), radius: 18.0),
  'sage': (hero: [Color(0xFF1C332A), Color(0xFF3F6B5A), Color(0xFF9FBF9D)], tint: Color(0xFFE5F0E8), radius: 20.0),
};
const _slRoles = {'user': 'Member', 'stylist': 'Stylist', 'admin': 'Salon owner'};
const _slLinks = {
  'user': [('bookings', 'My bookings'), ('rewards', 'Rewards'), ('plans', 'Memberships'), ('salon', 'Salon and timings')],
  'stylist': [('leaves', 'Leave requests'), ('clients', 'Clients')],
  'admin': [('reports', 'Reports'), ('menu', 'Service menu'), ('stylists', 'Staff'), ('salon', 'Salon details')],
};

final Map<String, dynamic> _slData = jsonDecode(_slConfig) as Map<String, dynamic>;
_SlRow? _slViewOf(String id) => (_slData['views'] as Map)[id] as _SlRow?;

/// What the customer picked on the way to booking.
String _slService = '', _slStylist = '';

Widget? _salonLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  if (type != 'sxhome' && type != 'sxview') return null;
  final view = type == 'sxhome' ? 'home' : _s(p, 'view', 'services');
  return _Salon(key: ValueKey('sl $view'), view: view, look: _s(p, 'look', 'rose'), env: env, color: _c(p, 'color') ?? primary, place: _s(p, 'place', ''));
}

/// "{title} · {slot}" with the row's values; a part whose values are all empty is left out.
String _slFill(Object? template, _SlRow row) {
  final slot = RegExp(r'\{(\w+)\}');
  return _str(template)
      .split('\n')
      .map((line) => line.split(' · ').where((part) {
            final keys = slot.allMatches(part).map((m) => m[1]!).toList();
            return keys.isEmpty || keys.any((k) => _str(row[k]).isNotEmpty);
          }).join(' · ').replaceAllMapped(slot, (m) => _str(row[m[1]])))
      .where((l) => l.trim().isNotEmpty && l.trim() != 'Token' && l.trim() != 'Use code')
      .join('\n');
}

String _slDay(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String _slClock() {
  final d = DateTime.now();
  return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

String _slNice(Object? day) {
  final d = DateTime.tryParse(_str(day));
  if (d == null) return _str(day);
  const week = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const month = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${week[d.weekday - 1]}, ${d.day} ${month[d.month - 1]}';
}

/// After the last slot of the evening, booking opens on tomorrow.
DateTime _slFirstDay() => _slClock().compareTo(_slSlots.last) >= 0 ? DateTime.now().add(const Duration(days: 1)) : DateTime.now();

String _slMoney(Object? n) => '₹${_n(n).round()}';

class _Salon extends StatefulWidget {
  const _Salon({super.key, required this.view, required this.look, required this.env, required this.color, this.place = ''});
  final String view, look, place;
  final LeafEnv env;
  final Color color;
  @override
  State<_Salon> createState() => _SalonState();
}

class _SalonState extends State<_Salon> {
  final data = <String, List<_SlRow>>{};
  final boxes = <String, TextEditingController>{};
  final chosen = <String, String>{}; // dropdowns
  _SlRow? me, result;
  Map<String, dynamic>? asking; // the action whose questions are open
  String askingRow = '', chip = '', search = '', armed = '', day = _slDay(_slFirstDay()), slot = '';
  bool adding = false, busy = false, ready = false, loading = false, again = false, mineFilled = false;
  int seen = -1;

  String get view => widget.view;
  Color get color => widget.color;
  ({List<Color> hero, Color tint, double radius}) get skin => _slSkins[widget.look] ?? _slSkins['rose']!;
  _SlRow get config => _slViewOf(view) ?? const {};
  String get role => _str(me?['role']).isEmpty ? 'user' : _str(me?['role']);
  List<_SlRow> rows(String name) => data[name] ?? const [];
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
    super.dispose();
  }

  Future<List<_SlRow>> fetch(String name) async {
    final app = AppData.instance;
    if (_slFlowLists.contains(name)) {
      final res = await app.api(name, method: 'POST', body: {}, quiet: true);
      return [for (final r in (res as Map)['items'] as List? ?? const []) (r as Map).cast<String, dynamic>()];
    }
    final params = {'limit': '200', if (name == 'ticket_list') 'day': view == 'book' ? day : _slDay(DateTime.now())};
    return (await app.page(name, params)).items;
  }

  List<String> get needs => switch (view) {
        'home' => ['book_list', 'offer_list', 'service_list'],
        'services' => ['service_list'],
        'team' => ['stylist_list', 'review_list'],
        'book' => ['service_list', 'stylist_list', 'offer_list', 'ticket_list'],
        'queue' => ['ticket_list', 'book_list'],
        'walkin' => ['service_list', 'stylist_list'],
        'rewards' => ['book_list'],
        'reports' => ['book_list', 'expense_list'],
        'profile' => [],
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
      for (final k in ['name', 'phone', 'birthday']) {
        boxes.putIfAbsent(k, TextEditingController.new).text = _str(me?[k]);
      }
      mineFilled = true;
    }
    setState(() => ready = true);
    if (again) _load();
  }

  /// Asks the server again for one list (another day was picked).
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
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(text), backgroundColor: bad ? _slRed : null));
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

  String value(_SlRow f) => f['type'] == 'choice' ? chosen[_str(f['k'])] ?? '' : box(_str(f['k']));

  void run(_SlRow a, _SlRow row, [Map<String, dynamic> extra = const {}]) => act(() async {
        final send = {for (final e in (a['send'] as Map? ?? const {}).entries) '${e.key}': _slFill(e.value, row)};
        final res = await call(_str(a['api']), {...send, ...extra}, method: a['put'] == true ? 'PUT' : 'POST', id: a['put'] == true ? _str(row['id']) : null);
        clear();
        return _str(res['message']).isEmpty ? 'Saved' : _str(res['message']);
      });

  void press(_SlRow a, _SlRow row) {
    if (a['open'] != null) {
      widget.env.onAction({'type': 'url', 'url': _str(row[a['open']])});
    } else if (a['del'] != null) {
      if (confirm('${a['del']}${row['id']}')) {
        act(() async {
          await call(_str(a['del']), {}, method: 'DELETE', id: _str(row['id']));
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

  Widget text(String v, {double size = 13.5, FontWeight weight = FontWeight.w500, Color ink = _slInk, TextAlign? align}) =>
      Text(v, textAlign: align, style: TextStyle(fontSize: size, fontWeight: weight, color: ink, height: 1.4));

  Widget head(String v) => Padding(padding: const EdgeInsets.only(top: 6), child: text(v, size: 15, weight: FontWeight.w800));

  Widget card(Widget child, {VoidCallback? onTap, EdgeInsets pad = const EdgeInsets.all(13), Color? edge}) {
    final r = BorderRadius.circular(skin.radius);
    return Container(
      decoration: BoxDecoration(borderRadius: r, boxShadow: const [BoxShadow(color: Color(0x122E1020), blurRadius: 22, offset: Offset(0, 8))]),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: r, side: BorderSide(color: edge ?? _slLine, width: edge == null ? 1 : 2)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: pad, child: child)),
      ),
    );
  }

  Widget hero(String small, String title, [List<Widget> extra = const []]) => Container(
        padding: const EdgeInsets.all(19),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(skin.radius + 4),
          gradient: LinearGradient(colors: skin.hero, begin: Alignment.topLeft, end: Alignment.bottomRight),
          boxShadow: const [BoxShadow(color: Color(0x3D2E1020), blurRadius: 28, offset: Offset(0, 14))],
        ),
        child: col([
          text(small.toUpperCase(), size: 11, ink: Colors.white70, weight: FontWeight.w700),
          text(title, size: 22, weight: FontWeight.w800, ink: Colors.white),
          ...extra,
        ], gap: 4),
      );

  Widget button(String label, VoidCallback? onTap, {bool ghost = false, Color? ink, double height = 42}) {
    final tint = ink ?? color;
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    final child = Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5));
    final size = Size(0, height);
    const pad = EdgeInsets.symmetric(horizontal: 14);
    return ghost
        ? OutlinedButton(onPressed: busy ? null : onTap, style: OutlinedButton.styleFrom(foregroundColor: tint, side: BorderSide(color: onTap == null ? _slLine : tint, width: 1.5), shape: shape, minimumSize: size, padding: pad), child: child)
        : FilledButton(onPressed: busy ? null : onTap, style: FilledButton.styleFrom(backgroundColor: tint, foregroundColor: Colors.white, shape: shape, minimumSize: size, padding: pad), child: child);
  }

  Widget chips(List<(String, String)> items, String picked, void Function(String) pick) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final (v, label) in items) Padding(padding: const EdgeInsets.only(right: 8), child: button(label, () => setState(() => pick(v)), ghost: picked != v, height: 36)),
        ]),
      );

  Widget empty(String icon, String message) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: col([Center(child: _glyph(icon, 40, _slMuted)), text(message, size: 13, ink: _slMuted, align: TextAlign.center)], gap: 8),
      );

  InputDecoration deco(String hint) => InputDecoration(
        hintText: hint,
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _slLine)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _slLine)),
      );

  Widget field(String k, String hint, {int lines = 1, bool number = false, ValueChanged<String>? onChanged}) => TextField(
        controller: boxes.putIfAbsent(k, TextEditingController.new),
        maxLines: lines,
        onChanged: onChanged,
        keyboardType: number ? TextInputType.number : null,
        style: const TextStyle(fontSize: 13, color: _slInk),
        decoration: deco(hint),
      );

  Widget dropdown(String k, String label, List<(String, String)> options) => DropdownButtonFormField<String>(
        key: ValueKey('$k ${chosen[k]} ${options.length}'),
        initialValue: options.any((o) => o.$1 == chosen[k]) ? chosen[k] : null,
        isExpanded: true,
        decoration: deco(label),
        hint: Text(label, style: const TextStyle(fontSize: 13)),
        items: [for (final o in options) DropdownMenuItem(value: o.$1, child: Text(o.$2, style: const TextStyle(fontSize: 13, color: _slInk)))],
        onChanged: (v) => setState(() => chosen[k] = v ?? ''),
      );

  Widget input(_SlRow f) {
    final k = _str(f['k']), type = _str(f['type']), label = _str(f['label']);
    if (type == 'choice') return dropdown(k, label, [for (final o in f['options'] as List) ('$o', '$o')]);
    return field(k, type == 'date' ? '$label (YYYY-MM-DD)' : label, lines: type == 'long' ? 3 : 1, number: type == 'number');
  }

  Widget badge(String label, Color tone) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: tone.withValues(alpha: 0.11), borderRadius: BorderRadius.circular(99)),
        child: Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: tone)),
      );

  Widget art(String label, {double size = 52, bool round = false, double? font}) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(round ? size : 16), gradient: LinearGradient(colors: skin.hero, begin: Alignment.topLeft, end: Alignment.bottomRight)),
        child: label.isNotEmpty && _glyphs.containsKey(label.runes.first) ? _glyph(label, size * 0.48, Colors.white) : Text(label, style: TextStyle(fontSize: font ?? size * 0.42, color: Colors.white, fontWeight: FontWeight.w800)),
      );

  Widget line(List<Widget> lead, String title, String sub, [Widget? end]) => Row(children: [
        ...lead,
        const SizedBox(width: 12),
        Expanded(child: col([text(title, size: 14, weight: FontWeight.w800), if (sub.isNotEmpty) text(sub, size: 11.5, ink: _slMuted)], gap: 1)),
        if (end != null) end,
      ]);

  Widget grid(List<Widget> children, int across, {double gap = 10, double? height}) => LayoutBuilder(builder: (context, b) {
        final width = (b.maxWidth - gap * (across - 1)) / across;
        return Wrap(spacing: gap, runSpacing: gap, children: [for (final c in children) SizedBox(width: width, height: height, child: c)]);
      });

  Widget stats(List<(String, String)> items) => grid([
        for (final (v, label) in items) card(col([text(v, size: 21, weight: FontWeight.w800), text(label, size: 11, ink: _slMuted)], gap: 0)),
      ], 2);

  // ---- screens ----

  Widget home() {
    final books = rows('book_list'), offers = rows('offer_list'), services = rows('service_list');
    final now = _slDay(DateTime.now());
    final todays = books.where((b) => b['day'] == now && b['status'] != 'Cancelled').toList();
    final coming = books.where((b) => _str(b['day']).compareTo(now) >= 0 && b['status'] == 'Waiting').toList()..sort((a, b) => '${a['day']} ${a['slot']}'.compareTo('${b['day']} ${b['slot']}'));
    final next = coming.firstOrNull;
    num sales = 0;
    for (final b in todays.where((b) => b['status'] == 'Done')) {
      sales += _n(b['total']);
    }
    final first = _str(me?['name']).split(' ').first;
    int count(String s) => todays.where((b) => b['status'] == s).length;
    final tiles = ((_slData['tiles'] as Map)[role] ?? (_slData['tiles'] as Map)['user']) as List;
    Widget white(String label, String to) => Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(top: 9),
            child: FilledButton(onPressed: () => go(to), style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: _slInk), child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5))),
          ),
        );
    final kind = role == 'user' ? _kindOf('salon', widget.look) : null;
    return col([
      if (kind != null)
        _kindTop(kind, accent: color, name: first.isEmpty ? 'there' : first, onProfile: () => go('profile'), place: widget.place.isEmpty ? kind.s('name') : widget.place, onCta: () => go('services'), note: next == null ? null : (title: '${next['title']} · ${next['slot']}', sub: 'Token ${next['token']}. Tap to track your turn', onTap: () => go('queue')), rows: [for (final r in services) (title: _str(r['name']), sub: '${r['minutes']} min', price: _slMoney(r['price']), photo: '', onTap: () => go('services'))])
      else if (role == 'user')
        hero('Hello, ${first.isEmpty ? 'there' : first}', next != null ? '${next['title']} · ${next['slot']}' : offers.isNotEmpty ? '${offers.first['percent']}% off with ${offers.first['code']}' : 'Time for a little care', [
          text(next != null ? '${_slNice(next['day'])} with ${next['who']} · token ${next['token']}' : 'Book in seconds, skip the waiting', size: 12.5, ink: Colors.white),
          white(next != null ? 'Track my turn' : 'Book now', next != null ? 'queue' : 'services'),
        ])
      else ...[
        hero('Today · ${_slRoles[role]}', role == 'admin' ? '${_slMoney(sales)} in sales' : '${todays.length} clients for you', [white('+ Walk-in', 'walkin')]),
        stats([('${todays.length}', 'Bookings'), ('${count('Waiting')}', 'Waiting'), ('${count('In chair')}', 'In chair'), ('${count('Done')}', 'Done')]),
      ],
      head(role == 'user' ? 'Explore' : 'Manage'),
      grid([
        for (final id in tiles)
          () {
            final v = (_slViewOf('$id') ?? (_slData['screens'] as Map)['$id']) as Map?;
            return card(
              Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(width: 42, height: 42, alignment: Alignment.center, decoration: BoxDecoration(gradient: LinearGradient(colors: skin.hero, begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(14)), child: _glyph(_str(v?['icon']), 21, Colors.white)),
                const SizedBox(height: 6),
                Text(_str(v?['title']), maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: _slInk, height: 1.2)),
              ]),
              onTap: () => go('$id'),
              pad: const EdgeInsets.all(1),
            );
          }(),
      ], 4, gap: 9, height: 96),
      if (role == 'user' && services.isNotEmpty) ...[
        head('Popular services'),
        SizedBox(
          height: 150,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final s in services.take(6))
              GestureDetector(
                onTap: () {
                  _slService = _str(s['id']);
                  go('book');
                },
                child: Container(
                  width: 138,
                  margin: const EdgeInsets.only(right: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(skin.radius), gradient: LinearGradient(colors: skin.hero, begin: Alignment.topLeft, end: Alignment.bottomRight)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    _glyph(_str(s['icon']).isEmpty ? '✨' : _str(s['icon']), 34, Colors.white),
                    col([
                      Text(_str(s['name']), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white, height: 1.25)),
                      text('${_slMoney(s['price'])} · ${_str(s['minutes'])} min', size: 11.5, ink: Colors.white),
                    ], gap: 2),
                  ]),
                ),
              ),
          ]),
        ),
      ],
    ]);
  }

  Widget services() {
    final all = rows('service_list');
    final cats = {for (final s in all) if (_str(s['category']).isNotEmpty) _str(s['category'])};
    return col([
      chips([('', 'All'), for (final c in cats) (c, c)], chip, (v) => chip = v),
      if (ready && all.isEmpty) empty('✂️', 'The salon has not added services yet'),
      for (final s in all.where((s) => chip.isEmpty || s['category'] == chip))
        card(
          line([art(_str(s['icon']).isEmpty ? '✨' : _str(s['icon']))], _str(s['name']), '${_str(s['minutes'])} min · ${_str(s['category'])}',
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [text(_slMoney(s['price']), size: 14, weight: FontWeight.w800), const SizedBox(height: 4), badge('Book', color)])),
          onTap: () {
            _slService = _str(s['id']);
            go('book');
          },
        ),
    ]);
  }

  Widget team() {
    final all = rows('stylist_list');
    return col([
      if (ready && all.isEmpty) empty('💁', 'The salon has not added stylists yet'),
      for (final s in all)
        card(line(
          [art(_str(s['name']).split(' ').map((w) => w.isEmpty ? '' : w[0]).take(2).join().toUpperCase(), round: true, font: 17)],
          _str(s['name']),
          '${_str(s['title'])}\n★ ${_str(s['rating']).isEmpty ? '5.0' : _str(s['rating'])} · ${rows('review_list').where((r) => r['who'] == s['name']).length} reviews',
          s['status'] == 'On leave'
              ? badge('On leave', _slRed)
              : button('Book', () {
                  _slStylist = _str(s['id']);
                  go('book');
                }),
        )),
    ]);
  }

  Widget book() {
    if (result != null) {
      return col([
        hero('Booking confirmed', 'Your token is ${result!['token']}', [text('${_slNice(day)} at $slot · pay ${_slMoney(result!['total'])} at the salon', size: 12.5, ink: Colors.white)]),
        button('Track my turn', () => go('queue')),
        button('My bookings', () => go('bookings'), ghost: true),
      ]);
    }
    final services = rows('service_list');
    chosen.putIfAbsent('service', () => _slService);
    chosen.putIfAbsent('stylist', () => _slStylist);
    final service = services.where((s) => s['id'] == chosen['service']).firstOrNull;
    final stylist = chosen['stylist'] ?? '';
    final today = _slDay(DateTime.now());
    final code = box('code').toUpperCase();
    final offer = rows('offer_list').where((o) => o['code'] == code && (_str(o['till']).isEmpty || _str(o['till']).compareTo(today) >= 0)).firstOrNull;
    final off = service != null && offer != null ? (_n(service['price']) * _n(offer['percent']) / 100).round() : 0;
    final taken = {for (final t in rows('ticket_list')) if (stylist.isNotEmpty && t['stylist'] == stylist && t['status'] != 'Cancelled') _str(t['slot'])};
    const week = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    Widget amount(String a, String b, {bool big = false}) => Row(children: [Expanded(child: text(a, size: big ? 16 : 13, weight: big ? FontWeight.w800 : FontWeight.w500)), text(b, size: big ? 16 : 13, weight: big ? FontWeight.w800 : FontWeight.w500)]);
    return col([
      head('1. Service'),
      dropdown('service', 'Choose a service', [for (final s in services) (_str(s['id']), '${s['name']} · ${_slMoney(s['price'])}')]),
      head('2. Stylist'),
      chips([('', 'Anyone free'), for (final s in rows('stylist_list')) if (s['status'] != 'On leave') (_str(s['id']), _str(s['name']))], stylist, (v) {
        chosen['stylist'] = v;
        slot = '';
      }),
      head('3. Date'),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (var i = 0; i < 7; i++)
            () {
              final d = _slFirstDay().add(Duration(days: i));
              final v = _slDay(d);
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: button('${week[d.weekday - 1]}\n${d.day}', () {
                  setState(() {
                    day = v;
                    slot = '';
                  });
                  refresh('ticket_list');
                }, ghost: day != v, height: 54),
              );
            }(),
        ]),
      ),
      head('4. Time'),
      grid([
        for (final t in _slSlots)
          button(t, taken.contains(t) || (day == today && t.compareTo(_slClock()) <= 0) ? null : () => setState(() => slot = t), ghost: slot != t),
      ], 3, gap: 8),
      field('code', 'Coupon code (optional)', onChanged: (_) => setState(() {})),
      if (service != null)
        card(col([
          amount(_str(service['name']), _slMoney(service['price'])),
          if (off > 0) amount('Coupon $code', '-₹$off'),
          const Divider(height: 8, color: _slLine),
          amount('Pay at salon', _slMoney(_n(service['price']) - off), big: true),
        ], gap: 5)),
      button(
        service == null ? 'Choose a service' : slot.isEmpty ? 'Pick a time' : 'Confirm booking',
        service == null || slot.isEmpty
            ? null
            : () => act(() async {
                  final res = await call('book', {'service': chosen['service'], 'stylist': chosen['stylist'], 'day': day, 'slot': slot, 'code': box('code')});
                  _slService = '';
                  _slStylist = '';
                  if (mounted) setState(() => result = res);
                  return _str(res['message']);
                }),
        height: 52,
      ),
    ]);
  }

  Widget queue() {
    final open = rows('ticket_list').where((t) => t['status'] == 'Waiting' || t['status'] == 'In chair').toList()..sort((a, b) => _str(a['slot']).compareTo(_str(b['slot'])));
    final today = _slDay(DateTime.now());
    final own = rows('book_list').where((b) => b['customer'] == me?['uid'] && b['day'] == today && (b['status'] == 'Waiting' || b['status'] == 'In chair')).firstOrNull;
    final ahead = own == null ? open.length : math.max(0, open.indexWhere((t) => t['token'] == own['token']));
    return col([
      hero(own != null ? 'Your token' : 'Right now', own != null ? _str(own['token']) : '${open.length} in the queue', [
        text(own != null ? (own['status'] == 'In chair' ? 'It is your turn' : '$ahead ahead of you · your time ${own['slot']}') : 'Book a time to get your token', size: 12.5, ink: Colors.white),
      ]),
      if (ready && open.isEmpty) empty('💺', 'Nobody is waiting. Walk right in'),
      for (final t in open)
        card(
          line([art(_str(t['token']), size: 46, font: 13)], own?['token'] == t['token'] ? 'You' : _str(t['who']), _str(t['slot']), badge(_str(t['status']), _slTones[t['status']] ?? color)),
          edge: own?['token'] == t['token'] ? color : null,
        ),
    ]);
  }

  Widget walkin() => col([
        hero('Walk-in', 'Give a token in seconds'),
        field('name', 'Client name'),
        field('phone', 'Mobile (optional)', number: true),
        dropdown('service', 'Service', [for (final s in rows('service_list')) (_str(s['id']), _str(s['name']))]),
        dropdown('stylist', 'Anyone free', [for (final s in rows('stylist_list')) (_str(s['id']), _str(s['name']))]),
        button('Give token', () => act(() async {
              final res = await call('walkin', {'name': box('name'), 'phone': box('phone'), 'service': chosen['service'] ?? '', 'stylist': chosen['stylist'] ?? '', 'day': _slDay(DateTime.now()), 'slot': _slClock()});
              clear();
              return 'Token ${res['token']} given';
            }), height: 50),
        button('See the queue', () => go('queue'), ghost: true),
      ]);

  Widget rewards() {
    final visits = rows('book_list').where((b) => b['status'] == 'Done' && b['customer'] == me?['uid']).toList();
    num spent = 0;
    for (final b in visits) {
      spent += _n(b['total']);
    }
    final got = visits.length % 10;
    return col([
      hero('Loyalty card', '$got of 10 visits', [
        const SizedBox(height: 8),
        grid([
          for (var i = 0; i < 10; i++)
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: i < got ? Colors.white : Colors.transparent, border: Border.all(color: Colors.white70, width: 1.5)),
                child: Text(i < got ? '✓' : '${i + 1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: i < got ? color : Colors.white)),
              ),
            ),
        ], 5, gap: 9),
      ]),
      stats([('${(spent / 10).floor()}', 'Glow points'), (visits.length >= 10 ? 'Gold' : visits.length >= 4 ? 'Silver' : 'New', 'Member level')]),
      button('Book your next visit', () => go('services')),
    ]);
  }

  Widget reports() {
    final books = rows('book_list').where((b) => b['status'] == 'Done').toList();
    final month = _slDay(DateTime.now()).substring(0, 7);
    num sum(Iterable<_SlRow> list, String k) => list.fold<num>(0, (s, r) => s + _n(r[k]));
    final mine = books.where((b) => _str(b['day']).startsWith(month)).toList();
    final sales = sum(mine, 'total');
    final spent = sum(rows('expense_list').where((e) => _str(e['day']).startsWith(month)), 'amount');
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final week = [
      for (var i = 0; i < 7; i++)
        () {
          final d = DateTime.now().subtract(Duration(days: 6 - i));
          return (letters[d.weekday - 1], sum(books.where((b) => b['day'] == _slDay(d)), 'total'));
        }(),
    ];
    final max = week.fold<num>(1, (m, w) => math.max(m, w.$2));
    final byService = <String, num>{};
    for (final b in books) {
      byService[_str(b['title'])] = (byService[_str(b['title'])] ?? 0) + _n(b['total']);
    }
    final top = byService.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return col([
      hero('This month', '${_slMoney(sales)} in sales', [text('${sales >= spent ? 'Profit' : 'Loss'} after expenses ${_slMoney((sales - spent).abs())}', size: 12.5, ink: Colors.white)]),
      stats([('${mine.length}', 'Visits'), (_slMoney(sales / math.max(1, mine.length)), 'Average bill'), (_slMoney(spent), 'Expenses'), ('${books.map((b) => _str(b['customer']).isEmpty ? b['name'] : b['customer']).toSet().length}', 'Clients served')]),
      head('Last 7 days'),
      card(SizedBox(
        height: 116,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final (label, v) in week)
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Container(height: 4 + v / max * 88, margin: const EdgeInsets.symmetric(horizontal: 4), decoration: BoxDecoration(borderRadius: BorderRadius.circular(7), gradient: LinearGradient(colors: skin.hero, begin: Alignment.topCenter, end: Alignment.bottomCenter))),
                text(label, size: 10, ink: _slMuted),
              ]),
            ),
        ]),
      )),
      head('Top services'),
      if (ready && top.isEmpty) empty('📊', 'Sales show here once visits are marked done'),
      for (final e in top.take(5)) card(Row(children: [Expanded(child: text(e.key)), text(_slMoney(e.value), weight: FontWeight.w800)])),
    ]);
  }

  Widget profile() => col([
        hero(_slRoles[role] ?? '', _str(me?['name']).isEmpty ? 'My profile' : _str(me?['name']), [text(_str(me?['email']), size: 12, ink: Colors.white70)]),
        for (final (to, label) in _slLinks[role] ?? _slLinks['user']!)
          card(Row(children: [Expanded(child: text(label, weight: FontWeight.w700)), text('›', size: 18, ink: color)]), onTap: () => go(to)),
        head('My details'),
        field('name', 'Name'),
        field('phone', 'Mobile', number: true),
        field('birthday', 'Birthday'),
        button('Save', () => act(() async => _str((await call('me_save', {'name': box('name'), 'phone': box('phone'), 'birthday': box('birthday')}))['message']))),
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
        }, ghost: true, ink: _slRed),
      ]);

  Widget list() {
    final all = rows(_str(config['api']));
    final group = config['chips'] as Map?;
    final shown = all.where((r) => (chip.isEmpty || r[group?['field']] == chip) && (search.isEmpty || r.values.join(' ').toLowerCase().contains(search.toLowerCase()))).toList();
    final form = config['form'] as Map?;
    bool allowed(_SlRow a, _SlRow row) {
      final needs = a['only'] as Map?, unless = a['unless'] as Map?;
      return (a['roles'] as List).contains(role) &&
          (needs == null || needs.entries.every((e) => row[e.key] == e.value)) &&
          !(unless != null && unless.entries.every((e) => row[e.key] == e.value)) &&
          !(a['open'] != null && _str(row[a['open']]).isEmpty);
    }

    return col([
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
      if (all.length > 6) TextField(onChanged: (v) => setState(() => search = v), decoration: deco('Search'), style: const TextStyle(fontSize: 13, color: _slInk)),
      if (!ready && AppData.instance.hasBackend) empty('⏳', 'Loading') else if (shown.isEmpty) empty(_str(config['icon']), _str(config['empty'] ?? 'Nothing here yet')),
      for (final row in shown)
        () {
          final low = config['low'] == true && _n(row['stock']) < _n(row['low']);
          final raw = _str(config['badge']);
          final label = low ? 'Low' : raw.isEmpty ? '' : _slFill(raw.contains('{') ? raw : '{$raw}', row);
          final actions = [for (final a in config['actions'] as List? ?? const []) if (allowed((a as Map).cast<String, dynamic>(), row)) a.cast<String, dynamic>()];
          final open = asking != null && askingRow == _str(row['id']);
          return card(col([
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              art(_str(row['icon']).isEmpty ? _str(config['icon']) : _str(row['icon']), size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: col([
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: text(_slFill(config['head'], row), size: 14, weight: FontWeight.w800)),
                    if (label.isNotEmpty) badge(label == 'user' ? 'client' : label, _slTones[label] ?? color),
                  ]),
                  text(_slFill(config['sub'], row), size: 11.5, ink: _slMuted),
                ], gap: 2),
              ),
            ]),
            if (actions.isNotEmpty && !open)
              Wrap(spacing: 8, runSpacing: 6, children: [
                for (var i = 0; i < actions.length; i++)
                  if (actions[i]['del'] != null)
                    TextButton(onPressed: () => press(actions[i], row), child: const Text('Delete', style: TextStyle(color: _slRed, fontWeight: FontWeight.w800, fontSize: 12.5)))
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
        'services' => services(),
        'team' => team(),
        'book' => book(),
        'queue' => queue(),
        'walkin' => walkin(),
        'rewards' => rewards(),
        'reports' => reports(),
        'profile' => profile(),
        _ => config.isEmpty ? const SizedBox.shrink() : list(),
      };
}
