// The restaurant app components, driven by shared/restoViews.js. Mirrors web/src/RestoLeaves.jsx.
// The pieces and the list screens come from the clinic components (clinic_leaves.dart).
part of 'leaves.dart';

const _rsFlows = {'member_list', 'kitchen_list', 'order_list', 'item_list', 'ask_list', 'booking_list'};
typedef _RsLook = ({Color accent, Color base, List<Color> hero, Color soft, Color card, Color ink, Color mut, Color line, Color on, Color hink, String layout, bool serif, String photo, String head, String action, String stat, String statLabel});

Color _rsHex(Object? v) => Color(0xFF000000 | int.parse(_str(v).substring(1), radix: 16));

/// The designs from shared/restoApp.js. One with a layout is one kind of restaurant.
final Map<String, _RsLook> _rsLooks = {
  for (final l in (_rsData['looks'] as List).cast<Map>())
    _str(l['id']): (
      accent: _rsHex(l['accent']), base: _rsHex(l['color']), hero: [for (final c in l['hero'] as List) _rsHex(c)], soft: _rsHex(l['soft']),
      card: _rsHex(l['card']), ink: _rsHex(l['ink']), mut: _rsHex(l['mut']), line: _rsHex(l['line']), on: _rsHex(l['on']), hink: _rsHex(l['hink']),
      layout: _str(l['layout']), serif: l['serif'] == true, photo: _str(l['photo']), head: _str(l['head']), action: _str(l['action']), stat: _str(l['stat']), statLabel: _str(l['statLabel']),
    ),
};
const _rsSlots = ['12:30', '13:30', '14:30', '19:00', '19:30', '20:00', '20:30', '21:00', '21:30'];
const _rsRoles = {'user': 'Guest', 'waiter': 'Waiter', 'kitchen': 'Kitchen', 'admin': 'Owner'};
const _rsTones = {'New': _hxRed, 'Cooking': _hxAmber, 'Ready': _hxGreen, 'Served': Color(0xFF8A8F98), 'Cancelled': Color(0xFF8A8F98), 'Open': _hxAmber, 'Billed': Color(0xFF1F7AE0), 'Paid': _hxGreen};
const _rsNext = {'New': ('Cooking', 'Start cooking'), 'Cooking': ('Ready', 'Mark ready'), 'Ready': ('Served', 'Picked up')};
const _rsLinks = {
  'user': ['orders', 'bookings', 'offers', 'reviews', 'about'],
  'waiter': ['floor', 'bookings', 'orders'],
  'kitchen': ['kitchen', 'soldout'],
  'admin': ['reports', 'menuedit', 'tables', 'staff', 'expenses', 'stock', 'about'],
};
// Drawn plates: food, topping, garnish.
const _rsFood = [
  (Color(0xFFE8890C), Color(0xFFB33A12), Color(0xFFF7C948)), (Color(0xFFC9421E), Color(0xFFF2A03D), Color(0xFF3F8F3A)), (Color(0xFFF4E3B2), Color(0xFFD99A2B), Color(0xFF7A4A18)),
  (Color(0xFF7BAE3F), Color(0xFFE8E2C8), Color(0xFFC9421E)), (Color(0xFF6B3A1E), Color(0xFFB5652B), Color(0xFFF2E2C4)), (Color(0xFFF2B8C6), Color(0xFFC0392B), Color(0xFFFFF1E6)),
];

final Map<String, dynamic> _rsData = jsonDecode(_rsConfig) as Map<String, dynamic>;
_HxRow? _rsViewOf(String id) => (_rsData['views'] as Map)[id] as _HxRow?;

/// What the guest or waiter is doing right now.
String _rsSeat = '', _rsDish = '', _rsTable = '';
final _rsCart = <String, int>{};

Widget? _restoLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  if (type != 'rshome' && type != 'rsview') return null;
  final view = type == 'rshome' ? 'home' : _s(p, 'view', 'menu');
  final look = _s(p, 'look', 'saffron');
  final base = _rsLooks[look] ?? _rsLooks['saffron']!;
  // The accent of the design, until the owner picks another colour.
  final color = _c(p, 'color') ?? (primary.toARGB32() == base.base.toARGB32() ? base.accent : primary);
  return _Resto(key: ValueKey('rs $view'), view: view, look: look, env: env, color: color, place: _s(p, 'place', 'Saffron Table'));
}

class _RsPlate extends CustomPainter {
  const _RsPlate(this.food);
  final (Color, Color, Color) food;
  @override
  void paint(Canvas canvas, Size size) {
    final (a, b, c) = food;
    canvas.scale(size.width / 60);
    void dot(double x, double y, double r, Color color) => canvas.drawCircle(Offset(x, y), r, Paint()..color = color);
    dot(30, 32, 27, const Color(0x33000000));
    dot(30, 29, 27, const Color(0xFFFBF7F0));
    dot(30, 29, 20, a);
    dot(23, 25, 8, b);
    dot(37, 32, 9, b.withValues(alpha: 0.8));
    dot(34, 21, 5, c);
    dot(24, 36, 4, c);
    canvas.drawPath(Path()..moveTo(29, 27)..quadraticBezierTo(34, 19, 38, 24)..quadraticBezierTo(35, 31, 29, 27)..close(), Paint()..color = const Color(0xFF2F8F4E));
  }

  @override
  bool shouldRepaint(_RsPlate old) => old.food != food;
}

class _Resto extends _Clinic {
  const _Resto({super.key, required super.view, required super.look, required super.env, required super.color, required this.place});
  final String place;
  @override
  State<_Clinic> createState() => _RestoState();
}

class _RestoState extends _ClinicState {
  bool vegOnly = false, filled = false;
  String get place => (widget as _Resto).place;
  _RsLook get tone => _rsLooks[widget.look] ?? _rsLooks['saffron']!;
  @override
  ({List<Color> hero, Color soft, Color card, Color ink, Color mut, Color line}) get skin => (hero: tone.hero, soft: tone.soft, card: tone.card, ink: tone.ink, mut: tone.mut, line: tone.line);
  @override
  Color get onAccent => color.toARGB32() == tone.accent.toARGB32() ? tone.on : Colors.white;
  @override
  Color get onHero => tone.hink;
  @override
  _HxRow get config => _rsViewOf(view) ?? const {};
  @override
  List<Widget> get listHead => [top('${config['title'] ?? ''}')];

  _HxRow? get openOrder => rows('order_list').where((o) => o['seat'] == _rsTable && (o['status'] == 'Open' || o['status'] == 'Billed')).firstOrNull;

  @override
  List<String> get needs => switch (view) {
        'home' => ['dish_list', 'offer_list', 'booking_list', if (role == 'admin' || role == 'waiter') 'order_list', if (role == 'kitchen' || role == 'admin') 'kitchen_list'],
        'menu' || 'dish' || 'soldout' => ['dish_list'],
        'cart' => ['dish_list', 'seat_list'],
        'track' => ['order_list', 'item_list'],
        'floor' => ['seat_list', 'order_list', 'booking_list', 'ask_list'],
        'table' => ['order_list', 'item_list'],
        'kitchen' => ['kitchen_list'],
        'reports' => ['order_list', 'item_list', 'expense_list'],
        'reserve' || 'profile' => [],
        _ => config.isEmpty ? [] : [_str(config['api'])],
      };

  @override
  Future<List<_HxRow>> fetch(String name) async {
    if (!_rsFlows.contains(name)) return (await AppData.instance.page(name, {'limit': '200'})).items;
    var body = <String, dynamic>{};
    if (name == 'item_list' && view == 'table') {
      // The table's own lines: the order has to be known first.
      data['order_list'] = await fetch('order_list');
      final order = openOrder;
      if (order == null) return [];
      body = {'order': order['id']};
    }
    final res = await AppData.instance.api(name, method: 'POST', body: body, quiet: true);
    return [for (final r in (res as Map)['items'] as List? ?? const []) (r as Map).cast<String, dynamic>()];
  }

  // ---- pieces ----

  Widget top(String title, {String to = 'home', Widget? end}) => Row(children: [
        SizedBox(width: 40, height: 40, child: card(Icon(Icons.chevron_left, color: skin.ink), onTap: () => go(to), pad: EdgeInsets.zero)),
        const SizedBox(width: 12),
        Expanded(child: text(title, size: 19, weight: FontWeight.w800)),
        if (end != null) end,
      ]);

  Widget plate(Object? name, [double size = 64, String photo = '', double round = 18]) {
    final drawn = CustomPaint(size: Size(size * 0.86, size * 0.86), painter: _RsPlate(_rsFood[_str(name).codeUnits.fold<int>(0, (s, c) => s + c) % 6]));
    return ClipRRect(
      borderRadius: BorderRadius.circular(round),
      child: Container(
        width: size,
        height: size,
        color: skin.soft,
        alignment: Alignment.center,
        child: photo.isEmpty ? drawn : Image.network(photo, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, __, ___) => drawn),
      ),
    );
  }

  Widget veg(Object? kind) {
    final c = kind == 'Non-veg' ? const Color(0xFFD0453A) : const Color(0xFF1F9D55);
    return Container(
      width: 12,
      height: 12,
      margin: const EdgeInsets.only(right: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(border: Border.all(color: c, width: 1.5), borderRadius: BorderRadius.circular(3)),
      child: Container(width: 6, height: 6, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
    );
  }

  void step(String id, int by) => setState(() {
        final n = math.max(0, math.min(20, (_rsCart[id] ?? 0) + by));
        if (n == 0) {
          _rsCart.remove(id);
        } else {
          _rsCart[id] = n;
        }
      });

  Widget stepper(_HxRow d) {
    final id = _str(d['id']), qty = _rsCart[id] ?? 0;
    if (d['status'] == 'Sold out') return const Text('Sold out', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _hxRed));
    if (qty == 0) {
      return OutlinedButton(
        onPressed: () => step(id, 1),
        style: OutlinedButton.styleFrom(foregroundColor: color, backgroundColor: skin.card, side: BorderSide(color: color, width: 1.5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)), minimumSize: const Size(84, 34), padding: EdgeInsets.zero),
        child: const Text('ADD +', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
      );
    }
    Widget tap(String label, int by) => InkWell(onTap: () => step(id, by), child: SizedBox(width: 32, height: 34, child: Center(child: Text(label, style: TextStyle(color: onAccent, fontWeight: FontWeight.w800, fontSize: 15)))));
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(11),
      child: Row(mainAxisSize: MainAxisSize.min, children: [tap('−', -1), Text('$qty', style: TextStyle(color: onAccent, fontWeight: FontWeight.w800)), tap('+', 1)]),
    );
  }

  Widget dishCard(_HxRow d) => card(
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: col([
              if (_str(d['tag']).isNotEmpty) text('★ ${_str(d['tag']).toUpperCase()}', size: 9.5, weight: FontWeight.w800, ink: color),
              Row(children: [veg(d['veg']), Expanded(child: text(_str(d['title']), size: 14, weight: FontWeight.w800))]),
              text(_hxMoney(d['price']), size: 14, weight: FontWeight.w800),
              sub(_str(d['about'])),
            ], gap: 3),
          ),
          const SizedBox(width: 10),
          Column(children: [plate(d['title'], 90, _str(d['photo'])), const SizedBox(height: 6), stepper(d)]),
        ]),
        onTap: () {
          _rsDish = _str(d['id']);
          go('dish');
        },
      );

  List<(_HxRow, int)> get cartList => [
        for (final e in _rsCart.entries)
          if (rows('dish_list').where((d) => d['id'] == e.key).firstOrNull != null) (rows('dish_list').firstWhere((d) => d['id'] == e.key), e.value),
      ];

  num get cartTotal => cartList.fold<num>(0, (t, x) => t + _n(x.$1['price']) * x.$2);

  Widget? cartBar() => cartList.isEmpty ? null : button('${cartList.fold<int>(0, (t, x) => t + x.$2)} items · ${_hxMoney(cartTotal)}    View cart ›', () => go('cart'), height: 52);

  Widget bill(List<(String, String, bool)> lines) => card(col([
        for (final (label, value, strong) in lines)
          Row(children: [
            Expanded(child: text(label, size: strong ? 17 : 13, weight: strong ? FontWeight.w800 : FontWeight.w500, ink: strong ? skin.ink : skin.mut)),
            text(value, size: strong ? 17 : 13, weight: FontWeight.w800),
          ]),
      ], gap: 6));

  Future<String> send(String name, Map<String, dynamic> body) async {
    final res = await call(name, body);
    clear();
    return _str(res['message']);
  }

  List<Widget> lines(List<_HxRow> list, bool staff) => [
        for (final l in list)
          card(Row(children: [
            plate(l['title'], 46),
            const SizedBox(width: 11),
            Expanded(child: col([text('${l['title']} × ${l['qty']}', weight: FontWeight.w800), sub(_str(l['note']).isEmpty ? _hxMoney(l['amount']) : '${_hxMoney(l['amount'])} · ${l['note']}')], gap: 0)),
            badge(_str(l['status']), _rsTones[l['status']] ?? color),
            if (staff && l['status'] == 'Ready') Padding(padding: const EdgeInsets.only(left: 6), child: button('Served', () => act(() => send('item_status', {'id': l['id'], 'status': 'Served'})), height: 34)),
            if (l['status'] == 'New') IconButton(onPressed: () => act(() => send('item_status', {'id': l['id'], 'status': 'Cancelled'})), icon: const Icon(Icons.close, size: 18, color: _hxRed)),
          ])),
      ];

  Widget white(String label, String to) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: FilledButton(onPressed: () => go(to), style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0D0F14), foregroundColor: Colors.white), child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5))),
      );

  // ---- screens ----

  @override
  Widget home() {
    final dishes = rows('dish_list'), orders = rows('order_list'), kitchen = rows('kitchen_list'), bookings = rows('booking_list');
    final today = _hxDay(DateTime.now());
    final sales = orders.where((o) => o['day'] == today && o['status'] == 'Paid').fold<num>(0, (t, o) => t + _n(o['total']));
    final busyTables = orders.where((o) => o['status'] == 'Open' || o['status'] == 'Billed').length;
    final next = bookings.where((b) => _str(b['day']).compareTo(today) >= 0 && b['status'] != 'Cancelled' && b['status'] != 'Seated').firstOrNull;
    final kinds = {for (final d in dishes) if (_str(d['category']).isNotEmpty) _str(d['category'])};
    final offer = rows('offer_list').firstOrNull;
    final first = _str(me?['name']).split(' ').first;
    final tiles = ((_rsData['tiles'] as Map)[role] ?? (_rsData['tiles'] as Map)['user']) as List;
    final guest = role == 'user';
    final bar = guest ? cartBar() : null;
    final tileGrid = grid([
      for (final id in tiles)
        () {
          final v = (_rsViewOf('$id') ?? (_rsData['screens'] as Map)['$id']) as Map?;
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
    ], 4, gap: 8, height: 98);
    final offerCard = offer == null ? null : card(line(icon('gift'), _str(offer['title']), _str(offer['about'])), onTap: () => go('offers'), edge: color);
    if (guest && tone.layout.isNotEmpty) return kindHome(dishes, first.isEmpty ? 'there' : first, tileGrid, offerCard, bar);
    return col([
      Row(children: [
        face(me?['name'], 46),
        const SizedBox(width: 12),
        Expanded(child: col([sub(guest ? place : '$place · ${_rsRoles[role]}'), text('Hi, ${first.isEmpty ? 'there' : first}', size: 19, weight: FontWeight.w800)], gap: 0)),
        if (guest && next != null) button('Table · ${next['time']}', () => go('bookings'), ghost: true, height: 34),
      ]),
      if (guest) hero('Now serving', 'Good food, no waiting', [Row(children: [white('Book a table', 'reserve'), const Spacer(), plate('Paneer Tikka', 96, '', 48)])]),
      if (role == 'admin' || role == 'waiter')
        hero(role == 'admin' ? 'Sales today' : 'Right now', role == 'admin' ? _hxMoney(sales) : '$busyTables tables busy', [
          text(role == 'admin' ? '$busyTables tables busy' : '${bookings.where((b) => b['day'] == today).length} bookings today', size: 12.5, ink: onHero),
          white('Open floor', 'floor'),
        ]),
      if (role == 'kitchen') hero('Kitchen', '${kitchen.where((l) => l['status'] == 'New').length} new dishes', [text('${kitchen.where((l) => l['status'] == 'Cooking').length} cooking', size: 12.5, ink: onHero), white('Open orders', 'kitchen')]),
      if (guest && kinds.isNotEmpty)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final k in kinds)
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: InkWell(onTap: () => go('menu'), child: Column(children: [plate(k, 60, '', 30), const SizedBox(height: 6), text(k, size: 11, weight: FontWeight.w700)])),
              ),
          ]),
        ),
      tileGrid,
      if (offerCard != null) offerCard,
      if (guest && dishes.any((d) => _str(d['tag']).isNotEmpty)) head('Bestsellers'),
      if (guest)
        for (final d in dishes.where((d) => _str(d['tag']).isNotEmpty).take(3)) dishCard(d),
      if (bar != null) bar,
    ]);
  }

  TextStyle heading(double size, [Color? ink]) => TextStyle(fontFamily: tone.serif ? 'serif' : null, fontSize: size, fontWeight: tone.serif ? FontWeight.w500 : FontWeight.w800, color: ink ?? skin.ink, height: 1.2);

  Widget pic(String src, {double? width, double? height, BorderRadius round = BorderRadius.zero, Widget? child}) => ClipRRect(
        borderRadius: round,
        child: Container(
          width: width ?? double.infinity,
          height: height,
          color: skin.soft,
          child: Stack(fit: StackFit.expand, children: [
            if (src.isNotEmpty) Image.network(src, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()),
            if (child != null) child,
          ]),
        ),
      );

  Widget one(String v, TextStyle style) => Text(v, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);

  /// What a guest sees first, laid out for this kind of restaurant. Mirrors KindHome in RestoLeaves.jsx.
  Widget kindHome(List<_HxRow> dishes, String name, Widget tileGrid, Widget? offerCard, Widget? bar) {
    final picks = [...dishes.where((d) => _str(d['tag']).isNotEmpty), ...dishes.where((d) => _str(d['tag']).isEmpty)];
    final hero = 'https://images.unsplash.com/photo-${tone.photo}?auto=format&fit=crop&w=700&q=70';
    void open(_HxRow d) {
      _rsDish = _str(d['id']);
      go('dish');
    }

    final bold = TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: skin.ink);
    Widget cta() => button(tone.action, () => go(tone.action == 'Reserve a table' ? 'reserve' : 'menu'));
    final hello = Row(children: [
      Expanded(child: col([sub('Hi, $name'), Text(place, style: heading(19))], gap: 0)),
      SizedBox(width: 44, height: 44, child: card(Icon(Icons.person_outline, size: 20, color: color), onTap: () => go('profile'), pad: EdgeInsets.zero)),
    ]);
    Widget thin(_HxRow d) => InkWell(
          onTap: () => open(d),
          child: Container(
            padding: const EdgeInsets.only(bottom: 9),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: skin.line))),
            child: Row(children: [
              Expanded(child: col([one(_str(d['title']), bold), sub(_str(d['category']))], gap: 0)),
              Text(_hxMoney(d['price']), style: heading(16)),
            ]),
          ),
        );

    final List<Widget> body;
    switch (tone.layout) {
      case 'photo':
        body = [
          pic(hero, height: 230, round: BorderRadius.circular(24), child: Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x59000000), Color(0x0D000000), Color(0xCC000000)], stops: [0, 0.4, 1])),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              text('Hi, $name', size: 11.5, ink: Colors.white),
              Text(place, style: heading(19, Colors.white)),
              const Spacer(),
              Text(tone.head, style: heading(23, Colors.white)),
              const SizedBox(height: 10),
              cta(),
            ]),
          )),
          tileGrid,
          if (offerCard != null) offerCard,
          head('Favourites'),
          for (final d in picks.take(3))
            card(
              Row(children: [
                pic(_str(d['photo']), width: 52, height: 52, round: BorderRadius.circular(14)),
                const SizedBox(width: 12),
                Expanded(child: col([one(_str(d['title']), bold), sub(_str(d['category']))], gap: 0)),
                Text(_hxMoney(d['price']), style: bold),
              ]),
              onTap: () => open(d),
              pad: const EdgeInsets.all(9),
            ),
        ];
      case 'market':
        body = [
          hello,
          card(sub('Search the menu'), onTap: () => go('menu')),
          card(
            SizedBox(
              height: 150,
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text(tone.head, maxLines: 3, overflow: TextOverflow.ellipsis, style: heading(16)),
                      cta(),
                    ]),
                  ),
                ),
                pic(hero, width: 112, height: 150),
              ]),
            ),
            pad: EdgeInsets.zero,
          ),
          tileGrid,
          if (offerCard != null) offerCard,
          head('From the kitchen'),
          grid([
            for (final d in picks.take(4))
              card(
                Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  pic(_str(d['photo']), height: 96),
                  Padding(padding: const EdgeInsets.fromLTRB(10, 8, 10, 8), child: col([one(_str(d['title']), bold), text(_hxMoney(d['price']), size: 12.5, weight: FontWeight.w800, ink: color)], gap: 0)),
                ]),
                onTap: () => open(d),
                pad: EdgeInsets.zero,
              ),
          ], 2),
        ];
      case 'desk':
        body = [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(26)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              text('Hi, $name', size: 12, ink: onAccent),
              Text(place, style: heading(19, onAccent)),
              const SizedBox(height: 16),
              Text(tone.stat, style: heading(30, onAccent)),
              text(tone.statLabel, size: 12, ink: onAccent),
            ]),
          ),
          tileGrid,
          if (offerCard != null) offerCard,
          Text(tone.head, style: heading(16)),
          for (final (i, d) in picks.take(4).indexed)
            InkWell(
              onTap: () => open(d),
              child: Row(children: [
                Container(width: 3, height: 34, decoration: BoxDecoration(color: i == 0 ? color : skin.line, borderRadius: BorderRadius.circular(3))),
                const SizedBox(width: 10),
                Expanded(child: col([one(_str(d['title']), bold), sub(_str(d['category']))], gap: 0)),
                Text(_hxMoney(d['price']), style: bold),
              ]),
            ),
          cta(),
        ];
      case 'poster':
        final shot = picks.where((d) => _str(d['photo']).isNotEmpty).toList();
        body = [
          hello,
          Text(tone.head, style: heading(30)),
          if (picks.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final d in (shot.isEmpty ? picks : shot).take(4))
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: InkWell(
                      onTap: () => open(d),
                      child: pic(_str(d['photo']), width: 172, height: 196, round: BorderRadius.circular(22), child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Container(
                          width: double.infinity,
                          margin: const EdgeInsets.all(8),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(color: skin.card, borderRadius: BorderRadius.circular(14)),
                          child: col([one(_str(d['title']), bold), text(_hxMoney(d['price']), size: 12.5, weight: FontWeight.w800, ink: color)], gap: 0),
                        ),
                      )),
                    ),
                  ),
              ]),
            ),
          tileGrid,
          if (offerCard != null) offerCard,
          for (final d in picks.skip(4).take(3)) thin(d),
          cta(),
        ];
      default:
        body = [
          Text(place, textAlign: TextAlign.center, style: heading(18)),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: pic(hero, height: 205, round: const BorderRadius.vertical(top: Radius.circular(160), bottom: Radius.circular(12)))),
          Text(tone.head, textAlign: TextAlign.center, style: heading(21)),
          Center(child: cta()),
          tileGrid,
          if (offerCard != null) offerCard,
          for (final d in picks.take(4))
            InkWell(
              onTap: () => open(d),
              child: Row(children: [
                Expanded(child: one(_str(d['title']), bold)),
                Text(_hxMoney(d['price']), style: bold),
              ]),
            ),
        ];
    }
    return col([...body, if (bar != null) bar], gap: 12);
  }

  Widget menu() {
    final dishes = rows('dish_list');
    final kinds = {for (final d in dishes) if (_str(d['category']).isNotEmpty) _str(d['category'])};
    final shown = dishes.where((d) => (chip.isEmpty || d['category'] == chip) && (!vegOnly || d['veg'] != 'Non-veg') && '${d['title']} ${d['about']}'.toLowerCase().contains(search.toLowerCase())).toList();
    final bar = cartBar();
    return col([
      top('Our menu', end: button('Veg only', () => setState(() => vegOnly = !vegOnly), ghost: !vegOnly, ink: vegOnly ? const Color(0xFF1F9D55) : null, height: 36)),
      TextField(onChanged: (v) => setState(() => search = v), decoration: deco('Search dishes'), style: TextStyle(fontSize: 13, color: skin.ink)),
      chips([('', 'All'), for (final k in kinds) (k, k)], chip, (v) => chip = v),
      if (bar != null) bar,
      if (ready && shown.isEmpty) empty('food', 'No dishes found'),
      for (final d in shown) dishCard(d),
      if (bar != null && shown.length > 3) bar,
    ]);
  }

  Widget dish() {
    final d = rows('dish_list').where((x) => x['id'] == _rsDish).firstOrNull ?? rows('dish_list').firstOrNull;
    if (d == null) return col([top('Dish', to: 'menu'), empty('food', 'Choose a dish from the menu')]);
    final bar = cartBar();
    return col([
      top('', to: 'menu'),
      Center(child: plate(d['title'], 240, _str(d['photo']), 32)),
      Row(children: [veg(d['veg']), Expanded(child: text(_str(d['title']), size: 22, weight: FontWeight.w800))]),
      sub([_str(d['category']), if (_str(d['tag']).isNotEmpty) '★ ${d['tag']}'].join(' · ')),
      sub(_str(d['about'])),
      card(Row(children: [Expanded(child: text(_hxMoney(d['price']), size: 24, weight: FontWeight.w800)), stepper(d)])),
      if (bar != null) bar,
    ]);
  }

  Widget cart() {
    final list = cartList;
    return col([
      top('Your order', to: 'menu'),
      if (list.isEmpty) ...[empty('box', 'Your cart is empty'), button('Open the menu', () => go('menu'))],
      for (final (d, _) in list) card(line(plate(d['title'], 50, _str(d['photo'])), _str(d['title']), '${_hxMoney(d['price'])} each', stepper(d))),
      if (list.isNotEmpty) ...[
        head('Your table'),
        chips([for (final t in rows('seat_list')) (_str(t['title']), _str(t['title']).replaceAll('Table ', 'T'))], _rsSeat, (v) => _rsSeat = v),
        field('note', 'Note for the kitchen'),
        bill([('Total', _hxMoney(cartTotal), true), ('Tax is added on the bill', '', false)]),
        button(
          _rsSeat.isEmpty ? 'Choose your table' : 'Send to kitchen',
          _rsSeat.isEmpty
              ? null
              : () => act(() async {
                    var said = '';
                    for (final (d, qty) in list) {
                      said = _str((await call('order_add', {'seat': _rsSeat, 'dish': d['id'], 'qty': qty, 'note': box('note')}))['message']);
                      _rsCart.remove(d['id']);
                    }
                    _rsTable = _rsSeat;
                    clear();
                    go(role == 'user' ? 'track' : 'table');
                    return said;
                  }),
          height: 52,
        ),
      ],
    ]);
  }

  Widget track() {
    final mine = rows('order_list').where((o) => o['guest'] == me?['uid'] && o['status'] != 'Paid' && o['status'] != 'Cancelled').firstOrNull;
    if (mine == null) return col([top('My order'), empty('clock', 'Order from the menu and follow it here'), button('Open the menu', () => go('menu'))]);
    final own = rows('item_list').where((l) => l['order'] == mine['id']).toList();
    final going = own.where((l) => l['status'] != 'Cancelled').toList();
    final stage = going.isEmpty
        ? 0
        : going.every((l) => l['status'] == 'Served')
            ? 4
            : going.any((l) => l['status'] == 'Ready')
                ? 3
                : going.any((l) => l['status'] == 'Cooking')
                    ? 2
                    : 1;
    return col([
      top('My order'),
      hero(_str(mine['seat']), const ['Order received', 'Order received', 'Being cooked 🍳', 'Ready to serve 🛎', 'Enjoy your meal'][stage], [
        const SizedBox(height: 14),
        Row(children: [for (var i = 1; i <= 4; i++) Expanded(child: Container(height: 6, margin: const EdgeInsets.only(right: 6), decoration: BoxDecoration(color: onHero.withValues(alpha: i <= stage ? 1 : 0.25), borderRadius: BorderRadius.circular(9))))]),
      ]),
      ...lines(own, false),
      bill([('Items', _hxMoney(mine['subtotal']), false), if (_n(mine['discount']) > 0) ('Discount', '−${_hxMoney(mine['discount'])}', false), ('GST', _hxMoney(mine['tax']), false), ('To pay', _hxMoney(mine['total']), true)]),
      Row(children: [
        Expanded(child: button('Call waiter', () => act(() => send('ask_add', {'seat': mine['seat'], 'kind': 'Waiter'})), ghost: true)),
        const SizedBox(width: 9),
        Expanded(child: button('Ask for bill', () => act(() => send('bill_ask', {'id': mine['id']})))),
      ]),
      button('+ Add more dishes', () {
        _rsSeat = _str(mine['seat']);
        go('menu');
      }, ghost: true),
    ]);
  }

  Widget reserve() {
    final guests = chosen['guests'] ?? '2', when = chosen['when'] ?? 'Today', time = chosen['time'] ?? '', area = chosen['area'] ?? 'Indoor';
    final day = _hxDay(DateTime.now().add(Duration(days: const ['Today', 'Tomorrow', 'Day after'].indexOf(when))));
    return col([
      top('Book a table'),
      hero('Reserve', '$guests guests · $when${time.isEmpty ? '' : ' · $time'}', [text('${_hxNice(day)} · $area', size: 12.5, ink: onHero)]),
      head('Guests'),
      chips([for (final n in const ['2', '3', '4', '5', '6', '8', '10']) (n, n)], guests, (v) => chosen['guests'] = v),
      head('Day'),
      chips([for (final x in const ['Today', 'Tomorrow', 'Day after']) (x, x)], when, (v) => chosen['when'] = v),
      head('Time'),
      grid([for (final t in _rsSlots) button(t, () => setState(() => chosen['time'] = t), ghost: time != t)], 3, gap: 8),
      head('Where'),
      chips([for (final x in const ['Indoor', 'Window', 'Outdoor', 'Family']) (x, x)], area, (v) => chosen['area'] = v),
      field('occasion', 'Occasion or request'),
      button(
        time.isEmpty ? 'Pick a time' : 'Request table',
        time.isEmpty
            ? null
            : () => act(() async {
                  final said = await send('book', {'guests': guests, 'when': when, 'time': time, 'area': area, 'note': box('occasion')});
                  go('bookings');
                  return said;
                }),
        height: 52,
      ),
    ]);
  }

  Widget floor() {
    final seats = rows('seat_list');
    final orders = rows('order_list').where((o) => o['status'] == 'Open' || o['status'] == 'Billed').toList();
    final today = _hxDay(DateTime.now());
    return col([
      top('Floor'),
      stats([('${orders.length} / ${seats.length}', 'Tables busy'), ('${rows('booking_list').where((b) => b['day'] == today && b['status'] == 'Confirmed').length}', 'Bookings today')]),
      grid([
        for (final t in seats)
          () {
            final o = orders.where((x) => x['seat'] == t['title']).firstOrNull;
            final billed = o?['status'] == 'Billed';
            final ink = o == null ? _hxGreen : billed ? const Color(0xFF1F7AE0) : color;
            return card(
              Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                text(_str(t['title']).replaceAll('Table ', 'T'), size: 19, weight: FontWeight.w800),
                sub(o == null ? '${t['seats']} seats' : _hxMoney(o['total'])),
                text(o == null ? 'Free' : billed ? 'Bill' : 'Busy', size: 10, weight: FontWeight.w800, ink: ink),
              ]),
              onTap: () {
                _rsTable = _str(t['title']);
                go('table');
              },
              pad: const EdgeInsets.all(3),
              edge: o == null ? null : ink,
            );
          }(),
      ], 3, height: 104),
      if (rows('ask_list').isNotEmpty) head('Table calls'),
      for (final c in rows('ask_list'))
        card(line(icon('bell'), _str(c['seat']), c['kind'] == 'Bill' ? 'Wants the bill' : 'Is calling a waiter', button('Done', () => act(() => send('ask_done', {'id': c['id']})), height: 36))),
    ]);
  }

  Widget table() {
    final order = openOrder;
    return col([
      top(_rsTable.isEmpty ? 'Table' : _rsTable, to: 'floor', end: order == null ? null : badge(_str(order['status']), _rsTones[order['status']] ?? color)),
      if (_rsTable.isEmpty) empty('home', 'Choose a table on the floor'),
      if (_rsTable.isNotEmpty && ready && order == null) empty('home', 'This table is free'),
      if (order != null) ...lines(rows('item_list').where((l) => l['order'] == order['id']).toList(), true),
      if (_rsTable.isNotEmpty)
        button('+ Take order', () {
          _rsSeat = _rsTable;
          go('menu');
        }),
      if (order != null) ...[
        bill([('Items', _hxMoney(order['subtotal']), false), ('Discount', '−${_hxMoney(order['discount'])}', false), ('GST', _hxMoney(order['tax']), false), ('To collect', _hxMoney(order['total']), true)]),
        Row(children: [
          Expanded(child: field('discount', 'Discount (₹)', number: true)),
          const SizedBox(width: 8),
          button('Make bill', () => act(() => send('order_bill', {'id': order['id'], 'discount': box('discount')})), ghost: true),
        ]),
        chips(const [('Cash', 'Cash'), ('UPI', 'UPI'), ('Card', 'Card')], chosen['pay'] ?? 'Cash', (v) => chosen['pay'] = v),
        button('Mark paid and free the table', () => act(() => send('order_pay', {'id': order['id'], 'pay': chosen['pay'] ?? 'Cash'})), height: 52),
      ],
    ]);
  }

  Widget kitchen() {
    final all = rows('kitchen_list');
    final groups = <String>{for (final l in all) '${l['seat']}|${l['status']}'}.map((k) => k.split('|')).where((g) => _rsNext.containsKey(g[1]) && (chip.isEmpty || g[1] == chip)).toList();
    return col([
      top('Kitchen', end: badge('${all.length} dishes', color)),
      chips([('', 'All'), for (final k in const ['New', 'Cooking', 'Ready']) (k, '$k ${all.where((l) => l['status'] == k).length}')], chip, (v) => chip = v),
      if (ready && groups.isEmpty) empty('flame', 'No orders waiting'),
      for (final g in groups)
        () {
          final seat = g[0], status = g[1];
          final list = all.where((l) => l['seat'] == seat && l['status'] == status).toList();
          return card(
            col([
              Row(children: [Expanded(child: text(seat, size: 18, weight: FontWeight.w800)), badge(status, _rsTones[status] ?? color)]),
              for (final l in list) ...[
                Divider(height: 1, color: skin.line),
                col([text('${l['qty']} × ${l['title']}', size: 14, weight: FontWeight.w700), if (_str(l['note']).isNotEmpty) sub(_str(l['note']))], gap: 0),
              ],
              button(_rsNext[status]!.$2, () => act(() async {
                    for (final l in list) {
                      await call('item_status', {'id': l['id'], 'status': _rsNext[status]!.$1});
                    }
                    return 'Saved';
                  })),
            ], gap: 8),
            edge: _rsTones[status],
          );
        }(),
    ]);
  }

  Widget soldout() => col([
        top('Sold out'),
        for (final d in rows('dish_list'))
          card(line(
            plate(d['title'], 48, _str(d['photo'])),
            _str(d['title']),
            d['status'] == 'Sold out' ? 'Sold out' : 'Available',
            button(
              d['status'] == 'Sold out' ? 'Back in' : 'Sold out',
              () => act(() => send('dish_status', {'id': d['id'], 'status': d['status'] == 'Sold out' ? 'Available' : 'Sold out'})),
              ghost: d['status'] != 'Sold out',
              height: 36,
            ),
          )),
      ]);

  @override
  Widget reports() {
    final paid = rows('order_list').where((o) => o['status'] == 'Paid').toList();
    final today = _hxDay(DateTime.now());
    final month = today.substring(0, 7);
    num sum(Iterable<_HxRow> l, String k) => l.fold<num>(0, (t, r) => t + _n(r[k]));
    final todays = paid.where((o) => o['day'] == today).toList(), months = paid.where((o) => _str(o['day']).startsWith(month)).toList();
    final week = [
      for (var i = 6; i >= 0; i--)
        () {
          final d = DateTime.now().subtract(Duration(days: i));
          return (const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][d.weekday - 1], sum(paid.where((o) => o['day'] == _hxDay(d)), 'total'));
        }(),
    ];
    final most = week.fold<num>(1, (m, w) => math.max(m, w.$2));
    final count = <String, num>{};
    for (final l in rows('item_list').where((l) => l['status'] != 'Cancelled')) {
      count[_str(l['title'])] = (count[_str(l['title'])] ?? 0) + _n(l['qty']);
    }
    final best = count.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return col([
      top('Reports'),
      hero('Sales today', _hxMoney(sum(todays, 'total')), [text('${todays.length} ${todays.length == 1 ? 'bill' : 'bills'} paid', size: 12.5, ink: onHero)]),
      stats([
        (_hxMoney(sum(months, 'total')), 'This month'),
        (_hxMoney(sum(rows('expense_list').where((e) => _str(e['day']).startsWith(month)), 'amount')), 'Expenses'),
        (_hxMoney(months.isEmpty ? 0 : sum(months, 'total') / months.length), 'Average bill'),
        ('${months.length}', 'Bills this month'),
      ]),
      head('Sales, last 7 days'),
      card(SizedBox(
        height: 112,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final (label, v) in week)
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Container(height: 4 + v / most * 82, margin: const EdgeInsets.symmetric(horizontal: 4), decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), gradient: LinearGradient(colors: skin.hero, begin: Alignment.topCenter, end: Alignment.bottomCenter))),
                sub(label),
              ]),
            ),
        ]),
      )),
      head('Best sellers'),
      for (final e in best.take(5)) card(line(plate(e.key, 44), e.key, '', text('${e.value.round()} sold', weight: FontWeight.w800))),
    ]);
  }

  @override
  Widget profile() {
    const keys = [('name', 'Name'), ('phone', 'Mobile')];
    if (!filled && me != null) {
      for (final (k, _) in keys) {
        boxes.putIfAbsent(k, TextEditingController.new).text = _str(me?[k]);
      }
      filled = true;
    }
    return col([
      hero(_rsRoles[role] ?? '', _str(me?['name']).isEmpty ? 'My profile' : _str(me?['name']), [text(_str(me?['email']), size: 12, ink: onHero)], true),
      for (final id in _rsLinks[role] ?? _rsLinks['user']!)
        () {
          final v = (_rsViewOf(id) ?? (_rsData['screens'] as Map)[id]) as Map?;
          return card(Row(children: [icon(_str(v?['icon']), 38), const SizedBox(width: 12), Expanded(child: text(_str(v?['title']), weight: FontWeight.w700)), text('›', size: 18, ink: color)]), onTap: () => go(id));
        }(),
      head('My details'),
      for (final (k, label) in keys) field(k, label, number: k == 'phone'),
      button('Save', () => act(() async => _str((await call('me_save', {for (final (k, _) in keys) k: box(k)}))['message']))),
      button('Log out', () async {
        _rsSeat = _rsDish = _rsTable = '';
        _rsCart.clear();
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
        'menu' => menu(),
        'dish' => dish(),
        'cart' => cart(),
        'track' => track(),
        'reserve' => reserve(),
        'floor' => floor(),
        'table' => table(),
        'kitchen' => kitchen(),
        'soldout' => soldout(),
        'reports' => reports(),
        'profile' => profile(),
        _ => config.isEmpty ? const SizedBox.shrink() : list(),
      };
}
