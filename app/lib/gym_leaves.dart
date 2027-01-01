// The gym / fitness app components, driven by shared/gymViews.js. Mirrors web/src/GymLeaves.jsx.
// The pieces and the list screens come from the clinic components (clinic_leaves.dart).
part of 'leaves.dart';

const _gxFlows = {'member_list', 'checkin_list', 'payment_list', 'workout_list', 'diet_list', 'measure_list', 'msg_list', 'water_list', 'booking_list', 'session_list'};
final _gxLooks = {
  for (final k in _kindsOf('gym')) k.id: (accent: k.c('accent'), base: k.c('color'), surface: k.c('surface'), hero: k.hero, soft: k.c('soft'), card: k.c('card'), ink: k.c('ink'), mut: k.c('mut'), line: k.c('line')),
  'volt': (accent: Color(0xFFC6F432), base: Color(0xFF4D7C0F), surface: Color(0xFF0B0D0C), hero: [Color(0xFFC6F432), Color(0xFF7BDB3B), Color(0xFF22B573)], soft: Color(0xFF232B14), card: Color(0xFF161A18), ink: Color(0xFFF4F7F2), mut: Color(0xFF8D968F), line: Color(0xFF252B27)),
  'ember': (accent: Color(0xFFFF5A36), base: Color(0xFFE0421F), surface: Color(0xFF100B0C), hero: [Color(0xFF8E0E2E), Color(0xFFFF4B2B), Color(0xFFFF9A3C)], soft: Color(0xFF35191A), card: Color(0xFF1C1315), ink: Color(0xFFFFF4F1), mut: Color(0xFFA08C8C), line: Color(0xFF2F2023)),
  'pulse': (accent: Color(0xFF5B4BFF), base: Color(0xFF5B4BFF), surface: Color(0xFFF4F5FB), hero: [Color(0xFF241B8F), Color(0xFF5B4BFF), Color(0xFFB06BFF)], soft: Color(0xFFECEAFF), card: Color(0xFFFFFFFF), ink: Color(0xFF141633), mut: Color(0xFF6F7391), line: Color(0xFFE6E8F4)),
};
const _gxWeek = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _gxRoles = {'user': 'Member', 'trainer': 'Trainer', 'admin': 'Gym owner'};
const _gxLinks = {
  'user': ['attendance', 'bookings', 'sessions', 'payments', 'reviews', 'about'],
  'trainer': ['members', 'sessions', 'about'],
  'admin': ['reports', 'plans', 'trainers', 'classes', 'store', 'leads', 'expenses', 'notices', 'about'],
};

final Map<String, dynamic> _gxData = jsonDecode(_gxConfig) as Map<String, dynamic>;
_HxRow? _gxViewOf(String id) => (_gxData['views'] as Map)[id] as _HxRow?;

/// The member a staff screen is about.
_HxRow? _gxMember;

Widget? _gymLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  if (type != 'gxhome' && type != 'gxview') return null;
  final view = type == 'gxhome' ? 'home' : _s(p, 'view', 'workout');
  final look = _s(p, 'look', 'volt');
  final base = _gxLooks[look] ?? _gxLooks['volt']!;
  // The accent of the design, until the owner picks another colour.
  final color = _c(p, 'color') ?? (primary.toARGB32() == base.base.toARGB32() ? base.accent : primary);
  return _Gym(key: ValueKey('gx $view'), view: view, look: look, env: env, color: color, gym: _s(p, 'gym', 'IronPeak Gym'));
}

/// "a | b | c" per line.
List<List<String>> _gxLines(Object? text) => [
      for (final line in _str(text).split('\n'))
        if (line.split('|').first.trim().isNotEmpty) [for (final x in line.split('|')) x.trim(), '', ''],
    ];

int _gxLeft(Object? end) {
  final e = DateTime.tryParse(_str(end));
  if (e == null) return -1;
  final now = DateTime.now();
  return DateTime.utc(e.year, e.month, e.day).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
}

String _gxAgo(int days) => _hxDay(DateTime.now().subtract(Duration(days: days)));

class _Gym extends _Clinic {
  const _Gym({super.key, required super.view, required super.look, required super.env, required super.color, required this.gym});
  final String gym;
  @override
  State<_Clinic> createState() => _GymState();
}

class _GymState extends _ClinicState {
  String weekday = _gxWeek[DateTime.now().weekday - 1];
  final ticked = <String>{};
  Timer? timer;
  int rest = 0;
  bool editing = false, filled = false;

  String get gym => (widget as _Gym).gym;
  ({Color accent, Color base, Color surface, List<Color> hero, Color soft, Color card, Color ink, Color mut, Color line}) get tone => _gxLooks[widget.look] ?? _gxLooks['volt']!;
  @override
  ({List<Color> hero, Color soft, Color card, Color ink, Color mut, Color line}) get skin => (hero: tone.hero, soft: tone.soft, card: tone.card, ink: tone.ink, mut: tone.mut, line: tone.line);
  bool get lime => widget.look == 'volt' && color.toARGB32() == tone.accent.toARGB32();
  @override
  Color get onAccent => lime ? const Color(0xFF10130A) : (color.toARGB32() == tone.accent.toARGB32() ? _kindOf('gym', widget.look)?.c('on') : null) ?? Colors.white;
  @override
  Color get onHero => widget.look == 'volt' ? const Color(0xFF0D1205) : Colors.white;
  @override
  _HxRow get config => _gxViewOf(view) ?? const {};
  @override
  List<Widget> get listHead => [top('${config['title'] ?? ''}')];

  bool get staff => role != 'user';
  /// Who the screen is about: yourself, or the member a trainer or the owner opened.
  _HxRow? get who => staff ? _gxMember : me;
  bool get missing => staff && _gxMember == null;
  Map<String, dynamic> get about => staff && _gxMember != null ? {'member': _gxMember!['uid']} : {};

  @override
  List<String> get needs => switch (view) {
        'home' => ['checkin_list', 'notice_list', if (role == 'user' && _kindOf('gym', widget.look) != null) ...['plan_list', 'gymclass_list'], if (role == 'user') ...['workout_list', 'measure_list'] else 'member_list', if (role == 'admin') 'payment_list'],
        'pass' || 'attendance' => ['checkin_list'],
        'workout' => missing ? [] : ['workout_list'],
        'diet' => missing ? [] : ['diet_list'],
        'progress' => missing ? [] : ['measure_list'],
        'chat' => missing ? [] : ['msg_list'],
        'water' => ['water_list'],
        'member' => missing ? [] : ['measure_list', 'trainer_list'],
        'collect' => ['member_list', 'plan_list'],
        'dues' => ['member_list', 'payment_list'],
        'reports' => ['member_list', 'payment_list', 'checkin_list', 'expense_list'],
        'profile' => [],
        _ => config.isEmpty ? [] : [_str(config['api'])],
      };

  @override
  Future<List<_HxRow>> fetch(String name) async {
    if (!_gxFlows.contains(name)) return (await AppData.instance.page(name, {'limit': '200'})).items;
    final res = await AppData.instance.api(name, method: 'POST', body: about, quiet: true);
    return [for (final r in (res as Map)['items'] as List? ?? const []) (r as Map).cast<String, dynamic>()];
  }

  @override
  void press(_HxRow a, _HxRow row) {
    if (a['goto'] != null) {
      _gxMember = row;
      go('${a['goto']}');
    } else {
      super.press(a, row);
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  // ---- pieces ----

  Widget top(String title, [String to = 'home']) => Row(children: [
        SizedBox(width: 40, height: 40, child: card(Icon(Icons.chevron_left, color: skin.ink), onTap: () => go(to), pad: EdgeInsets.zero)),
        const SizedBox(width: 12),
        Expanded(child: text(title, size: 19, weight: FontWeight.w800)),
      ]);

  Widget choose() => col([empty('team', 'Choose a member first'), button('Open members', () => go('members'))]);

  Widget tick(bool on) => Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(color: on ? color : Colors.transparent, border: Border.all(color: on ? color : skin.line, width: 2), borderRadius: BorderRadius.circular(9)),
        child: on ? Icon(Icons.check, size: 16, color: onAccent) : null,
      );

  Widget entry(Widget lead, String title, String below, {Widget? end, VoidCallback? onTap}) => card(line(lead, title, below, end), onTap: onTap);

  Widget gauge(double share, String big, String small) => Center(
        child: SizedBox(
          width: 184,
          height: 184,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox(width: 172, height: 172, child: CircularProgressIndicator(value: share.clamp(0.0, 1.0), strokeWidth: 15, color: color, backgroundColor: skin.line, strokeCap: StrokeCap.round)),
            Column(mainAxisSize: MainAxisSize.min, children: [text(big, size: 34, weight: FontWeight.w800), sub(small)]),
          ]),
        ),
      );

  Widget bars(List<(String, num)> items) {
    final most = items.fold<num>(1, (m, w) => math.max(m, w.$2));
    return card(SizedBox(
      height: 112,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (final (label, v) in items)
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Container(height: 4 + v / most * 82, margin: const EdgeInsets.symmetric(horizontal: 4), decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), gradient: LinearGradient(colors: skin.hero, begin: Alignment.topCenter, end: Alignment.bottomCenter))),
              sub(label),
            ]),
          ),
      ]),
    ));
  }

  Widget white(String label, String to) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: FilledButton(onPressed: () => go(to), style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0D0F14), foregroundColor: Colors.white), child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5))),
      );

  /// Sends a flow, clears the boxes and reloads this screen.
  Future<String> send(String name, Map<String, dynamic> body) async {
    final res = await call(name, body);
    clear();
    editing = false;
    return _str(res['message']);
  }

  // ---- screens ----

  (Set<String>, int) visitDays() {
    final mine = {for (final r in rows('checkin_list')) if (r['member'] == me?['uid']) _str(r['day'])};
    var streak = 0;
    for (var i = mine.contains(_gxAgo(0)) ? 0 : 1; mine.contains(_gxAgo(i)); i++) {
      streak++;
    }
    return (mine, streak);
  }

  @override
  Widget home() {
    final members = rows('member_list'), payments = rows('payment_list'), visits = rows('checkin_list');
    final plan = rows('workout_list').where((r) => r['weekday'] == weekday).firstOrNull;
    final (mine, streak) = visitDays();
    final left = _gxLeft(me?['end']);
    final month = _gxAgo(0).substring(0, 7);
    final first = _str(me?['name']).split(' ').first;
    num income = 0;
    for (final r in payments.where((r) => r['status'] == 'Paid' && _str(r['day']).startsWith(month))) {
      income += _n(r['total']);
    }
    final people = members.where((m) => m['role'] == 'user');
    final tiles = ((_gxData['tiles'] as Map)[role] ?? (_gxData['tiles'] as Map)['user']) as List;
    final notice = rows('notice_list').firstOrNull;
    final weight = _str(rows('measure_list').where((m) => _n(m['weight']) > 0).firstOrNull?['weight']);
    final kind = role == 'user' ? _kindOf('gym', widget.look) : null;
    final classes = kind != null && ['yoga', 'zumba', 'martial'].contains(kind.id);
    return col([
      if (kind != null)
        _kindTop(kind, accent: color, name: first.isEmpty ? 'there' : first, onProfile: () => go('profile'), place: gym, listTitle: classes ? 'Classes' : 'Plans', onCta: () => go(classes ? 'classes' : 'plans'), note: plan == null ? null : (title: _str(plan['title']), sub: 'Today’s workout', onTap: () => go('workout')), rows: [for (final r in rows(classes ? 'gymclass_list' : 'plan_list')) (title: _str(r['title']), sub: classes ? '${r['time']} · ${r['days']}' : '${r['days']} days', price: classes ? '' : _hxMoney(r['price']), photo: '', onTap: () => go(classes ? 'classes' : 'plans'))])
      else
      Row(children: [
        face(me?['name'], 46),
        const SizedBox(width: 12),
        Expanded(child: col([sub(role == 'user' ? gym : '$gym · ${_gxRoles[role]}'), text('Hi, ${first.isEmpty ? 'there' : first}', size: 19, weight: FontWeight.w800)], gap: 0)),
        SizedBox(width: 40, height: 40, child: card(Icon(Icons.notifications_none, size: 20, color: skin.ink), onTap: () => go('notices'), pad: EdgeInsets.zero)),
      ]),
      if (role == 'user' && kind == null)
        hero(plan != null ? 'Today · $weekday' : 'Today', plan != null ? _str(plan['title']) : left >= 0 ? 'Rest day' : 'Join a plan to begin', [
          text(plan != null ? '${_gxLines(plan['items']).length} exercises' : left >= 0 ? 'Recover well' : 'Choose a plan and pay at the desk', size: 12.5, ink: onHero),
          white(plan != null ? '▶ Start workout' : left >= 0 ? 'See my week' : 'See plans', plan != null || left >= 0 ? 'workout' : 'plans'),
        ]),
      if (role == 'admin') hero('Collected this month', _hxMoney(income), [text('${visits.where((r) => r['day'] == _gxAgo(0)).length} came today', size: 12.5, ink: onHero), white('See reports', 'reports')]),
      if (role == 'trainer') hero('Your members', '${members.length} to coach', [text('Plans, diet and check-ins', size: 12.5, ink: onHero), white('Open members', 'members')]),
      if (role == 'user')
        grid([
          for (final (v, l) in [('$streak🔥', 'Day streak'), ('${mine.where((d) => d.startsWith(month)).length}', 'Visits'), (weight.isEmpty ? '–' : weight, 'Weight kg')]) card(col([text(v, size: 20, weight: FontWeight.w800), sub(l)], gap: 0), pad: const EdgeInsets.all(12)),
        ], 3, gap: 9),
      if (role == 'admin')
        stats([
          ('${members.where((m) => _gxLeft(m['end']) >= 0).length}', 'Active members'),
          ('${payments.where((r) => r['status'] == 'Requested').length}', 'Renewal requests'),
          ('${people.where((m) => _gxLeft(m['end']) >= 0 && _gxLeft(m['end']) <= 7).length}', 'Expiring soon'),
          ('${people.where((m) => _gxLeft(m['end']) < 0).length}', 'No running plan'),
        ]),
      grid([
        for (final id in tiles)
          () {
            final v = (_gxViewOf('$id') ?? (_gxData['screens'] as Map)['$id']) as Map?;
            return card(
              Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                icon(_str(v?['icon']), 40),
                const SizedBox(height: 6),
                Text(_str(v?['title']), maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: skin.ink, height: 1.2)),
              ]),
              onTap: () {
                _gxMember = null;
                go('$id');
              },
              pad: const EdgeInsets.all(3),
            );
          }(),
      ], 4, gap: 8, height: 98),
      if (role == 'user' && left >= 0) ...[
        head('Membership'),
        card(col([
          Row(children: [Expanded(child: col([text(_str(me?['planname']), size: 14, weight: FontWeight.w800), sub('Ends ${_hxNice(me?['end'])}')], gap: 0)), badge('$left days left', left <= 14 ? _hxAmber : _hxGreen)]),
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: LinearProgressIndicator(minHeight: 8, color: color, backgroundColor: skin.line, value: (1 - left / math.max(1, left - _gxLeft(me?['start']))).clamp(0.04, 1.0)),
          ),
        ])),
      ],
      if (notice != null) entry(icon('bell'), _str(notice['title']), _str(notice['text']), onTap: () => go('notices')),
    ]);
  }

  Widget workout() {
    final plan = rows('workout_list').where((r) => r['weekday'] == weekday).firstOrNull;
    final list = _gxLines(plan?['items']);
    final name = _str(_gxMember?['name']).split(' ').first;
    return col([
      top(staff && name.isNotEmpty ? 'Plan for $name' : 'Workout', staff ? 'member' : 'home'),
      if (missing)
        choose()
      else ...[
        chips([for (final d in _gxWeek) (d, d)], weekday, (v) {
          weekday = v;
          editing = false;
        }),
        if (plan != null) hero(weekday == _gxWeek[DateTime.now().weekday - 1] ? "Today's workout" : weekday, _str(plan['title']), [text('${list.length} exercises', size: 12.5, ink: onHero)]),
        if (ready && plan == null) empty('dumb', staff ? 'No workout for this day yet' : 'Rest day. Your trainer has not added a workout'),
        for (final x in list)
          () {
            final key = '$weekday ${x[0]}';
            final on = ticked.contains(key);
            return entry(icon('dumb'), x[0], [x[1], x[2]].where((v) => v.isNotEmpty).join(' · '), end: tick(on), onTap: () => setState(() => on ? ticked.remove(key) : ticked.add(key)));
          }(),
        if (list.isNotEmpty && !staff)
          if (rest > 0) ...[
            gauge(rest / 60, '0:${rest.toString().padLeft(2, '0')}', 'rest'),
            button('Skip rest', () => setState(() {
                  timer?.cancel();
                  rest = 0;
                }), ghost: true),
          ] else
            button('Start 60 second rest', () {
              timer?.cancel();
              setState(() => rest = 60);
              timer = Timer.periodic(const Duration(seconds: 1), (t) {
                if (!mounted || rest <= 1) t.cancel();
                if (mounted) setState(() => rest = math.max(0, rest - 1));
              });
            }),
        if (staff)
          if (editing)
            card(col([
              field('wtitle', 'Day name, like Chest and triceps', onChanged: (_) => setState(() {})),
              field('witems', 'One per line: Exercise | sets × reps | weight', lines: 6),
              chips([for (final x in const ['Squat', 'Deadlift', 'Bench press', 'Lat pulldown', 'Plank', 'Treadmill']) (x, '+ $x')], '-', (x) {
                final c = boxes.putIfAbsent('witems', TextEditingController.new);
                c.text = '${c.text}${c.text.isEmpty ? '' : '\n'}$x | 3 × 12 | ';
              }),
              button('Save and send', box('wtitle').isEmpty ? null : () => act(() => send('workout_save', {'member': _gxMember!['uid'], 'weekday': weekday, 'title': box('wtitle'), 'items': box('witems')}))),
            ], gap: 8))
          else
            button(plan != null ? 'Edit this day' : '+ Add workout', () => setState(() {
                  boxes.putIfAbsent('wtitle', TextEditingController.new).text = _str(plan?['title']);
                  boxes.putIfAbsent('witems', TextEditingController.new).text = _str(plan?['items']);
                  editing = true;
                })),
      ],
    ]);
  }

  Widget diet() {
    final saved = rows('diet_list').firstOrNull?['meals'];
    final list = _gxLines(saved);
    num kcal(Iterable<List<String>> l) => l.fold<num>(0, (t, m) => t + _n(m[2]));
    final had = list.where((m) => ticked.contains(m[0]));
    final name = _str(_gxMember?['name']).split(' ').first;
    return col([
      top(staff && name.isNotEmpty ? 'Diet for $name' : 'Diet plan', staff ? 'member' : 'home'),
      if (missing)
        choose()
      else ...[
        if (list.isNotEmpty) gauge(kcal(had) / math.max(1, kcal(list)), '${kcal(had).round()}', 'of ${kcal(list).round()} kcal'),
        if (ready && list.isEmpty) empty('food', 'The diet plan shows here'),
        for (final m in list)
          entry(icon('food'), m[0], m[2].isEmpty ? m[1] : '${m[1]}\n${m[2]} kcal', end: tick(ticked.contains(m[0])), onTap: () => setState(() => ticked.contains(m[0]) ? ticked.remove(m[0]) : ticked.add(m[0]))),
        if (staff)
          if (editing)
            card(col([
              field('meals', 'One per line: Meal | food | calories', lines: 6),
              button('Save diet plan', () => act(() => send('diet_save', {'member': _gxMember!['uid'], 'meals': box('meals')}))),
            ], gap: 8))
          else
            button(list.isEmpty ? '+ Add diet' : 'Edit diet', () => setState(() {
                  final start = _str(saved);
                  boxes.putIfAbsent('meals', TextEditingController.new).text = start.isEmpty ? 'Breakfast |  | \nLunch |  | \nDinner |  | ' : start;
                  editing = true;
                })),
      ],
    ]);
  }

  Widget progress() {
    final all = rows('measure_list');
    List<double> series(String k) {
      final list = [for (final r in all.reversed) _n(r[k]).toDouble()].where((v) => v > 0).toList();
      return list.length > 8 ? list.sublist(list.length - 8) : list;
    }

    return col([
      top('Progress', staff ? 'member' : 'home'),
      if (missing)
        choose()
      else ...[
        for (final (k, label, unit, ink) in [('weight', 'Weight', 'kg', color), ('waist', 'Waist', 'inch', const Color(0xFFE08A00)), ('arms', 'Arms', 'inch', const Color(0xFF25C585)), ('chest', 'Chest', 'inch', const Color(0xFF3AA0FF))])
          if (series(k).isNotEmpty)
            card(col([
              sub(label),
              text('${series(k).last} $unit', size: 25, weight: FontWeight.w800),
              SizedBox(height: 88, child: CustomPaint(painter: _HxLine(series(k), ink, skin.card))),
            ], gap: 3)),
        if (ready && all.isEmpty) empty('chart', 'Add the first measurement'),
        if (editing)
          card(col([
            field('weight', 'Weight (kg)', number: true),
            field('chest', 'Chest (inch)', number: true),
            field('waist', 'Waist (inch)', number: true),
            field('arms', 'Arms (inch)', number: true),
            button('Save', () => act(() => send('measure_add', {...about, 'weight': box('weight'), 'chest': box('chest'), 'waist': box('waist'), 'arms': box('arms')}))),
          ], gap: 8))
        else
          button('+ Add measurement', () => setState(() {
                clear();
                editing = true;
              })),
      ],
    ]);
  }

  Widget pass() {
    final left = _gxLeft(me?['end']);
    final inToday = rows('checkin_list').any((r) => r['member'] == me?['uid'] && r['day'] == _gxAgo(0));
    return col([
      top('My gym pass'),
      hero(left >= 0 ? '${me?['planname']} member' : 'No running plan', _str(me?['name']), [
        Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: face(me?['name'], 110)),
        text(left >= 0 ? 'Valid till ${_hxNice(me?['end'])} · $left days left' : 'Choose a plan to start', size: 13, weight: FontWeight.w700, ink: onHero),
      ], true),
      if (left >= 0)
        button(inToday ? 'Checked in today ✓' : 'Check in now', inToday ? null : () => act(() => send('check_in', {})), height: 54)
      else
        button('See plans', () => go('plans'), height: 54),
      button('My attendance', () => go('attendance'), ghost: true),
    ]);
  }

  Widget attendance() {
    final now = DateTime.now();
    final visits = rows('checkin_list');
    if (staff) {
      final inside = visits.where((r) => r['day'] == _gxAgo(0)).toList();
      return col([
        top('Attendance'),
        hero('Came today', '${inside.length} members'),
        if (role == 'admin')
          for (final r in inside) entry(face(r['name'], 44), _str(r['name']), 'Checked in today')
        else
          empty('team', 'Open a member to check them in'),
        button('Check in a member', () => go('members')),
      ]);
    }
    final (mine, streak) = visitDays();
    final month = _gxAgo(0).substring(0, 7);
    const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    return col([
      top('Attendance'),
      stats([('${mine.where((d) => d.startsWith(month)).length}', 'Visits this month'), ('$streak 🔥', 'Day streak')]),
      card(col([
        text('${months[now.month - 1]} ${now.year}', size: 13, weight: FontWeight.w800),
        grid([
          for (var i = 1; i <= DateTime(now.year, now.month + 1, 0).day; i++)
            () {
              final on = mine.contains('$month-${i.toString().padLeft(2, '0')}');
              return Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(color: on ? color : skin.line, borderRadius: BorderRadius.circular(10)),
                child: Text('$i', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: on ? onAccent : skin.mut)),
              );
            }(),
        ], 7, gap: 6, height: 34),
      ])),
    ]);
  }

  Widget water() {
    final list = rows('water_list');
    num on(int ago) => _n(list.where((r) => r['day'] == _gxAgo(ago)).firstOrNull?['ml']);
    return col([
      top('Water'),
      gauge(on(0) / 4000, '${(on(0) / 1000).toStringAsFixed(1)}L', 'of 4 litres'),
      grid([for (final ml in const [200, 500, 1000]) button(ml < 1000 ? '+${ml}ml' : '+1L', () => act(() => send('water_add', {'ml': ml})), ghost: ml != 500, height: 48)], 3, gap: 9),
      head('This week'),
      bars([for (var i = 6; i >= 0; i--) (_gxWeek[DateTime.now().subtract(Duration(days: i)).weekday - 1][0], on(i))]),
    ]);
  }

  Widget chat() {
    final list = rows('msg_list').reversed.toList();
    return col([
      top(staff && _gxMember != null ? _str(_gxMember!['name']) : 'Ask your coach', staff ? 'member' : 'home'),
      if (missing)
        choose()
      else ...[
        if (ready && list.isEmpty) empty('chat', 'Say hello. Your messages show here'),
        for (final m in list)
          () {
            final mine = m['sender'] == me?['uid'];
            return Align(
              alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 270),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(color: mine ? color : skin.card, borderRadius: BorderRadius.circular(18), border: mine ? null : Border.all(color: skin.line)),
                child: Text(mine ? _str(m['text']) : '${m['name']}\n${m['text']}', style: TextStyle(fontSize: 13, color: mine ? onAccent : skin.ink)),
              ),
            );
          }(),
        Row(children: [
          Expanded(child: field('chat', 'Type a message')),
          const SizedBox(width: 8),
          button('Send', () {
            if (box('chat').isNotEmpty) act(() => send('msg_send', {...about, 'text': box('chat')}).then((_) => ''));
          }),
        ]),
      ],
    ]);
  }

  Widget member() {
    final m = _gxMember;
    if (m == null) return col([top('Member', 'members'), choose()]);
    final left = _gxLeft(m['end']);
    final weights = [for (final r in rows('measure_list').reversed) _n(r['weight']).toDouble()].where((v) => v > 0).toList();
    return col([
      top('Member', 'members'),
      hero(left >= 0 ? '${m['planname']} · $left days left' : 'No running plan', _str(m['name']), [
        Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: face(m['name'], 80)),
        text([_str(m['goal']), _str(m['phone']).isEmpty ? _str(m['email']) : _str(m['phone'])].where((x) => x.isNotEmpty).join(' · '), size: 12, ink: onHero),
      ], true),
      if (weights.length > 1) card(col([sub('Weight trend'), SizedBox(height: 88, child: CustomPaint(painter: _HxLine(weights, color, skin.card)))], gap: 4)),
      button('Check in today', () => act(() => send('check_in', about)), height: 50),
      for (final (to, label, name) in const [('workout', 'Workout plan', 'dumb'), ('diet', 'Diet plan', 'food'), ('progress', 'Measurements', 'chart'), ('chat', 'Message', 'chat')])
        entry(icon(name, 38), label, '', end: text('›', size: 18, ink: color), onTap: () => go(to)),
      if (role == 'admin') ...[
        button('Collect fee', () => go('collect'), ghost: true),
        dropdown('trainer', _str(m['trainername']).isEmpty ? 'Choose a trainer' : 'Trainer: ${m['trainername']}', [for (final t in rows('trainer_list')) (_str(t['name']), _str(t['name']))], () {
          final picked = chosen['trainer'] ?? '';
          act(() => send('assign', {'member': m['uid'], 'trainer': picked}));
        }),
      ],
    ]);
  }

  Widget collect() {
    final members = rows('member_list'), plans = rows('plan_list');
    chosen.putIfAbsent('member', () => _str(_gxMember?['uid']));
    final plan = plans.where((x) => x['title'] == chosen['plan']).firstOrNull;
    final ok = plan != null && (chosen['member'] ?? '').isNotEmpty;
    return col([
      top('Collect fee'),
      dropdown('member', 'Choose a member', [for (final m in members) (_str(m['uid']), _str(m['name']))]),
      head('Plan'),
      for (final x in plans)
        card(
          Row(children: [Expanded(child: text(_str(x['title']), weight: FontWeight.w800)), text(_hxMoney(x['price']), weight: FontWeight.w800)]),
          onTap: () => setState(() => chosen['plan'] = _str(x['title'])),
          edge: chosen['plan'] == x['title'] ? color : null,
        ),
      field('discount', 'Discount (₹)', number: true, onChanged: (_) => setState(() {})),
      chips(const [('Cash', 'Cash'), ('UPI at counter', 'UPI'), ('Card at counter', 'Card')], chosen['pay'] ?? 'Cash', (v) => chosen['pay'] = v),
      if (plan != null) card(col([sub('To collect', align: TextAlign.center), text(_hxMoney(math.max(0, _n(plan['price']) - _n(box('discount')))), size: 34, weight: FontWeight.w800, align: TextAlign.center)], gap: 0)),
      button(
        'Mark as paid',
        !ok
            ? null
            : () => act(() async {
                  final said = await send('collect', {'member': chosen['member'], 'plan': chosen['plan'], 'discount': box('discount'), 'pay': chosen['pay'] ?? 'Cash'});
                  go('payments');
                  return said;
                }),
        height: 52,
      ),
    ]);
  }

  Widget dues() {
    final asked = rows('payment_list').where((r) => r['status'] == 'Requested').toList();
    final ending = rows('member_list').where((m) => m['role'] == 'user' && _gxLeft(m['end']) <= 7).toList()..sort((a, b) => _gxLeft(a['end']).compareTo(_gxLeft(b['end'])));
    return col([
      top('Fees due'),
      hero('Waiting to be collected', _hxMoney(asked.fold<num>(0, (t, r) => t + _n(r['total']))), [text('${asked.length} renewal requests', size: 12.5, ink: onHero)]),
      for (final r in asked) entry(face(r['name'], 44), _str(r['name']), '${r['planname']} · ${_hxMoney(r['total'])}', end: badge('Requested', _hxAmber), onTap: () => go('payments')),
      head('Plan ended or ending'),
      if (ready && ending.isEmpty) empty('card', 'Every plan is running'),
      for (final m in ending)
        entry(face(m['name'], 44), _str(m['name']), _gxLeft(m['end']) < 0 ? 'No running plan' : 'Ends ${_hxNice(m['end'])}', end: badge('Collect', _gxLeft(m['end']) < 0 ? _hxRed : _hxAmber), onTap: () {
          _gxMember = m;
          go('collect');
        }),
    ]);
  }

  @override
  Widget reports() {
    final members = rows('member_list'), visits = rows('checkin_list');
    final paid = rows('payment_list').where((r) => r['status'] == 'Paid').toList();
    final now = DateTime.now();
    final month = _gxAgo(0).substring(0, 7);
    num sum(Iterable<_HxRow> l, String k) => l.fold<num>(0, (t, r) => t + _n(r[k]));
    final income = sum(paid.where((r) => _str(r['day']).startsWith(month)), 'total');
    final cost = sum(rows('expense_list').where((r) => _str(r['day']).startsWith(month)), 'amount');
    const short = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return col([
      top('Reports'),
      hero('Collected this month', _hxMoney(income), [text(income >= cost ? '${_hxMoney(income - cost)} after expenses' : '${_hxMoney(cost - income)} short of expenses', size: 12.5, ink: onHero)]),
      stats([
        ('${members.where((m) => _gxLeft(m['end']) >= 0).length}', 'Active members'),
        ('${visits.where((r) => r['day'] == _gxAgo(0)).length}', 'Came today'),
        ('${members.where((m) => m['role'] == 'user' && _gxLeft(m['end']) < 0).length}', 'No running plan'),
        (_hxMoney(cost), 'Expenses'),
      ]),
      head('Income, last 6 months'),
      bars([
        for (var i = 5; i >= 0; i--)
          () {
            final d = DateTime(now.year, now.month - i, 1);
            return (short[d.month - 1], sum(paid.where((r) => _str(r['day']).startsWith(_hxDay(d).substring(0, 7))), 'total'));
          }(),
      ]),
      head('Visits, last 7 days'),
      bars([for (var i = 6; i >= 0; i--) (_gxWeek[now.subtract(Duration(days: i)).weekday - 1][0], visits.where((r) => r['day'] == _gxAgo(i)).length)]),
    ]);
  }

  @override
  Widget profile() {
    const keys = [('name', 'Name'), ('phone', 'Mobile'), ('goal', 'Goal'), ('height', 'Height (cm)')];
    if (!filled && me != null) {
      for (final (k, _) in keys) {
        boxes.putIfAbsent(k, TextEditingController.new).text = _str(me?[k]);
      }
      filled = true;
    }
    return col([
      hero(_gxRoles[role] ?? '', _str(me?['name']).isEmpty ? 'My profile' : _str(me?['name']), [text(_str(me?['email']), size: 12, ink: onHero)], true),
      for (final id in _gxLinks[role] ?? _gxLinks['user']!)
        () {
          final v = (_gxViewOf(id) ?? (_gxData['screens'] as Map)[id]) as Map?;
          return entry(icon(_str(v?['icon']), 38), _str(v?['title']), '', end: text('›', size: 18, ink: color), onTap: () => go(id));
        }(),
      head('My details'),
      for (final (k, label) in keys) field(k, label, number: k == 'phone' || k == 'height'),
      button('Save', () => act(() async => _str((await call('me_save', {for (final (k, _) in keys) k: box(k)}))['message']))),
      button('Log out', () async {
        _gxMember = null;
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
  }

  @override
  Widget build(BuildContext context) => switch (view) {
        'home' => home(),
        'pass' => pass(),
        'workout' => workout(),
        'diet' => diet(),
        'progress' => progress(),
        'attendance' => attendance(),
        'water' => water(),
        'chat' => chat(),
        'member' => member(),
        'collect' => collect(),
        'dues' => dues(),
        'reports' => reports(),
        'profile' => profile(),
        _ => config.isEmpty ? const SizedBox.shrink() : list(),
      };
}
