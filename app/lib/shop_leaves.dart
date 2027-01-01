// The shop components: data-bound blocks for the fixed shop backend. Mirrors web/src/ShopLeaves.jsx.
part of 'leaves.dart';

const _shopInk = Color(0xFF0F172A);
const _shopMuted = Color(0xFF64748B);
const _shopLine = Color(0xFFE8EDF3);
const _shopRed = Color(0xFFDC2626);
const _shopGreen = Color(0xFF15803D);
String _shopWanted = ''; // the category tapped on another screen

Widget? _shopLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  const parts = {'shopslider', 'shopcategories', 'shopproducts', 'shopdetail', 'shopcart', 'shoporders', 'shoporder', 'shopnotices', 'shopsupport', 'shopreport', 'shopaccount', 'shopcompare', 'shopsubscriptions', 'shopreviews'};
  if (!parts.contains(type)) return null;
  return _Shop(key: ValueKey('$type ${p['source']} ${p['title']}'), type: type, p: p, env: env, color: _c(p, 'color') ?? primary);
}

typedef _Rows = List<Map<String, dynamic>>;
double _n(Object? v) => v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;
String _str(Object? v) => '${v ?? ''}';
String _money(Object? v) {
  final rate = _n(_shopPrefs['rate']);
  if (_shopPrefs['cur'] == 'USD' && rate > 0) return '\$${(_n(v) / rate).toStringAsFixed(2)}';
  final s = _n(v).round().toString();
  if (s.length <= 3) return '₹$s';
  final head = s.substring(0, s.length - 3).replaceAllMapped(RegExp(r'\B(?=(\d\d)+(?!\d))'), (_) => ',');
  return '₹$head,${s.substring(s.length - 3)}';
}

int _offPercent(Map<String, dynamic> x) => _n(x['mrp']) > _n(x['price']) ? ((1 - _n(x['price']) / _n(x['mrp'])) * 100).round() : 0;
List<String> _words(Object? v) => _str(v).split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
DateTime _when(Object? ms) => DateTime.fromMillisecondsSinceEpoch(_n(ms).toInt());
String _day(Object? ms) => _n(ms) == 0 ? '' : '${_when(ms).day} ${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][_when(ms).month - 1]}';
String _orderNo(Object? id) => _str(id).length > 8 ? _str(id).substring(0, 8) : _str(id);

class _Shop extends StatefulWidget {
  const _Shop({super.key, required this.type, required this.p, required this.env, required this.color});
  final String type;
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_Shop> createState() => _ShopState();
}

class _ShopState extends State<_Shop> {
  final data = <String, _Rows>{}; // API name (with its filter) -> rows
  String error = '';
  int seen = -1;
  bool busy = false;
  Timer? slide;
  int at = 0;

  // filters and form state
  String search = '', category = '', brand = '', sort = 'new', size = '', colour = '', code = '', address = '', only = '';
  int price = -1, qty = 1, stars = 0;
  bool top = false, filtersOpen = false, usePoints = false, sure = false;
  String delivery = '', record = '';
  Map<String, dynamic>? points, gift;
  Map<String, dynamic>? picked, applied;
  final inputs = <String, TextEditingController>{};

  String get type => widget.type;
  Map<String, dynamic> get p => widget.p;
  Color get color => widget.color;
  bool get admin => _b(p, 'admin', false);
  String get look => _s(p, 'look', 'classic');
  bool get premium => _b(p, 'premium', false);

  /// A section name; the Premium look adds a colour mark and, on short shelves, "See all".
  Widget sectionTitle(String t, {VoidCallback? more}) {
    if (!premium) return heading(t);
    return Row(children: [
      Container(width: 4, height: 18, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(9))),
      const SizedBox(width: 8),
      Expanded(child: label(t, size: 18, weight: FontWeight.w800)),
      if (more != null) InkWell(onTap: more, child: label('See all ›', size: 12, weight: FontWeight.w700, ink: color)),
    ]);
  }

  @override
  void initState() {
    super.initState();
    final chosen = AppData.instance.picked;
    final wanted = type == 'shopdetail' ? 'product' : type == 'shoporder' ? 'orders' : '';
    if (chosen != null && chosen.table == wanted) picked = chosen.row;
    if (_b(p, 'chips', false)) category = _shopWanted;
    AppData.instance.addListener(_load);
    if (type == 'shopslider') slide = Timer.periodic(const Duration(seconds: 4), (_) { if (mounted) setState(() => at++); });
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    slide?.cancel();
    AppData.instance.removeListener(_load);
    for (final c in inputs.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController input(String key, [String start = '']) => inputs.putIfAbsent(key, () => TextEditingController(text: start));
  String typed(String key) => inputs[key]?.text.trim() ?? '';
  void redraw(VoidCallback change) => setState(change);

  _Rows rows(String name) => data[name] ?? const [];
  bool loaded(String name) => data.containsKey(name);

  Future<void> _get(String name, {String? as, Map<String, String> params = const {}}) async {
    try {
      final res = await AppData.instance.page(name, {'limit': '100', ...params});
      data[as ?? name] = res.items;
    } on DataError catch (e) {
      data[as ?? name] = [];
      error = e.message;
    }
  }

  List<String> get _needs => switch (type) {
        'shopslider' => ['banner_list', 'cart_mine', if (_b(p, 'header', false)) 'products_popular'],
        'shopaccount' => ['profile_mine', 'shop_info'],
        'shopcompare' => ['products'],
        'shopsubscriptions' => [admin ? 'subscription_all' : 'subscription_mine', 'products'],
        'shopreviews' => ['review_all', 'products'],
        'shopcategories' => ['category_list'],
        'shopproducts' => switch (_s(p, 'source', 'products')) {
            'wishlist' || 'recommended' => ['products', 'wishlist_mine'],
            'recent' => ['products'],
            final other => [other],
          },
        'shopdetail' => ['products', 'wishlist_mine', 'area_list'],
        'shopcart' => ['cart_mine', 'products', 'address_mine', 'offers', 'area_list'],
        'shoporders' => [admin ? 'all_orders' : 'my_orders'],
        'shoporder' => [admin ? 'all_orders' : 'my_orders', 'shop_info'],
        'shopnotices' => ['notice_list', 'my_orders'],
        'shopsupport' => ['shop_info', admin ? 'ticket_all' : 'ticket_mine'],
        _ => ['all_orders', 'products', 'all_carts'],
      };

  Future<void> _load() async {
    if (!mounted || !AppData.instance.hasBackend || seen == AppData.instance.version) return;
    seen = AppData.instance.version;
    error = '';
    await _readShopPrefs();
    await Future.wait(_needs.map(_get));
    final x = product;
    if (type == 'shopdetail' && x != null) await _get('reviews', params: {'product': _str(x['id'])});
    final o = order;
    if (type == 'shoporder' && o != null) await _get(admin ? 'all_order_items' : 'order_items', as: 'items', params: {'order_ref': _str(o['id'])});
    if (type == 'shopdetail' && x != null) _seen(_str(x['id']));
    if ((type == 'shopaccount' || type == 'shopcart') && AppData.instance.loggedIn) {
      try {
        points = (await AppData.instance.api('my_points', method: 'POST', body: {}, quiet: true) as Map).cast<String, dynamic>();
      } on DataError catch (_) {
        points = null;
      }
    }
    if (type == 'shopaccount' && rows('shop_info').isNotEmpty && _n(rows('shop_info').first['usd_rate']) != _n(_shopPrefs['rate'])) {
      _setShopPrefs({'rate': _n(rows('shop_info').first['usd_rate'])});
    }
    if (mounted) setState(() {});
  }

  /// The tapped row, with what the server says about it now.
  Map<String, dynamic>? _fresh(String list) {
    final row = picked;
    if (row == null) return null;
    for (final r in rows(list)) {
      if (r['id'] == row['id']) return r;
    }
    return row;
  }

  Map<String, dynamic>? get product => _fresh('products');
  Map<String, dynamic>? get order => _fresh(admin ? 'all_orders' : 'my_orders');

  void go(String screen) => widget.env.onAction({'type': 'screen', 'screen': screen});

  void open(String screen, String table, Map<String, dynamic> row) {
    AppData.instance.picked = PickedRow(screen, table, row);
    go(screen);
  }

  void say(String text, [bool bad = false]) {
    if (!mounted || text.isEmpty) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(text), backgroundColor: bad ? _shopRed : null));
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

  Future<dynamic> send(String name, {String method = 'POST', String? id, Map<String, dynamic>? body}) =>
      AppData.instance.api(name, method: method, id: id, body: body);

  Future<String> flow(String name, Map<String, dynamic> body) async => _str((await send(name, body: body))?['message']);

  Future<void> addToCart(Map<String, dynamic> x, int count, [String s = '', String c = '']) async {
    final cart = (await AppData.instance.page('cart_mine', {'limit': '100'})).items;
    Map<String, dynamic>? line;
    for (final l in cart) {
      if (l['product'] == x['id'] && _str(l['size']) == s && _str(l['color']) == c) line = l;
    }
    if (line != null) {
      await send('cart_edit', method: 'PUT', id: _str(line['id']), body: {'qty': math.min(20, _n(line['qty']).toInt() + count)});
    } else {
      await send('cart_add', body: {'product': x['id'], 'qty': count, 'size': s, 'color': c});
    }
  }

  // ---- small pieces ----

  Widget box(Widget child, {EdgeInsets pad = const EdgeInsets.all(12), VoidCallback? onTap, Color? border}) => Material(
        color: Colors.white,
        elevation: premium ? 3 : look == 'bold' ? 4 : 0,
        shadowColor: const Color(0x330F172A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(look == 'bold' ? 22 : premium ? 20 : 16),
          side: look == 'bold' || premium ? BorderSide.none : BorderSide(color: border ?? _shopLine),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: pad, child: child)),
      );

  Widget pic(Object? src, {double? w, double? h, double radius = 0}) {
    final url = AppData.instance.absolute(_str(src));
    final empty = Container(width: w, height: h, color: color.withValues(alpha: 0.08), child: Icon(Icons.shopping_bag_outlined, color: color));
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url.startsWith('http') ? CachedNetworkImage(imageUrl: url, width: w, height: h, fit: BoxFit.cover, errorWidget: (context, url, error) => empty) : empty,
    );
  }

  Widget label(String t, {double size = 13, FontWeight weight = FontWeight.w400, Color ink = _shopInk, int? lines, TextAlign? align}) =>
      Text(_tr(t), maxLines: lines, textAlign: align, overflow: lines == null ? null : TextOverflow.ellipsis, style: TextStyle(fontSize: size, fontWeight: weight, color: ink, height: 1.3));

  Widget button(String t, VoidCallback? onTap, {Color? ink, bool outline = false, bool small = false}) {
    final c = ink ?? color;
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    final pad = EdgeInsets.symmetric(horizontal: 12, vertical: small ? 6 : 12);
    final text = Text(_tr(t), textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, fontSize: small ? 12 : 13.5));
    final tap = busy ? null : onTap;
    return outline
        ? OutlinedButton(onPressed: tap, style: OutlinedButton.styleFrom(foregroundColor: c, side: BorderSide(color: c, width: 1.5), shape: shape, padding: pad, minimumSize: const Size(0, 34)), child: text)
        : FilledButton(onPressed: tap, style: FilledButton.styleFrom(backgroundColor: c, foregroundColor: Colors.white, shape: shape, padding: pad, minimumSize: const Size(0, 38)), child: text);
  }

  Widget chip(String t, bool on, VoidCallback onTap) => InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(color: on ? color : Colors.white, borderRadius: BorderRadius.circular(99), border: Border.all(color: on ? color : _shopLine)),
          child: label(t, size: 12, weight: FontWeight.w600, ink: on ? Colors.white : _shopInk),
        ),
      );

  Widget strip(List<Widget> children, [double gap = 8]) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: gap, children: children),
      );

  Widget stack(List<Widget> children, [double gap = 10]) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, spacing: gap, children: children);

  Widget line(String a, String b, {Color? ink, bool strong = false}) => Row(children: [
        Expanded(child: label(a, size: strong ? 14 : 12.5, weight: strong ? FontWeight.w800 : FontWeight.w400, ink: ink ?? _shopInk)),
        label(b, size: strong ? 14 : 12.5, weight: strong ? FontWeight.w800 : FontWeight.w400, ink: ink ?? _shopInk),
      ]);

  Widget field(String key, String hint, {int lines = 1, String start = '', TextInputType? keys}) => TextField(
        controller: input(key, start),
        minLines: lines,
        maxLines: lines,
        keyboardType: keys,
        style: const TextStyle(fontSize: 13, color: _shopInk),
        decoration: InputDecoration(
          hintText: _tr(hint),
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _shopLine)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: color, width: 1.5)),
        ),
      );

  Widget rating(Object? value, [Object? count]) => _n(value) <= 0
      ? const SizedBox.shrink()
      : Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: _shopGreen, borderRadius: BorderRadius.circular(6)),
            child: label('${_n(value) == _n(value).roundToDouble() ? _n(value).round() : value} ★${_n(count) > 0 ? ' (${_n(count).round()})' : ''}', size: 11, weight: FontWeight.w700, ink: Colors.white),
          ),
        );

  Widget priceRow(Map<String, dynamic> x, [double size = 14]) => Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
        label(_money(x['price']), size: size, weight: FontWeight.w800),
        if (_offPercent(x) > 0) Text(_money(x['mrp']), style: TextStyle(fontSize: size - 3, color: _shopMuted, decoration: TextDecoration.lineThrough)),
        if (_offPercent(x) > 0) label('${_offPercent(x)}% off', size: size - 3, weight: FontWeight.w700, ink: _shopGreen),
      ]);

  Widget stepper(int value, ValueChanged<int> change, [int max = 20]) => Container(
        decoration: BoxDecoration(border: Border.all(color: color, width: 1.5), borderRadius: BorderRadius.circular(10)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          InkWell(onTap: value > 1 && !busy ? () => change(value - 1) : null, child: Padding(padding: const EdgeInsets.all(5), child: Icon(Icons.remove, size: 18, color: color))),
          SizedBox(width: 26, child: label('$value', weight: FontWeight.w800, align: TextAlign.center)),
          InkWell(onTap: value < max && !busy ? () => change(value + 1) : null, child: Padding(padding: const EdgeInsets.all(5), child: Icon(Icons.add, size: 18, color: color))),
        ]),
      );

  Widget empty(String icon, String text, [Widget? more]) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
        child: Column(spacing: 8, children: [Text(icon, style: const TextStyle(fontSize: 34)), label(text, ink: _shopMuted, align: TextAlign.center), if (more != null) more]),
      );

  Widget status(String t) {
    final tone = RegExp('Cancel|Return|Replace').hasMatch(t) ? const Color(0xFFB45309) : t == 'Delivered' ? _shopGreen : const Color(0xFF1D4ED8);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: tone.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(99)),
      child: label(t, size: 11, weight: FontWeight.w800, ink: tone),
    );
  }

  Widget heading(String t) => label(t, size: 16, weight: FontWeight.w800);

  @override
  Widget build(BuildContext context) {
    if (!AppData.instance.hasBackend) return box(label('Connect the database first', ink: _shopMuted));
    final body = switch (type) {
      'shopslider' => _slider(),
      'shopcategories' => _categories(),
      'shopproducts' => _products(),
      'shopdetail' => _detail(),
      'shopcart' => _cart(),
      'shoporders' => _orders(),
      'shoporder' => _order(),
      'shopnotices' => _notices(),
      'shopsupport' => _support(),
      'shopaccount' => _account(),
      'shopcompare' => _compare(),
      'shopsubscriptions' => _subscriptions(),
      'shopreviews' => _moderate(),
      _ => _report(),
    };
    if (error.isEmpty) return body;
    return stack([label(error, size: 12, ink: _shopRed), body]);
  }

  // ---- 1. banners ----
  Widget _slider() {
    final kind = _b(p, 'header', false) ? _kindOf('shop', _s(p, 'kind', '')) : null;
    if (kind != null) return _kindHeader(kind);
    final list = rows('banner_list');
    if (list.isEmpty) return const SizedBox.shrink();
    final b = list[at % list.length];
    final height = premium ? 190.0 : look == 'fresh' ? 130.0 : 170.0;
    final waiting = rows('cart_mine').length;
    final banner = ClipRRect(
      borderRadius: BorderRadius.circular(look == 'bold' ? 24 : 18),
      child: SizedBox(
        height: height,
        child: Stack(fit: StackFit.expand, children: [
          pic(b['image']),
          const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x1A000000), Color(0x73000000), Color(0xD9000000)], stops: [0, 0.45, 1]))),
          Positioned(
            left: 14,
            right: 14,
            bottom: 14,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              label(_str(b['title']), size: premium ? 21 : 17, weight: FontWeight.w800, ink: Colors.white, lines: 2),
              if (premium) const SizedBox(height: 10),
              if (premium)
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(99),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: () => go('search'),
                    child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), child: label('Shop now →', size: 12, weight: FontWeight.w800, ink: color)),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );
    if (waiting == 0) return banner;
    return stack([button('🛒 $waiting item${waiting > 1 ? 's' : ''} waiting in your cart ›', () => go('cart'), outline: true), banner]);
  }

  /// The header of a kind of shop, in place of the banner slider.
  Widget _kindHeader(_Kind kind) {
    final offer = rows('banner_list').firstOrNull;
    final image = _str(offer?['image']);
    final waiting = rows('cart_mine').length;
    final look = image.isEmpty ? kind : _Kind({...kind.map, 'photos': [image, ...kind.photos.skip(1)]});
    final top = _kindTop(look,
        bare: true, accent: color, name: '', place: '', listTitle: 'Best sellers', onCta: () => go('search'), onProfile: () {},
        note: offer == null ? null : (title: _str(offer['title']), sub: 'Tap to shop', onTap: () => go('search')),
        rows: [for (final x in rows('products_popular').take(4)) (title: _str(x['name']), sub: _str(x['brand']), price: _money(x['price']), photo: _str(x['image']), onTap: () => open('product', 'product', x))]);
    if (waiting == 0) return top;
    return stack([button('🛒 $waiting item${waiting > 1 ? 's' : ''} waiting in your cart ›', () => go('cart'), outline: true), top]);
  }

  // ---- 2. categories ----
  Widget _categories() {
    final list = rows('category_list');
    if (list.isEmpty) return const SizedBox.shrink();
    final side = premium ? 72.0 : look == 'bold' ? 66.0 : 58.0;
    return stack([
      if (_s(p, 'title').isNotEmpty) sectionTitle(_s(p, 'title')),
      strip([
        for (final c in list)
          InkWell(
            onTap: () { _shopWanted = _str(c['name']); go('categories'); },
            child: SizedBox(
              width: side + 8,
              child: Column(spacing: 5, children: [
                if (premium)
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(22)),
                    child: pic(c['image'], w: side - 8, h: side - 8, radius: 18),
                  )
                else
                  pic(c['image'], w: side, h: side, radius: look == 'fresh' ? 18 : side),
                label(_str(c['name']), size: 11, weight: FontWeight.w600, lines: 1),
              ]),
            ),
          ),
      ], 14),
    ]);
  }

  // ---- 3. products ----
  Widget _products() {
    final source = _s(p, 'source', 'products');
    final wish = source == 'wishlist';
    final from = wish || source == 'recent' || source == 'recommended' ? 'products' : source;
    var list = rows(from);
    if (source == 'recent') list = [for (final id in _kept('recent')) ...list.where((x) => x['id'] == id)];
    if (source == 'recommended') list = _recommend(list, [..._kept('recent'), for (final w in rows('wishlist_mine')) _str(w['product'])]);
    if (wish) list = list.where((x) => rows('wishlist_mine').any((w) => w['product'] == x['id'])).toList();
    final brands = list.map((x) => _str(x['brand'])).where((b) => b.isNotEmpty).toSet().toList();
    final categories = rows(from).map((x) => _str(x['category_label'])).where((b) => b.isNotEmpty).toSet().toList();
    final q = typed('search').toLowerCase();
    bool priceOk(double v) => price < 0 || (price == 0 ? v < 500 : price == 1 ? v >= 500 && v <= 2000 : v > 2000);
    list = list.where((x) => (q.isEmpty || '${x['name']} ${x['brand']} ${x['category_label']}'.toLowerCase().contains(q)) && (category.isEmpty || x['category_label'] == category) && priceOk(_n(x['price'])) && (brand.isEmpty || x['brand'] == brand) && (!top || _n(x['rating']) >= 4)).toList();
    if (sort == 'low') list.sort((a, b) => _n(a['price']).compareTo(_n(b['price'])));
    if (sort == 'high') list.sort((a, b) => _n(b['price']).compareTo(_n(a['price'])));
    if (sort == 'rate') list.sort((a, b) => _n(b['rating']).compareTo(_n(a['rating'])));
    final max = _n(p['max']).toInt();
    if (max > 0 && list.length > max) list = list.sublist(0, max);
    final filtering = q.isNotEmpty || category.isNotEmpty || price >= 0 || brand.isNotEmpty || top;
    if (!_b(p, 'filters', false) && !wish && loaded(from) && list.isEmpty) {
      return source == 'recent' && _s(p, 'title').isEmpty ? empty('🕘', 'No products yet') : const SizedBox.shrink();
    }
    final wide = !premium && look == 'fresh';
    final one = !premium && look == 'bold' && !_b(p, 'compact', false);
    return stack([
      if (_s(p, 'title').isNotEmpty) sectionTitle(_s(p, 'title'), more: max > 0 && !wish ? () => go('search') : null),
      if (_b(p, 'search', false))
        TextField(
          controller: input('search'),
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(hintText: _tr('Search products and brands'), isDense: true, prefixIcon: const Icon(Icons.search, size: 20), filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _shopLine))),
        ),
      if (_b(p, 'chips', false) && categories.isNotEmpty)
        strip([for (final c in ['', ...categories]) chip(c.isEmpty ? 'All' : c, category == c, () => setState(() { category = c; _shopWanted = c; }))]),
      if (_b(p, 'filters', false))
        strip([
          chip('⚙ Filters', filtersOpen, () => setState(() => filtersOpen = !filtersOpen)),
          for (final s in const [['new', 'Newest'], ['low', 'Price ↑'], ['high', 'Price ↓'], ['rate', 'Top rated']]) chip(s[1], sort == s[0], () => setState(() => sort = s[0])),
        ]),
      if (_b(p, 'filters', false) && filtersOpen)
        box(stack([
          label('Price', size: 12, weight: FontWeight.w700),
          strip([for (final (i, t) in const ['Under ₹500', '₹500 – ₹2,000', 'Above ₹2,000'].indexed) chip(t, price == i, () => setState(() => price = price == i ? -1 : i))]),
          if (brands.isNotEmpty) label('Brand', size: 12, weight: FontWeight.w700),
          if (brands.isNotEmpty) strip([for (final b in brands) chip(b, brand == b, () => setState(() => brand = brand == b ? '' : b))]),
          strip([
            chip('4★ and above', top, () => setState(() => top = !top)),
            chip('Clear all', false, () => setState(() { price = -1; brand = ''; top = false; category = ''; _shopWanted = ''; })),
          ]),
        ], 8)),
      if (!loaded(from)) const Center(child: CircularProgressIndicator()),
      if (loaded(from) && list.isEmpty) empty(wish ? '🤍' : '🔍', wish ? 'Your wishlist is empty' : filtering ? 'Nothing matches. Try other filters.' : 'No products yet'),
      LayoutBuilder(builder: (context, c) {
        final width = wide || one ? c.maxWidth : (c.maxWidth - 12) / 2;
        return Wrap(spacing: 12, runSpacing: 12, children: [for (final x in list) SizedBox(width: width, child: _card(x, wide, one, wish))]);
      }),
    ]);
  }

  Widget _card(Map<String, dynamic> x, bool wide, bool one, bool wish) {
    final stock = _n(x['stock']) > 0;
    void view() => open('product', 'product', x);
    void add() {
      if (_words(x['sizes']).isNotEmpty || _words(x['colors']).isNotEmpty) return view();
      act(() async { await addToCart(x, 1); return '${x['name']} added to cart'; });
    }

    final photo = Stack(children: [
      pic(x['image'], w: wide ? 100 : double.infinity, h: wide ? 130 : one ? 190 : premium ? 150 : 130),
      if (_offPercent(x) > 0)
        Positioned(top: 8, left: 8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3), decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)), child: label('${_offPercent(x)}% OFF', size: 10, weight: FontWeight.w800, ink: Colors.white))),
      if (wish)
        Positioned(
          top: 2,
          right: 2,
          child: IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: Colors.white),
            icon: const Icon(Icons.favorite, color: _shopRed, size: 18),
            onPressed: () => act(() async {
              for (final w in rows('wishlist_mine').where((w) => w['product'] == x['id']).toList()) {
                await send('wishlist_remove', method: 'DELETE', id: _str(w['id']));
              }
              return 'Removed from wishlist';
            }),
          ),
        ),
    ]);
    final info = Padding(
      padding: const EdgeInsets.all(10),
      child: stack([
        if (premium)
          SizedBox(height: 14, child: label(_str(x['brand']).toUpperCase(), size: 10, weight: FontWeight.w700, ink: _shopMuted, lines: 1))
        else if (_str(x['brand']).isNotEmpty)
          label(_str(x['brand']).toUpperCase(), size: 10, weight: FontWeight.w700, ink: _shopMuted, lines: 1),
        SizedBox(height: wide ? null : 34, child: label(_str(x['name']), weight: FontWeight.w600, lines: 2)),
        // Fixed heights keep the two cards of a row the same size.
        if (premium) SizedBox(height: 20, child: Align(alignment: Alignment.centerLeft, child: rating(x['rating'], x['rating_count']))) else rating(x['rating'], x['rating_count']),
        if (premium) SizedBox(height: 22, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: priceRow(x))) else priceRow(x),
        stock ? button(premium ? '+ Add to cart' : 'Add to cart', add, outline: !premium, small: true) : label('Out of stock', size: 12, weight: FontWeight.w700, ink: _shopRed),
      ], 4),
    );
    return box(wide ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [photo, Expanded(child: info)]) : stack([photo, info], 0), pad: EdgeInsets.zero, onTap: view);
  }

  // ---- 4. product page ----
  Widget _detail() {
    final x = product;
    if (x == null) return empty('🛍', 'Choose a product from the shop', button('Go to shop', () => go('home')));
    final photos = [x['image'], x['image2'], x['image3']].where((s) => _str(s).isNotEmpty).toList();
    Map<String, dynamic>? wish;
    for (final w in rows('wishlist_mine')) {
      if (w['product'] == x['id']) wish = w;
    }
    final related = rows('products').where((r) => r['id'] != x['id'] && r['category_label'] == x['category_label']).take(6).toList();
    final stock = _n(x['stock']).toInt();
    void add(bool buy) => act(() async {
          if (_words(x['sizes']).isNotEmpty && size.isEmpty) throw const DataError('Choose a size');
          if (_words(x['colors']).isNotEmpty && colour.isEmpty) throw const DataError('Choose a colour');
          await addToCart(x, qty, size, colour);
          if (buy) go('cart');
          return 'Added to cart';
        });
    final height = look == 'bold' ? 300.0 : 250.0;
    return stack([
      Stack(children: [
        SizedBox(
          height: height,
          child: PageView(children: [for (final s in photos.isEmpty ? [''] : photos) pic(s, w: double.infinity, h: height, radius: 18)]),
        ),
        Positioned(
          top: 6,
          right: 6,
          child: IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: Colors.white),
            icon: Icon(wish == null ? Icons.favorite_border : Icons.favorite, color: wish == null ? _shopMuted : _shopRed),
            onPressed: () => act(() async {
              if (wish != null) {
                await send('wishlist_remove', method: 'DELETE', id: _str(wish['id']));
                return 'Removed from wishlist';
              }
              await send('wishlist_add', body: {'product': x['id']});
              return 'Saved to wishlist';
            }),
          ),
        ),
        if (photos.length > 1) Positioned(right: 10, bottom: 10, child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(99)), child: label('Swipe · ${photos.length} photos', size: 10, ink: Colors.white))),
      ]),
      if (_str(x['brand']).isNotEmpty) label(_str(x['brand']).toUpperCase(), size: 11, weight: FontWeight.w800, ink: color),
      label(_str(x['name']), size: 19, weight: FontWeight.w800),
      rating(x['rating'], x['rating_count']),
      priceRow(x, 20),
      label(stock > 5 ? 'In stock' : stock > 0 ? 'Only $stock left' : 'Out of stock', size: 12, weight: FontWeight.w700, ink: stock > 5 ? _shopGreen : stock > 0 ? const Color(0xFFB45309) : _shopRed),
      if (_words(x['sizes']).isNotEmpty) label('Size', weight: FontWeight.w700),
      if (_words(x['sizes']).isNotEmpty) strip([for (final s in _words(x['sizes'])) chip(s, size == s, () => setState(() => size = s))]),
      if (_words(x['colors']).isNotEmpty) label('Colour', weight: FontWeight.w700),
      if (_words(x['colors']).isNotEmpty) strip([for (final s in _words(x['colors'])) chip(s, colour == s, () => setState(() => colour = s))]),
      if (stock > 0) Row(spacing: 10, children: [label('Quantity', weight: FontWeight.w700), stepper(qty, (v) => setState(() => qty = v), math.min(20, stock))]),
      Row(spacing: 10, children: [
        Expanded(child: button('Add to cart', stock < 1 ? null : () => add(false), outline: true)),
        Expanded(child: button('Buy now', stock < 1 ? null : () => add(true))),
      ]),
      Wrap(spacing: 8, runSpacing: 8, children: [
        if (_str(x['video']).isNotEmpty) button('Watch video', () => widget.env.onAction({'type': 'url', 'url': x['video']}), outline: true, small: true),
        button('Compare', () => _toggleCompare(_str(x['id'])), outline: !_kept('compare').contains(x['id']), small: true),
        button('Share', () => widget.env.onAction({'type': 'share', 'value': '', 'message': '${x['name']} for ${_money(x['price'])}'}), outline: true, small: true),
        if (_kept('compare').length > 1) button('Compare products', () => go('compare'), outline: true, small: true),
      ]),
      box(stack([
        label('Check delivery', size: 12, weight: FontWeight.w800),
        Row(spacing: 8, children: [Expanded(child: field('pin', 'Your pincode', keys: TextInputType.number)), button('Check', () => setState(() => delivery = _deliveryTo(typed('pin'))), outline: true)]),
        if (delivery.isNotEmpty) label(delivery, size: 12, ink: delivery.startsWith('We') ? _shopGreen : _shopRed),
        label('Remind me to reorder', size: 12, weight: FontWeight.w800),
        strip([
          for (final n in const [7, 15, 30])
            chip('Every $n days', false, () => act(() async {
              final next = DateTime.now().add(Duration(days: n)).toIso8601String().substring(0, 10);
              await send('subscription_add', body: {'product': x['id'], 'qty': qty, 'every': n, 'next_date': next});
              return 'We will remind you every $n days';
            })),
        ]),
      ], 8)),
      Row(spacing: 6, children: [
        for (final f in const [['🚚', 'Free over ₹499'], ['💵', 'Cash on Delivery'], ['↩️', 'Return and replace']])
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(12)),
              child: Column(children: [Text(f[0], style: const TextStyle(fontSize: 17)), label(f[1], size: 10.5, weight: FontWeight.w600, align: TextAlign.center)]),
            ),
          ),
      ]),
      if (_str(x['description']).isNotEmpty) label('About this item', size: 14, weight: FontWeight.w800),
      if (_str(x['description']).isNotEmpty) label(_str(x['description']), ink: const Color(0xFF475569)),
      label('Ratings and reviews', size: 14, weight: FontWeight.w800),
      for (final r in rows('reviews'))
        box(stack([
          Row(spacing: 8, children: [rating(r['stars']), Expanded(child: label('${_str(r['author']).isEmpty ? 'Customer' : r['author']} · ${_day(r['createdAt'])}', size: 11, ink: _shopMuted, lines: 1, align: TextAlign.right))]),
          if (_str(r['comment']).isNotEmpty) label(_str(r['comment']), size: 12.5),
        ], 5), pad: const EdgeInsets.all(10)),
      if (loaded('reviews') && rows('reviews').isEmpty) label('No reviews yet', size: 12, ink: _shopMuted),
      box(stack([
        label('Bought it? Rate it', size: 12, weight: FontWeight.w700),
        Row(children: [for (var n = 1; n <= 5; n++) InkWell(onTap: () => setState(() => stars = n), child: Padding(padding: const EdgeInsets.all(2), child: Icon(Icons.star_rounded, size: 30, color: n <= stars ? const Color(0xFFF59E0B) : const Color(0xFFCBD5E1))))]),
        field('comment', 'How was it? (optional)', lines: 3),
        button('Submit review', () => act(() async {
          if (stars == 0) throw const DataError('Tap the stars first');
          final said = await flow('add_review', {'product': x['id'], 'stars': stars, 'comment': typed('comment')});
          inputs['comment']?.clear();
          return said;
        }), outline: true),
      ], 8)),
      if (related.isNotEmpty) label('You may also like', size: 14, weight: FontWeight.w800),
      if (related.isNotEmpty)
        strip([
          for (final r in related)
            SizedBox(
              width: 130,
              child: box(stack([
                pic(r['image'], w: 130, h: 100),
                Padding(padding: const EdgeInsets.all(8), child: stack([label(_str(r['name']), size: 12, weight: FontWeight.w600, lines: 1), label(_money(r['price']), size: 12, weight: FontWeight.w800)], 2)),
              ], 0), pad: EdgeInsets.zero, onTap: () {
                setState(() { picked = r; size = ''; colour = ''; qty = 1; stars = 0; data.remove('reviews'); });
                seen = -1;
                _load();
              }),
            ),
        ], 10),
    ]);
  }

  Map<String, dynamic>? _area(String pin) {
    for (final a in rows('area_list')) {
      if (pin.startsWith(_str(a['prefix']))) return a;
    }
    return null;
  }

  String _deliveryTo(String pin) {
    if (!RegExp(r'^[1-9][0-9]{5}$').hasMatch(pin)) return 'Write a 6 digit pincode';
    final area = _area(pin);
    if (rows('area_list').isNotEmpty && area == null) return 'Sorry, we do not deliver to $pin yet';
    final days = _n(area?['days']).round();
    final charge = _n(area?['charge']) > 0 ? area!['charge'] : 40;
    return 'We deliver to $pin${days > 0 ? ' in about $days days' : ''}. Delivery ${_money(charge)}, free over ${_money(499)}.';
  }

  // ---- 5. cart ----
  Widget _cart() {
    if (!loaded('cart_mine') || !loaded('products')) return const Center(child: CircularProgressIndicator());
    if (rows('cart_mine').isEmpty) return empty('🛒', 'Your cart is empty', button('Start shopping', () => go('home')));
    final lines = <(Map<String, dynamic>, Map<String, dynamic>)>[
      for (final l in rows('cart_mine'))
        for (final x in rows('products'))
          if (x['id'] == l['product']) (l, x),
    ];
    final sum = lines.fold<double>(0, (s, l) => s + _n(l.$2['price']) * _n(l.$1['qty']));
    final discount = applied != null && applied!['sum'] == sum ? _n(applied!['discount']) : 0.0;
    final chosen = address.isNotEmpty ? address : rows('address_mine').isEmpty ? '' : _str(rows('address_mine').first['id']);
    var pin = '';
    for (final a in rows('address_mine')) {
      if (a['id'] == chosen) pin = _str(a['pincode']);
    }
    final area = _area(pin);
    final blocked = pin.isNotEmpty && rows('area_list').isNotEmpty && area == null;
    final ship = sum < 499 ? (_n(area?['charge']) > 0 ? _n(area!['charge']) : 40.0) : 0.0;
    final card = gift == null ? 0.0 : math.min(_n(gift!['amount']), sum - discount + ship);
    final balance = _n(points?['points']);
    final pts = usePoints ? math.min(balance, sum - discount + ship - card) : 0.0;
    final total = sum - discount + ship - card - pts;
    void apply(String value) => act(() async {
          input('code').text = value;
          if (value.trim().isEmpty) throw const DataError('Type a coupon code');
          final res = await send('check_coupon', body: {'coupon': value.trim()});
          applied = {'discount': res['discount'], 'code': res['code'], 'sum': sum};
          return 'You save ${_money(res['discount'])}';
        });
    return stack([
      if (sum > 0 && sum < 499)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(12)),
          child: stack([
            label('Add ${_money(499 - sum)} more for free delivery', size: 12, weight: FontWeight.w600),
            ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: sum / 499, color: color, backgroundColor: color.withValues(alpha: 0.15), minHeight: 5)),
          ], 6),
        ),
      for (final (l, x) in lines)
        box(Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
          pic(x['image'], w: 70, h: 70, radius: 12),
          Expanded(
            child: stack([
              label(_str(x['name']), weight: FontWeight.w600),
              if (_str(l['size']).isNotEmpty || _str(l['color']).isNotEmpty) label([_str(l['size']), _str(l['color'])].where((s) => s.isNotEmpty).join(' · '), size: 11, ink: _shopMuted),
              priceRow(x, 13),
              Row(children: [
                stepper(_n(l['qty']).toInt(), (v) => act(() async { await send('cart_edit', method: 'PUT', id: _str(l['id']), body: {'qty': v}); return ''; })),
                const Spacer(),
                TextButton(onPressed: () => act(() async { await send('cart_remove', method: 'DELETE', id: _str(l['id'])); return 'Removed'; }), child: label('Remove', size: 12, weight: FontWeight.w700, ink: _shopRed)),
              ]),
            ], 4),
          ),
        ]), pad: const EdgeInsets.all(10)),
      box(stack([
        label('🎟 Coupon', weight: FontWeight.w800),
        Row(spacing: 8, children: [Expanded(child: field('code', 'Coupon code')), button('Apply', () => apply(typed('code').toUpperCase()), outline: true)]),
        if (rows('offers').isNotEmpty) strip([for (final o in rows('offers')) chip('${o['code']} · ${_n(o['percent']).round()}% off', false, () => apply(_str(o['code'])))]),
      ], 8)),
      box(stack([
        Row(children: [
          Expanded(child: label('📍 Deliver to', weight: FontWeight.w800)),
          TextButton(onPressed: () => go('addresses'), child: label('+ New address', size: 12, weight: FontWeight.w700, ink: color)),
        ]),
        for (final a in rows('address_mine'))
          InkWell(
            onTap: () => setState(() => address = _str(a['id'])),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(width: 1.5, color: chosen == a['id'] ? color : _shopLine)),
              child: Row(spacing: 8, children: [
                Icon(chosen == a['id'] ? Icons.radio_button_checked : Icons.radio_button_off, size: 18, color: chosen == a['id'] ? color : _shopMuted),
                Expanded(child: label('${a['name']} · ${a['phone']}\n${a['street']}, ${a['city']} ${a['pincode']}', size: 12)),
              ]),
            ),
          ),
        if (rows('address_mine').isEmpty) label('No address yet', size: 12, ink: _shopMuted),
      ], 6)),
      box(stack([
        label('🎁 Gift card', weight: FontWeight.w800),
        Row(spacing: 8, children: [
          Expanded(child: field('gift', 'Gift card code')),
          button('Apply', () => act(() async {
            if (typed('gift').isEmpty) throw const DataError('Type the gift card code');
            final res = await AppData.instance.api('check_gift', method: 'POST', body: {'gift': typed('gift').toUpperCase()}, quiet: true);
            gift = (res as Map).cast<String, dynamic>();
            return _str(res['message']);
          }), outline: true),
        ]),
        if (balance > 0)
          InkWell(
            onTap: () => setState(() => usePoints = !usePoints),
            child: Row(spacing: 8, children: [Icon(usePoints ? Icons.check_box : Icons.check_box_outline_blank, color: color, size: 20), label('Use my points (${balance.round()})', size: 12.5, weight: FontWeight.w600)]),
          ),
        field('referral', 'Referral code (first order)'),
      ], 8)),
      if (blocked) label('We do not deliver to $pin yet. Choose another address.', size: 12.5, weight: FontWeight.w700, ink: _shopRed),
      box(stack([
        label('Bill details', weight: FontWeight.w800),
        line('Items (${lines.fold<int>(0, (s, l) => s + _n(l.$1['qty']).toInt())})', _money(sum)),
        if (discount > 0) line('Coupon ${applied!['code']}', '− ${_money(discount)}', ink: _shopGreen),
        line('Delivery', ship > 0 ? _money(ship) : 'FREE', ink: ship > 0 ? null : _shopGreen),
        if (card > 0) line('Gift card', '− ${_money(card)}', ink: _shopGreen),
        if (pts > 0) line('Points used', '− ${_money(pts)}', ink: _shopGreen),
        line('Payment', 'Cash on Delivery'),
        const Divider(height: 8),
        line('To pay', _money(total), strong: true),
      ], 7)),
      button('${_tr('Place order')} · ${_money(total)}', lines.isEmpty || blocked ? null : () => act(() async {
        if (chosen.isEmpty) throw const DataError('Add a delivery address first');
        final said = await flow('place_order', {'address': chosen, 'coupon': discount > 0 ? applied!['code'] : '', 'gift': gift?['code'] ?? '', 'points': usePoints ? 'yes' : '', 'referral': typed('referral').toUpperCase()});
        applied = null;
        gift = null;
        usePoints = false;
        go('orders');
        return said;
      })),
    ]);
  }

  // ---- 6. order list ----
  Widget _orders() {
    final name = admin ? 'all_orders' : 'my_orders';
    final statuses = rows(name).map((o) => _str(o['status'])).toSet().toList();
    final list = rows(name).where((o) => only.isEmpty || o['status'] == only).toList();
    return stack([
      if (statuses.length > 1) strip([for (final s in ['', ...statuses]) chip(s.isEmpty ? 'All' : s, only == s, () => setState(() => only = s))]),
      if (!loaded(name)) const Center(child: CircularProgressIndicator()),
      if (loaded(name) && list.isEmpty) empty('📦', 'No orders yet'),
      for (final o in list)
        box(
          Row(spacing: 10, children: [
            pic(o['image'], w: 62, h: 62, radius: 12),
            Expanded(
              child: stack([
                label(_str(o[admin ? 'deliver_to' : 'items']), size: 12.5, weight: FontWeight.w600, lines: 1),
                label('${_day(o['createdAt'])} · ${_money(o['total'])}${_str(o['refund']).isEmpty ? '' : ' · ${o['refund']}'}', size: 11, ink: _shopMuted),
                Align(alignment: Alignment.centerLeft, child: status(_str(o['status']))),
              ], 4),
            ),
            const Icon(Icons.chevron_right, color: _shopMuted),
          ]),
          pad: const EdgeInsets.all(10),
          onTap: () => open(admin ? 'admin-order' : 'order', 'orders', o),
        ),
    ]);
  }

  // ---- 7. one order ----
  Widget _order() {
    final o = order;
    if (o == null) return empty('📦', 'Choose an order from the list');
    final items = rows('items');
    const steps = ['Placed', 'Packed', 'Shipped', 'Delivered'];
    final now = _str(o['status']);
    final step = steps.indexOf(now);
    final next = step >= 0 && step < 3 ? steps[step + 1] : '';
    final asked = now == 'Return requested' || now == 'Replacement requested';
    final info = rows('shop_info').isEmpty ? const <String, dynamic>{} : rows('shop_info').first;
    final phone = _str(info['whatsapp']).isNotEmpty ? _str(info['whatsapp']) : _str(info['phone']);
    final discount = _n(o['discount']);
    void run(String name, [Map<String, dynamic> body = const {}]) => act(() => flow(name, {'id': o['id'], ...body}));
    void back(String kind) => act(() async {
          if (typed('reason').isEmpty) throw const DataError('Write the reason first');
          return flow('request_return', {'id': o['id'], 'kind': kind, 'reason': typed('reason')});
        });
    String invoice() => [
          'Invoice · order ${_orderNo(o['id'])}',
          for (final l in items) '${l['name']} x ${_n(l['qty']).round()} = ${_money(_n(l['price']) * _n(l['qty']))}',
          if (discount > 0) 'Discount -${_money(discount)}',
          if (_n(o['gift_used']) > 0) 'Gift card -${_money(o['gift_used'])}',
          if (_n(o['points_used']) > 0) 'Points -${_money(o['points_used'])}',
          'Delivery ${_money(o['delivery'])}',
          'Total ${_money(o['total'])} (Cash on Delivery)',
          _str(o['deliver_to']),
        ].join('\n');
    return stack([
      box(stack([
        Row(children: [Expanded(child: label('Order ${_orderNo(o['id'])} · ${_day(o['createdAt'])}', size: 11, ink: _shopMuted)), status(now)]),
        if (step >= 0)
          Row(children: [
            for (var i = 0; i < steps.length; i++)
              Expanded(
                child: Column(spacing: 4, children: [
                  Row(children: [
                    Expanded(child: Container(height: 3, color: i == 0 ? Colors.transparent : i <= step ? color : _shopLine)),
                    CircleAvatar(radius: 11, backgroundColor: i <= step ? color : _shopLine, child: i <= step ? const Icon(Icons.check, size: 14, color: Colors.white) : null),
                    Expanded(child: Container(height: 3, color: i == steps.length - 1 ? Colors.transparent : i < step ? color : _shopLine)),
                  ]),
                  label(steps[i], size: 10.5, weight: i <= step ? FontWeight.w700 : FontWeight.w500, ink: i <= step ? _shopInk : _shopMuted),
                ]),
              ),
          ])
        else
          label('${_str(o['note']).isEmpty ? 'This order was cancelled.' : 'Reason: ${o['note']}'}${_str(o['refund']).isEmpty ? '' : ' · ${o['refund']}'}', size: 12.5),
      ])),
      box(stack([
        label('🧾 Invoice', weight: FontWeight.w800),
        for (final l in items)
          Row(spacing: 10, children: [
            pic(l['image'], w: 44, h: 44, radius: 10),
            Expanded(child: stack([label(_str(l['name']), size: 12.5), label(['${_n(l['qty']).round()} × ${_money(l['price'])}', _str(l['size']), _str(l['color'])].where((s) => s.isNotEmpty).join(' · '), size: 11, ink: _shopMuted)], 1)),
            label(_money(_n(l['price']) * _n(l['qty'])), size: 12.5, weight: FontWeight.w800),
          ]),
        const Divider(height: 8),
        line('Items', _money(o['items_total'])),
        if (discount > 0) line('Coupon ${_str(o['coupon'])}', '− ${_money(discount)}'),
        line('Delivery', _n(o['delivery']) > 0 ? _money(o['delivery']) : 'FREE'),
        if (_n(o['gift_used']) > 0) line('Gift card', '− ${_money(o['gift_used'])}'),
        if (_n(o['points_used']) > 0) line('Points used', '− ${_money(o['points_used'])}'),
        line('Total (Cash on Delivery)', _money(o['total']), strong: true),
        label(_str(o['deliver_to']), size: 12, ink: _shopMuted),
        button('Share invoice', () => widget.env.onAction({'type': 'share', 'value': '', 'message': invoice()}), outline: true),
      ], 8)),
      if (!admin && now == 'Placed') button('Cancel order', () => run('cancel_my_order'), ink: _shopRed, outline: true),
      if (!admin && now == 'Delivered' && _str(o['note']).isEmpty)
        box(stack([
          label('Problem with this order?', weight: FontWeight.w800),
          field('reason', 'Tell the shop what went wrong', lines: 3),
          Row(spacing: 8, children: [Expanded(child: button('Return', () => back('return'), outline: true)), Expanded(child: button('Replace', () => back('replace'), outline: true))]),
        ], 8)),
      if (!admin)
        Row(spacing: 8, children: [
          Expanded(
            child: button('Order again', () => act(() async {
              for (final l in items) {
                await send('cart_add', body: {'product': l['product_id'], 'qty': l['qty'], 'size': l['size'], 'color': l['color']});
              }
              go('cart');
              return 'Added to cart';
            })),
          ),
          if (phone.isNotEmpty) Expanded(child: button('WhatsApp help', () => widget.env.onAction({'type': 'whatsapp', 'value': phone, 'message': 'Help with order ${_orderNo(o['id'])}'}), ink: _shopGreen, outline: true)),
        ]),
      if (admin && next.isNotEmpty) button('Mark as $next', () => run('order_status', {'status': next})),
      if (admin && step >= 0 && step < 3) button('Cancel order', () => run('cancel_order'), ink: _shopRed, outline: true),
      if (admin && asked)
        Row(spacing: 8, children: [
          Expanded(child: button('Approve', () => run('return_decision', {'approve': 'yes'}), ink: _shopGreen)),
          Expanded(child: button('Refuse', () => run('return_decision', {'approve': 'no'}), ink: _shopRed, outline: true)),
        ]),
      if (admin && o['refund'] == 'Refund pending') button('I paid the refund of ${_money(o['total'])}', () => run('mark_refunded')),
    ]);
  }

  // ---- 8. notifications ----
  Widget _notices() {
    final list = <(String, String, String, double, Map<String, dynamic>?)>[
      for (final n in rows('notice_list')) ('📣', _str(n['title']), _str(n['message']), _n(n['createdAt']), null),
      for (final o in rows('my_orders')) ('📦', 'Order ${_str(o['status']).toLowerCase()}', _str(o['items']), _n(o['updatedAt'] ?? o['createdAt']), o),
    ]..sort((a, b) => b.$4.compareTo(a.$4));
    return stack([
      if (_s(p, 'title').isNotEmpty) heading(_s(p, 'title')),
      if (list.isEmpty) empty('🔔', 'No notifications yet'),
      for (final (icon, title, text, stamp, o) in list)
        box(
          Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
            Container(width: 36, height: 36, alignment: Alignment.center, decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)), child: Text(icon)),
            Expanded(child: stack([label(title, size: 12.5, weight: FontWeight.w800), label(text, size: 12.5, ink: const Color(0xFF475569)), label(_day(stamp), size: 10.5, ink: _shopMuted)], 2)),
          ]),
          onTap: o == null ? null : () => open('order', 'orders', o),
        ),
    ]);
  }

  // ---- 9. help and support ----
  Widget _support() {
    final list = admin ? 'ticket_all' : 'ticket_mine';
    final shop = rows('shop_info').isEmpty ? const <String, dynamic>{} : rows('shop_info').first;
    final phone = _str(shop['phone']);
    final whatsapp = _str(shop['whatsapp']);
    void post(String name, Map<String, dynamic> body, String done, List<String> clear, [String? id]) => act(() async {
          await send(name, method: id == null ? 'POST' : 'PUT', id: id, body: body);
          for (final k in clear) {
            inputs[k]?.clear();
          }
          return done;
        });
    const faq = [['How do I pay?', 'Pay cash when your order arrives.'], ['Can I cancel?', 'Yes, until the shop packs your order.'], ['Can I return an item?', 'Open a delivered order and choose Return or Replace.'], ['Is my data safe?', 'Your details are used only to deliver your orders.']];
    return stack([
      if (!admin && (whatsapp.isNotEmpty || phone.isNotEmpty))
        Row(spacing: 8, children: [
          Expanded(child: button('WhatsApp', () => widget.env.onAction({'type': 'whatsapp', 'value': whatsapp.isNotEmpty ? whatsapp : phone, 'message': 'Hi, I need help.'}), ink: _shopGreen)),
          Expanded(child: button('Call us', () => widget.env.onAction({'type': 'call', 'value': phone.isNotEmpty ? phone : whatsapp}), outline: true)),
        ]),
      if (!admin)
        for (final f in faq)
          box(ExpansionTile(title: label(f[0], size: 12.5, weight: FontWeight.w700), shape: const Border(), childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12), children: [label(f[1], size: 12.5, ink: const Color(0xFF475569))]), pad: EdgeInsets.zero),
      if (!admin)
        box(stack([
          label('Ask the shop', weight: FontWeight.w800),
          field('subject', 'Subject'),
          field('message', 'Your question or problem', lines: 3),
          button('Send', () => post('ticket_add', {'subject': typed('subject'), 'message': typed('message'), 'status': 'Open'}, 'Sent. The shop will reply here.', ['subject', 'message'])),
        ], 8)),
      if (admin && loaded('shop_info'))
        box(stack([
          label('Shop contact (customers see this)', weight: FontWeight.w800),
          field('phone', 'Phone', start: phone, keys: TextInputType.phone),
          field('whatsapp', 'WhatsApp number with +91', start: whatsapp, keys: TextInputType.phone),
          field('rate', 'Rupees for 1 US dollar (optional)', start: _n(shop['usd_rate']) > 0 ? _str(shop['usd_rate']) : '', keys: TextInputType.number),
          button('Save contact', () => post(shop['id'] == null ? 'setting_add' : 'setting_edit', {'phone': typed('phone'), 'whatsapp': typed('whatsapp'), 'usd_rate': typed('rate')}, 'Saved', const [], shop['id'] == null ? null : _str(shop['id']))),
        ], 8)),
      if (admin)
        box(stack([
          label('Send a notification to all customers', weight: FontWeight.w800),
          field('title', 'Title'),
          field('text', 'Message', lines: 3),
          button('Send notification', () => post('notice_add', {'title': typed('title'), 'message': typed('text')}, 'Notification sent', ['title', 'text'])),
        ], 8)),
      label(admin ? 'Customer questions' : 'My questions', weight: FontWeight.w800),
      if (loaded(list) && rows(list).isEmpty) label('Nothing yet', size: 12, ink: _shopMuted),
      for (final t in rows(list))
        box(stack([
          Row(children: [Expanded(child: label(_str(t['subject']), size: 12.5, weight: FontWeight.w800)), status(_str(t['status']).isEmpty ? 'Open' : _str(t['status']))]),
          label(_str(t['message']), size: 12.5),
          if (_str(t['reply']).isNotEmpty) Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(color: color.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(10)), child: label('Shop: ${t['reply']}', size: 12.5)),
          if (admin) field('reply ${t['id']}', 'Write a reply'),
          if (admin) button('Reply', () => act(() => flow('ticket_reply', {'id': t['id'], 'reply': typed('reply ${t['id']}')})), outline: true),
        ], 8)),
    ]);
  }

  // ---- 10. sales report ----
  Widget _report() {
    final list = rows('all_orders');
    final good = list.where((o) => o['status'] != 'Cancelled' && o['status'] != 'Returned').toList();
    double total(Iterable<Map<String, dynamic>> of) => of.fold(0, (s, o) => s + _n(o['total']));
    bool sameDay(Object? ms, DateTime d) => _when(ms).year == d.year && _when(ms).month == d.month && _when(ms).day == d.day;
    final today = DateTime.now();
    final days = [for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i))];
    final sums = [for (final d in days) total(good.where((o) => sameDay(o['createdAt'], d)))];
    final most = sums.fold<double>(1, math.max);
    final best = rows('products').where((x) => _n(x['sold']) > 0).toList()..sort((a, b) => _n(b['sold']).compareTo(_n(a['sold'])));
    final low = rows('products').where((x) => _n(x['stock']) < 5).take(6).toList();
    final waiting = list.where((o) => _str(o['status']).contains('requested') || o['refund'] == 'Refund pending').length;
    final customers = <String, (int, double)>{};
    for (final o in good) {
      final who = _str(o['deliver_to']).split(', ').take(2).join(', ');
      final c = customers[who] ?? (0, 0.0);
      customers[who] = (c.$1 + 1, c.$2 + _n(o['total']));
    }
    final top5 = customers.entries.toList()..sort((a, b) => b.value.$2.compareTo(a.value.$2));
    final brands = <String, double>{};
    for (final x in rows('products')) {
      if (_str(x['brand']).isNotEmpty) brands[_str(x['brand'])] = (brands[_str(x['brand'])] ?? 0) + _n(x['sold']);
    }
    final topBrands = brands.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final inCarts = rows('all_carts').fold<double>(0, (s, l) => s + _n(l['qty']));
    Widget pairs(String title, List<(String, String)> of) => box(stack([label(title, size: 12.5, weight: FontWeight.w800), for (final (a, b) in of) line(a, b)], 6));
    double totalOf(bool Function(Map<String, dynamic>) pick) => total(list.where(pick));
    Widget tile(String a, String b) => Expanded(child: box(stack([label(a, size: 11, ink: _shopMuted), label(b, size: 19, weight: FontWeight.w800)], 2)));
    return stack([
      Row(spacing: 8, children: [tile('Total sales', _money(total(good))), tile('Orders', '${good.length}')]),
      Row(spacing: 8, children: [tile("Today's sales", _money(sums.last)), tile('To pack', '${list.where((o) => o['status'] == 'Placed').length}')]),
      box(stack([
        label('Last 7 days', size: 12, weight: FontWeight.w800),
        SizedBox(
          height: 80,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, spacing: 8, children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Container(height: math.max(3, sums[i] / most * 60), decoration: BoxDecoration(color: sums[i] > 0 ? color : _shopLine, borderRadius: BorderRadius.circular(6))),
                  label(const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][days[i].weekday - 1], size: 10, ink: _shopMuted),
                ]),
              ),
          ]),
        ),
      ])),
      pairs('Cash on Delivery', [
        ('Collected', _money(totalOf((o) => o['status'] == 'Delivered' || o['status'] == 'Replaced'))),
        ('Still to collect', _money(totalOf((o) => const ['Placed', 'Packed', 'Shipped'].contains(o['status'])))),
        ('Refunds to pay', _money(totalOf((o) => o['refund'] == 'Refund pending'))),
      ]),
      if (top5.isNotEmpty) pairs('Customers (${top5.length})', [for (final c in top5.take(5)) (c.key, '${c.value.$1} · ${_money(c.value.$2)}')]),
      if (topBrands.isNotEmpty) pairs('Brands', [for (final b in topBrands.take(5)) (b.key, '${b.value.round()} sold')]),
      if (inCarts > 0) box(label('Left in carts: ${inCarts.round()} items. A notification from Support and notifications can bring people back.', size: 12.5)),
      if (waiting > 0) button('$waiting return or refund waiting', () => go('admin-orders'), ink: const Color(0xFFB45309), outline: true),
      if (best.isNotEmpty) box(stack([label('Best sellers', size: 12.5, weight: FontWeight.w800), for (final x in best.take(3)) line(_str(x['name']), '${_n(x['sold']).round()} sold')], 6)),
      if (low.isNotEmpty) box(stack([label('Low stock', size: 12.5, weight: FontWeight.w800), for (final x in low) line(_str(x['name']), '${_n(x['stock']).round()} left', ink: _shopRed)], 6), border: const Color(0xFFFCD34D)),
    ]);
  }
}
