// The account, compare, reorder reminder and review screens of the shop, and what the phone remembers
// (language, currency, recently viewed, compare). Mirrors web/src/ShopExtras.jsx and shopPrefs.js.
part of 'leaves.dart';

Map<String, dynamic> _shopPrefs = {};
bool _shopPrefsRead = false;

Future<void> _readShopPrefs() async {
  if (_shopPrefsRead) return;
  final kept = (await SharedPreferences.getInstance()).getString('oryqen.shop');
  try {
    _shopPrefs = (jsonDecode(kept ?? '{}') as Map).cast<String, dynamic>();
  } catch (_) {/* unreadable: start again */}
  _shopPrefsRead = true;
}

void _setShopPrefs(Map<String, dynamic> more, {bool redraw = true}) {
  _shopPrefs = {..._shopPrefs, ...more};
  SharedPreferences.getInstance().then((p) => p.setString('oryqen.shop', jsonEncode(_shopPrefs)));
  if (redraw) AppData.instance.refresh();
}

String _tr(String s) => _shopPrefs['lang'] == 'hi' ? _shopHindi[s] ?? s : s;
List<String> _kept(String key) => [for (final x in (_shopPrefs[key] as List? ?? const [])) '$x'];

void _seen(String id) {
  final recent = _kept('recent');
  if (recent.isNotEmpty && recent.first == id) return;
  _setShopPrefs({'recent': [id, ...recent.where((x) => x != id)].take(12).toList()}, redraw: false);
}

void _toggleCompare(String id) {
  final list = _kept('compare');
  final next = list.contains(id) ? list.where((x) => x != id).toList() : [...list, id];
  _setShopPrefs({'compare': next.length > 3 ? next.sublist(next.length - 3) : next});
}

/// Products like the ones this person looked at, saved or put in the cart. Worked out on the phone, no AI.
_Rows _recommend(_Rows products, List<String> likedIds) {
  final liked = products.where((p) => likedIds.contains(p['id'])).toList();
  if (liked.isEmpty) return [];
  int count(String key, Object? value) => _str(value).isEmpty ? 0 : liked.where((p) => p[key] == value).length;
  int score(Map<String, dynamic> p) => count('category_label', p['category_label']) * 2 + count('brand', p['brand']);
  return products.where((p) => !likedIds.contains(p['id']) && score(p) > 0).toList()
    ..sort((a, b) => score(b) != score(a) ? score(b) - score(a) : _n(b['sold']).compareTo(_n(a['sold'])));
}

extension _ShopExtras on _ShopState {
  // ---- my account ----
  Widget _account() {
    final me = rows('profile_mine').isEmpty ? null : rows('profile_mine').first;
    final info = rows('shop_info').isEmpty ? const <String, dynamic>{} : rows('shop_info').first;
    final rate = _n(info['usd_rate']);
    final lang = _shopPrefs['lang'] ?? 'en';
    final cur = _shopPrefs['cur'] ?? 'INR';
    final links = [
      ('orders', Icons.inventory_2_outlined, 'My orders'), ('wishlist', Icons.favorite_border, 'Wishlist'), ('addresses', Icons.location_on_outlined, 'My addresses'), ('recent', Icons.history, 'Recently viewed'),
      ('compare', Icons.balance_outlined, 'Compare products'), ('subscriptions', Icons.event_repeat, 'Reorder reminders'), ('notifications', Icons.notifications_none, 'Notifications'),
      ('help', Icons.chat_bubble_outline, 'Help and support'), ('privacy', Icons.lock_outline, 'Privacy and terms'), if (AppData.instance.mayOpen('admin')) ('admin', Icons.storefront_outlined, 'Shop admin'),
    ];
    final who = _str(me?['name']);
    return stack([
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, color.withValues(alpha: 0.67)])),
        child: Row(spacing: 14, children: [
          CircleAvatar(radius: 28, backgroundColor: Colors.white, child: Text(who.isEmpty ? 'Y' : who.characters.first.toUpperCase(), style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.w900))),
          Expanded(child: stack([label(who.isEmpty ? 'Hello!' : who, size: 18, weight: FontWeight.w800, ink: Colors.white), label(_str(me?['phone']).isEmpty ? 'Your orders and details are here' : _str(me?['phone']), size: 12, ink: Colors.white)], 0)),
        ]),
      ),
      if (loaded('profile_mine'))
        box(stack([
          label('My profile', weight: FontWeight.w800),
          field('name', 'Your name', start: _str(me?['name'])),
          field('myphone', 'Phone', start: _str(me?['phone']), keys: TextInputType.phone),
          button('Save profile', () => act(() async {
            await send(me == null ? 'profile_add' : 'profile_edit', method: me == null ? 'POST' : 'PUT', id: me == null ? null : _str(me['id']), body: {'name': typed('name'), 'phone': typed('myphone')});
            return 'Saved';
          }), outline: true),
        ], 8)),
      if (points != null)
        box(stack([
          Row(children: [Expanded(child: label('My points', weight: FontWeight.w800)), label('${_n(points!['points']).round()}', size: 22, weight: FontWeight.w800, ink: color)]),
          label('1 point = ₹1. You get 1 point for every ₹100 of a delivered order.', size: 11.5, ink: _shopMuted),
          label('${_tr('Invite a friend')}: ${points!['code']}. You both get 50 points after their first order arrives.', size: 12.5),
          button('Share my code', () => widget.env.onAction({'type': 'share', 'value': '', 'message': 'Use my code ${points!['code']} on your first order and get 50 points.'}), outline: true),
        ], 8)),
      box(
        stack([
          for (final (to, icon, text) in links)
            InkWell(
              onTap: () => go(to),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(spacing: 10, children: [Container(width: 32, height: 32, decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)), child: Icon(icon, size: 17, color: color)), Expanded(child: label(text, weight: FontWeight.w600)), const Icon(Icons.chevron_right, size: 18, color: _shopMuted)]),
              ),
            ),
        ], 0),
        pad: EdgeInsets.zero,
      ),
      box(stack([
        label('Language', weight: FontWeight.w800),
        Row(spacing: 8, children: [chip('English', lang == 'en', () => _setShopPrefs({'lang': 'en'})), chip('हिन्दी', lang == 'hi', () => _setShopPrefs({'lang': 'hi'}))]),
        if (rate > 0) label('Currency', weight: FontWeight.w800),
        if (rate > 0) Row(spacing: 8, children: [chip('₹ INR', cur == 'INR', () => _setShopPrefs({'cur': 'INR'})), chip('\$ USD', cur == 'USD', () => _setShopPrefs({'cur': 'USD'}))]),
        if (rate > 0) label('Prices are shown in dollars. You still pay in rupees on delivery.', size: 11, ink: _shopMuted),
      ], 8)),
      button('Log out', () => widget.env.onAction({'type': 'logout'})),
      button(sure ? 'Tap again to delete for good' : 'Delete my account', () {
        if (!sure) return redraw(() => sure = true);
        act(() async {
          await AppData.instance.deleteAccount();
          go('login');
          return 'Account deleted';
        });
      }, ink: _shopRed, outline: true),
    ]);
  }

  // ---- compare ----
  Widget _compare() {
    final list = rows('products').where((x) => _kept('compare').contains(x['id'])).toList();
    if (loaded('products') && list.isEmpty) return empty('⚖️', 'Nothing to compare yet. Open a product and tap Compare.');
    final facts = <(String, String Function(Map<String, dynamic>))>[
      ('Price', (x) => _money(x['price'])),
      ('Brand', (x) => _str(x['brand']).isEmpty ? '—' : _str(x['brand'])),
      ('Rating', (x) => _n(x['rating']) > 0 ? '${x['rating']} ★' : '—'),
      ('Size', (x) => _str(x['sizes']).isEmpty ? '—' : _str(x['sizes'])),
      ('Colour', (x) => _str(x['colors']).isEmpty ? '—' : _str(x['colors'])),
      ('Stock', (x) => _tr(_n(x['stock']) > 0 ? 'In stock' : 'Out of stock')),
    ];
    Widget cell(Widget child) => Padding(padding: const EdgeInsets.all(6), child: child);
    return box(
      Table(
        columnWidths: const {0: FixedColumnWidth(64)},
        border: const TableBorder(horizontalInside: BorderSide(color: _shopLine)),
        children: [
          TableRow(children: [
            const SizedBox(),
            for (final x in list)
              cell(InkWell(onTap: () => open('product', 'product', x), child: stack([pic(x['image'], h: 80, radius: 10), label(_str(x['name']), size: 12, weight: FontWeight.w700, align: TextAlign.center)], 6))),
          ]),
          for (final (name, value) in facts) TableRow(children: [cell(label(name, size: 12, ink: _shopMuted)), for (final x in list) cell(label(value(x), size: 12, align: TextAlign.center))]),
          TableRow(children: [const SizedBox(), for (final x in list) TextButton(onPressed: () => _toggleCompare(_str(x['id'])), child: label('Remove', size: 12, weight: FontWeight.w700, ink: _shopRed))]),
        ],
      ),
      pad: const EdgeInsets.all(4),
    );
  }

  // ---- reorder reminders ----
  Widget _subscriptions() {
    final name = admin ? 'subscription_all' : 'subscription_mine';
    final list = [
      for (final s in rows(name))
        for (final x in rows('products'))
          if (x['id'] == s['product']) (s, x),
    ];
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return stack([
      if (admin) heading('Reorder reminders'),
      if (loaded(name) && list.isEmpty) empty('🔁', 'No reminders yet. Open a product and pick how often.'),
      for (final (s, x) in list)
        box(
          Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
            pic(x['image'], w: 62, h: 62, radius: 12),
            Expanded(
              child: stack([
                label(_str(x['name']), size: 12.5, weight: FontWeight.w800),
                label('${_n(s['qty']).round()} × every ${_n(s['every']).round()} days · ${_str(s['next_date']).compareTo(today) <= 0 ? 'due now' : 'next ${_str(s['next_date'])}'}', size: 11, ink: _shopMuted),
                if (!admin)
                  Wrap(spacing: 8, runSpacing: 6, children: [
                    button('Order now', () => act(() async {
                      await send('cart_add', body: {'product': s['product'], 'qty': s['qty']});
                      final next = DateTime.now().add(Duration(days: _n(s['every']).toInt())).toIso8601String().substring(0, 10);
                      await send('subscription_edit', method: 'PUT', id: _str(s['id']), body: {'product': s['product'], 'qty': s['qty'], 'every': s['every'], 'next_date': next});
                      go('cart');
                      return 'Added to cart';
                    }), small: true),
                    button('Stop', () => act(() async {
                      await send('subscription_remove', method: 'DELETE', id: _str(s['id']));
                      return 'Removed';
                    }), ink: _shopRed, outline: true, small: true),
                  ]),
              ], 4),
            ),
          ]),
          pad: const EdgeInsets.all(10),
        ),
    ]);
  }

  // ---- review moderation ----
  Widget _moderate() {
    String nameOf(Object? id) {
      for (final x in rows('products')) {
        if (x['id'] == id) return _str(x['name']);
      }
      return 'Product';
    }

    return stack([
      if (loaded('review_all') && rows('review_all').isEmpty) empty('⭐', 'No reviews yet'),
      for (final r in rows('review_all'))
        box(stack([
          label(nameOf(r['product']), size: 12.5, weight: FontWeight.w800),
          Row(children: [rating(r['stars']), const Spacer(), label(_day(r['createdAt']), size: 11, ink: _shopMuted)]),
          if (_str(r['comment']).isNotEmpty) label(_str(r['comment']), size: 12.5),
          button('Remove', () => act(() => flow('remove_review', {'id': r['id']})), ink: _shopRed, outline: true, small: true),
        ], 6)),
    ]);
  }
}
