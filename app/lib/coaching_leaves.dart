// The coaching / school app components, driven by shared/coachingViews.js. Mirrors web/src/CoachingLeaves.jsx.
part of 'leaves.dart';

typedef _CxRow = Map<String, dynamic>;

const _cxFlowLists = {'sub_list', 'att_list', 'result_list', 'fee_list', 'doubt_list', 'leave_list', 'book_list'};
const _cxInk = Color(0xFF0F172A);
const _cxMuted = Color(0xFF64748B);
const _cxLine = Color(0xFFE8EDF3);
const _cxRed = Color(0xFFDC2626);
const _cxGreen = Color(0xFF15803D);
const _cxTones = {'Paid': _cxGreen, 'Present': _cxGreen, 'Approved': _cxGreen, 'Answered': _cxGreen, 'Returned': _cxGreen, 'Admitted': _cxGreen, 'Absent': _cxRed, 'Rejected': _cxRed, 'Pending': Color(0xFFB45309), 'Waiting': Color(0xFFB45309), 'Issued': Color(0xFFB45309)};
final _cxSkins = {
  for (final k in _kindsOf('coaching')) k.id: (hero: k.hero, tint: k.c('soft'), radius: 18.0),
  'aurora': (hero: [Color(0xFF4B3DF0), Color(0xFF8B4CF6), Color(0xFFD35AD8)], tint: Color(0xFFEEECFF), radius: 20.0),
  'emerald': (hero: [Color(0xFF064E3B), Color(0xFF0B8F6B), Color(0xFF2CC7A6)], tint: Color(0xFFDDF5EC), radius: 18.0),
  'midnight': (hero: [Color(0xFF14132A), Color(0xFF2E2850), Color(0xFF8A6521)], tint: Color(0xFFFBF1DC), radius: 16.0),
};
const _cxRoles = {'user': 'Student', 'teacher': 'Teacher', 'parent': 'Parent', 'admin': 'Institute owner'};

final Map<String, dynamic> _cxData = jsonDecode(_cxConfig) as Map<String, dynamic>;
_CxRow? _cxViewOf(String id) => (_cxData['views'] as Map)[id] as _CxRow?;

/// The test the student tapped "Start" on.
_CxRow? _cxTest;

Widget? _coachingLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  if (type != 'cxhome' && type != 'cxview') return null;
  final view = type == 'cxhome' ? 'home' : _s(p, 'view', 'notices');
  return _Coaching(key: ValueKey('cx $view'), view: view, look: _s(p, 'look', 'aurora'), env: env, color: _c(p, 'color') ?? primary, place: _s(p, 'place', ''));
}

/// "{title} · {batch}" with the row's values; a part whose values are all empty is left out.
String _cxFill(Object? template, _CxRow row) {
  final slot = RegExp(r'\{(\w+)\}');
  return _str(template)
      .split('\n')
      .map((line) => line.split(' · ').where((part) {
            final keys = slot.allMatches(part).map((m) => m[1]!).toList();
            return keys.isEmpty || keys.any((k) => _str(row[k]).isNotEmpty);
          }).join(' · ').replaceAllMapped(slot, (m) => _str(row[m[1]])))
      .where((l) => l.trim().isNotEmpty)
      .join('\n');
}

String _cxToday() {
  final d = DateTime.now();
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

class _Coaching extends StatefulWidget {
  const _Coaching({super.key, required this.view, required this.look, required this.env, required this.color, this.place = ''});
  final String view, look, place;
  final LeafEnv env;
  final Color color;
  @override
  State<_Coaching> createState() => _CoachingState();
}

class _CoachingState extends State<_Coaching> {
  final data = <String, List<_CxRow>>{};
  final boxes = <String, TextEditingController>{};
  final chosen = <String, String>{}; // dropdowns
  final picks = <String, String>{}; // question -> option
  _CxRow? me, result;
  Map<String, dynamic>? asking; // the action whose questions are open
  String askingRow = '', batch = '', search = '', armed = '';
  bool adding = false, busy = false, ready = false, loading = false, again = false;
  int seen = -1, left = -1;
  Timer? timer;

  String get view => widget.view;
  Color get color => widget.color;
  ({List<Color> hero, Color tint, double radius}) get skin => _cxSkins[widget.look] ?? _cxSkins['aurora']!;
  _CxRow get config => _cxViewOf(view) ?? const {};
  String get role => _str(me?['role']).isEmpty ? 'user' : _str(me?['role']);
  bool get staff => role == 'admin' || role == 'teacher';
  List<_CxRow> rows(String name) => data[name] ?? const [];

  @override
  void initState() {
    super.initState();
    AppData.instance.addListener(_load);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    timer?.cancel();
    AppData.instance.removeListener(_load);
    for (final c in boxes.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<List<_CxRow>> fetch(String name) async {
    final app = AppData.instance;
    if (_cxFlowLists.contains(name)) {
      final res = await app.api(name, method: 'POST', body: {}, quiet: true);
      return [for (final r in (res as Map)['items'] as List? ?? const []) (r as Map).cast<String, dynamic>()];
    }
    final params = {'limit': '200', if (name == 'question_list') 'test': _str(_cxTest?['id'])};
    return (await app.page(name, params)).items;
  }

  List<String> get needs {
    if (view == 'home') return ['notice_list', if (staff) 'member_list' else 'att_list', if (role == 'user' && _kindOf('coaching', widget.look) != null) 'batch_list'];
    if (view == 'mark') return ['member_list', 'att_list'];
    if (view == 'take') return _cxTest == null ? [] : ['question_list'];
    if (view == 'profile') return [];
    final form = config['form'] as Map?;
    final fields = [...(form?['fields'] as List? ?? const []), for (final a in config['actions'] as List? ?? const []) ...((a as Map)['ask'] as List? ?? const [])];
    return [
      _str(config['api']),
      if (fields.any((f) => (f as Map)['type'] == 'batch')) 'batch_list',
      if (staff && fields.any((f) => (f as Map)['type'] == 'student')) 'member_list',
    ];
  }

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
    setState(() => ready = true);
    if (view == 'take' && _cxTest != null && timer == null) startClock();
    if (again) _load();
  }

  // ---- actions ----

  void go(String screen) => widget.env.onAction({'type': 'screen', 'screen': screen});

  void say(String text, [bool bad = false]) {
    if (!mounted || text.isEmpty) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(text), backgroundColor: bad ? _cxRed : null));
  }

  Future<bool> act(Future<String> Function() job) async {
    if (busy) return false;
    setState(() => busy = true);
    try {
      say(await job());
      return true;
    } on DataError catch (e) {
      say(e.message, true);
      return false;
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

  String value(_CxRow f) {
    final k = _str(f['k']);
    return const {'batch', 'student', 'choice'}.contains(f['type']) ? chosen[k] ?? '' : boxes[k]?.text.trim() ?? '';
  }

  void clear() {
    for (final c in boxes.values) {
      c.clear();
    }
    chosen.clear();
    adding = false;
    asking = null;
  }

  Map<String, String> sendOf(Object? send, _CxRow row) => {for (final e in (send as Map? ?? const {}).entries) '${e.key}': _cxFill(e.value, row)};

  void run(_CxRow a, _CxRow row, [Map<String, dynamic> extra = const {}]) => act(() async {
        final res = await call(_str(a['api']), {...sendOf(a['send'], row), ...extra}, method: a['put'] == true ? 'PUT' : 'POST', id: a['put'] == true ? _str(row['id']) : null);
        clear();
        return _str(res['message']).isEmpty ? 'Saved' : _str(res['message']);
      });

  void tap(_CxRow a, _CxRow row) {
    if (a['open'] != null) {
      widget.env.onAction({'type': 'url', 'url': _str(row[a['open']])});
    } else if (a['take'] == true) {
      _cxTest = row;
      go('take');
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
      });
    } else {
      run(a, row);
    }
  }

  void add() => act(() async {
        final form = config['form'] as Map;
        final body = <String, dynamic>{...(form['send'] as Map? ?? const {}).cast<String, dynamic>()};
        for (final f in form['fields'] as List) {
          final field = (f as Map).cast<String, dynamic>();
          body[_str(field['k'])] = value(field);
          if (field['type'] == 'student') body['name'] = _str(rows('member_list').where((m) => m['uid'] == value(field)).firstOrNull?['name']);
        }
        final res = await call(_str(form['api']), body);
        clear();
        return _str(res['message']).isEmpty ? 'Added' : _str(res['message']);
      });

  void startClock() {
    left = (_n(_cxTest?['minutes']) > 0 ? _n(_cxTest?['minutes']).toInt() : 30) * 60;
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || result != null) return;
      setState(() => left = left > 0 ? left - 1 : 0);
      if (left == 0) {
        t.cancel();
        submit();
      }
    });
  }

  void submit() => act(() async {
        final answers = '|${picks.entries.map((e) => '${e.key}:${e.value}').join('|')}|';
        final res = await call('test_submit', {'test': _str(_cxTest?['id']), 'answers': answers});
        if (mounted) setState(() => result = res);
        return _str(res['message']);
      });

  // ---- pieces ----

  Widget col(List<Widget> children, {double gap = 10}) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: gap), children[i]],
        ],
      );

  Widget text(String v, {double size = 13.5, FontWeight weight = FontWeight.w500, Color ink = _cxInk, TextAlign? align}) =>
      Text(v, textAlign: align, style: TextStyle(fontSize: size, fontWeight: weight, color: ink, height: 1.4));

  Widget card(Widget child, {VoidCallback? onTap, EdgeInsets pad = const EdgeInsets.all(13), Color? edge}) {
    final r = BorderRadius.circular(skin.radius);
    return Container(
      decoration: BoxDecoration(borderRadius: r, boxShadow: const [BoxShadow(color: Color(0x100F172A), blurRadius: 18, offset: Offset(0, 6))]),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: r, side: BorderSide(color: edge ?? _cxLine, width: edge == null ? 1 : 1.5)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: pad, child: child)),
      ),
    );
  }

  Widget hero(String small, String title, [Widget? extra]) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(skin.radius + 4),
          gradient: LinearGradient(colors: skin.hero, begin: Alignment.topLeft, end: Alignment.bottomRight),
          boxShadow: const [BoxShadow(color: Color(0x401E1B4B), blurRadius: 24, offset: Offset(0, 12))],
        ),
        child: col([
          text(small, size: 12, ink: Colors.white70),
          text(title, size: 21, weight: FontWeight.w800, ink: Colors.white),
          if (extra != null) extra,
        ], gap: 3),
      );

  Widget button(String label, VoidCallback onTap, {bool ghost = false, Color? ink}) {
    final tint = ink ?? color;
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    final child = Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5));
    const size = Size(0, 42);
    return ghost
        ? OutlinedButton(onPressed: busy ? null : onTap, style: OutlinedButton.styleFrom(foregroundColor: tint, side: BorderSide(color: tint, width: 1.5), shape: shape, minimumSize: size), child: child)
        : FilledButton(onPressed: busy ? null : onTap, style: FilledButton.styleFrom(backgroundColor: tint, foregroundColor: Colors.white, shape: shape, minimumSize: size), child: child);
  }

  Widget empty(String icon, String message) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: col([Center(child: _glyph(icon, 40, _cxMuted)), text(message, size: 13, ink: _cxMuted, align: TextAlign.center)], gap: 8),
      );

  InputDecoration deco(String hint) => InputDecoration(
        hintText: hint,
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _cxLine)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _cxLine)),
      );

  Widget input(_CxRow f) {
    final k = _str(f['k']), type = _str(f['type']), label = _str(f['label']);
    final options = switch (type) {
      'batch' => [for (final b in rows('batch_list')) (_str(b['name']), _str(b['name']))],
      'student' => [for (final m in rows('member_list')) if ((m['role'] ?? 'user') == 'user') (_str(m['uid']), '${m['name']} ${_str(m['batch'])}')],
      'choice' => [for (final o in f['options'] as List) ('$o', '$o')],
      _ => null,
    };
    if (options != null) {
      return DropdownButtonFormField<String>(
        key: ValueKey('$k ${chosen[k]} ${options.length}'),
        initialValue: options.any((o) => o.$1 == chosen[k]) ? chosen[k] : null,
        isExpanded: true,
        decoration: deco(label),
        hint: Text(label, style: const TextStyle(fontSize: 13)),
        items: [for (final o in options) DropdownMenuItem(value: o.$1, child: Text(o.$2, style: const TextStyle(fontSize: 13, color: _cxInk)))],
        onChanged: (v) => setState(() => chosen[k] = v ?? ''),
      );
    }
    return TextField(
      controller: boxes.putIfAbsent(k, TextEditingController.new),
      maxLines: type == 'long' ? 3 : 1,
      keyboardType: type == 'number' ? TextInputType.number : null,
      style: const TextStyle(fontSize: 13, color: _cxInk),
      decoration: deco(type == 'date' ? '$label (YYYY-MM-DD)' : label),
    );
  }

  Widget badge(String label, Color tone) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: tone.withValues(alpha: 0.11), borderRadius: BorderRadius.circular(99)),
        child: Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: tone)),
      );

  Widget square(String icon, [double size = 40]) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(gradient: LinearGradient(colors: skin.hero, begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(14)),
        child: _glyph(icon, size * .5, Colors.white),
      );

  // ---- screens ----

  Widget home() {
    final marks = rows('att_list');
    final present = marks.where((a) => a['status'] == 'Present').length;
    final people = rows('member_list');
    Widget stat(String v, String label) => Padding(
          padding: const EdgeInsets.only(right: 24, top: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(v, size: 20, weight: FontWeight.w800, ink: Colors.white), text(label, size: 11, ink: Colors.white70)]),
        );
    final stats = staff
        ? [stat('${people.where((m) => m['role'] == 'user').length}', 'Students'), stat('${people.where((m) => m['role'] == 'teacher').length}', 'Teachers')]
        : [stat(marks.isEmpty ? '–' : '${(present * 100 / marks.length).round()}%', 'Attendance'), stat('${marks.length}', 'Days marked')];
    final tiles = ((_cxData['tiles'] as Map)[role] ?? (_cxData['tiles'] as Map)['user']) as List;
    final name = _str(me?['name']).split(' ').first;
    final mine = _str(me?['batch']);
    final kind = role == 'user' ? _kindOf('coaching', widget.look) : null;
    return col([
      if (kind != null)
        _kindTop(kind, accent: color, name: name.isEmpty ? 'there' : name, onProfile: () => go('profile'), place: widget.place.isEmpty ? kind.s('name') : widget.place, listTitle: 'Batches', onCta: () => go('batches'),
            note: marks.isEmpty ? null : (title: '${(present * 100 / marks.length).round()}% attendance', sub: '${marks.length} days marked', onTap: () => go('attendance')),
            rows: [for (final r in rows('batch_list')) (title: _str(r['name']), sub: _str(r['timing']), price: '', photo: '', onTap: () => go('batches'))])
      else
      hero('${_cxRoles[role] ?? ''}${mine.isEmpty ? '' : ' · $mine'}', 'Hello, ${name.isEmpty ? 'there' : name} 👋', Row(children: stats)),
      LayoutBuilder(builder: (context, box) {
        final width = (box.maxWidth - 20) / 3;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (final id in tiles)
            SizedBox(
              width: width,
              height: 100,
              child: card(
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  square(_str(_cxViewOf('$id')?['icon'] ?? '✅'), 42),
                  const SizedBox(height: 6),
                  Text(_str(_cxViewOf('$id')?['title'] ?? 'Mark attendance'), maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: _cxInk, height: 1.25)),
                ]),
                onTap: () => go('$id'),
                pad: const EdgeInsets.all(4),
              ),
            ),
        ]);
      }),
      if (rows('notice_list').isNotEmpty) text('Latest announcements', size: 15, weight: FontWeight.w800),
      for (final n in rows('notice_list').take(3))
        card(col([text(_str(n['title']), weight: FontWeight.w800), if (_str(n['message']).isNotEmpty) text(_str(n['message']), size: 11.5, ink: _cxMuted)], gap: 2), onTap: () => go('notices')),
    ]);
  }

  Widget list() {
    final only = config['only'] as Map?;
    final mine = _str(me?['batch']);
    final all = rows(_str(config['api']));
    final shown = all
        .where((r) =>
            (only == null || only.entries.every((e) => r[e.key] == e.value)) &&
            !(role == 'user' && _str(r['batch']).isNotEmpty && mine.isNotEmpty && r['batch'] != mine && view != 'batches') &&
            (search.isEmpty || r.values.join(' ').toLowerCase().contains(search.toLowerCase())))
        .toList();
    final form = config['form'] as Map?;
    final percent = config['percent'] as String?;
    bool allowed(_CxRow a, _CxRow row) {
      final needs = a['only'] as Map?, unless = a['unless'] as Map?;
      return (a['roles'] as List).contains(role) &&
          (needs == null || needs.entries.every((e) => row[e.key] == e.value)) &&
          !(unless != null && unless.entries.every((e) => row[e.key] == e.value)) &&
          !(a['open'] != null && _str(row[a['open']]).isEmpty);
    }

    return col([
      if (percent != null && !staff && shown.isNotEmpty)
        hero('${shown.where((r) => r[percent] == 'Present').length} present out of ${shown.length} days', '${(shown.where((r) => r[percent] == 'Present').length * 100 / shown.length).round()}% attendance'),
      if (form != null && (form['roles'] as List).contains(role))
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
      if (all.length > 6) TextField(onChanged: (v) => setState(() => search = v), decoration: deco('Search'), style: const TextStyle(fontSize: 13, color: _cxInk)),
      if (!ready && AppData.instance.hasBackend) empty('⏳', 'Loading') else if (shown.isEmpty) empty(_str(config['icon']), _str(config['empty'] ?? 'Nothing here yet')),
      for (final row in shown)
        () {
          final raw = _str(config['badge']);
          final label = raw.isEmpty ? '' : _cxFill(raw.contains('{') ? raw : '{$raw}', row);
          final actions = [for (final a in config['actions'] as List? ?? const []) if (allowed((a as Map).cast<String, dynamic>(), row)) a.cast<String, dynamic>()];
          final open = asking != null && askingRow == _str(row['id']);
          return card(col([
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              square(_str(config['icon'])),
              const SizedBox(width: 11),
              Expanded(
                child: col([
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: text(_cxFill(config['head'], row), size: 14, weight: FontWeight.w800)),
                    if (label.isNotEmpty) badge(label == 'user' ? 'student' : label, _cxTones[label] ?? color),
                  ]),
                  text(_cxFill(config['sub'], row), size: 11.5, ink: _cxMuted),
                ], gap: 2),
              ),
            ]),
            if (actions.isNotEmpty && !open)
              Wrap(spacing: 8, runSpacing: 6, children: [
                for (var i = 0; i < actions.length; i++)
                  if (actions[i]['del'] != null)
                    TextButton(onPressed: () => tap(actions[i], row), child: const Text('Delete', style: TextStyle(color: _cxRed, fontWeight: FontWeight.w800, fontSize: 12.5)))
                  else
                    button(_str(actions[i]['label']), () => tap(actions[i], row), ghost: i > 0),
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

  Widget mark() {
    final students = rows('member_list').where((m) => m['role'] == 'user').toList();
    final batches = {for (final m in students) if (_str(m['batch']).isNotEmpty) _str(m['batch'])};
    final shown = students.where((m) => batch.isEmpty || m['batch'] == batch).toList();
    final day = _cxToday();
    String status(_CxRow m) => _str(rows('att_list').where((a) => a['day'] == day && a['student'] == m['uid']).firstOrNull?['status']);
    return col([
      hero(day, '${shown.where((m) => status(m) == 'Present').length} of ${shown.length} present'),
      Wrap(spacing: 8, runSpacing: 6, children: [for (final b in ['', ...batches]) button(b.isEmpty ? 'All' : b, () => setState(() => batch = b), ghost: batch != b)]),
      if (shown.isEmpty) empty('👥', 'Students show here after they sign up'),
      for (final m in shown)
        card(Row(children: [
          Expanded(child: col([text(_str(m['name']), size: 14, weight: FontWeight.w800), text(_str(m['batch']).isEmpty ? 'No batch yet' : _str(m['batch']), size: 11.5, ink: _cxMuted)], gap: 1)),
          for (final s in const [('Present', _cxGreen), ('Absent', _cxRed)]) ...[
            const SizedBox(width: 8),
            button(s.$1[0], () => act(() async {
                  await call('att_mark', {'student': m['uid'], 'name': m['name'], 'day': day, 'status': s.$1});
                  return '';
                }), ghost: status(m) != s.$1, ink: s.$2),
          ],
        ])),
    ]);
  }

  Widget take() {
    final test = _cxTest;
    if (test == null) return col([empty('⏱', 'Choose a test first'), button('Go to tests', () => go('tests'))]);
    if (result != null) {
      return col([hero(_str(test['title']), 'You scored ${result!['score']} out of ${result!['total']}'), button('See my results', () => go('results'))]);
    }
    final questions = rows('question_list');
    return col([
      hero('+4 right · −${_str(test['negative'] ?? 0)} wrong', _str(test['title']),
          left < 0 ? null : text('⏱ ${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}', size: 15, weight: FontWeight.w800, ink: Colors.white)),
      if (ready && questions.isEmpty) empty('📝', 'No questions in this test yet'),
      for (var i = 0; i < questions.length; i++)
        card(col([
          text('${i + 1}. ${questions[i]['text']}', size: 14, weight: FontWeight.w800),
          for (final k in const ['a', 'b', 'c', 'd'])
            if (_str(questions[i][k]).isNotEmpty)
              () {
                final id = _str(questions[i]['id']), on = picks[id] == k.toUpperCase();
                return card(text('${k.toUpperCase()}.  ${questions[i][k]}', size: 13), edge: on ? color : null, pad: const EdgeInsets.all(11), onTap: () => setState(() => picks[id] = k.toUpperCase()));
              }(),
        ], gap: 8)),
      if (questions.isNotEmpty) button('Submit test', submit),
    ]);
  }

  Widget profile() => col([
        hero(_cxRoles[role] ?? '', _str(me?['name']).isEmpty ? 'My profile' : _str(me?['name']),
            text([_str(me?['email']), _str(me?['batch'])].where((s) => s.isNotEmpty).join(' · '), size: 12, ink: Colors.white70)),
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
        }, ghost: true, ink: _cxRed),
      ]);

  @override
  Widget build(BuildContext context) => switch (view) { 'home' => home(), 'mark' => mark(), 'take' => take(), 'profile' => profile(), _ => config.isEmpty ? const SizedBox.shrink() : list() };
}
