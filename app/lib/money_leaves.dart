// The money manager components: data-bound blocks for the fixed money backend. Mirrors web/src/MoneyLeaves.jsx.
part of 'leaves.dart';

const _mnGreen = Color(0xFF15803D);
const _mnRed = Color(0xFFDC2626);
const _mnMuted = Color(0xFF64748B);
const _mnLine = Color(0xFFE8EDF3);
const _mnSoft = Color(0xFFEEF2F7);
const _mnInk = Color(0xFF0F172A);

const _mnSpend = [('Food', '🍛'), ('Grocery', '🛒'), ('Travel', '🚌'), ('Rent', '🏠'), ('Bills', '💡'), ('Shopping', '🛍'), ('Health', '💊'), ('Study', '📚'), ('Fun', '🎬'), ('Other', '📦')];
const _mnEarn = [('Salary', '💼'), ('Business', '🏪'), ('Gift', '🎁'), ('Interest', '🏦'), ('Other', '📦')];
const _mnHues = [Color(0xFF4F46E5), Color(0xFFDB2777), Color(0xFFEA580C), Color(0xFF0F766E), Color(0xFFCA8A04), Color(0xFF7C3AED), Color(0xFF0284C7), Color(0xFF65A30D), Color(0xFFBE123C), Color(0xFF64748B)];
const _mnParts = {'mnbalance', 'mnquick', 'mntxns', 'mnadd', 'mnaccounts', 'mnbudgets', 'mngoals', 'mnbills', 'mndebts', 'mnreport', 'mnaccount', 'mnnotices', 'mnsupport'};
const _mnMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

Widget? _moneyLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  if (!_mnParts.contains(type)) return null;
  return _Money(key: ValueKey('$type ${p['source']} ${p['kind']} ${p['admin']} ${p['compact']}'), type: type, p: p, env: env, color: _c(p, 'color') ?? primary);
}

typedef _MnRows = List<Map<String, dynamic>>;

String _mnMoney(Object? v) {
  final n = _n(v).round();
  // Indian grouping: the last three digits, then pairs.
  var s = n.abs().toString();
  if (s.length > 3) {
    var head = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (head.length > 2) {
      parts.insert(0, head.substring(head.length - 2));
      head = head.substring(0, head.length - 2);
    }
    parts.insert(0, head);
    s = '${parts.join(',')},${s.substring(s.length - 3)}';
  }
  return '${n < 0 ? '−' : ''}₹$s';
}

String _mnIso(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String _mnMonth([DateTime? d]) => _mnIso(d ?? DateTime.now()).substring(0, 7);
String _mnDay(Object? v) {
  final at = DateTime.tryParse(_str(v));
  return at == null ? '' : '${at.day} ${_mnMonths[at.month - 1]}';
}

String _mnIcon(String name) => [..._mnSpend, ..._mnEarn].where((c) => c.$1 == name).map((c) => c.$2).firstOrNull ?? '💰';
Color _mnHue(String name) {
  final i = _mnSpend.indexWhere((c) => c.$1 == name);
  return _mnHues[(i < 0 ? 0 : i) % _mnHues.length];
}

class _Money extends StatefulWidget {
  const _Money({super.key, required this.type, required this.p, required this.env, required this.color});
  final String type;
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_Money> createState() => _MoneyState();
}

class _MoneyState extends State<_Money> {
  final data = <String, _MnRows>{}; // list API -> rows
  final inputs = <String, TextEditingController>{};
  bool busy = false, ready = false, loading = false, again = false, hide = false, sure = false, form = false;
  int seen = -1;
  String kind = '', category = '', account = '', toAccount = '', date = '', filter = '', search = '', openId = '', side = 'given', accountKind = 'Cash';

  String get type => widget.type;
  Color get color => widget.color;
  String get look => _s(widget.p, 'look', 'vault'); // vault, passbook, rings or blocks
  bool get compact => _b(widget.p, 'compact', false);
  bool get admin => _b(widget.p, 'admin', false);
  int get most => _n(widget.p['max']) > 0 ? _n(widget.p['max']).toInt() : 100;

  @override
  void initState() {
    super.initState();
    kind = _s(widget.p, 'kind', 'out');
    date = _mnIso(DateTime.now());
    AppData.instance.addListener(_load);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    AppData.instance.removeListener(_load);
    for (final c in inputs.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController input(String key) => inputs.putIfAbsent(key, TextEditingController.new);
  String typed(String key) => inputs[key]?.text.trim() ?? '';
  double number(String key) => double.tryParse(typed(key)) ?? 0;
  _MnRows rows(String name) => data[name] ?? const [];

  List<String> get _needs => switch (type) {
        'mnbalance' || 'mntxns' => ['account_mine', 'txn_mine', if (_b(widget.p, 'header', false)) ...['debt_mine', 'goal_mine']],
        'mnadd' => ['account_mine'],
        'mnaccounts' => ['account_mine', 'txn_mine'],
        'mnbudgets' => ['budget_mine', 'txn_mine'],
        'mngoals' => ['goal_mine'],
        'mnbills' => ['bill_mine', 'account_mine'],
        'mndebts' => ['debt_mine'],
        'mnreport' => ['txn_mine'],
        'mnaccount' => ['profile_mine'],
        'mnnotices' => ['notice_list'],
        'mnsupport' => [admin ? 'ticket_all' : 'ticket_mine'],
        _ => const [],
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
      await Future.wait(_needs.map((name) async {
        try {
          data[name] = (await app.page(name, {'limit': '500'})).items;
        } on DataError catch (_) {
          data[name] ??= [];
        }
      }));
    } finally {
      loading = false;
    }
    if (!mounted) return;
    setState(() => ready = true);
    if (again) _load();
  }

  // ---- sums ----

  _MnRows get txns => [...rows('txn_mine')]..sort((a, b) => _str(b['day']).compareTo(_str(a['day'])));

  List<Map<String, dynamic>> get accounts => [
        for (final a in rows('account_mine'))
          {
            ...a,
            'now': rows('txn_mine').fold<double>(_n(a['opening']).toDouble(), (sum, t) {
              if (t['account'] == a['id']) return sum + (t['kind'] == 'in' ? _n(t['amount']) : -_n(t['amount']));
              if (t['to_account'] == a['id'] && t['kind'] == 'move') return sum + _n(t['amount']);
              return sum;
            }),
          }
      ];

  double monthSum(String k, [String? month]) => rows('txn_mine')
      .where((t) => t['kind'] == k && _str(t['day']).startsWith(month ?? _mnMonth()))
      .fold<double>(0, (sum, t) => sum + _n(t['amount']));

  Map<String, double> get byCategory {
    final out = <String, double>{};
    for (final t in rows('txn_mine')) {
      if (t['kind'] != 'out' || !_str(t['day']).startsWith(_mnMonth())) continue;
      final key = _str(t['category']).isEmpty ? 'Other' : _str(t['category']);
      out[key] = (out[key] ?? 0) + _n(t['amount']);
    }
    return out;
  }

  // ---- actions ----

  void go(String screen) => widget.env.onAction({'type': 'screen', 'screen': screen});

  void say(String text, [bool bad = false]) {
    if (!mounted || text.isEmpty) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(text), backgroundColor: bad ? _mnRed : null));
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

  Future<String> send(String name, Map<String, dynamic> body, {String method = 'POST', String? id}) async {
    final res = await AppData.instance.api(name, method: method, body: body, id: id);
    return res is Map ? _str(res['message']) : '';
  }

  void remove(String table, Object? id) => act(() async {
        await send('${table}_remove', {}, method: 'DELETE', id: _str(id));
        return 'Removed';
      });

  // ---- small pieces ----

  double get radius => switch (look) { 'passbook' => 10, 'rings' => 26, 'blocks' => 18, _ => 22 };

  Widget card(Widget child, {EdgeInsets pad = const EdgeInsets.all(14), VoidCallback? onTap, Color? fill, Color? edge}) {
    final r = BorderRadius.circular(radius);
    final side = edge != null
        ? BorderSide(color: edge, width: 2.5)
        : switch (look) {
            'passbook' => const BorderSide(color: _mnLine),
            'blocks' => const BorderSide(color: _mnInk, width: 2.5),
            _ => BorderSide.none,
          };
    return Container(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: [
          if (look == 'blocks')
            const BoxShadow(color: _mnInk, offset: Offset(4, 4))
          else if (look == 'rings')
            BoxShadow(color: color.withValues(alpha: 0.12), blurRadius: 24, offset: const Offset(0, 8))
          else if (look == 'vault')
            const BoxShadow(color: Color(0x140F172A), blurRadius: 20, offset: Offset(0, 7)),
        ],
      ),
      child: Material(
        color: fill ?? Colors.white,
        shape: RoundedRectangleBorder(borderRadius: r, side: side),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: pad, child: child)),
      ),
    );
  }

  Widget col(List<Widget> children, {double gap = 10, CrossAxisAlignment cross = CrossAxisAlignment.stretch}) => Column(
        crossAxisAlignment: cross,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: gap), children[i]],
        ],
      );

  Widget text(String v, {double size = 13.5, FontWeight weight = FontWeight.w500, Color ink = _mnInk, TextAlign? align}) =>
      Text(v, textAlign: align, style: TextStyle(fontSize: size, fontWeight: weight, color: ink));
  Widget muted(String v, [double size = 11.5]) => text(v, size: size, ink: _mnMuted);
  Widget bold(String v, [double size = 14, Color ink = _mnInk]) => text(v, size: size, weight: FontWeight.w800, ink: ink);

  Widget button(String label, VoidCallback onTap, {bool outline = false, Color? ink, bool off = false}) {
    final tint = ink ?? color;
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    final child = Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13));
    const size = Size(0, 46);
    return outline
        ? OutlinedButton(onPressed: busy || off ? null : onTap, style: OutlinedButton.styleFrom(foregroundColor: tint, side: BorderSide(color: tint, width: 1.5), shape: shape, minimumSize: size), child: child)
        : FilledButton(onPressed: busy || off ? null : onTap, style: FilledButton.styleFrom(backgroundColor: tint, foregroundColor: Colors.white, shape: shape, minimumSize: size), child: child);
  }

  Widget box(String key, String hint, {TextInputType? keyboard, int lines = 1}) => TextField(
        controller: input(key),
        keyboardType: keyboard,
        maxLines: lines,
        onChanged: (_) => setState(() {}),
        style: const TextStyle(fontSize: 13.5, color: _mnInk),
        decoration: InputDecoration(
          hintText: hint,
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.all(14),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _mnLine)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: color, width: 1.5)),
        ),
      );

  Widget chip(String label, bool active, VoidCallback onTap) => ChoiceChip(
        label: Text(label),
        selected: active,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        selectedColor: color,
        backgroundColor: Colors.white,
        labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? Colors.white : _mnInk),
        shape: StadiumBorder(side: BorderSide(color: active ? color : _mnLine)),
      );

  Widget strip(List<Widget> children) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [for (final c in children) Padding(padding: const EdgeInsets.only(right: 8), child: c)]),
      );

  Widget head(String label, {String more = '', VoidCallback? onMore}) => Row(children: [
        Expanded(child: bold(label, 16)),
        if (more.isNotEmpty) InkWell(onTap: onMore, child: Padding(padding: const EdgeInsets.all(4), child: bold('$more ›', 12, color))),
      ]);

  Widget empty(String icon, String label) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 22),
        child: col([text(icon, size: 32, align: TextAlign.center), text(label, size: 13, ink: _mnMuted, align: TextAlign.center)], gap: 6),
      );

  Widget meter(double value, double max, Color tint) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(value: max > 0 ? (value / max).clamp(0, 1).toDouble() : 0, minHeight: 9, backgroundColor: _mnSoft, color: value > max ? _mnRed : tint),
      );

  Widget square(String icon, {double size = 40, Color? tint, bool round = false}) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: (tint ?? color).withValues(alpha: 0.11), borderRadius: BorderRadius.circular(round ? size : size / 3)),
        child: Text(icon, style: TextStyle(fontSize: size / 2.2)),
      );

  Widget pair(List<Widget> cells) => col([
        for (var i = 0; i < cells.length; i += 2)
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: cells[i]),
              const SizedBox(width: 10),
              Expanded(child: i + 1 < cells.length ? cells[i + 1] : const SizedBox()),
            ]),
          ),
      ]);

  Widget bin(String table, Object? id) => IconButton(onPressed: () => remove(table, id), icon: const Icon(Icons.delete_outline, size: 20, color: _mnMuted), tooltip: 'Remove', visualDensity: VisualDensity.compact);

  Widget donut(List<MapEntry<String, double>> parts, double total, double size, String label) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _MnDonut([for (final e in parts) (_mnHue(e.key), total > 0 ? e.value / total : 0.0)]),
          child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [bold(_mnMoney(total), size / 9), muted(label, 10.5)])),
        ),
      );

  // ---- the parts ----

  @override
  Widget build(BuildContext context) {
    final app = AppData.instance;
    if (app.hasBackend && app.loggedIn && !ready && _needs.isNotEmpty) {
      return Padding(padding: const EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: color)));
    }
    return switch (type) {
      'mnbalance' => balance(),
      'mnquick' => quick(),
      'mntxns' => entries(),
      'mnadd' => addForm(),
      'mnaccounts' => accountList(),
      'mnbudgets' => budgets(),
      'mngoals' => goals(),
      'mnbills' => bills(),
      'mndebts' => debts(),
      'mnreport' => report(),
      'mnaccount' => accountPage(),
      'mnnotices' => notices(),
      'mnsupport' => support(),
      _ => const SizedBox(),
    };
  }

  /// The header of a kind of money app, with this person's own figures.
  Widget kindBalance(_Kind kind) {
    final total = accounts.fold<double>(0, (sum, a) => sum + _n(a['now']));
    final month = monthSum('out');
    final debts = rows('debt_mine');
    num left(Map<String, dynamic> d) => _n(d['amount']) - _n(d['paid']);
    num owed(String side) => debts.where((d) => d['side'] == side).fold<num>(0, (sum, d) => sum + left(d));
    final spent = (title: '${_mnMoney(month)} spent this month', sub: 'Tap for the report', onTap: () => go('reports'));
    var note = spent;
    var look = kind;
    var list = <_KindRow>[];
    var to = 'add';
    switch (kind.id) {
      case 'family':
        note = (title: spent.title, sub: '${_mnMoney(total)} in your accounts', onTap: () => go('reports'));
      case 'student':
        look = _Kind({...kind.map, 'stat': _mnMoney(total), 'statLabel': 'left in your accounts'});
        list = [for (final t in txns.where((t) => t['kind'] == 'out').take(4)) (title: _str(t['note']).isEmpty ? _str(t['category']) : _str(t['note']), sub: _str(t['category']), price: _mnMoney(t['amount']), photo: '', onTap: () => go('history'))];
      case 'khata':
        note = (title: '${_mnMoney(owed('given'))} to collect', sub: '${_mnMoney(owed('taken'))} to pay', onTap: () => go('udhaar'));
        list = [for (final d in debts.where((d) => d['side'] == 'given').take(4)) (title: _str(d['person']), sub: 'To collect', price: _mnMoney(left(d)), photo: '', onTap: () => go('udhaar'))];
        to = 'udhaar';
      case 'trip':
        list = [for (final g in rows('goal_mine').take(4)) (title: _str(g['name']), sub: 'Saved', price: '${_mnMoney(g['saved'])} of ${_mnMoney(g['target'])}', photo: '', onTap: () => go('goals'))];
    }
    return _kindTop(look, bare: true, accent: color, name: '', place: '', onCta: () => go(to), onProfile: () {}, note: note, rows: list);
  }

  Widget balance() {
    final kind = _b(widget.p, 'header', false) ? _kindOf('money', _s(widget.p, 'made', '')) : null;
    if (kind != null) return kindBalance(kind);
    final total = accounts.fold<double>(0, (sum, a) => sum + _n(a['now']));
    final earned = monthSum('in'), spent = monthSum('out');
    String show(num n) => hide ? '₹ ••••' : _mnMoney(n);
    Widget eye(Color ink) => IconButton(onPressed: () => setState(() => hide = !hide), icon: Icon(hide ? Icons.visibility_off : Icons.visibility, size: 19, color: ink), tooltip: 'Show or hide amounts', visualDensity: VisualDensity.compact);
    Widget flow(String label, num n, Color ink, Color soft) => Expanded(child: col([text(label, size: 11, ink: soft), bold(show(n), 16, ink)], gap: 2, cross: CrossAxisAlignment.start));

    if (look == 'passbook') {
      return card(col([
        Container(height: 5, color: color),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
          child: col([
            Row(children: [Expanded(child: text('CLOSING BALANCE', size: 11, weight: FontWeight.w800, ink: _mnMuted)), eye(_mnMuted)]),
            Text(show(total), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, fontFamily: 'serif', color: _mnInk)),
            const Divider(height: 1, color: _mnLine),
            Row(children: [flow('↓ Credit this month', earned, _mnGreen, _mnMuted), flow('↑ Debit this month', spent, _mnRed, _mnMuted)]),
          ], gap: 8),
        ),
      ], gap: 0), pad: EdgeInsets.zero);
    }
    if (look == 'blocks') {
      Widget tile(Color fill, String label, num n, double size) => card(col([bold(label.toUpperCase(), 11), bold(show(n), size)], gap: 3, cross: CrossAxisAlignment.start), fill: fill);
      return col([
        InkWell(onTap: () => setState(() => hide = !hide), child: tile(Color.alphaBlend(color.withValues(alpha: 0.2), Colors.white), 'You have', total, 32)),
        pair([tile(const Color(0xFFBBF7D0), 'Came in', earned, 21), tile(const Color(0xFFFECACA), 'Went out', spent, 21)]),
      ]);
    }
    if (look == 'rings') {
      final left = earned - spent;
      return col([
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [muted('Total balance', 12), eye(_mnMuted)]),
        Text(show(total), textAlign: TextAlign.center, style: TextStyle(fontSize: 38, fontWeight: FontWeight.w900, color: color)),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: left >= 0 ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(99)),
            child: bold(left >= 0 ? 'You saved ${show(left)} this month' : 'Over by ${show(-left)} this month', 12, left >= 0 ? _mnGreen : _mnRed),
          ),
        ),
      ], gap: 4);
    }
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(colors: [color, _mnInk], begin: Alignment.topLeft, end: Alignment.bottomRight),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.33), blurRadius: 30, offset: const Offset(0, 14))],
      ),
      child: col([
        Row(children: [Expanded(child: text('Total balance', size: 12, ink: Colors.white70)), eye(Colors.white)]),
        Text(show(total), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white)),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(16)),
          child: Row(children: [flow('↓ Income', earned, Colors.white, Colors.white70), flow('↑ Spent', spent, Colors.white, Colors.white70)]),
        ),
      ], gap: 8),
    );
  }

  Widget quick() {
    const all = [('add', '➖', 'Spent'), ('income', '➕', 'Income'), ('transfer', '🔁', 'Transfer'), ('udhaar', '🤝', 'Udhaar'), ('budgets', '🎯', 'Budget'), ('goals', '🐷', 'Goals'), ('bills', '🧾', 'Bills'), ('reports', '📊', 'Reports')];
    if (look == 'passbook') return strip([for (final a in all) chip('${a.$2} ${a.$3}', false, () => go(a.$1))]);
    final list = look == 'blocks' ? all.take(4).toList() : all;
    Widget tile((String, String, String) a) {
      final inner = col([
        Center(child: look == 'blocks' ? Text(a.$2, style: const TextStyle(fontSize: 19)) : square(a.$2, size: 46, round: look == 'rings')),
        text(a.$3, size: 11, weight: FontWeight.w700, align: TextAlign.center),
      ], gap: 5);
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: look == 'blocks' ? card(inner, pad: const EdgeInsets.symmetric(vertical: 10), onTap: () => go(a.$1)) : InkWell(onTap: () => go(a.$1), child: inner),
        ),
      );
    }

    return col([
      for (var i = 0; i < list.length; i += 4) Row(children: [for (final a in list.skip(i).take(4)) tile(a)]),
    ]);
  }

  Widget entries() {
    final all = _s(widget.p, 'source', 'recent') == 'all';
    final title = _s(widget.p, 'title');
    final names = {for (final a in rows('account_mine')) a['id']: _str(a['name'])};
    final q = search.toLowerCase();
    final list = txns.where((t) => (filter.isEmpty || t['kind'] == filter) && '${_str(t['note'])} ${_str(t['category'])}'.toLowerCase().contains(q)).take(most).toList();

    Widget line(Map<String, dynamic> t) {
      final k = _str(t['kind']);
      final note = _str(t['note']).isNotEmpty ? _str(t['note']) : (_str(t['category']).isNotEmpty ? _str(t['category']) : 'Transfer');
      final under = k == 'move' ? '${names[t['account']] ?? ''} → ${names[t['to_account']] ?? ''}' : '${_str(t['category']).isEmpty ? 'Other' : _str(t['category'])} · ${names[t['account']] ?? ''}';
      return col([
        InkWell(
          onTap: () => setState(() => openId = openId == t['id'] ? '' : _str(t['id'])),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              if (look == 'passbook') SizedBox(width: 46, child: muted(_mnDay(t['day']), 11)) else square(_mnIcon(_str(t['category'])), tint: _mnHue(_str(t['category'])), round: look == 'rings'),
              const SizedBox(width: 11),
              Expanded(child: col([Text(note, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: _mnInk)), muted(under, 11)], gap: 2, cross: CrossAxisAlignment.start)),
              const SizedBox(width: 8),
              bold('${k == 'in' ? '+ ' : k == 'out' ? '− ' : ''}${_mnMoney(t['amount'])}', 14, k == 'in' ? _mnGreen : k == 'out' ? _mnRed : _mnMuted),
            ]),
          ),
        ),
        if (openId == t['id']) Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 10), child: button('Delete this entry', () => remove('txn', t['id']), outline: true, ink: _mnRed)),
      ], gap: 0);
    }

    Widget boxed(Widget child) => card(child, pad: EdgeInsets.zero);
    final days = <String>{for (final t in list) _str(t['day'])};
    return col([
      if (title.isNotEmpty) head(title, more: all ? '' : 'See all', onMore: () => go('history')),
      if (all)
        TextField(
          onChanged: (v) => setState(() => search = v),
          decoration: InputDecoration(hintText: 'Search entries', isDense: true, prefixIcon: const Icon(Icons.search, size: 20), border: OutlineInputBorder(borderRadius: BorderRadius.circular(14))),
        ),
      if (all) strip([for (final f in const [('', 'All'), ('out', 'Spent'), ('in', 'Income'), ('move', 'Transfers')]) chip(f.$2, filter == f.$1, () => setState(() => filter = f.$1))]),
      if (list.isEmpty) empty('📝', 'Nothing written yet'),
      if (look == 'passbook') ...[
        if (list.isNotEmpty)
          boxed(col([
            for (var i = 0; i < list.length; i++) col([if (i > 0) const Divider(height: 1, color: _mnLine), line(list[i])], gap: 0),
          ], gap: 0)),
      ] else if (all) ...[
        for (final d in days) col([bold(_mnDay(d), 11.5, _mnMuted), for (final t in list.where((t) => _str(t['day']) == d)) boxed(line(t))], gap: 8),
      ] else
        for (final t in list) boxed(line(t)),
    ]);
  }

  Widget addForm() {
    final list = rows('account_mine');
    if (AppData.instance.hasBackend && list.isEmpty) {
      return col([empty('🏦', 'Add your first account (like Cash or your bank), then write entries.'), button('Add an account', () => go('accounts'))]);
    }
    final from = account.isNotEmpty ? account : (list.isEmpty ? '' : _str(list.first['id']));
    final cats = kind == 'in' ? _mnEarn : _mnSpend;
    final chosen = category.isEmpty ? cats.first.$1 : category;
    Widget accountPick(String label, String value, void Function(String) set) => col([
          bold(label, 12, _mnMuted),
          strip([for (final a in list) chip(_str(a['name']), value == a['id'], () => setState(() => set(_str(a['id']))))]),
        ], gap: 6);

    Future<void> save() async {
      final ok = await act(() => send('txn_add', {'kind': kind, 'amount': number('amount'), 'account': from, 'to_account': kind == 'move' ? toAccount : '', 'category': kind == 'move' ? '' : chosen, 'note': typed('note'), 'day': date}));
      if (!ok || !mounted) return;
      input('amount').clear();
      input('note').clear();
      go('home');
    }

    return col([
      Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(color: _mnSoft, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          for (final k in const [('out', 'Spent'), ('in', 'Income'), ('move', 'Transfer')])
            Expanded(
              child: InkWell(
                onTap: () => setState(() {
                  kind = k.$1;
                  category = '';
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(color: kind == k.$1 ? color : null, borderRadius: BorderRadius.circular(12)),
                  child: text(k.$2, size: 13, weight: FontWeight.w800, ink: kind == k.$1 ? Colors.white : _mnMuted, align: TextAlign.center),
                ),
              ),
            ),
        ]),
      ),
      card(col([
        muted('How much?', 12),
        TextField(
          controller: input('amount'),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.center,
          onChanged: (_) => setState(() {}),
          style: TextStyle(fontSize: 42, fontWeight: FontWeight.w900, color: color),
          decoration: InputDecoration(prefixText: '₹ ', prefixStyle: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: color), hintText: '0', border: InputBorder.none),
        ),
      ], gap: 2, cross: CrossAxisAlignment.center), pad: const EdgeInsets.all(18)),
      if (kind != 'move')
        GridView.count(
          crossAxisCount: 5,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 7,
          crossAxisSpacing: 7,
          childAspectRatio: 0.95,
          children: [
            for (final c in cats)
              InkWell(
                onTap: () => setState(() => category = c.$1),
                child: Container(
                  decoration: BoxDecoration(color: chosen == c.$1 ? color.withValues(alpha: 0.09) : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: chosen == c.$1 ? color : Colors.transparent, width: 2)),
                  child: FittedBox(fit: BoxFit.scaleDown, child: Column(children: [Text(c.$2, style: const TextStyle(fontSize: 20)), text(c.$1, size: 10, weight: FontWeight.w700)])),
                ),
              ),
          ],
        ),
      accountPick(kind == 'move' ? 'From' : (kind == 'in' ? 'Received in' : 'Paid from'), from, (v) => account = v),
      if (kind == 'move') accountPick('To', toAccount, (v) => toAccount = v),
      box('note', 'Note (optional)'),
      button('📅 ${_mnDay(date)}', () async {
        final at = await showDatePicker(context: context, initialDate: DateTime.tryParse(date) ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
        if (at != null && mounted) setState(() => date = _mnIso(at));
      }, outline: true),
      button('Save', save, off: number('amount') <= 0),
    ]);
  }

  /// An "add" button that opens into a small form. fields: (key, hint, numbers only)
  Widget newRow(String label, List<(String, String, bool)> fields, Future<String> Function() save, {Widget? extra}) {
    if (!form) return button('+ $label', () => setState(() => form = true), outline: true);
    return card(
      col([
        for (final f in fields) box(f.$1, f.$2, keyboard: f.$3 ? TextInputType.number : null),
        if (extra != null) extra,
        Row(children: [
          Expanded(child: button('Close', () => setState(() => form = false), outline: true, ink: _mnMuted)),
          const SizedBox(width: 8),
          Expanded(
            child: button('Save', () async {
              final ok = await act(save);
              if (!ok || !mounted) return;
              for (final f in fields) {
                input(f.$1).clear();
              }
              setState(() => form = false);
            }),
          ),
        ]),
      ], gap: 8),
      edge: color,
    );
  }

  Widget accountList() {
    final list = accounts;
    if (compact) {
      return col([
        head('Accounts', more: 'Manage', onMore: () => go('accounts')),
        if (list.isEmpty) button('+ Add account', () => go('accounts'), outline: true),
        if (list.isNotEmpty)
          strip([
            for (var i = 0; i < list.length; i++)
              Container(
                width: 132,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), gradient: LinearGradient(colors: [_mnHues[i % _mnHues.length], _mnHues[i % _mnHues.length].withValues(alpha: 0.72)])),
                child: col([text(_str(list[i]['name']), size: 11, ink: Colors.white70), bold(_mnMoney(list[i]['now']), 17, Colors.white)], gap: 3, cross: CrossAxisAlignment.start),
              ),
          ]),
      ]);
    }
    const icons = {'Cash': '💵', 'Bank': '🏦', 'Wallet': '👛', 'Card': '💳'};
    return col([
      if (list.isEmpty) empty('🏦', 'Add Cash, your bank or a wallet'),
      for (final a in list)
        card(Row(children: [
          square(icons[a['kind']] ?? '💰', size: 44),
          const SizedBox(width: 12),
          Expanded(child: col([bold(_str(a['name'])), muted(_str(a['kind']).isEmpty ? 'Account' : _str(a['kind']))], gap: 2, cross: CrossAxisAlignment.start)),
          bold(_mnMoney(a['now']), 16),
          bin('account', a['id']),
        ])),
      newRow(
        'Add account',
        const [('name', 'Name (like SBI Bank)', false), ('opening', 'Money in it now', true)],
        () async {
          await send('account_add', {'name': typed('name'), 'kind': accountKind, 'opening': number('opening')});
          return 'Account added';
        },
        extra: strip([for (final k in const ['Cash', 'Bank', 'Wallet', 'Card']) chip(k, accountKind == k, () => setState(() => accountKind = k))]),
      ),
    ]);
  }

  Widget categoryChips() {
    final chosen = category.isEmpty ? 'Food' : category;
    return strip([for (final c in _mnSpend) chip('${c.$2} ${c.$1}', chosen == c.$1, () => setState(() => category = c.$1))]);
  }

  Widget budgets() {
    final full = most >= 50;
    final used = byCategory;
    final list = rows('budget_mine').take(most).toList();
    Widget one(Map<String, dynamic> b) {
      final name = _str(b['category']);
      final spent = used[name] ?? 0;
      final limit = _n(b['monthly']).toDouble();
      final left = limit - spent;
      final note = bold(left < 0 ? '${_mnMoney(-left)} over' : '${_mnMoney(left)} left', 11.5, left < 0 ? _mnRed : _mnGreen);
      if (look == 'rings') {
        return card(col([
          Center(
            child: SizedBox(
              width: 76,
              height: 76,
              child: Stack(fit: StackFit.expand, children: [
                CircularProgressIndicator(value: limit > 0 ? (spent / limit).clamp(0, 1).toDouble() : 0, strokeWidth: 9, backgroundColor: _mnSoft, color: left < 0 ? _mnRed : _mnHue(name)),
                Center(child: Text(_mnIcon(name), style: const TextStyle(fontSize: 22))),
              ]),
            ),
          ),
          bold(name, 12.5),
          note,
          if (full) bin('budget', b['id']),
        ], gap: 6, cross: CrossAxisAlignment.center), pad: const EdgeInsets.all(12));
      }
      return card(col([
        Row(children: [square(_mnIcon(name), size: 32, tint: _mnHue(name)), const SizedBox(width: 8), Expanded(child: bold(name, 13)), if (full) bin('budget', b['id'])]),
        meter(spent, limit, _mnHue(name)),
        Wrap(alignment: WrapAlignment.spaceBetween, spacing: 6, children: [muted('${_mnMoney(spent)} of ${_mnMoney(limit)}'), note]),
      ], gap: 7), pad: const EdgeInsets.all(12));
    }

    final cells = [for (final b in list) one(b)];
    return col([
      if (!full) head('Budgets', more: 'All', onMore: () => go('budgets')),
      if (list.isEmpty) empty('🎯', 'Set a limit for Food, Travel and more'),
      if (list.isNotEmpty) look == 'rings' || look == 'blocks' ? pair(cells) : col(cells, gap: 8),
      if (full)
        newRow('Set a budget', const [('monthly', 'Limit for a month', true)], () async {
          final name = category.isEmpty ? 'Food' : category;
          final have = rows('budget_mine').where((b) => b['category'] == name).firstOrNull;
          if (have != null) {
            await send('budget_edit', {'monthly': number('monthly')}, method: 'PUT', id: _str(have['id']));
          } else {
            await send('budget_add', {'category': name, 'monthly': number('monthly')});
          }
          return 'Budget saved';
        }, extra: categoryChips()),
    ]);
  }

  Widget goals() {
    final full = most >= 50;
    Future<void> put(Map<String, dynamic> g, int sign) async {
      final key = 'goal ${g['id']}';
      final ok = await act(() => send('goal_put', {'id': g['id'], 'amount': sign * number(key)}));
      if (ok && mounted) setState(() => input(key).clear());
    }

    return col([
      if (!full) head('Saving for', more: 'All goals', onMore: () => go('goals')),
      if (rows('goal_mine').isEmpty) empty('🐷', 'What are you saving for?'),
      for (final g in rows('goal_mine').take(most))
        Builder(builder: (context) {
          final target = _n(g['target']).toDouble();
          final saved = _n(g['saved']).toDouble();
          final percent = target > 0 ? (saved / target * 100).round().clamp(0, 100) : 0;
          return card(
            col([
              Row(children: [Expanded(child: bold(_str(g['name']), 14.5)), bold('$percent%', 20, color), if (full) bin('goal', g['id'])]),
              meter(saved, target, color),
              muted('${_mnMoney(saved)} saved of ${_mnMoney(target)}${percent >= 100 ? ' 🎉 Done!' : ''}', 12),
              if (full)
                Row(children: [
                  Expanded(child: box('goal ${g['id']}', 'Amount', keyboard: TextInputType.number)),
                  const SizedBox(width: 8),
                  button('Add', () => put(g, 1), off: number('goal ${g['id']}') <= 0),
                  const SizedBox(width: 8),
                  button('Take', () => put(g, -1), outline: true, off: number('goal ${g['id']}') <= 0),
                ]),
            ], gap: 9),
            fill: look == 'blocks' ? const Color(0xFFFEF08A) : null,
          );
        }),
      if (full)
        newRow('New goal', const [('name', 'Goal (like New phone)', false), ('target', 'How much you need', true)], () async {
          await send('goal_add', {'name': typed('name'), 'target': number('target'), 'saved': 0});
          return 'Goal added';
        }),
    ]);
  }

  Widget bills() {
    final full = most >= 100;
    bool paid(Map<String, dynamic> b) => _str(b['paid_month']) == _mnMonth();
    final list = [...rows('bill_mine')]..sort((a, b) => paid(a) == paid(b) ? _n(a['due_day']).compareTo(_n(b['due_day'])) : (paid(a) ? 1 : -1));
    return col([
      if (!full) head('Bills this month', more: 'All', onMore: () => go('bills')),
      if (list.isEmpty) empty('🧾', 'Add rent, recharge, electricity…'),
      for (final b in list.take(most))
        Builder(builder: (context) {
          final late = !paid(b) && DateTime.now().day > _n(b['due_day']);
          return card(
            Row(children: [
              Container(
                width: 46,
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(color: late ? const Color(0xFFFEE2E2) : color.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(12)),
                child: Column(children: [bold('${_n(b['due_day']).toInt()}', 17, late ? _mnRed : color), bold('DUE', 9, late ? _mnRed : color)]),
              ),
              const SizedBox(width: 11),
              Expanded(child: col([bold(_str(b['name']), 13.5), text('${_mnMoney(b['amount'])}${late ? ' · overdue' : ''}', size: 11.5, ink: late ? _mnRed : _mnMuted)], gap: 2, cross: CrossAxisAlignment.start)),
              if (paid(b))
                Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(99)), child: bold('✓ Paid', 11, _mnGreen))
              else
                button('Pay', () {
                  final from = rows('account_mine').firstOrNull;
                  if (from == null) {
                    say('Add an account first', true);
                    return;
                  }
                  act(() => send('bill_pay', {'id': b['id'], 'account': from['id'], 'day': _mnIso(DateTime.now()), 'month': _mnMonth()}));
                }),
              if (full) bin('bill', b['id']),
            ]),
            pad: const EdgeInsets.all(12),
          );
        }),
      if (full) muted('Pay writes the amount as spent from your first account. It does not send money.'),
      if (full)
        newRow('Add a bill', const [('name', 'Bill name', false), ('amount', 'Amount', true), ('due_day', 'Due date (1 to 28)', true)], () async {
          await send('bill_add', {'name': typed('name'), 'amount': number('amount'), 'due_day': number('due_day'), 'category': 'Bills'});
          return 'Bill added';
        }),
    ]);
  }

  Widget debts() {
    double left(Map<String, dynamic> d) => (_n(d['amount']) - _n(d['paid'])).toDouble();
    double total(String s) => rows('debt_mine').where((d) => d['side'] == s).fold(0, (sum, d) => sum + left(d));
    Widget tab(String key, String label, Color tint) => card(
          col([muted(label), bold(_mnMoney(total(key)), 21, tint)], gap: 3, cross: CrossAxisAlignment.center),
          edge: side == key ? tint : null,
          onTap: () => setState(() => side = key),
        );
    final list = rows('debt_mine').where((d) => d['side'] == side).toList();
    return col([
      pair([tab('given', 'You will get', _mnGreen), tab('taken', 'You have to give', _mnRed)]),
      if (list.isEmpty) empty('🤝', 'No udhaar here'),
      for (final d in list)
        card(col([
          Row(children: [
            CircleAvatar(backgroundColor: color.withValues(alpha: 0.12), child: bold(_str(d['person']).isEmpty ? '?' : _str(d['person'])[0].toUpperCase(), 15, color)),
            const SizedBox(width: 10),
            Expanded(child: col([bold(_str(d['person'])), muted(_str(d['note']).isEmpty ? 'Udhaar' : _str(d['note']))], gap: 2, cross: CrossAxisAlignment.start)),
            bold(_mnMoney(left(d)), 16, side == 'given' ? _mnGreen : _mnRed),
            bin('debt', d['id']),
          ]),
          if (left(d) > 0)
            Row(children: [
              Expanded(child: box('debt ${d['id']}', side == 'given' ? 'Got back' : 'Paid back', keyboard: TextInputType.number)),
              const SizedBox(width: 8),
              button('Save', () async {
                final ok = await act(() => send('debt_pay', {'id': d['id'], 'amount': number('debt ${d['id']}')}));
                if (ok && mounted) setState(() => input('debt ${d['id']}').clear());
              }, off: number('debt ${d['id']}') <= 0),
            ])
          else
            bold('✓ Cleared', 12, _mnGreen),
          if (left(d) > 0 && side == 'given' && _str(d['phone']).isNotEmpty)
            button('Remind on WhatsApp', () => widget.env.onAction({'type': 'whatsapp', 'value': _str(d['phone']), 'message': 'Namaste ${_str(d['person'])}, a friendly reminder: ${_mnMoney(left(d))} is pending.'}), outline: true, ink: _mnGreen),
        ], gap: 8)),
      newRow(side == 'given' ? 'I gave udhaar' : 'I took udhaar', const [('person', 'Name', false), ('amount', 'Amount', true), ('phone', 'Phone (for reminder)', true), ('why', 'For what?', false)], () async {
        await send('debt_add', {'person': typed('person'), 'amount': number('amount'), 'phone': typed('phone'), 'note': typed('why'), 'side': side, 'paid': 0});
        return 'Saved';
      }),
    ]);
  }

  Widget report() {
    final parts = byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final spent = monthSum('out');
    if (compact) {
      return card(
        Row(children: [
          donut(parts, spent, 120, 'spent'),
          const SizedBox(width: 14),
          Expanded(
            child: col([
              for (final e in parts.take(4))
                Row(children: [
                  Container(width: 9, height: 9, decoration: BoxDecoration(color: _mnHue(e.key), shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Expanded(child: text(e.key, size: 11.5)),
                  bold('${spent > 0 ? (e.value / spent * 100).round() : 0}%', 11.5),
                ]),
              if (parts.isEmpty) muted('Your spending chart appears here', 12),
            ], gap: 7),
          ),
        ]),
        onTap: () => go('reports'),
      );
    }
    final now = DateTime.now();
    final months = [for (var i = 0; i < 6; i++) DateTime(now.year, now.month - 5 + i)];
    final sums = [for (final m in months) (_mnMonths[m.month - 1], monthSum('in', _mnMonth(m)), monthSum('out', _mnMonth(m)))];
    final top = sums.fold<double>(1, (max, x) => math.max(max, math.max(x.$2, x.$3)));
    Widget bar(double v, Color tint) => Container(width: 9, height: math.max(3, v / top * 90), decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(4)));
    return col([
      pair([
        card(col([muted('Spent this month'), bold(_mnMoney(spent), 21, _mnRed)], gap: 6, cross: CrossAxisAlignment.start)),
        card(col([muted('Spent per day'), bold(_mnMoney(spent / now.day), 21, color)], gap: 6, cross: CrossAxisAlignment.start)),
      ]),
      card(col([
        bold('Where it went'),
        Center(child: donut(parts, spent, 160, 'this month')),
        for (final e in parts)
          Row(children: [
            square(_mnIcon(e.key), size: 32, tint: _mnHue(e.key)),
            const SizedBox(width: 10),
            Expanded(child: col([Row(children: [Expanded(child: bold(e.key, 12.5)), bold(_mnMoney(e.value), 12.5)]), meter(e.value, spent, _mnHue(e.key))], gap: 5)),
          ]),
      ], gap: 12), pad: const EdgeInsets.all(16)),
      card(col([
        bold('Last 6 months'),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final x in sums)
            Expanded(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [bar(x.$2, _mnGreen), const SizedBox(width: 3), bar(x.$3, color)]),
                const SizedBox(height: 5),
                muted(x.$1, 10.5),
              ]),
            ),
        ]),
        muted('Green: income · Colour: spent', 11),
      ], gap: 12), pad: const EdgeInsets.all(16)),
    ]);
  }

  Widget accountPage() {
    const links = [('accounts', '🏦', 'My accounts'), ('history', '📒', 'All entries'), ('budgets', '🎯', 'Budgets'), ('goals', '🐷', 'Savings goals'), ('bills', '🧾', 'Monthly bills'), ('udhaar', '🤝', 'Udhaar khata'), ('reports', '📊', 'Reports'), ('notifications', '🔔', 'Notifications'), ('help', '💬', 'Help'), ('about', 'ℹ', 'About'), ('terms', '📄', 'Terms of use'), ('privacy', '🔒', 'Privacy')];
    final name = _str(rows('profile_mine').firstOrNull?['name']);
    final list = [...links, if (AppData.instance.mayOpen('admin')) ('admin', '⚙', 'App admin')];
    return col([
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(radius), gradient: LinearGradient(colors: [color, color.withValues(alpha: 0.67)])),
        child: col([bold(name.isEmpty ? 'Hello!' : name, 19, Colors.white), text('Small entries, big savings', size: 12, ink: Colors.white70)], gap: 3, cross: CrossAxisAlignment.start),
      ),
      card(
        col([
          for (var i = 0; i < list.length; i++)
            col([
              if (i > 0) const Divider(height: 1, color: _mnLine),
              InkWell(
                onTap: () => go(list[i].$1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: Row(children: [square(list[i].$2, size: 34), const SizedBox(width: 12), Expanded(child: text(list[i].$3, weight: FontWeight.w600)), const Icon(Icons.chevron_right, color: _mnMuted)]),
                ),
              ),
            ], gap: 0),
        ], gap: 0),
        pad: EdgeInsets.zero,
      ),
      button('Log out', () => widget.env.onAction({'type': 'logout'})),
      button(sure ? 'Tap again to delete for good' : 'Delete my account', () {
        if (!sure) {
          setState(() => sure = true);
          return;
        }
        act(() async {
          await AppData.instance.deleteAccount();
          return 'Account deleted';
        });
      }, outline: true, ink: _mnRed),
    ]);
  }

  Widget notices() => col([
        if (rows('notice_list').isEmpty) empty('🔔', 'No notifications yet'),
        for (final n in rows('notice_list')) card(col([bold('🔔 ${_str(n['title'])}', 13.5), muted(_str(n['message']), 12.5)], gap: 4, cross: CrossAxisAlignment.start)),
      ]);

  Widget support() {
    final tickets = rows(admin ? 'ticket_all' : 'ticket_mine');
    Future<void> publish() async {
      final ok = await act(() async {
        await send(admin ? 'notice_add' : 'ticket_add', {admin ? 'title' : 'subject': typed('subject'), 'message': typed('message')});
        return 'Sent';
      });
      if (!ok || !mounted) return;
      setState(() {
        input('subject').clear();
        input('message').clear();
      });
    }

    return col([
      card(col([
        bold(admin ? 'Send a notification to everyone' : 'Write to us'),
        box('subject', admin ? 'Title' : 'Subject'),
        box('message', 'Message', lines: 3),
        button('Send', publish, off: typed('subject').isEmpty || typed('message').isEmpty),
      ], gap: 8)),
      for (final t in tickets)
        card(col([
          bold(_str(t['subject']), 13.5),
          muted(_str(t['message']), 12.5),
          if (_str(t['reply']).isNotEmpty)
            Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(12)), child: text('↪ ${_str(t['reply'])}', size: 12.5))
          else if (admin)
            Row(children: [
              Expanded(child: box('reply ${t['id']}', 'Reply')),
              const SizedBox(width: 8),
              button('Send', () => act(() async {
                    await send('ticket_edit', {'reply': typed('reply ${t['id']}'), 'status': 'Answered'}, method: 'PUT', id: _str(t['id']));
                    return 'Replied';
                  }), off: typed('reply ${t['id']}').isEmpty),
            ])
          else
            muted('Waiting for a reply'),
        ], gap: 8)),
    ]);
  }
}

class _MnDonut extends CustomPainter {
  const _MnDonut(this.parts); // colour, share of the whole
  final List<(Color, double)> parts;
  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width * 0.17;
    final rect = Offset(width / 2, width / 2) & Size(size.width - width, size.height - width);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    canvas.drawArc(rect, 0, math.pi * 2, false, pen..color = _mnSoft);
    var at = -math.pi / 2;
    for (final (tint, share) in parts) {
      final sweep = share * math.pi * 2;
      canvas.drawArc(rect, at, sweep, false, pen..color = tint);
      at += sweep;
    }
  }

  @override
  bool shouldRepaint(_MnDonut old) => old.parts.toString() != parts.toString();
}
