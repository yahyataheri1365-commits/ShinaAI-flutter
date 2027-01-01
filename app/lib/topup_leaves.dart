// The game top-up shop, in Uzbek. Mirrors web/src/TopupLeaves.jsx.
part of 'leaves.dart';

typedef _TuRow = Map<String, dynamic>;

final Map<String, dynamic> _tu = (jsonDecode(_tuConfig) as Map).cast<String, dynamic>();
final List<_TuRow> _tuDesigns = [for (final d in _tu['designs'] as List) (d as Map).cast<String, dynamic>()];
final List<(String, String)> _tuKinds = [for (final k in _tu['kinds'] as List) ('${(k as List)[0]}', '${k[1]}')];
final List<String> _tuStates = [for (final s in _tu['states'] as List) '$s'];
const _tuRed = Color(0xFFEF4444);
const _tuTelegram = Color(0xFF229ED9);

/// The pack a customer opened, and the shop tab, kept while the screen stays.
String _tuPicked = '', _tuTab = 'olmos';

Widget? _topupLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  if (type != 'tuhome' && type != 'tuview') return null;
  final view = type == 'tuhome' ? 'home' : _s(p, 'view', 'orders');
  final d = _tuDesigns.firstWhere((x) => x['id'] == p['design'], orElse: () => _tuDesigns.first);
  return _Topup(key: ValueKey('tu $view ${d['id']}'), view: view, design: d, env: env, place: _s(p, 'place', ''));
}

String _tuSom(Object? n) => '${_n(n).round().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' ')} so‘m';
String _tuName(Object? v) => _str(v).trim().replaceFirst(RegExp(r'^(https?://)?(t\.me/)?@?', caseSensitive: false), '').split(RegExp(r'[^A-Za-z0-9_]')).first;

/// The shop's own diamond; no game artwork.
class _TuGem extends CustomPainter {
  _TuGem(this.a, this.b);
  final Color a, b;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 48;
    Path shape(List<double> p) {
      final path = Path()..moveTo(p[0] * k, p[1] * k);
      for (var i = 2; i < p.length; i += 2) {
        path.lineTo(p[i] * k, p[i + 1] * k);
      }
      return path..close();
    }

    canvas.drawPath(shape([12, 7, 36, 7, 45, 19, 24, 42, 3, 19]), Paint()..color = b);
    final light = Paint()..color = a;
    canvas.drawPath(shape([12, 7, 17, 19, 3, 19]), light);
    canvas.drawPath(shape([36, 7, 45, 19, 31, 19]), light);
    canvas.drawPath(shape([17, 19, 31, 19, 24, 42]), light);
    canvas.drawPath(shape([12, 7, 36, 7, 31, 19, 17, 19]), Paint()..color = Colors.white.withValues(alpha: .55));
  }

  @override
  bool shouldRepaint(_TuGem old) => old.a != a || old.b != b;
}

class _Topup extends StatefulWidget {
  const _Topup({super.key, required this.view, required this.design, required this.env, this.place = ''});
  final String view, place;
  final _TuRow design;
  final LeafEnv env;
  @override
  State<_Topup> createState() => _TopupState();
}

class _TopupState extends State<_Topup> {
  final data = <String, List<_TuRow>>{};
  final boxes = <String, TextEditingController>{};
  _TuRow? editing, sent;
  String open = _tuPicked, tab = _tuTab, part = 'prices', role = 'user', armed = '', packKind = 'olmos', packStatus = 'Live';
  bool busy = false, loading = false, again = false, filled = false;
  int seen = -1;

  String get view => widget.view;
  _TuRow get d => widget.design;
  Color hex(String k) => _kdHex(d[k]);
  Color get ink => hex('ink');
  Color get mut => hex('mut');
  Color get line => hex('line');
  Color get panel => hex('card');
  Color get accent => hex('accent');
  Color get accent2 => hex('accent2');
  Color get on => hex('on');
  bool get admin => role == 'admin';
  String? get serif => d['id'] == 'marmar' || d['id'] == 'oltin' ? 'serif' : null;
  LinearGradient get shine => LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [accent, accent2]);

  List<_TuRow> rows(String name) => data[name] ?? const [];
  _TuRow? get info => rows('info_list').firstOrNull;
  // Cheapest first, whatever order the database gives.
  List<_TuRow> get packs => [...rows('pack_list')]..sort((a, b) => _n(a['price']).compareTo(_n(b['price'])));
  String get shop => _str(info?['title']).isNotEmpty ? _str(info?['title']) : widget.place.isNotEmpty ? widget.place : '24/7 ALMAZ SERVIS';
  TextEditingController ctl(String k) => boxes.putIfAbsent(k, TextEditingController.new);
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

  Future<void> _load() async {
    final app = AppData.instance;
    // Prices are open to everyone, so this loads without an account too.
    if (!mounted || !app.hasBackend) return;
    if (loading) {
      again = true;
      return;
    }
    if (!again && seen == app.version) return;
    seen = app.version;
    loading = true;
    again = false;
    Future<void> list(String name) async {
      try {
        if (name == 'info_list') {
          data[name] = (await app.page(name, {'limit': '5'})).items;
        } else {
          final res = await app.api(name, method: 'POST', body: {}, quiet: true);
          data[name] = [for (final r in (res as Map)['items'] as List? ?? const []) (r as Map).cast<String, dynamic>()];
        }
      } on DataError catch (_) {
        data[name] ??= [];
      }
    }

    try {
      role = 'user';
      if (app.loggedIn) {
        try {
          final res = await app.api('me', method: 'POST', body: {}, quiet: true);
          role = _str((res as Map)['role']);
        } on DataError catch (_) {}
      }
      await Future.wait([
        list('pack_list'),
        list('info_list'),
        if (app.loggedIn && (view == 'orders' || view == 'admin')) list('order_list'),
      ]);
    } finally {
      loading = false;
    }
    if (!mounted) return;
    if (!filled && view == 'admin' && info != null) {
      for (final k in ['title', 'telegram', 'about', 'pay', 'hours']) {
        ctl('shop_$k').text = _str(info?[k]);
      }
      filled = true;
    }
    setState(() {});
    if (again) _load();
  }

  // ---- actions ----

  void go(String screen) => widget.env.onAction({'type': 'screen', 'screen': screen});

  void say(String text, [bool bad = false]) {
    if (!mounted || text.isEmpty) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(text), backgroundColor: bad ? _tuRed : null));
  }

  void telegram(String message) {
    final name = _tuName(info?['telegram']);
    if (name.isEmpty) return say('Admin hali Telegram manzilini qo‘shmagan', true);
    widget.env.onAction({'type': 'url', 'url': 'https://t.me/$name${message.isEmpty ? '' : '?text=${Uri.encodeComponent(message)}'}'});
  }

  Future<void> act(Future<String> Function() job) async {
    if (busy) return;
    if (!AppData.instance.hasBackend) return say('Avval ma’lumotlar bazasini ulang', true);
    setState(() => busy = true);
    try {
      say(await job());
    } on DataError catch (e) {
      say(e.message, true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void send(String name, Map<String, dynamic> body, {String method = 'POST', String? id, VoidCallback? after}) => act(() async {
        final res = await AppData.instance.api(name, method: method, body: body, id: id);
        if (mounted && after != null) setState(after);
        final message = res is Map ? _str(res['message']) : '';
        return message.isEmpty ? 'Saqlandi' : message;
      });

  /// True on the second tap within a few seconds.
  bool sure(String id) {
    if (armed == id) {
      armed = '';
      return true;
    }
    armed = id;
    Future.delayed(const Duration(seconds: 4), () {
      if (armed == id) armed = '';
    });
    say('Tasdiqlash uchun yana bosing');
    return false;
  }

  void choose(String id) => setState(() {
        _tuPicked = open = id;
        sent = null;
      });

  // ---- pieces ----

  Widget col(List<Widget> children, {double gap = 11, CrossAxisAlignment cross = CrossAxisAlignment.stretch}) => Column(
        crossAxisAlignment: cross,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: gap), children[i]],
        ],
      );

  TextStyle style(double size, {FontWeight weight = FontWeight.w500, Color? color, bool title = false}) => TextStyle(fontSize: size, fontWeight: weight, color: color ?? ink, height: 1.35, fontFamily: title ? serif : null);
  Widget text(String v, {double size = 13.5, FontWeight weight = FontWeight.w500, Color? color, TextAlign? align, bool title = false}) => Text(v, textAlign: align, style: style(size, weight: weight, color: color, title: title));
  Widget muted(String v, {TextAlign? align}) => text(v, size: 11.5, color: mut, align: align);
  Widget head(String v) => Padding(padding: const EdgeInsets.only(top: 6), child: text(v, size: 16, weight: FontWeight.w800, title: true));
  Widget gem(double size, [Color? a, Color? b]) => CustomPaint(size: Size(size, size), painter: _TuGem(a ?? accent, b ?? accent2));

  Widget card(Widget child, {VoidCallback? onTap, EdgeInsets pad = const EdgeInsets.all(13), double radius = 18, Color? edge, Gradient? fill}) => Material(
        color: panel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius), side: BorderSide(color: edge ?? line)),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(gradient: fill),
          child: InkWell(onTap: onTap, child: Padding(padding: pad, child: child)),
        ),
      );

  Widget button(String label, VoidCallback? onTap, {bool ghost = false, Color? tint, Color? back, double height = 46, double size = 13}) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: busy ? null : onTap,
          child: Ink(
            decoration: BoxDecoration(
              color: back ?? (ghost ? panel : null),
              gradient: ghost || back != null ? null : shine,
              border: ghost ? Border.all(color: line) : null,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Container(
              constraints: BoxConstraints(minHeight: height),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Text(label, textAlign: TextAlign.center, style: style(size, weight: FontWeight.w800, color: tint ?? (back != null ? Colors.white : ghost ? accent : on))),
            ),
          ),
        ),
      );

  Widget chip(String label, {double size = 10, Gradient? fill, Color? back, Color? color}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(gradient: back == null ? fill ?? shine : null, color: back, borderRadius: BorderRadius.circular(99)),
        child: text(label, size: size, weight: FontWeight.w900, color: color ?? on),
      );

  Widget orderChip() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(gradient: shine, borderRadius: BorderRadius.circular(11)),
        alignment: Alignment.center,
        child: text('Buyurtma', size: 11.5, weight: FontWeight.w900, color: on),
      );

  Widget field(String k, String hint, {bool number = false, int lines = 1}) {
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: line, width: 1.5));
    return TextField(
      controller: ctl(k),
      maxLines: lines,
      keyboardType: number ? TextInputType.number : null,
      style: style(13),
      decoration: InputDecoration(labelText: hint, labelStyle: style(12.5, color: mut), isDense: true, filled: true, fillColor: panel, border: border, enabledBorder: border),
    );
  }

  Widget pills(List<(String, String)> list, String value, void Function(String) pick) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final (id, label) in list)
            Padding(
              padding: const EdgeInsets.only(right: 7),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(99),
                  onTap: () => setState(() => pick(id)),
                  child: Ink(
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
                    decoration: BoxDecoration(gradient: id == value ? shine : null, border: Border.all(color: id == value ? Colors.transparent : line), borderRadius: BorderRadius.circular(99)),
                    child: text(label, size: 12, weight: FontWeight.w800, color: id == value ? on : mut),
                  ),
                ),
              ),
            ),
        ]),
      );

  Widget empty(String message) => card(col([gem(40), muted(message, align: TextAlign.center)], cross: CrossAxisAlignment.center), pad: const EdgeInsets.all(26));
  Widget telegramButton() => button('Telegram orqali bog‘lanish', () => telegram(''), back: _tuTelegram);

  // ---- ordering one pack ----

  Widget orderForm(_TuRow pack) {
    final about = _str(pack['about']);
    final pay = _str(info?['pay']);
    return col([
      card(col([
        gem(64),
        text(_str(pack['name']), size: 21, weight: FontWeight.w800, title: true, align: TextAlign.center),
        if (about.isNotEmpty) muted(about, align: TextAlign.center),
        text(_tuSom(pack['price']), size: 25, weight: FontWeight.w900, color: accent),
      ], gap: 8, cross: CrossAxisAlignment.center), pad: const EdgeInsets.all(22), edge: accent),
      head('Buyurtma ma’lumotlari'),
      field('player', 'Free Fire ID (UID)', number: true),
      field('nick', 'O‘yindagi ismingiz'),
      field('contact', 'Telegram yoki telefon raqamingiz'),
      if (pay.isNotEmpty) card(col([text('To‘lov', size: 13, weight: FontWeight.w800), muted(pay)], gap: 4)),
      if (!AppData.instance.loggedIn)
        button('Kirish va buyurtma berish', () => go('login'))
      else
        button('Buyurtma berish', () {
          final body = {'pack': pack['id'], 'player': box('player'), 'nick': box('nick'), 'contact': box('contact'), 'note': ''};
          send('order_add', body, after: () {
            _tuPicked = '';
            sent = {...body, 'title': pack['name'], 'price': pack['price']};
          });
        }),
      button('Orqaga', () => choose(''), ghost: true),
    ]);
  }

  Widget thanks(_TuRow s) {
    final message = 'Salom! Buyurtma: ${s['title']} (${_tuSom(s['price'])}). Free Fire ID: ${s['player']}. Aloqa: ${s['contact']}';
    return col([
      card(col([
        gem(72),
        text('Buyurtma qabul qilindi', size: 20, weight: FontWeight.w800, title: true, align: TextAlign.center),
        muted('${s['title']} · ${_tuSom(s['price'])} · ID ${s['player']}', align: TextAlign.center),
        muted('Tez tasdiqlash uchun Telegramga yuboring.', align: TextAlign.center),
      ], gap: 10, cross: CrossAxisAlignment.center), pad: const EdgeInsets.all(26)),
      button('Telegramga yuborish', () => telegram(message), back: _tuTelegram),
      button('Bosh sahifa', () => choose(''), ghost: true),
    ]);
  }

  // ---- the shop front ----

  Widget hero() {
    Widget title([Color? c]) => text(shop, size: 21, weight: FontWeight.w900, color: c, title: true);
    const about = 'Olmos, vaucher va Booyah Pass';
    switch (d['hero']) {
      case 'crown':
        return card(
          col([gem(72), text(shop, size: 21, weight: FontWeight.w900, title: true, align: TextAlign.center), muted(about), chip('24/7', size: 10.5)], gap: 8, cross: CrossAxisAlignment.center),
          radius: 26,
          edge: accent,
          pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          fill: RadialGradient(center: Alignment.topCenter, radius: 1.2, colors: [accent.withValues(alpha: .3), panel]),
        );
      case 'split':
        return card(
          Row(children: [
            Expanded(child: col([chip('24/7', size: 10.5), title(), muted(about)], gap: 5, cross: CrossAxisAlignment.start)),
            const SizedBox(width: 12),
            gem(82, accent2, accent),
          ]),
          radius: 24,
          pad: const EdgeInsets.all(18),
          fill: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [accent.withValues(alpha: .25), accent2.withValues(alpha: .15)]),
        );
      case 'wave':
        return Container(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 28),
          decoration: BoxDecoration(gradient: shine, borderRadius: const BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30), bottomRight: Radius.circular(60), bottomLeft: Radius.circular(14))),
          child: Row(children: [
            gem(58, const Color(0xFFE0F2FE), const Color(0xFF7DD3FC)),
            const SizedBox(width: 12),
            Expanded(child: col([title(on), text('$about · 24/7', size: 12, weight: FontWeight.w700, color: on)], gap: 2, cross: CrossAxisAlignment.start)),
          ]),
        );
      case 'banner':
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(gradient: LinearGradient(colors: [accent, accent, accent2, accent2, panel, panel], stops: const [0, .58, .58, .7, .7, 1])),
            child: Row(children: [
              Expanded(flex: 7, child: col([text('24/7', size: 30, weight: FontWeight.w900, color: on), text(shop, size: 16, weight: FontWeight.w900, color: on)], gap: 4, cross: CrossAxisAlignment.start)),
              Expanded(flex: 3, child: Align(alignment: Alignment.centerRight, child: gem(58))),
            ]),
          ),
        );
      default:
        return Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(color: panel, border: Border.all(color: accent2), borderRadius: BorderRadius.circular(6)),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
            decoration: BoxDecoration(border: Border.all(color: line)),
            child: col([gem(46, accent2, accent), text(shop, size: 21, weight: FontWeight.w900, title: true, align: TextAlign.center), muted('$about · 24/7')], gap: 7, cross: CrossAxisAlignment.center),
          ),
        );
    }
  }

  Widget packList(List<_TuRow> list) {
    final kind = d['list'];
    Widget price(_TuRow x, [double size = 14]) => text(_tuSom(x['price']), size: size, weight: FontWeight.w900, color: accent, align: TextAlign.center);
    List<Widget> notes(_TuRow x) => [
          if (_str(x['about']).isNotEmpty) muted(_str(x['about'])),
          if (_str(x['badge']).isNotEmpty) chip(_str(x['badge']), size: 9.5),
        ];
    void pick(_TuRow x) => choose(_str(x['id']));

    if (kind == 'grid2' || kind == 'grid3') {
      final across = kind == 'grid3' ? 3 : 2;
      final three = across == 3;
      return col([
        for (var at = 0; at < list.length; at += across)
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = 0; i < across; i++) ...[
                if (i > 0) SizedBox(width: three ? 7 : 10),
                Expanded(
                  child: at + i >= list.length
                      ? const SizedBox()
                      : card(
                          col([
                            gem(three ? 30 : 46),
                            text(_str(list[at + i]['name']), size: three ? 11.5 : 13.5, weight: FontWeight.w800, align: TextAlign.center),
                            price(list[at + i], three ? 11 : 14),
                            if (!three) orderChip(),
                          ], gap: 6, cross: CrossAxisAlignment.center),
                          onTap: () => pick(list[at + i]),
                          radius: three ? 10 : 22,
                          pad: EdgeInsets.symmetric(horizontal: three ? 5 : 14, vertical: three ? 12 : 14),
                        ),
                ),
              ],
            ]),
          ),
      ], gap: three ? 7 : 10);
    }
    if (kind == 'swipe') {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final x in list)
              Padding(
                padding: const EdgeInsets.only(right: 11),
                child: SizedBox(
                  width: 190,
                  child: card(
                    col([
                      gem(78),
                      text(_str(x['name']), size: 16, weight: FontWeight.w900, align: TextAlign.center),
                      price(x, 17),
                      if (_str(x['badge']).isNotEmpty) chip(_str(x['badge']), size: 9.5),
                      SizedBox(width: double.infinity, child: orderChip()),
                    ], gap: 10, cross: CrossAxisAlignment.center),
                    onTap: () => pick(x),
                    radius: 34,
                    pad: const EdgeInsets.fromLTRB(12, 24, 12, 14),
                    fill: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [accent2.withValues(alpha: .33), panel]),
                  ),
                ),
              ),
          ]),
        ),
      );
    }
    if (kind == 'ticket') {
      return col([
        for (final x in list)
          card(
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Container(width: 64, alignment: Alignment.center, decoration: BoxDecoration(gradient: shine), child: gem(34, const Color(0xFFFFF3D1), Colors.white)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    child: col([text(_str(x['name']), size: 15, weight: FontWeight.w800, title: true), ...notes(x)], gap: 3, cross: CrossAxisAlignment.start),
                  ),
                ),
                VerticalDivider(width: 1, thickness: 2, color: line),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [price(x, 12.5), const SizedBox(height: 5), text('Buyurtma →', size: 10.5, weight: FontWeight.w900, color: mut)]),
                ),
              ]),
            ),
            onTap: () => pick(x),
            radius: 8,
            pad: EdgeInsets.zero,
          ),
      ], gap: 10);
    }
    return col([
      for (final x in list)
        card(
          Row(children: [
            Container(width: 50, height: 50, alignment: Alignment.center, decoration: BoxDecoration(color: accent.withValues(alpha: .12), borderRadius: BorderRadius.circular(15)), child: gem(34)),
            const SizedBox(width: 11),
            Expanded(child: col([text(_str(x['name']), size: 14, weight: FontWeight.w800), price(x), ...notes(x)], gap: 2, cross: CrossAxisAlignment.start)),
            const SizedBox(width: 8),
            orderChip(),
          ]),
          onTap: () => pick(x),
          pad: const EdgeInsets.all(11),
        ),
    ], gap: 9);
  }

  Widget home() {
    final s = sent;
    if (s != null) return thanks(s);
    final chosen = packs.where((x) => x['id'] == open).firstOrNull;
    if (chosen != null) return orderForm(chosen);
    final list = packs.where((x) => x['kind'] == tab && x['status'] != 'Hidden').toList();
    return col([
      hero(),
      if (admin) button('Admin panel: narxlar va buyurtmalar', () => go('admin'), ghost: true),
      pills(_tuKinds, tab, (id) => _tuTab = tab = id),
      if (list.isEmpty) empty(data['pack_list'] == null && AppData.instance.hasBackend ? 'Yuklanmoqda' : 'Hozircha paket yo‘q') else packList(list),
      telegramButton(),
      muted('Bu do‘kon Garena yoki Free Fire rasmiy ilovasi emas.', align: TextAlign.center),
    ]);
  }

  Widget stateTag(String s) {
    final c = s == _tuStates[2] ? const Color(0xFF22C55E) : s == _tuStates[3] ? _tuRed : s == _tuStates[1] ? const Color(0xFF38BDF8) : accent;
    return chip(s, size: 10.5, back: c.withValues(alpha: .15), color: c);
  }

  Widget orderCard(_TuRow o, bool manage) => card(col([
        Row(children: [Expanded(child: text(_str(o['title']), size: 14, weight: FontWeight.w800)), const SizedBox(width: 8), stateTag(_str(o['state']))]),
        SelectableText(['ID ${o['player']}', _str(o['nick']), if (manage) _str(o['contact'])].where((v) => v.isNotEmpty).join(' · '), style: style(11.5, color: mut)),
        text(_tuSom(o['price']), size: 14, weight: FontWeight.w800, color: accent),
        if (manage)
          Row(children: [
            for (var i = 1; i < _tuStates.length; i++) ...[
              if (i > 1) const SizedBox(width: 6),
              Expanded(child: button(_tuStates[i], () => send('order_state', {'id': o['id'], 'state': _tuStates[i]}), ghost: true, height: 38, size: 10.5)),
            ],
          ]),
      ], gap: 7));

  Widget ordersView() {
    if (!AppData.instance.loggedIn) return col([empty('Buyurtmalaringizni ko‘rish uchun hisobga kiring'), button('Kirish', () => go('login'))]);
    final list = rows('order_list');
    return col([
      if (data['order_list'] == null) empty('Yuklanmoqda') else if (list.isEmpty) empty('Hali buyurtma yo‘q'),
      for (final o in list) orderCard(o, false),
    ]);
  }

  Widget contactView() {
    final about = _str(info?['about']);
    final pay = _str(info?['pay']);
    final hours = _str(info?['hours']);
    return col([
      card(col([
        gem(58),
        text(shop, size: 19, weight: FontWeight.w900, title: true, align: TextAlign.center),
        if (about.isNotEmpty) muted(about, align: TextAlign.center),
        text('Ish vaqti: ${hours.isEmpty ? '24/7' : hours}', size: 13, weight: FontWeight.w800, color: accent),
      ], gap: 8, cross: CrossAxisAlignment.center), pad: const EdgeInsets.all(22)),
      if (pay.isNotEmpty) card(col([text('To‘lov', size: 13, weight: FontWeight.w800), muted(pay)], gap: 4)),
      telegramButton(),
    ]);
  }

  Widget profile() {
    final app = AppData.instance;
    if (!app.loggedIn) {
      return col([empty('Buyurtmalar tarixi va boshqaruv uchun kiring'), button('Kirish', () => go('login')), button('Ro‘yxatdan o‘tish', () => go('signup'), ghost: true)]);
    }
    return col([
      card(Row(children: [gem(40), const SizedBox(width: 12), text(admin ? 'Do‘kon egasi' : 'Mening hisobim', weight: FontWeight.w800)])),
      if (admin) button('Admin panel', () => go('admin')),
      button('Buyurtmalarim', () => go('orders'), ghost: true),
      button('Chiqish', () async {
        await app.run({'type': 'logout'});
        go('home');
      }, ghost: true),
      button('Hisobni o‘chirish', () {
        if (sure('account')) {
          act(() async {
            await app.deleteAccount();
            go('home');
            return '';
          });
        }
      }, ghost: true, tint: _tuRed),
    ]);
  }

  // ---- the owner's panel ----

  void editPack(_TuRow? pack) => setState(() {
        editing = pack;
        if (pack == null) return;
        for (final k in ['name', 'about', 'badge']) {
          ctl('pack_$k').text = _str(pack[k]);
        }
        ctl('pack_price').text = pack['price'] == null ? '' : '${_n(pack['price']).round()}';
        packKind = _str(pack['kind']).isEmpty ? 'olmos' : _str(pack['kind']);
        packStatus = _str(pack['status']).isEmpty ? 'Live' : _str(pack['status']);
      });

  Widget packForm(_TuRow pack) {
    final id = _str(pack['id']);
    return card(
      col([
        field('pack_name', 'Paket nomi, masalan 100 olmos'),
        pills(_tuKinds, packKind, (k) => packKind = k),
        field('pack_price', 'Narxi (so‘m)', number: true),
        field('pack_about', 'Izoh'),
        field('pack_badge', 'Belgi, masalan Ommabop'),
        pills(const [('Live', 'Sotuvda'), ('Hidden', 'Yashirilgan')], packStatus, (k) => packStatus = k),
        button('Saqlash', () => send('pack_save', {'id': id, 'name': box('pack_name'), 'kind': packKind, 'price': box('pack_price').replaceAll(' ', ''), 'about': box('pack_about'), 'badge': box('pack_badge'), 'status': packStatus}, after: () => editing = null)),
        if (id.isNotEmpty)
          button('O‘chirish', () {
            if (sure('pack $id')) send('pack_remove', {}, method: 'DELETE', id: id, after: () => editing = null);
          }, ghost: true, tint: _tuRed),
        button('Yopish', () => editPack(null), ghost: true),
      ], gap: 9),
      edge: accent,
    );
  }

  Widget settings() {
    const keys = [('title', 'Do‘kon nomi'), ('telegram', 'Telegram username (@siz)'), ('about', 'Do‘kon haqida'), ('pay', 'To‘lov ma’lumoti (karta raqami)'), ('hours', 'Ish vaqti')];
    final id = _str(info?['id']);
    return col([
      for (final (k, label) in keys) field('shop_$k', label, lines: k == 'about' || k == 'pay' ? 2 : 1),
      button('Saqlash', () {
        final body = {for (final (k, _) in keys) k: box('shop_$k')};
        if (body['title']!.isEmpty) body['title'] = shop;
        send(id.isEmpty ? 'info_add' : 'info_edit', body, method: id.isEmpty ? 'POST' : 'PUT', id: id.isEmpty ? null : id);
      }),
    ], gap: 9);
  }

  Widget adminView() {
    if (!admin) return col([empty('Bu bo‘lim faqat do‘kon egasi uchun'), button('Kirish', () => go('login'))]);
    final orders = rows('order_list');
    final pack = editing;
    return col([
      pills(const [('prices', 'Narxlar'), ('orders', 'Buyurtmalar'), ('shop', 'Sozlamalar')], part, (v) => part = v),
      if (part == 'shop') settings(),
      if (part == 'orders' && orders.isEmpty) empty('Hali buyurtma yo‘q'),
      if (part == 'orders')
        for (final o in orders) orderCard(o, true),
      if (part == 'prices' && pack != null) packForm(pack),
      if (part == 'prices' && pack == null) button('+ Yangi paket', () => editPack({})),
      if (part == 'prices' && pack == null)
        for (final x in packs)
          card(
            Row(children: [
              Expanded(child: col([text(_str(x['name']), weight: FontWeight.w800), muted(x['status'] == 'Hidden' ? 'Yashirilgan' : _tuKinds.where((k) => k.$1 == x['kind']).map((k) => k.$2).join())], gap: 1, cross: CrossAxisAlignment.start)),
              text(_tuSom(x['price']), weight: FontWeight.w800, color: accent),
              const SizedBox(width: 9),
              Icon(Icons.edit_outlined, size: 18, color: mut),
            ]),
            onTap: () => editPack(x),
          ),
    ]);
  }

  @override
  Widget build(BuildContext context) => switch (view) {
        'orders' => ordersView(),
        'contact' => contactView(),
        'profile' => profile(),
        'admin' => adminView(),
        _ => home(),
      };
}
