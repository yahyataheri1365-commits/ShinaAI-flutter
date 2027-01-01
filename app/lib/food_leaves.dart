// The food delivery components: data-bound blocks for the fixed food backend. Mirrors web/src/FoodLeaves.jsx.
part of 'leaves.dart';

const _fdGreen = Color(0xFF15803D);
const _fdAmber = Color(0xFFF59E0B);

const _fdParts = {'fdoffers', 'fdcoupons', 'fdcuisines', 'fdrestaurants', 'fddishes', 'fdmenu', 'fddish', 'fdcartbar', 'fdcart', 'fdorders', 'fdorder', 'fdrider', 'fdaccount', 'fdnotices', 'fdsupport', 'fdreport', 'fdreviews'};

Widget? _foodLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  if (!_fdParts.contains(type)) return null;
  return _Food(key: ValueKey('$type ${p['source']} ${p['admin']}'), type: type, p: p, env: env, color: _c(p, 'color') ?? primary);
}

/// What was tapped, one per kind: going into a dish and back must not lose the restaurant.
final _fdPick = <String, Map<String, dynamic>>{};

typedef _FdRows = List<Map<String, dynamic>>;

_FdRows _fdList(Object? v) => v is List ? [for (final x in v) if (x is Map) x.cast<String, dynamic>()] : <Map<String, dynamic>>[];
String _fdMoney(Object? v) => '₹${_n(v).round()}';
String _fdDay(Object? v) {
  final at = v is num ? DateTime.fromMillisecondsSinceEpoch(v.toInt()) : DateTime.tryParse(_str(v))?.toLocal();
  if (at == null) return '';
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${at.day} ${months[at.month - 1]}, ${at.hour % 12 == 0 ? 12 : at.hour % 12}:${at.minute.toString().padLeft(2, '0')} ${at.hour < 12 ? 'am' : 'pm'}';
}

double _fdUnit(Map<String, dynamic> line, Map<String, dynamic> d) =>
    (line['large'] == true && _n(d['large_price']) > 0 ? _n(d['large_price']) : _n(d['price'])) +
    (line['extra1'] == true && _str(d['extra1']).isNotEmpty ? _n(d['extra1_price']) : 0) +
    (line['extra2'] == true && _str(d['extra2']).isNotEmpty ? _n(d['extra2_price']) : 0);

class _Food extends StatefulWidget {
  const _Food({super.key, required this.type, required this.p, required this.env, required this.color});
  final String type;
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_Food> createState() => _FoodState();
}

class _FoodState extends State<_Food> {
  final data = <String, _FdRows>{}; // list API -> rows
  Map<String, dynamic> board = {};
  String boardError = '';
  Timer? poll;
  bool busy = false, ready = false, loading = false, again = false, sure = false, veg = false, large = false, extra1 = false, extra2 = false;
  int seen = -1, qty = 1, tip = 0, stars = 0;
  String search = '', to = '', sort = '', tab = '', dealCode = '';
  double dealOff = 0, dealSum = 0;
  final on = <String>{};
  final inputs = <String, TextEditingController>{};

  String get type => widget.type;
  Color get color => widget.color;
  String get source => _s(widget.p, 'source', 'all');
  String get title => _s(widget.p, 'title');
  String get look => _s(widget.p, 'look', 'spice'); // spice, quick, bistro or pop
  bool get admin => _b(widget.p, 'admin', false);
  int get most => _n(widget.p['max']) > 0 ? _n(widget.p['max']).toInt() : 20;

  @override
  void initState() {
    super.initState();
    tab = admin ? 'Active' : 'All';
    AppData.instance.addListener(_load);
    // Orders move while you watch.
    if (const {'fdorders', 'fdorder', 'fdrider', 'fdreport'}.contains(type)) {
      poll = Timer.periodic(const Duration(seconds: 10), (_) {
        if (mounted && (ModalRoute.of(context)?.isCurrent ?? true)) _load(repeat: true);
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    poll?.cancel();
    AppData.instance.removeListener(_load);
    for (final c in inputs.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController input(String key, [String start = '']) => inputs.putIfAbsent(key, () => TextEditingController(text: start));
  String typed(String key) => inputs[key]?.text.trim() ?? '';
  _FdRows rows(String name) => data[name] ?? const [];
  Map<String, dynamic>? picked(String kind) => _fdPick[kind];

  Future<void> _get(String name, [Map<String, String> params = const {}]) async {
    try {
      data[name] = (await AppData.instance.page(name, {'limit': '200', ...params})).items;
    } on DataError catch (_) {
      data[name] ??= [];
    }
  }

  List<String> get _needs => switch (type) {
        'fdoffers' => ['banner_list', if (_b(widget.p, 'header', false)) 'dishes'],
        'fdcoupons' => ['offers'],
        'fdcuisines' => ['cat_list'],
        'fdrestaurants' => ['restaurant_list', 'favorite_mine'],
        'fddishes' => ['dishes', 'restaurant_list'],
        'fdmenu' => ['dishes', 'favorite_mine', 'cart_mine', 'restaurant_list'],
        'fdcartbar' => ['cart_mine', 'dishes'],
        'fdcart' => ['cart_mine', 'dishes', 'restaurant_list', 'address_mine'],
        'fdorders' => [admin ? 'all_orders' : 'my_orders'],
        'fdorder' => [admin ? 'all_orders' : 'my_orders', if (!admin) 'handover_mine'],
        'fdaccount' => ['profile_mine'],
        'fdnotices' => ['notice_list'],
        'fdsupport' => ['food_info', admin ? 'ticket_all' : 'ticket_mine'],
        'fdreport' => ['all_orders'],
        'fdreviews' => ['review_all', 'restaurant_list'],
        _ => const [],
      };

  Future<void> _load({bool repeat = false}) async {
    final app = AppData.instance;
    if (!mounted || !app.hasBackend || !app.loggedIn) return;
    if (loading) {
      again = true;
      return;
    }
    if (!repeat && !again && seen == app.version) return;
    seen = app.version;
    loading = true;
    again = false;
    try {
      await Future.wait(_needs.map(_get));
      if (type == 'fdmenu' && picked('restaurant') != null) await _get('reviews', {'restaurant': _str(picked('restaurant')!['id'])});
      if (type == 'fdorder' && picked('order') != null) await _get(admin ? 'all_order_items' : 'order_items', {'order_ref': _str(picked('order')!['id'])});
      if (type == 'fdrider') {
        try {
          final res = await app.api('rider_board', method: 'POST', body: {}, quiet: true);
          if (res is Map) board = res.cast<String, dynamic>();
          boardError = '';
        } on DataError catch (e) {
          boardError = e.message;
        }
      }
    } finally {
      loading = false;
    }
    if (!mounted) return;
    setState(() => ready = true);
    if (again) _load();
  }

  // ---- actions ----

  void go(String screen) => widget.env.onAction({'type': 'screen', 'screen': screen});

  void open(String screen, String kind, Map<String, dynamic> row) {
    _fdPick[kind] = row;
    go(screen);
  }

  void say(String text, [bool bad = false]) {
    if (!mounted || text.isEmpty) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(text), backgroundColor: bad ? _shopRed : null));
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

  Future<void> add(Map<String, dynamic> body, {bool replace = false}) async {
    Map? res;
    final ok = await act(() async {
      res = await AppData.instance.api('cart_put', method: 'POST', body: {'qty': 1, ...body, if (replace) 'replace': 'yes'}) as Map?;
      return res?['conflict'] == null ? _str(res?['message']) : '';
    });
    if (!ok || res?['conflict'] == null || !mounted) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Start a new cart?'),
        content: const Text('Your cart has dishes from another restaurant. Adding this one will empty it.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Keep cart')),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), style: FilledButton.styleFrom(backgroundColor: _shopRed), child: const Text('Start new')),
        ],
      ),
    );
    if (yes == true) await add(body, replace: true);
  }

  // ---- small pieces ----

  double get radius => switch (look) { 'quick' => 12, 'bistro' => 24, 'pop' => 22, _ => 18 };

  Widget card(Widget child, {EdgeInsets pad = const EdgeInsets.all(14), VoidCallback? onTap, Color? fill, Color? edge}) {
    final r = BorderRadius.circular(radius);
    final side = edge != null
        ? BorderSide(color: edge, width: 2)
        : switch (look) {
            'quick' => const BorderSide(color: _shopLine),
            'bistro' => BorderSide(color: color.withValues(alpha: 0.14)),
            'pop' => BorderSide(color: color.withValues(alpha: 0.2), width: 2),
            _ => BorderSide.none,
          };
    return Container(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: [
          if (look == 'pop') BoxShadow(color: color.withValues(alpha: 0.15), offset: const Offset(5, 5)) else if (look != 'quick') const BoxShadow(color: Color(0x160F172A), blurRadius: 16, offset: Offset(0, 6)),
        ],
      ),
      child: Material(
        color: fill ?? (look == 'bistro' ? const Color(0xFFFFFCF5) : Colors.white),
        shape: RoundedRectangleBorder(borderRadius: r, side: side),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: pad, child: child)),
      ),
    );
  }

  Widget label(String t, {double size = 13, FontWeight weight = FontWeight.w400, Color ink = _shopInk, int? lines, TextAlign? align, bool serif = false}) => Text(t,
      maxLines: lines, textAlign: align, overflow: lines == null ? null : TextOverflow.ellipsis, style: TextStyle(fontSize: size, fontWeight: weight, color: ink, height: 1.35, fontFamily: serif && look == 'bistro' ? 'serif' : null));

  Widget stack(List<Widget> children, [double gap = 10]) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, spacing: gap, children: children);

  Widget across(List<Widget> children, [double gap = 10]) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: gap, children: children),
      );

  Widget grid(List<Widget> children, [int columns = 2, double gap = 10]) => LayoutBuilder(
        builder: (context, box) => Wrap(spacing: gap, runSpacing: gap, children: [
          for (final c in children) SizedBox(width: (box.maxWidth - gap * (columns - 1)) / columns - 0.1, child: c),
        ]),
      );

  Widget pic(Object? src, {double? w, double h = 160, double r = 0}) {
    final url = AppData.instance.absolute(_str(src));
    final blank = Container(width: w ?? double.infinity, height: h, color: color.withValues(alpha: 0.1), child: Icon(Icons.restaurant, color: color.withValues(alpha: 0.6)));
    return ClipRRect(
      borderRadius: BorderRadius.circular(r),
      child: url.startsWith('http') ? CachedNetworkImage(imageUrl: url, width: w ?? double.infinity, height: h, fit: BoxFit.cover, errorWidget: (context, url, error) => blank) : blank,
    );
  }

  Widget button(String t, VoidCallback? onTap, {Color? ink, bool outline = false, IconData? icon, double height = 46}) {
    final c = ink ?? color;
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    final child = Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, spacing: 6, children: [
      if (icon != null) Icon(icon, size: 18),
      Flexible(child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5))),
    ]);
    const pad = EdgeInsets.symmetric(horizontal: 16);
    final tap = busy ? null : onTap;
    return outline
        ? OutlinedButton(onPressed: tap, style: OutlinedButton.styleFrom(foregroundColor: c, side: BorderSide(color: c, width: 1.5), shape: shape, padding: pad, minimumSize: Size(0, height)), child: child)
        : FilledButton(onPressed: tap, style: FilledButton.styleFrom(backgroundColor: c, foregroundColor: Colors.white, shape: shape, padding: pad, minimumSize: Size(0, height)), child: child);
  }

  Widget field(String key, String hint, {int lines = 1, int max = 200, String start = '', IconData? icon, TextInputType? keyboard, ValueChanged<String>? changed}) => TextField(
        controller: input(key, start),
        minLines: lines,
        maxLines: lines == 1 ? 1 : lines + 2,
        onChanged: changed,
        keyboardType: keyboard,
        inputFormatters: [LengthLimitingTextInputFormatter(max)],
        style: const TextStyle(fontSize: 14, color: _shopInk),
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: icon == null ? null : Icon(icon, color: color),
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _shopLine)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: color, width: 1.5)),
        ),
      );

  Widget chip(String t, bool selected, VoidCallback onTap, [Color? ink]) {
    final c = ink ?? color;
    return Material(
      color: selected ? c : Colors.white,
      shape: StadiumBorder(side: BorderSide(color: selected ? c : _shopLine)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), child: label(t, size: 12, weight: FontWeight.w700, ink: selected ? Colors.white : _shopInk))),
    );
  }

  Widget heading(String t) => t.isEmpty
      ? const SizedBox.shrink()
      : Row(spacing: 8, children: [
          Container(width: 4, height: 18, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(9))),
          Expanded(child: label(t, size: 17, weight: FontWeight.w800)),
        ]);

  Widget empty(IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 16),
        child: Column(children: [
          Container(width: 62, height: 62, decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(20)), child: Icon(icon, size: 28, color: color)),
          const SizedBox(height: 10),
          label(text, ink: _shopMuted, align: TextAlign.center),
        ]),
      );
  Widget get wait => empty(Icons.hourglass_empty, 'Loading…');

  Widget vegMark(Object? isVeg) {
    final c = isVeg == true ? _fdGreen : const Color(0xFFB91C1C);
    return Container(
      width: 13,
      height: 13,
      alignment: Alignment.center,
      decoration: BoxDecoration(border: Border.all(color: c, width: 1.5), borderRadius: BorderRadius.circular(3)),
      child: CircleAvatar(radius: 2.5, backgroundColor: c),
    );
  }

  Widget rating(Object? v) => _n(v) <= 0
      ? const SizedBox.shrink()
      : Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(color: _fdGreen, borderRadius: BorderRadius.circular(7)),
          child: Text('${_n(v).toStringAsFixed(1)} ★', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
        );

  Widget price(Map<String, dynamic> d, [double size = 13.5]) => Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
        label(_fdMoney(d['price']), size: size, weight: FontWeight.w800),
        if (_n(d['mrp']) > _n(d['price'])) Text(_fdMoney(d['mrp']), style: TextStyle(fontSize: size - 3, color: _shopMuted, decoration: TextDecoration.lineThrough)),
      ]);

  Widget badge(String t, {Color? fill, Color ink = Colors.white}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: fill ?? color, borderRadius: BorderRadius.circular(9)),
        child: label(t, size: 11, weight: FontWeight.w800, ink: ink, lines: 1),
      );

  Widget moneyRow(String a, String b, {bool bold = false, Color? ink}) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        label(a, size: bold ? 15 : 12.5, weight: bold ? FontWeight.w800 : FontWeight.w400, ink: ink ?? (bold ? _shopInk : _shopMuted)),
        label(b, size: bold ? 15 : 12.5, weight: bold ? FontWeight.w800 : FontWeight.w600, ink: ink ?? (bold ? _shopInk : _shopMuted)),
      ]);

  Widget stepper(int value, ValueChanged<int> onChanged) {
    Widget side(IconData icon, int next) => InkWell(onTap: busy ? null : () => onChanged(next), child: SizedBox(width: 30, height: 30, child: Icon(icon, size: 17, color: color)));
    return Container(
      decoration: BoxDecoration(border: Border.all(color: color, width: 1.5), borderRadius: BorderRadius.circular(10), color: Colors.white),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        side(Icons.remove, value - 1),
        SizedBox(width: 22, child: label('$value', weight: FontWeight.w800, align: TextAlign.center)),
        side(Icons.add, value + 1),
      ]),
    );
  }

  // ---- dishes and restaurants ----

  Widget addButton(Map<String, dynamic> d) {
    if (d['sold_out'] == true) return badge('SOLD OUT', fill: const Color(0xFFF1F5F9), ink: _shopMuted);
    final options = _n(d['large_price']) > 0 || _str(d['extra1']).isNotEmpty;
    return Material(
      color: Colors.white,
      elevation: 2,
      shadowColor: const Color(0x330F172A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: color, width: 1.5)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: busy ? null : () => options ? open('dish', 'dish', d) : add({'dish': d['id']}),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7), child: Text('ADD +', style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12.5))),
      ),
    );
  }

  Map<String, dynamic>? byId(String list, Object? id) {
    for (final x in rows(list)) {
      if (x['id'] == id) return x;
    }
    return null;
  }

  Widget dish(Map<String, dynamic> d, {bool from = false, bool tile = false}) {
    void see() => open('dish', 'dish', d);
    final name = _str(d['name']);
    final place = from ? _str(byId('restaurant_list', d['restaurant'])?['name']) : '';
    final shop = place.isEmpty ? <Widget>[] : [label(place, size: 11, ink: _shopMuted, lines: 1)];
    final best = d['bestseller'] == true ? label('★ BESTSELLER', size: 10, weight: FontWeight.w800, ink: const Color(0xFFB45309)) : null;
    final nameRow = Row(spacing: 6, children: [vegMark(d['veg']), Expanded(child: label(name, weight: FontWeight.w800, size: 13.5, lines: 1))]);

    if (tile || look == 'pop') {
      return card(
        stack([
          pic(d['image'], h: 108),
          Padding(
            padding: const EdgeInsets.all(10),
            child: stack([nameRow, ...shop, price(d), Align(alignment: Alignment.centerRight, child: addButton(d))], 5),
          ),
        ], 0),
        pad: EdgeInsets.zero,
        onTap: see,
      );
    }
    if (look == 'bistro') {
      return card(
        stack([
          Stack(children: [
            pic(d['image'], h: 170),
            Positioned(right: 12, top: 12, child: badge(_fdMoney(d['price']), fill: Colors.white, ink: _shopInk)),
          ]),
          Padding(
            padding: const EdgeInsets.all(14),
            child: stack([
              Row(spacing: 8, children: [vegMark(d['veg']), Expanded(child: label(name, size: 16, weight: FontWeight.w800, serif: true))]),
              if (best != null) best,
              ...shop,
              Row(spacing: 8, children: [Expanded(child: label(_str(d['description']), size: 11.5, ink: _shopMuted)), addButton(d)]),
            ], 6),
          ),
        ], 0),
        pad: EdgeInsets.zero,
        onTap: see,
      );
    }
    if (look == 'quick') {
      return card(
        Row(spacing: 10, children: [
          pic(d['image'], w: 60, h: 60, r: 10),
          Expanded(child: stack([nameRow, ...shop, price(d, 13)], 3)),
          addButton(d),
        ]),
        pad: const EdgeInsets.all(9),
        onTap: see,
      );
    }
    return InkWell(
      onTap: see,
      child: Container(
        padding: const EdgeInsets.fromLTRB(0, 14, 0, 16),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: _shopLine))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 14, children: [
          Expanded(
            child: stack([
              Row(spacing: 6, children: [vegMark(d['veg']), if (best != null) best]),
              label(name, size: 14.5, weight: FontWeight.w800),
              ...shop,
              price(d),
              label(_str(d['description']), size: 11.5, ink: _shopMuted, lines: 2),
            ], 5),
          ),
          SizedBox(
            width: 112,
            height: 118,
            child: Stack(alignment: Alignment.topCenter, children: [pic(d['image'], w: 112, h: 104, r: 16), Positioned(bottom: 0, child: addButton(d))]),
          ),
        ]),
      ),
    );
  }

  Widget dishList(_FdRows list, {bool from = false}) {
    final items = [for (final d in list) dish(d, from: from)];
    return look == 'pop' ? grid(items) : stack(items, look == 'spice' ? 0 : 10);
  }

  Widget place(Map<String, dynamic> r) {
    void see() => open('restaurant', 'restaurant', r);
    final name = _str(r['name']);
    final meta = '${_n(r['time_min']) > 0 ? _n(r['time_min']).round() : 30} min · ${_fdMoney(r['cost_for_two'])} for two';
    final offer = _str(r['offer']);
    Widget closedOver(Widget child) => r['closed'] == true
        ? Stack(children: [
            child,
            Positioned.fill(child: ColoredBox(color: const Color(0x8C0F172A), child: Center(child: label('Closed now', weight: FontWeight.w800, ink: Colors.white)))),
          ])
        : child;

    if (look == 'quick') {
      return card(
        Row(spacing: 12, children: [
          SizedBox(width: 84, height: 84, child: ClipRRect(borderRadius: BorderRadius.circular(10), child: closedOver(pic(r['image'], w: 84, h: 84)))),
          Expanded(
            child: stack([
              label(name, size: 14.5, weight: FontWeight.w800, lines: 1),
              Row(spacing: 6, children: [rating(r['rating']), Expanded(child: label(meta, size: 11.5, ink: _shopMuted, lines: 1))]),
              label(_str(r['cuisines']), size: 11.5, ink: _shopMuted, lines: 1),
              if (offer.isNotEmpty) label('🏷 $offer', size: 11, weight: FontWeight.w800, ink: color, lines: 1),
            ], 4),
          ),
        ]),
        pad: const EdgeInsets.all(9),
        onTap: see,
      );
    }
    if (look == 'bistro') {
      return card(
        closedOver(Stack(children: [
          pic(r['image'], h: 210),
          const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0xD1000000)])))),
          Positioned(
            left: 16,
            right: 16,
            bottom: 14,
            child: stack([
              label(name, size: 20, weight: FontWeight.w800, ink: Colors.white, serif: true, lines: 1),
              Row(spacing: 8, children: [rating(r['rating']), Expanded(child: label(meta, size: 11.5, ink: Colors.white, lines: 1))]),
              label(_str(r['cuisines']), size: 11.5, ink: Colors.white70, lines: 1),
            ], 4),
          ),
          if (offer.isNotEmpty) Positioned(top: 12, left: 12, child: badge(offer, fill: Colors.white, ink: color)),
        ])),
        pad: EdgeInsets.zero,
        onTap: see,
      );
    }
    final pop = look == 'pop';
    return card(
      stack([
        closedOver(Stack(children: [
          pic(r['image'], h: pop ? 104 : 158),
          if (offer.isNotEmpty) Positioned(left: 0, right: pop ? 8 : null, bottom: 10, child: badge(offer)),
        ])),
        Padding(
          padding: EdgeInsets.all(pop ? 10 : 14),
          child: stack([
            Row(spacing: 6, children: [Expanded(child: label(name, size: pop ? 13 : 16, weight: FontWeight.w800, lines: 1)), rating(r['rating'])]),
            label(_str(r['cuisines']), size: 11.5, ink: _shopMuted, lines: 1),
            label('${pop ? '${_n(r['time_min']).round()} min' : meta}${r['veg_only'] == true ? ' · Pure veg' : ''}', size: 11.5, ink: _shopMuted, lines: 1),
          ], 4),
        ),
      ], 0),
      pad: EdgeInsets.zero,
      onTap: see,
    );
  }

  Widget restaurants() {
    var list = rows('restaurant_list').where((r) {
      if (source == 'featured') return r['featured'] == true;
      if (source == 'veg') return r['veg_only'] == true;
      if (source == 'offers') return _str(r['offer']).isNotEmpty;
      if (source == 'favorites') return rows('favorite_mine').any((f) => f['restaurant'] == r['id']);
      return true;
    }).where((r) {
      if (!'${r['name']} ${r['cuisines']}'.toLowerCase().contains(search.toLowerCase())) return false;
      if (on.contains('top') && _n(r['rating']) < 4.5) return false;
      if (on.contains('fast') && _n(r['time_min']) > 30) return false;
      if (on.contains('veg') && r['veg_only'] != true) return false;
      if (on.contains('offer') && _str(r['offer']).isEmpty) return false;
      return true;
    }).toList();
    if (source == 'fast') list.sort((a, b) => _n(a['time_min']).compareTo(_n(b['time_min'])));
    if (sort == 'rating') list.sort((a, b) => _n(b['rating']).compareTo(_n(a['rating'])));
    if (sort == 'cost') list.sort((a, b) => _n(a['cost_for_two']).compareTo(_n(b['cost_for_two'])));
    list = list.take(most).toList();
    final filters = source == 'all';
    if (ready && list.isEmpty && !filters && source != 'favorites') return const SizedBox.shrink();
    void flip(String k) => setState(() => on.contains(k) ? on.remove(k) : on.add(k));
    final cards = [for (final r in list) place(r)];
    return stack([
      heading(title),
      if (_b(widget.p, 'search', false)) field('search', 'Search restaurants or cuisines', icon: Icons.search, changed: (v) => setState(() => search = v.trim())),
      if (filters)
        across([
          chip('Rating 4.5+', on.contains('top'), () => flip('top')),
          chip('Under 30 min', on.contains('fast'), () => flip('fast')),
          chip('Pure veg', on.contains('veg'), () => flip('veg')),
          chip('Offers', on.contains('offer'), () => flip('offer')),
          chip('Top rated first', sort == 'rating', () => setState(() => sort = sort == 'rating' ? '' : 'rating')),
          chip('Cheapest first', sort == 'cost', () => setState(() => sort = sort == 'cost' ? '' : 'cost')),
        ], 8),
      if (!ready) wait,
      if (ready && list.isEmpty) empty(Icons.storefront_outlined, source == 'favorites' ? 'Tap the heart on a restaurant to keep it here' : 'No restaurant matches'),
      look == 'pop' ? grid(cards) : stack(cards, look == 'quick' ? 8 : 14),
    ]);
  }

  Widget dishes() {
    final cat = source == 'cuisine' ? picked('cuisine') : null;
    final list = rows('dishes').where((d) {
      if (cat != null && d['category'] != cat['id']) return false;
      if (source == 'veg' && d['veg'] != true) return false;
      if (source == 'search' && !'${d['name']} ${d['description']}'.toLowerCase().contains(search.toLowerCase())) return false;
      return !veg || d['veg'] == true;
    }).take(most).toList();
    final row = source == 'popular' && look == 'spice';
    return stack([
      heading(cat != null ? _str(cat['name']) : title),
      if (source == 'search') field('search', 'Search for a dish', icon: Icons.search, changed: (v) => setState(() => search = v.trim())),
      if (source == 'search' || source == 'cuisine') across([chip('Veg only', veg, () => setState(() => veg = !veg), _fdGreen)]),
      if (!ready) wait,
      if (ready && list.isEmpty) empty(Icons.no_meals_outlined, 'No dishes found'),
      row ? across([for (final d in list) SizedBox(width: 160, child: dish(d, from: true, tile: true))]) : dishList(list, from: true),
    ]);
  }

  Widget cuisines() {
    Widget item(Map<String, dynamic> c) {
      void see() => open('cuisine', 'cuisine', c);
      final name = _str(c['name']);
      if (look == 'quick') {
        return InkWell(
          onTap: see,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(border: Border.all(color: _shopLine), borderRadius: BorderRadius.circular(12)),
            child: Column(children: [pic(c['image'], h: 46, r: 8), const SizedBox(height: 4), label(name, size: 10.5, weight: FontWeight.w700, lines: 1)]),
          ),
        );
      }
      if (look == 'bistro') {
        return InkWell(
          onTap: see,
          borderRadius: BorderRadius.circular(99),
          child: Container(
            padding: const EdgeInsets.fromLTRB(5, 5, 14, 5),
            decoration: BoxDecoration(color: const Color(0xFFFFFCF5), border: Border.all(color: color.withValues(alpha: 0.2)), borderRadius: BorderRadius.circular(99)),
            child: Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: [pic(c['image'], w: 34, h: 34, r: 99), label(name, size: 12.5, weight: FontWeight.w700)]),
          ),
        );
      }
      if (look == 'pop') {
        return InkWell(
          onTap: see,
          child: Container(
            width: 96,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.09), border: Border.all(color: color.withValues(alpha: 0.2), width: 2), borderRadius: BorderRadius.circular(22)),
            child: Column(children: [pic(c['image'], h: 70, r: 16), const SizedBox(height: 6), label(name, size: 11.5, weight: FontWeight.w800, ink: color, lines: 1)]),
          ),
        );
      }
      return InkWell(
        onTap: see,
        child: SizedBox(width: 74, child: Column(children: [pic(c['image'], w: 70, h: 70, r: 99), const SizedBox(height: 6), label(name, size: 11.5, weight: FontWeight.w700, lines: 1)])),
      );
    }

    final items = [for (final c in rows('cat_list')) item(c)];
    return stack([heading(look == 'quick' ? 'Categories' : "What's on your mind?"), look == 'quick' ? grid(items, 4, 7) : across(items)]);
  }

  /// The header of a food brand's home, in place of the offer banners.
  Widget brandTop(_Kind brand) {
    final offer = rows('banner_list').firstOrNull;
    final image = _str(offer?['image']);
    final best = [...rows('dishes')]..sort((a, b) => (b['bestseller'] == true ? 1 : 0) - (a['bestseller'] == true ? 1 : 0));
    return _kindTop(image.isEmpty ? brand : _Kind({...brand.map, 'photos': [image, ...brand.photos.skip(1)]}),
        bare: true, accent: color, name: '', place: '', listTitle: 'Favourites', onCta: () => go('search'), onProfile: () {},
        note: offer == null ? null : (title: _str(offer['title']), sub: 'Tap to see the menu', onTap: () => go('search')),
        rows: [for (final d in best.take(4)) (title: _str(d['name']), sub: _str(d['section']), price: _money(d['price']), photo: _str(d['image']), onTap: () => open('dish', 'dish', d))]);
  }

  Widget offers() {
    final brand = _b(widget.p, 'header', false) ? _kindOf('food', _s(widget.p, 'kind', '')) : null;
    if (brand != null) return brandTop(brand);
    final banners = rows('banner_list');
    if (banners.isEmpty) return const SizedBox.shrink();
    final tall = look == 'bistro' ? 190.0 : look == 'quick' ? 104.0 : 150.0;
    return LayoutBuilder(
      builder: (context, box) => across([
        for (final b in banners)
          InkWell(
            onTap: () => go('restaurants'),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: SizedBox(
                width: box.maxWidth * (banners.length > 1 ? 0.86 : 1),
                height: tall,
                child: Stack(fit: StackFit.expand, children: [
                  pic(b['image'], h: tall),
                  DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [(look == 'pop' ? color : Colors.black).withValues(alpha: 0.94), (look == 'pop' ? color : Colors.black).withValues(alpha: 0.7), (look == 'pop' ? color : Colors.black).withValues(alpha: 0.25)], stops: const [0, 0.55, 1]))),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [
                      SizedBox(width: box.maxWidth * 0.6, child: label(_str(b['title']), size: look == 'quick' ? 16 : 20, weight: FontWeight.w800, ink: Colors.white, lines: 2)),
                      badge('Order now ›', fill: Colors.white, ink: color),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
      ]),
    );
  }

  Widget coupons() => stack([
        for (final k in rows('offers'))
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.05), border: Border.all(color: color.withValues(alpha: 0.4), width: 1.5), borderRadius: BorderRadius.circular(16)),
            child: stack([
              label(_str(k['code']), size: 16, weight: FontWeight.w800, ink: color),
              label('${_n(k['percent']).round()}% off${_n(k['max_off']) > 0 ? ' up to ${_fdMoney(k['max_off'])}' : ''}', size: 12.5),
              label('${_n(k['min_total']) > 0 ? 'On orders above ${_fdMoney(k['min_total'])}. ' : ''}Type the code in your cart.', size: 11.5, ink: _shopMuted),
            ], 4),
          ),
      ], 10);

  // ---- cart ----

  List<(Map<String, dynamic>, Map<String, dynamic>)> get cartLines => [
        for (final l in rows('cart_mine'))
          if (byId('dishes', l['dish']) case final d?) (l, d)
      ];

  Widget cartStrip() {
    final lines = cartLines;
    if (lines.isEmpty) return const SizedBox.shrink();
    final count = lines.fold<int>(0, (n, e) => n + _n(e.$1['qty']).toInt());
    final sum = lines.fold<double>(0, (n, e) => n + _fdUnit(e.$1, e.$2) * _n(e.$1['qty']));
    return Material(
      color: color,
      elevation: 6,
      shadowColor: color.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => go('cart'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            label('$count item${count > 1 ? 's' : ''} · ${_fdMoney(sum)}', size: 13.5, weight: FontWeight.w800, ink: Colors.white),
            label('View cart ›', size: 13.5, weight: FontWeight.w800, ink: Colors.white),
          ]),
        ),
      ),
    );
  }

  Widget menu() {
    var r = picked('restaurant');
    if (r == null) return empty(Icons.storefront_outlined, 'Choose a restaurant from Home');
    r = byId('restaurant_list', r['id']) ?? r;
    final rid = r['id'];
    Map<String, dynamic>? fav;
    for (final f in rows('favorite_mine')) {
      if (f['restaurant'] == rid) fav = f;
    }
    final list = rows('dishes').where((d) => d['restaurant'] == rid && (!veg || d['veg'] == true) && _str(d['name']).toLowerCase().contains(search.toLowerCase())).toList();
    String sectionOf(Map<String, dynamic> d) => _str(d['section']).isEmpty ? 'Menu' : _str(d['section']);
    final sections = {for (final d in list) sectionOf(d)}.toList();
    final full = look == 'bistro' || look == 'spice';
    final pop = look == 'pop';
    final ink = pop ? Colors.white : _shopInk;
    final found = fav;
    return stack([
      card(
        stack([
          if (full) pic(r['image'], h: look == 'bistro' ? 210 : 150),
          Container(
            color: pop ? color : null,
            padding: const EdgeInsets.all(16),
            child: stack([
              Row(spacing: 10, children: [
                if (!full) pic(r['image'], w: 64, h: 64, r: 14),
                Expanded(child: stack([label(_str(r['name']), size: 20, weight: FontWeight.w800, serif: true, ink: ink), label(_str(r['cuisines']), size: 12, ink: pop ? Colors.white70 : _shopMuted)], 0)),
                Material(
                  color: Colors.white,
                  shape: const CircleBorder(side: BorderSide(color: _shopLine)),
                  child: IconButton(
                    tooltip: 'Favourite',
                    onPressed: busy
                        ? null
                        : () => act(() async {
                              if (found != null) {
                                await AppData.instance.remove('favorite_remove', _str(found['id']));
                                await _load(repeat: true);
                                return '';
                              }
                              await send('favorite_add', {'restaurant': rid});
                              return '';
                            }),
                    icon: Icon(found != null ? Icons.favorite : Icons.favorite_border, color: found != null ? const Color(0xFFE11D48) : _shopMuted),
                  ),
                ),
              ]),
              Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                rating(r['rating']),
                label('${_n(r['rating_count']) > 0 ? '${_n(r['rating_count']).round()} ratings' : 'New'} · ${_n(r['time_min']).round()} min · ${_fdMoney(r['cost_for_two'])} for two', size: 12, ink: ink),
              ]),
              if (_str(r['offer']).isNotEmpty) label('🏷 ${_str(r['offer'])}', size: 12, weight: FontWeight.w800, ink: pop ? Colors.white : color),
              if (r['closed'] == true) label('Closed now. You cannot order yet.', size: 12, weight: FontWeight.w800, ink: _shopRed),
            ], 8),
          ),
        ], 0),
        pad: EdgeInsets.zero,
      ),
      cartStrip(),
      field('search', 'Search in this menu', icon: Icons.search, changed: (v) => setState(() => search = v.trim())),
      across([chip('Veg only', veg, () => setState(() => veg = !veg), _fdGreen)]),
      if (!ready) wait,
      if (ready && list.isEmpty) empty(Icons.no_meals_outlined, 'No dishes here yet'),
      for (final s in sections) ...[
        heading('$s (${list.where((d) => sectionOf(d) == s).length})'),
        dishList(list.where((d) => sectionOf(d) == s).toList()),
      ],
      if (rows('reviews').isNotEmpty) heading('What people say'),
      for (final v in rows('reviews').take(5))
        card(
          stack([
            label('${'★' * _n(v['stars']).toInt()}${'☆' * (5 - _n(v['stars']).toInt())}', ink: _fdAmber),
            if (_str(v['comment']).isNotEmpty) label(_str(v['comment']), size: 12.5),
            label('${_str(v['author']).isEmpty ? 'A customer' : _str(v['author'])} · ${_fdDay(v['createdAt'])}', size: 11, ink: _shopMuted),
          ], 4),
          pad: const EdgeInsets.all(12),
        ),
      if (list.length > 4) cartStrip(),
    ], 12);
  }

  Widget dishDetail() {
    final d = picked('dish');
    if (d == null) return empty(Icons.restaurant_menu, 'Choose a dish from a menu');
    final line = <String, dynamic>{'large': large, 'extra1': extra1, 'extra2': extra2};
    final soldOut = d['sold_out'] == true;
    Widget option(String t, String amount, bool selected, VoidCallback onTap) => InkWell(
          onTap: () => setState(onTap),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: selected ? color.withValues(alpha: 0.06) : Colors.white, border: Border.all(color: selected ? color : _shopLine, width: 1.5), borderRadius: BorderRadius.circular(14)),
            child: Row(spacing: 10, children: [
              Icon(selected ? Icons.check_box : Icons.check_box_outline_blank, color: selected ? color : _shopMuted, size: 20),
              Expanded(child: label(t, size: 13.5, weight: FontWeight.w600)),
              label(amount, weight: FontWeight.w800),
            ]),
          ),
        );
    return stack([
      pic(d['image'], h: 230, r: radius),
      Row(spacing: 8, children: [vegMark(d['veg']), if (d['bestseller'] == true) label('★ BESTSELLER', size: 11, weight: FontWeight.w800, ink: const Color(0xFFB45309))]),
      label(_str(d['name']), size: 21, weight: FontWeight.w800, serif: true),
      price(d, 18),
      label(_str(d['description']), ink: _shopMuted),
      if (_n(d['large_price']) > 0) ...[
        heading('Choose size'),
        option('Regular', _fdMoney(d['price']), !large, () => large = false),
        option('Large', _fdMoney(d['large_price']), large, () => large = true),
      ],
      if (_str(d['extra1']).isNotEmpty || _str(d['extra2']).isNotEmpty) heading('Add extras'),
      if (_str(d['extra1']).isNotEmpty) option(_str(d['extra1']), '+ ${_fdMoney(d['extra1_price'])}', extra1, () => extra1 = !extra1),
      if (_str(d['extra2']).isNotEmpty) option(_str(d['extra2']), '+ ${_fdMoney(d['extra2_price'])}', extra2, () => extra2 = !extra2),
      field('note', 'Cooking note (like less spicy)', max: 120),
      Row(spacing: 10, children: [
        stepper(qty, (n) => setState(() => qty = n.clamp(1, 20))),
        Expanded(
          child: button(
            soldOut ? 'Sold out' : 'Add · ${_fdMoney(_fdUnit(line, d) * qty)}',
            soldOut ? null : () => add({'dish': d['id'], 'qty': qty, 'large': large ? 'yes' : '', 'extra1': extra1 ? 'yes' : '', 'extra2': extra2 ? 'yes' : '', 'note': typed('note')}),
          ),
        ),
      ]),
      button('Go to cart', () => go('cart'), outline: true),
    ], 10);
  }

  Widget cart() {
    if (!ready) return wait;
    final lines = cartLines;
    if (lines.isEmpty) return stack([empty(Icons.shopping_cart_outlined, 'Your cart is empty. Good food is waiting!'), button('Browse restaurants', () => go('home'))]);
    final sum = lines.fold<double>(0, (n, e) => n + _fdUnit(e.$1, e.$2) * _n(e.$1['qty']));
    final r = byId('restaurant_list', lines.first.$1['restaurant']) ?? <String, dynamic>{};
    final off = dealSum == sum ? dealOff : 0.0;
    // The same sums as FOOD_FEES in shared/foodBackend.js; the server works out the real bill.
    final ship = sum >= 499 ? 0.0 : (_n(r['delivery_fee']) > 0 ? _n(r['delivery_fee']) : 30.0);
    final tax = ((sum - off) * 5 / 100).roundToDouble();
    final total = sum - off + ship + tax + 5 + tip;
    final addresses = rows('address_mine');
    Map<String, dynamic>? address = addresses.isEmpty ? null : byId('address_mine', to) ?? addresses.first;
    Future<void> change(Map<String, dynamic> l, int n) => act(() async {
          if (n < 1) {
            await AppData.instance.remove('cart_remove', _str(l['id']));
            await _load(repeat: true);
            return '';
          }
          await send('cart_edit', {'qty': n > 20 ? 20 : n}, method: 'PUT', id: _str(l['id']));
          return '';
        });
    return stack([
      card(stack([
        label(_str(r['name']).isEmpty ? 'Your order' : _str(r['name']), size: 15, weight: FontWeight.w800),
        for (final (l, d) in lines)
          // The dish name gets the full width; the stepper sits under it.
          Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
            Padding(padding: const EdgeInsets.only(top: 3), child: vegMark(d['veg'])),
            Expanded(
              child: stack([
                label(_str(d['name']), weight: FontWeight.w700),
                label([if (l['large'] == true) 'Large', if (l['extra1'] == true) '+ ${d['extra1']}', if (l['extra2'] == true) '+ ${d['extra2']}', if (_str(l['note']).isNotEmpty) _str(l['note'])].join(' · '), size: 11, ink: _shopMuted),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    stepper(_n(l['qty']).toInt(), (n) => change(l, n)),
                    label(_fdMoney(_fdUnit(l, d) * _n(l['qty'])), size: 14, weight: FontWeight.w800),
                  ]),
                ),
              ], 0),
            ),
          ]),
        if (r['id'] != null) InkWell(onTap: () => open('restaurant', 'restaurant', r), child: label('+ Add more items', weight: FontWeight.w800, ink: color)),
      ])),
      card(stack([
        label('🏷 Coupon', weight: FontWeight.w800),
        Row(spacing: 8, children: [
          Expanded(child: field('code', 'Enter code', max: 20)),
          button('Apply', () => act(() async {
                final res = await AppData.instance.api('check_coupon', method: 'POST', body: {'coupon': typed('code')}, quiet: true) as Map;
                if (mounted) {
                  setState(() {
                    dealOff = _n(res['discount']);
                    dealCode = _str(res['code']);
                    dealSum = sum;
                  });
                }
                return _str(res['message']);
              })),
        ]),
        if (off > 0) label('You save ${_fdMoney(off)} with $dealCode', size: 12.5, weight: FontWeight.w700, ink: _fdGreen),
      ])),
      card(stack([
        label('Tip your delivery partner', weight: FontWeight.w800),
        across([for (final t in const [0, 20, 30, 50]) chip(t == 0 ? 'No tip' : '₹$t', tip == t, () => setState(() => tip = t))], 8),
        field('note', 'Delivery instructions (like ring the bell)'),
      ])),
      card(stack([
        label('📍 Deliver to', weight: FontWeight.w800),
        for (final a in addresses)
          InkWell(
            onTap: () => setState(() => to = _str(a['id'])),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(border: Border.all(color: address?['id'] == a['id'] ? color : _shopLine, width: 1.5), borderRadius: BorderRadius.circular(12)),
              child: stack([label('${a['name']} · ${a['phone']}', size: 12.5, weight: FontWeight.w800), label('${a['street']}, ${a['city']} ${a['pincode']}', size: 12, ink: _shopMuted)], 2),
            ),
          ),
        button(addresses.isEmpty ? 'Add your address' : 'Add another address', () => go('addresses'), outline: true),
      ])),
      card(stack([
        label('Bill details', weight: FontWeight.w800),
        moneyRow('Item total', _fdMoney(sum)),
        if (off > 0) moneyRow('Coupon discount', '− ${_fdMoney(off)}', ink: _fdGreen),
        moneyRow('Delivery fee', ship > 0 ? _fdMoney(ship) : 'FREE'),
        moneyRow('Platform fee', '₹5'),
        moneyRow('GST 5%', _fdMoney(tax)),
        if (tip > 0) moneyRow('Tip', '₹$tip'),
        const Divider(height: 1, color: _shopLine),
        moneyRow('To pay', _fdMoney(total), bold: true),
        label('💵 Cash on Delivery', size: 11.5, ink: _shopMuted),
      ], 8)),
      button(
        address == null ? 'Add an address to order' : 'Place order · ${_fdMoney(total)}',
        address == null || r['closed'] == true
            ? null
            : () async {
                final ok = await act(() => send('place_order', {'address': address['id'], 'coupon': off > 0 ? dealCode : '', 'tip': tip, 'note': typed('note')}));
                if (ok) go('orders');
              },
        height: 52,
      ),
    ], 12);
  }

  // ---- orders ----

  static const steps = [
    ('Placed', Icons.receipt_long, 'Order placed'),
    ('Accepted', Icons.thumb_up_alt_outlined, 'Restaurant accepted'),
    ('Preparing', Icons.soup_kitchen_outlined, 'Food is being cooked'),
    ('Ready', Icons.shopping_bag_outlined, 'Packed and ready'),
    ('On the way', Icons.delivery_dining, 'On the way to you'),
    ('Delivered', Icons.celebration_outlined, 'Delivered'),
  ];

  Widget status(Object? s) {
    final tone = s == 'Delivered' ? _fdGreen : s == 'Cancelled' ? _shopRed : const Color(0xFFB45309);
    return badge(_str(s), fill: tone.withValues(alpha: 0.1), ink: tone);
  }

  bool active(Map<String, dynamic> o) => o['status'] != 'Delivered' && o['status'] != 'Cancelled';

  Widget orders() {
    final list = rows(admin ? 'all_orders' : 'my_orders').where((o) => tab == 'All' || (tab == 'Active' ? active(o) : o['status'] == tab)).toList();
    final tabs = admin ? const ['Active', 'Placed', 'Ready', 'Delivered', 'Cancelled', 'All'] : const ['All', 'Active', 'Delivered'];
    return stack([
      across([for (final t in tabs) chip(t, tab == t, () => setState(() => tab = t))], 8),
      if (!ready) wait,
      if (ready && list.isEmpty) empty(Icons.receipt_long, 'No orders here yet'),
      for (final o in list)
        card(
          Row(spacing: 12, children: [
            pic(o['image'], w: 62, h: 62, r: 12),
            Expanded(
              child: stack([
                Row(spacing: 6, children: [Expanded(child: label(_str(o[admin ? 'deliver_to' : 'restaurant_name']), weight: FontWeight.w800, size: 13.5, lines: 1)), status(o['status'])]),
                label(_str(o['items']), size: 11.5, ink: _shopMuted, lines: 1),
                label('${_fdMoney(o['total'])} · ${_fdDay(o['createdAt'])}', size: 11.5, ink: _shopMuted),
              ], 4),
            ),
          ]),
          pad: const EdgeInsets.all(12),
          onTap: () => open(admin ? 'admin-order' : 'order', 'order', o),
        ),
    ]);
  }

  Widget order() {
    final chosen = picked('order');
    if (chosen == null) return empty(Icons.receipt_long, 'Open an order from your orders');
    final o = byId(admin ? 'all_orders' : 'my_orders', chosen['id']) ?? chosen;
    final items = rows(admin ? 'all_order_items' : 'order_items');
    var code = '';
    for (final c in rows('handover_mine')) {
      if (c['order_ref'] == o['id']) code = _str(c['code']);
    }
    final now = _str(o['status']);
    final at = steps.indexWhere((s) => s.$1 == now);
    final cancelled = now == 'Cancelled';
    final done = !active(o);
    final step = steps[at < 0 ? 0 : at];
    final next = at >= 0 && at < steps.length - 1 ? steps[at + 1].$1 : null;
    Future<void> change(String name, Map<String, dynamic> body) => act(() => send(name, {'id': o['id'], ...body}));
    return stack([
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(radius), gradient: LinearGradient(colors: cancelled ? const [_shopRed, Color(0xFF7F1D1D)] : [color, color.withValues(alpha: 0.72)])),
        child: stack([
          Align(alignment: Alignment.centerLeft, child: Icon(cancelled ? Icons.cancel_outlined : step.$2, size: 40, color: Colors.white)),
          label(cancelled ? 'Order cancelled' : step.$3, size: 20, weight: FontWeight.w800, ink: Colors.white),
          label('${_str(o['restaurant_name'])} · ${_fdDay(o['createdAt'])}${_str(o['reason']).isEmpty ? '' : ' · ${_str(o['reason'])}'}', size: 12, ink: Colors.white),
        ], 4),
      ),
      if (!cancelled)
        card(stack([
          for (var i = 0; i < steps.length; i++)
            Opacity(
              opacity: i <= at ? 1 : 0.35,
              child: Row(spacing: 10, children: [
                CircleAvatar(radius: 15, backgroundColor: i <= at ? color.withValues(alpha: 0.12) : const Color(0xFFF1F5F9), child: Icon(steps[i].$2, size: 16, color: i <= at ? color : _shopMuted)),
                Expanded(child: label(steps[i].$3, weight: i == at ? FontWeight.w800 : FontWeight.w500)),
                if (i < at) const Icon(Icons.check, size: 16, color: _fdGreen),
              ]),
            ),
        ])),
      if (!admin && code.isNotEmpty && !done)
        card(
          stack([
            label('Delivery code. Tell it to the rider when you get your food.', size: 12, ink: _shopMuted, align: TextAlign.center),
            Text(code, textAlign: TextAlign.center, style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 8, color: color)),
          ], 6),
          edge: color,
        ),
      if (_str(o['rider_name']).isNotEmpty)
        card(Row(spacing: 10, children: [
          CircleAvatar(radius: 22, backgroundColor: color.withValues(alpha: 0.1), child: Icon(Icons.delivery_dining, color: color)),
          Expanded(child: stack([label(_str(o['rider_name']), weight: FontWeight.w800, size: 13.5), label('Delivery partner', size: 11.5, ink: _shopMuted)], 0)),
          button('Call', () => widget.env.onAction({'type': 'call', 'value': _str(o['rider_phone'])}), icon: Icons.call),
        ])),
      card(stack([
        label('Items', weight: FontWeight.w800),
        for (final i in items)
          Row(spacing: 8, children: [
            vegMark(i['veg']),
            Expanded(child: label('${_n(i['qty']).toInt()} × ${i['name']} ${_str(i['choice'])}', size: 12.5)),
            label(_fdMoney(_n(i['price']) * _n(i['qty'])), size: 12.5, weight: FontWeight.w800),
          ]),
        const Divider(height: 1, color: _shopLine),
        moneyRow('Item total', _fdMoney(o['items_total'])),
        if (_n(o['discount']) > 0) moneyRow('Discount', '− ${_fdMoney(o['discount'])}', ink: _fdGreen),
        moneyRow('Delivery, platform fee and GST', _fdMoney(_n(o['delivery']) + _n(o['platform']) + _n(o['tax']))),
        if (_n(o['tip']) > 0) moneyRow('Tip', _fdMoney(o['tip'])),
        moneyRow('Total (cash)', _fdMoney(o['total']), bold: true),
      ], 8)),
      card(stack([
        label('Delivery address', weight: FontWeight.w800),
        label(_str(o['deliver_to']), size: 12.5, ink: _shopMuted),
        if (_str(o['note']).isNotEmpty) label('📝 ${_str(o['note'])}', size: 12.5),
        if (admin) button('Call customer', () => widget.env.onAction({'type': 'call', 'value': _str(o['phone'])}), outline: true, icon: Icons.call),
      ])),
      if (admin && !done) ...[
        if (next != null) button('Mark as $next', () => change('order_status', {'status': next})),
        field('reason', 'Reason for cancelling'),
        button('Cancel order', () => change('cancel_order', {'reason': typed('reason')}), ink: _shopRed, outline: true),
      ],
      if (!admin && now == 'Placed') button('Cancel order', () => change('cancel_my_order', const {}), ink: _shopRed, outline: true),
      if (!admin && now == 'Delivered' && o['reviewed'] != true)
        card(stack([
          label('How was your food?', size: 14, weight: FontWeight.w800, align: TextAlign.center),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var n = 1; n <= 5; n++) IconButton(tooltip: '$n stars', onPressed: () => setState(() => stars = n), icon: Icon(n <= stars ? Icons.star : Icons.star_border, size: 32, color: _fdAmber)),
          ]),
          field('review', 'Tell others about it (optional)', max: 300),
          button('Send rating', stars == 0 ? null : () => change('add_review', {'stars': stars, 'comment': typed('review'), 'author': ''})),
        ])),
      if (!admin) button('Need help with this order?', () => go('help'), outline: true),
    ], 12);
  }

  Widget rider() {
    if (boardError.isNotEmpty) return empty(Icons.delivery_dining, boardError);
    if (!ready) return wait;
    final all = _fdList(board['mine']);
    final mine = all.where(active).toList();
    final delivered = all.where((o) => o['status'] == 'Delivered').toList();
    final waiting = _fdList(board['ready']);
    Widget head(Map<String, dynamic> o) => stack([
          Row(spacing: 8, children: [Expanded(child: label(_str(o['restaurant_name']), size: 14, weight: FontWeight.w800)), status(o['status'])]),
          label(_str(o['deliver_to']), size: 12.5, ink: _shopMuted),
          label('Collect ${_fdMoney(o['total'])} in cash${_n(o['tip']) > 0 ? ' (includes ${_fdMoney(o['tip'])} tip)' : ''}', size: 12.5, weight: FontWeight.w700),
        ], 4);
    Widget stat(String a, String b) => Expanded(child: stack([label(a, size: 22, weight: FontWeight.w900, ink: Colors.white, align: TextAlign.center), label(b, size: 11, ink: Colors.white, align: TextAlign.center)], 0));
    return stack([
      card(Row(children: [stat('${delivered.length}', 'Delivered'), stat(_fdMoney(delivered.fold<double>(0, (n, o) => n + _n(o['tip']))), 'Tips')]), fill: color),
      if (mine.isNotEmpty) heading('Your deliveries'),
      for (final o in mine)
        card(stack([
          head(o),
          button('Call customer', () => widget.env.onAction({'type': 'call', 'value': _str(o['phone'])}), outline: true, icon: Icons.call),
          if (o['status'] == 'Ready') button('I picked it up', () => act(() => send('rider_pick', {'id': o['id']}))),
          if (o['status'] == 'On the way')
            Row(spacing: 8, children: [
              Expanded(child: field('code ${o['id']}', '4 digit code', max: 4, keyboard: TextInputType.number)),
              button('Delivered', () => act(() => send('rider_deliver', {'id': o['id'], 'code': typed('code ${o['id']}')})), ink: _fdGreen),
            ]),
        ], 8)),
      heading('Waiting for a rider'),
      field('phone', 'Your phone number (customers call you)', max: 15, keyboard: TextInputType.phone, changed: (_) => setState(() {})),
      if (waiting.isEmpty) empty(Icons.delivery_dining, 'No orders are waiting right now'),
      for (final o in waiting)
        card(stack([
          head(o),
          button(typed('phone').isEmpty ? 'Write your phone first' : 'Take this delivery', typed('phone').isEmpty ? null : () => act(() => send('rider_take', {'id': o['id'], 'phone': typed('phone')}))),
        ], 8)),
    ], 12);
  }

  // ---- account, notices, support ----

  Widget account() {
    final profiles = rows('profile_mine');
    final profile = profiles.isEmpty ? null : profiles.first;
    final name = _str(profile?['name']);
    final links = [
      ('orders', Icons.receipt_long, 'My orders'),
      ('favorites', Icons.favorite_border, 'Favourites'),
      ('addresses', Icons.location_on_outlined, 'Addresses'),
      ('offers', Icons.local_offer_outlined, 'Offers and coupons'),
      ('notifications', Icons.notifications_none, 'Notifications'),
      ('help', Icons.support_agent, 'Help and support'),
      ('about', Icons.info_outline, 'About us'),
      ('terms', Icons.description_outlined, 'Terms of use'),
      ('refunds', Icons.undo, 'Cancellation and refunds'),
      ('privacy', Icons.lock_outline, 'Privacy'),
      if (AppData.instance.mayOpen('rider')) ('rider', Icons.delivery_dining, 'Delivery partner'),
      if (AppData.instance.mayOpen('admin')) ('admin', Icons.admin_panel_settings_outlined, 'Restaurant admin'),
    ];
    return stack([
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(radius), gradient: LinearGradient(colors: [color, color.withValues(alpha: 0.66)])),
        child: Row(spacing: 14, children: [
          CircleAvatar(radius: 28, backgroundColor: Colors.white, child: Text(name.isEmpty ? 'Y' : name.characters.first.toUpperCase(), style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.w900))),
          Expanded(child: stack([label(name.isEmpty ? 'Hello!' : name, size: 18, weight: FontWeight.w800, ink: Colors.white), label('Good food is one tap away', size: 12, ink: Colors.white)], 0)),
        ]),
      ),
      if (ready)
        Row(spacing: 8, children: [
          Expanded(child: field('name', 'Your name', max: 40, start: name)),
          button('Save', () => act(() async {
                if (typed('name').isEmpty) return '';
                if (profile == null) {
                  await send('profile_add', {'name': typed('name')});
                } else {
                  await send('profile_edit', {'name': typed('name')}, method: 'PUT', id: _str(profile['id']));
                }
                return 'Saved';
              })),
        ]),
      card(
        stack([
          for (final (to, icon, t) in links)
            InkWell(
              onTap: () => go(to),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(spacing: 12, children: [
                  Container(width: 34, height: 34, decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(11)), child: Icon(icon, size: 18, color: color)),
                  Expanded(child: label(t, size: 14, weight: FontWeight.w600)),
                  const Icon(Icons.chevron_right, color: _shopMuted),
                ]),
              ),
            ),
        ], 0),
        pad: EdgeInsets.zero,
      ),
      button('Log out', () => widget.env.onAction({'type': 'logout'}), icon: Icons.logout),
      button(sure ? 'Tap again to delete for good' : 'Delete my account', () {
        if (!sure) {
          setState(() => sure = true);
          return;
        }
        act(() async {
          await AppData.instance.deleteAccount();
          go('login');
          return 'Account deleted';
        });
      }, ink: _shopRed, outline: true),
    ], 12);
  }

  Widget notices() => stack([
        if (!ready) wait,
        if (ready && rows('notice_list').isEmpty) empty(Icons.notifications_none, 'No notifications yet'),
        for (final n in rows('notice_list'))
          card(Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
            CircleAvatar(radius: 20, backgroundColor: color.withValues(alpha: 0.1), child: Icon(Icons.notifications_none, color: color)),
            Expanded(child: stack([label(_str(n['title']), weight: FontWeight.w800, size: 13.5), label(_str(n['message']), size: 12.5), label(_fdDay(n['createdAt']), size: 11, ink: _shopMuted)], 2)),
          ])),
      ]);

  static const faq = [
    ('Where is my order?', 'Open My orders and tap the order. It shows each step and your rider.'),
    ('How do I pay?', 'Pay cash to the rider when the food arrives.'),
    ('Can I cancel?', 'Yes, until the restaurant accepts the order.'),
    ('What is the delivery code?', 'A 4 digit number you tell the rider, so the food reaches the right person.'),
  ];

  Widget support() {
    final info = rows('food_info').isEmpty ? null : rows('food_info').first;
    final tickets = rows(admin ? 'ticket_all' : 'ticket_mine');
    Future<void> publish(String name, String textKey) async {
      if (typed('subject').isEmpty || typed('message').isEmpty) return say('Write both boxes', true);
      final ok = await act(() async {
        await send(name, {textKey: typed('subject'), 'message': typed('message')});
        return 'Sent';
      });
      if (ok) {
        input('subject').clear();
        input('message').clear();
      }
    }

    return stack([
      if (admin)
        card(stack([
          label('Send a notification to everyone', size: 14, weight: FontWeight.w800),
          field('subject', 'Title'),
          field('message', 'Message'),
          button('Send', () => publish('notice_add', 'title')),
        ], 8))
      else ...[
        if (info != null)
          Row(spacing: 8, children: [
            if (_str(info['phone']).isNotEmpty) Expanded(child: button('Call us', () => widget.env.onAction({'type': 'call', 'value': _str(info['phone'])}), icon: Icons.call)),
            if (_str(info['whatsapp']).isNotEmpty) Expanded(child: button('WhatsApp', () => widget.env.onAction({'type': 'whatsapp', 'value': _str(info['whatsapp'])}), ink: _fdGreen)),
          ]),
        for (final (q, a) in faq)
          card(
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(title: label(q, weight: FontWeight.w700), childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12), expandedAlignment: Alignment.centerLeft, children: [label(a, ink: _shopMuted)]),
            ),
            pad: EdgeInsets.zero,
          ),
        card(stack([
          label('Write to us', size: 14, weight: FontWeight.w800),
          field('subject', 'Subject'),
          field('message', 'What happened?', lines: 3, max: 500),
          button('Send', () => publish('ticket_add', 'subject')),
        ], 8)),
      ],
      for (final t in tickets)
        card(stack([
          label(_str(t['subject']), weight: FontWeight.w800, size: 13.5),
          label(_str(t['message']), size: 12.5, ink: _shopMuted),
          if (_str(t['reply']).isNotEmpty)
            Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(12)), child: label('↪ ${_str(t['reply'])}', size: 12.5))
          else if (admin)
            Row(spacing: 8, children: [
              Expanded(child: field('reply ${t['id']}', 'Reply', max: 500)),
              button('Send', () => act(() => send('ticket_reply', {'id': t['id'], 'reply': typed('reply ${t['id']}')}))),
            ])
          else
            label('Waiting for a reply', size: 11.5, ink: _shopMuted),
        ], 8)),
    ], 12);
  }

  Widget report() {
    final orders = rows('all_orders');
    final now = DateTime.now();
    bool today(Map<String, dynamic> o) {
      final at = DateTime.tryParse(_str(o['createdAt']))?.toLocal() ?? (o['createdAt'] is num ? DateTime.fromMillisecondsSinceEpoch((o['createdAt'] as num).toInt()) : null);
      return at != null && at.year == now.year && at.month == now.month && at.day == now.day;
    }

    final tiles = [
      ('New orders', '${orders.where((o) => o['status'] == 'Placed').length}', Icons.notifications_active_outlined),
      ('In progress', '${orders.where((o) => const ['Accepted', 'Preparing', 'Ready', 'On the way'].contains(o['status'])).length}', Icons.soup_kitchen_outlined),
      ('Today', '${orders.where(today).length}', Icons.today_outlined),
      ('Earned', _fdMoney(orders.where((o) => o['status'] == 'Delivered').fold<double>(0, (n, o) => n + _n(o['total']) - _n(o['tip']))), Icons.payments_outlined),
    ];
    return grid([
      for (final (t, v, icon) in tiles)
        card(stack([Align(alignment: Alignment.centerLeft, child: Icon(icon, color: color)), label(v, size: 22, weight: FontWeight.w900, ink: color), label(t, size: 11.5, ink: _shopMuted)], 2)),
    ]);
  }

  Widget reviews() => stack([
        if (ready && rows('review_all').isEmpty) empty(Icons.star_border, 'No ratings yet'),
        for (final v in rows('review_all'))
          card(stack([
            label('${_str(byId('restaurant_list', v['restaurant'])?['name'] ?? 'Restaurant')}  ${'★' * _n(v['stars']).toInt()}', weight: FontWeight.w800),
            label(_str(v['comment']).isEmpty ? 'No words' : _str(v['comment']), size: 12.5),
            button('Remove', () => act(() async {
                  await AppData.instance.remove('review_remove', _str(v['id']));
                  await _load(repeat: true);
                  return 'Removed';
                }), ink: _shopRed, outline: true),
          ], 6)),
      ]);

  @override
  Widget build(BuildContext context) {
    if (!AppData.instance.hasBackend) return card(label('Connect the backend to see this part working.', ink: _shopMuted, align: TextAlign.center));
    return switch (type) {
      'fdoffers' => offers(),
      'fdcoupons' => coupons(),
      'fdcuisines' => cuisines(),
      'fdrestaurants' => restaurants(),
      'fddishes' => dishes(),
      'fdmenu' => menu(),
      'fddish' => dishDetail(),
      'fdcartbar' => cartStrip(),
      'fdcart' => cart(),
      'fdorders' => orders(),
      'fdorder' => order(),
      'fdrider' => rider(),
      'fdaccount' => account(),
      'fdnotices' => notices(),
      'fdsupport' => support(),
      'fdreport' => report(),
      _ => reviews(),
    };
  }
}
