// The Arabic classified ads app. Mirrors web/src/AdsLeaves.jsx and shared/adsApp.js.
part of 'leaves.dart';

const _adNavy = Color(0xFF10152F);
const _adNavy2 = Color(0xFF1B2345);
const _adPurple = Color(0xFF7138D8);
const _adLilac = Color(0xFFA78BFA);
const _adRed = Color(0xFFDC2626);

class _AdLook {
  const _AdLook(this.dark, this.surface, this.card, this.ink, this.mut, this.line, this.soft, this.tone, this.head, this.list, this.cats);
  final bool dark;
  final Color surface, card, ink, mut, line, soft, tone;
  final String head, list, cats;
}

const _adMut = Color(0xFF5E6485);
const _adLine = Color(0xFFE6E3F4);
const _adSoft = Color(0xFFEFE9FD);
const _adGrey = Color(0xFFF4F3FA);
const _adLooks = <String, _AdLook>{
  'royal': _AdLook(false, _adGrey, Colors.white, _adNavy, _adMut, _adLine, _adSoft, _adPurple, 'gradient', 'grid', 'icons'),
  'midnight': _AdLook(true, _adNavy, _adNavy2, Colors.white, Color(0xFFAEB4D6), Color(0xFF2D3764), Color(0xFF2B2358), _adLilac, 'flat', 'rows', 'chips'),
  'violet': _AdLook(false, _adGrey, Colors.white, _adNavy, _adMut, _adLine, _adSoft, _adPurple, 'hero', 'big', 'chips'),
  'pearl': _AdLook(false, Colors.white, Colors.white, _adNavy, _adMut, _adLine, _adSoft, _adPurple, 'plain', 'rows', 'tiles'),
  'mosaic': _AdLook(false, _adGrey, Colors.white, _adNavy, _adMut, _adLine, _adSoft, _adPurple, 'gradient', 'overlay', 'tiles'),
};

const _adCats = <String, IconData>{
  'سيارات': Icons.directions_car_outlined,
  'عقارات': Icons.home_outlined,
  'هواتف': Icons.smartphone,
  'أثاث': Icons.chair_outlined,
  'وظائف': Icons.work_outline,
  'خدمات': Icons.build_outlined,
};
const _adCities = ['الخرطوم', 'أم درمان', 'بحري', 'بورتسودان', 'ود مدني'];

// The server answers in English.
const _adSaid = {
  'Saved. It shows after approval.': 'تم الحفظ. سيظهر بعد موافقة الإدارة.',
  'Saved': 'تم الحفظ',
  'Removed': 'تم الحذف',
  'Approved': 'تمت الموافقة',
  'Message sent': 'تم إرسال الرسالة',
  'Reply sent': 'تم إرسال الرد',
  'Profile saved': 'تم حفظ الملف',
  'Saved to your list': 'أضيف إلى المفضلة',
  'Removed from your list': 'أزيل من المفضلة',
  'This is your own post': 'هذا إعلانك أنت',
  'This is no longer available': 'هذا الإعلان لم يعد متاحاً',
  'Write a name': 'اكتب عنوان الإعلان',
  'Write your message': 'اكتب رسالتك',
  'Write your name and mobile number': 'اكتب اسمك ورقم هاتفك',
  'The price cannot be negative': 'السعر غير صحيح',
};

// Carried from one screen to the next: the ad that was tapped, and the one being edited.
String _adPicked = '';
Map<String, dynamic>? _adEdit;

Widget? _adsLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env) {
  if (type != 'adhome' && type != 'adview') return null;
  final view = type == 'adhome' ? 'home' : _s(p, 'view', 'saved');
  final design = _s(p, 'design', 'royal');
  return _Ads(key: ValueKey('ad $view $design'), view: view, look: _adLooks[design] ?? _adLooks['royal']!, env: env, place: _s(p, 'place', ''));
}

/// 18,500,000 ج.س
String _adMoney(Object? n) {
  final s = _n(n).round().toString();
  final out = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write(',');
    out.write(s[i]);
  }
  return '$out ج.س';
}

class _Ads extends StatefulWidget {
  const _Ads({super.key, required this.view, required this.look, required this.env, this.place = ''});
  final String view, place;
  final _AdLook look;
  final LeafEnv env;
  @override
  State<_Ads> createState() => _AdsState();
}

class _AdsState extends State<_Ads> {
  final data = <String, List<Map<String, dynamic>>>{};
  final boxes = <String, TextEditingController>{};
  Map<String, dynamic>? me;
  String cat = '', city = '', sort = 'new', armed = '', tag = '', area = '', photo = '', editing = '';
  bool filters = false, busy = false, loading = false, again = false, filled = false;
  int seen = -1;

  String get view => widget.view;
  _AdLook get d => widget.look;
  bool get admin => me?['role'] == 'admin';
  List<Map<String, dynamic>> rows(String name) => data[name] ?? const [];
  TextEditingController ctl(String k) => boxes.putIfAbsent(k, TextEditingController.new);
  String box(String k) => boxes[k]?.text.trim() ?? '';

  @override
  void initState() {
    super.initState();
    // The ad being edited is taken once: the "new ad" tab opens an empty form afterwards.
    if (view == 'post' && _adEdit != null) {
      edit(_adEdit!);
      _adEdit = null;
    }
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

  void edit(Map<String, dynamic> ad) {
    editing = _str(ad['id']);
    for (final k in ['name', 'about', 'phone']) {
      ctl(k).text = _str(ad[k]);
    }
    ctl('price').text = _n(ad['price']).round().toString();
    tag = _str(ad['tag']);
    area = _str(ad['area']);
    photo = _str(ad['photo']);
  }

  void clear() {
    _adEdit = null;
    editing = tag = area = photo = '';
    for (final k in ['name', 'about', 'price', 'phone']) {
      boxes[k]?.clear();
    }
  }

  List<String> get needs => switch (view) {
        'home' || 'saved' => ['item_list', 'fav_list'],
        'post' || 'profile' => ['item_mine'],
        'orders' => ['booking_list', 'booking_in'],
        'ad' => ['item_list', 'item_mine', 'fav_list', if (admin) 'item_all'],
        'admin' => [if (admin) 'item_all', if (admin) 'booking_list'],
        _ => [],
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
          final res = await app.api(name, method: 'POST', body: {}, quiet: true);
          data[name] = [for (final r in (res as Map)['items'] as List? ?? const []) (r as Map).cast<String, dynamic>()];
        } on DataError catch (_) {
          data[name] ??= [];
        }
      }));
    } finally {
      loading = false;
    }
    if (!mounted) return;
    if (!filled && me != null && view != 'post') {
      for (final k in ['name', 'phone']) {
        if (box(k).isEmpty) ctl(k).text = _str(me?[k]);
      }
      filled = true;
    }
    setState(() {});
    if (again) _load();
  }

  // ---- actions ----

  void go(String screen) => widget.env.onAction({'type': 'screen', 'screen': screen});
  void link(String url) => widget.env.onAction({'type': 'url', 'url': url});

  void say(String text, [bool bad = false]) {
    if (!mounted || text.isEmpty) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(_adSaid[text] ?? text), backgroundColor: bad ? _adRed : null));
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

  void send(String name, Map<String, dynamic> body, {VoidCallback? after}) => act(() async {
        final res = await AppData.instance.api(name, method: 'POST', body: body);
        after?.call();
        final message = res is Map ? _str(res['message']) : '';
        return message.isEmpty ? 'Saved' : message;
      });

  /// True on the second tap within a few seconds.
  bool sure(String key) {
    if (armed == key) {
      armed = '';
      return true;
    }
    armed = key;
    Future.delayed(const Duration(seconds: 4), () {
      if (armed == key) armed = '';
    });
    say('اضغط مرة أخرى للتأكيد');
    return false;
  }

  Future<void> addPhoto() async {
    final bytes = await pickPhoto('gallery');
    if (bytes == null) return;
    await act(() async {
      photo = await AppData.instance.upload(bytes);
      return 'أضيفت الصورة';
    });
  }

  // ---- pieces ----

  Widget col(List<Widget> children, {double gap = 12}) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: gap), children[i]],
        ],
      );

  TextStyle style(double size, {FontWeight weight = FontWeight.w500, Color? color}) => TextStyle(fontSize: size, fontWeight: weight, color: color ?? d.ink, height: 1.4);
  Widget text(String v, {double size = 13.5, FontWeight weight = FontWeight.w500, Color? color, int? lines, TextAlign? align}) =>
      Text(v, maxLines: lines, overflow: lines == null ? null : TextOverflow.ellipsis, textAlign: align, style: style(size, weight: weight, color: color));
  Widget muted(String v) => text(v, size: 11.5, color: d.mut);
  Widget title(String v, [Widget? more]) => Row(children: [Expanded(child: text(v, size: 16, weight: FontWeight.w800)), if (more != null) more]);
  Widget empty(String v) => Padding(padding: const EdgeInsets.symmetric(vertical: 22), child: text(v, color: d.mut, size: 12.5, align: TextAlign.center));

  List<BoxShadow> get shadow => [BoxShadow(color: d.dark ? const Color(0x59000000) : const Color(0x1F7138D8), blurRadius: 18, offset: const Offset(0, 7))];

  Widget card(Widget child, {VoidCallback? onTap, EdgeInsets pad = const EdgeInsets.all(12), Gradient? gradient}) {
    final r = BorderRadius.circular(18);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: r, boxShadow: shadow),
      child: Material(
        color: d.card,
        shape: RoundedRectangleBorder(borderRadius: r, side: BorderSide(color: gradient == null ? d.line : Colors.transparent)),
        clipBehavior: Clip.antiAlias,
        child: Ink(decoration: BoxDecoration(gradient: gradient), child: InkWell(onTap: onTap, child: Padding(padding: pad, child: child))),
      ),
    );
  }

  Widget button(String label, VoidCallback? onTap, {bool ghost = false, IconData? icon, double height = 46}) => Material(
        color: ghost ? d.soft : _adPurple,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: busy ? null : onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: height),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
            child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
              if (icon != null) ...[Icon(icon, size: 17, color: ghost ? d.tone : Colors.white), if (label.isNotEmpty) const SizedBox(width: 5)],
              if (label.isNotEmpty) Flexible(child: text(label, size: 13, weight: FontWeight.w800, color: ghost ? d.tone : Colors.white, lines: 1)),
            ]),
          ),
        ),
      );

  Widget two(Widget a, Widget b) => Row(children: [Expanded(child: a), const SizedBox(width: 8), Expanded(child: b)]);

  InputDecoration deco(String hint) {
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: d.line, width: 1.5));
    return InputDecoration(hintText: hint, hintStyle: style(13, color: d.mut), isDense: true, filled: true, fillColor: d.card, border: border, enabledBorder: border);
  }

  Widget field(String k, String hint, {TextInputType? keyboard, int lines = 1}) => TextField(controller: ctl(k), maxLines: lines, keyboardType: keyboard, style: style(13), decoration: deco(hint));

  Widget drop(String hint, String value, List<String> list, void Function(String) pick) => InputDecorator(
        decoration: deco(''),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: list.contains(value) ? value : '',
            isDense: true,
            isExpanded: true,
            dropdownColor: d.card,
            style: style(13),
            items: [DropdownMenuItem(value: '', child: Text(hint)), for (final x in list) DropdownMenuItem(value: x, child: Text(x))],
            onChanged: (v) => setState(() => pick(v ?? '')),
          ),
        ),
      );

  static const _grad = LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [_adNavy, _adNavy2, _adPurple], stops: [0, 0.45, 1]);

  Widget header(String label, {bool back = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        decoration: BoxDecoration(gradient: _grad, borderRadius: BorderRadius.circular(20)),
        child: Row(children: [
          if (back) ...[
            InkWell(
              onTap: () => go('home'),
              child: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: const Color(0x24FFFFFF), borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.arrow_back, size: 17, color: Colors.white)),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(child: text(label, size: 17, weight: FontWeight.w800, color: Colors.white)),
        ]),
      );

  bool isFav(Object? id) => rows('fav_list').any((f) => f['item'] == id);
  void open(Map<String, dynamic> ad) {
    _adPicked = _str(ad['id']);
    go('ad');
  }

  Widget heart(Map<String, dynamic> ad) => GestureDetector(
        onTap: () => send('fav_toggle', {'item': ad['id']}),
        child: Container(
          width: 32,
          height: 32,
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x3310152F), blurRadius: 10, offset: Offset(0, 3))]),
          child: Icon(isFav(ad['id']) ? Icons.favorite : Icons.favorite_border, size: 17, color: _adPurple),
        ),
      );

  Widget pic(Map<String, dynamic> ad, {double? width, double? height, double radius = 0, List<Widget> over = const []}) {
    final src = _str(ad['photo']);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: width ?? double.infinity,
        height: height,
        color: d.soft,
        child: Stack(fit: StackFit.expand, children: [
          if (src.isNotEmpty) Image.network(AppData.instance.absolute(src), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()),
          ...over,
        ]),
      ),
    );
  }

  Widget place(Map<String, dynamic> ad) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.location_on_outlined, size: 13, color: d.mut),
        const SizedBox(width: 2),
        Flexible(child: text(_str(ad['area']).isEmpty ? '—' : _str(ad['area']), size: 11.5, color: d.mut, lines: 1)),
      ]);
  Widget price(Map<String, dynamic> ad) => text(_adMoney(ad['price']), size: 12.5, weight: FontWeight.w800, color: d.tone, lines: 1);

  Widget adRow(Map<String, dynamic> ad) => card(
        Row(children: [
          pic(ad, width: 82, height: 82, radius: 14),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(_str(ad['name']), weight: FontWeight.w800, lines: 1), place(ad), price(ad)])),
          heart(ad),
        ]),
        onTap: () => open(ad),
        pad: const EdgeInsets.all(10),
      );

  Widget adBig(Map<String, dynamic> ad) => card(
        col([
          pic(ad, height: 160, over: [PositionedDirectional(top: 10, end: 10, child: heart(ad))]),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 0, 13, 11),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(_str(ad['name']), size: 15, weight: FontWeight.w800, lines: 1), Row(children: [Expanded(child: place(ad)), price(ad)])]),
          ),
        ], gap: 10),
        onTap: () => open(ad),
        pad: EdgeInsets.zero,
      );

  Widget adBox(Map<String, dynamic> ad, bool overlay) => card(
        col([
          pic(ad, height: overlay ? 170 : 104, over: [
            PositionedDirectional(top: 8, end: 8, child: heart(ad)),
            if (overlay)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(9, 24, 9, 8),
                  decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x0010152F), Color(0xF010152F)])),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    text(_str(ad['name']), size: 12, weight: FontWeight.w800, color: Colors.white, lines: 1),
                    text(_adMoney(ad['price']), size: 12, weight: FontWeight.w800, color: _adLilac, lines: 1),
                  ]),
                ),
              ),
          ]),
          if (!overlay)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 9),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(_str(ad['name']), size: 12.5, weight: FontWeight.w800, lines: 1), price(ad), place(ad)]),
            ),
        ], gap: overlay ? 0 : 8),
        onTap: () => open(ad),
        pad: EdgeInsets.zero,
      );

  Widget grid(List<Widget> items, int across) => col([
        for (var at = 0; at < items.length; at += across)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < across; i++) ...[if (i > 0) const SizedBox(width: 9), Expanded(child: at + i < items.length ? items[at + i] : const SizedBox())],
          ]),
      ], gap: 10);

  Widget adsList(List<Map<String, dynamic>> list, String kind) {
    if (list.isEmpty) return empty('لا توجد إعلانات هنا');
    if (kind == 'rows') return col([for (final a in list) adRow(a)], gap: 10);
    if (kind == 'big') return col([for (final a in list) adBig(a)], gap: 12);
    return grid([for (final a in list) adBox(a, kind == 'overlay')], 2);
  }

  Widget search() => Row(children: [
        Expanded(
          child: TextField(
            controller: ctl('q'),
            onChanged: (_) => setState(() {}),
            style: style(13),
            decoration: deco('ابحث في الإعلانات').copyWith(prefixIcon: const Icon(Icons.search, size: 19, color: _adPurple)),
          ),
        ),
        const SizedBox(width: 8),
        button('', () => setState(() => filters = !filters), icon: Icons.tune),
      ]);

  void pickCat(String name) => setState(() => cat = cat == name ? '' : name);

  Widget catTile(String name, IconData icon, {required bool tile}) {
    final on = cat == name;
    final mark = Container(width: 42, height: 42, decoration: BoxDecoration(color: on ? _adPurple : _adNavy, borderRadius: BorderRadius.circular(13)), child: Icon(icon, size: 20, color: on ? Colors.white : _adLilac));
    final child = Column(mainAxisSize: MainAxisSize.min, children: [mark, const SizedBox(height: 5), text(name, size: 10.5, weight: FontWeight.w700, lines: 1)]);
    return tile ? card(child, onTap: () => pickCat(name), pad: const EdgeInsets.symmetric(vertical: 10, horizontal: 3)) : InkWell(onTap: () => pickCat(name), child: child);
  }

  Widget cats() {
    if (d.cats == 'chips') {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final n in ['', ..._adCats.keys])
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                label: Text(n.isEmpty ? 'الكل' : n),
                selected: cat == n,
                showCheckmark: false,
                selectedColor: _adPurple,
                backgroundColor: d.card,
                side: BorderSide(color: cat == n ? _adPurple : d.line),
                shape: const StadiumBorder(),
                labelStyle: style(12, weight: FontWeight.w700, color: cat == n ? Colors.white : d.ink),
                onSelected: (_) => setState(() => cat = n),
              ),
            ),
        ]),
      );
    }
    final tile = d.cats == 'tiles';
    final all = [for (final e in _adCats.entries) catTile(e.key, e.value, tile: tile)];
    return tile ? grid(all, 3) : Row(children: [for (final c in all) Expanded(child: c)]);
  }

  Widget home() {
    final q = box('q').toLowerCase();
    var list = rows('item_list')
        .where((a) => (cat.isEmpty || a['tag'] == cat) && (city.isEmpty || a['area'] == city) && '${_str(a['name'])} ${_str(a['about'])}'.toLowerCase().contains(q))
        .toList();
    if (sort != 'new') list.sort((a, b) => sort == 'low' ? _n(a['price']).compareTo(_n(b['price'])) : _n(b['price']).compareTo(_n(a['price'])));
    final plain = d.head == 'plain';
    final brand = Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          text(widget.place.isEmpty ? 'سوق السودان' : widget.place, size: 19, weight: FontWeight.w800, color: plain ? d.ink : Colors.white, lines: 1),
          text('بيع واشترِ بسهولة', size: 11.5, color: plain ? d.mut : const Color(0xFFD6CCFA)),
        ]),
      ),
      button('أضف إعلان', () {
        clear();
        go('post');
      }, icon: Icons.add, height: 40),
    ]);
    Widget top(List<Widget> children, Gradient? gradient, [Color? color]) => Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(gradient: gradient, color: color, borderRadius: BorderRadius.circular(d.head == 'hero' ? 28 : 22)),
          child: col(children, gap: 14),
        );
    return col([
      if (d.head == 'gradient') top([brand, search()], _grad),
      if (d.head == 'flat') ...[top([brand], null, _adNavy2), search()],
      if (plain) ...[brand, search()],
      if (d.head == 'hero')
        top([
          brand,
          text('كل ما تبحث عنه\nفي مكان واحد', size: 22, weight: FontWeight.w800, color: Colors.white),
          search(),
        ], const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_adPurple, _adNavy2, _adNavy], stops: [0, 0.7, 1])),
      if (filters)
        card(col([
          drop('كل المدن', city, _adCities, (v) => city = v),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final s in const {'new': 'الأحدث', 'low': 'السعر: من الأقل', 'high': 'السعر: من الأعلى'}.entries)
              button(s.value, () => setState(() => sort = s.key), ghost: sort != s.key, height: 36),
          ]),
        ], gap: 8)),
      cats(),
      title('أحدث الإعلانات', muted('${list.length} إعلان')),
      adsList(list, d.list),
    ]);
  }

  Widget detail() {
    final all = [...rows('item_list'), ...rows('item_mine'), ...rows('item_all')];
    final ad = all.where((a) => a['id'] == _adPicked).firstOrNull;
    if (ad == null) return col([header('تفاصيل الإعلان', back: true), empty('لم يعد هذا الإعلان متاحاً')]);
    final own = ad['seller'] == me?['uid'];
    final phone = _str(ad['phone']).replaceAll(RegExp(r'[^0-9+]'), '');
    return col([
      header('تفاصيل الإعلان', back: true),
      pic(ad, height: 220, radius: 20, over: [PositionedDirectional(top: 10, end: 10, child: heart(ad))]),
      card(col([
        text(_str(ad['name']), size: 17, weight: FontWeight.w800),
        text(_adMoney(ad['price']), size: 20, weight: FontWeight.w800, color: d.tone),
        Row(children: [
          Expanded(child: place(ad)),
          Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3), decoration: BoxDecoration(color: d.soft, borderRadius: BorderRadius.circular(99)), child: text(_str(ad['tag']), size: 10.5, weight: FontWeight.w800, color: d.tone)),
        ]),
        text(_str(ad['about']), size: 12.5, color: d.mut),
      ], gap: 6), pad: const EdgeInsets.all(14)),
      if (own || admin)
        two(
          button('تعديل', () {
            _adEdit = ad;
            go('post');
          }),
          button('حذف', () {
            if (sure('del ${ad['id']}')) send('item_remove', {'id': ad['id']}, after: () => go('home'));
          }, ghost: true),
        )
      else ...[
        if (phone.isNotEmpty) two(button('اتصال', () => link('tel:$phone'), icon: Icons.call), button('واتساب', () => link('https://wa.me/${phone.replaceAll('+', '')}'), ghost: true, icon: Icons.chat_outlined)),
        title('راسل البائع'),
        field('name', 'اسمك'),
        field('phone', 'رقم هاتفك', keyboard: TextInputType.phone),
        field('note', 'رسالتك', lines: 3),
        button('إرسال الرسالة', () => send('booking_add', {'item': ad['id'], 'name': box('name'), 'phone': box('phone'), 'note': box('note')}, after: () => boxes['note']?.clear())),
      ],
    ]);
  }

  Widget status(Map<String, dynamic> ad) {
    final live = ad['status'] == 'Live';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: live ? d.soft : const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(99)),
      child: text(live ? 'منشور' : 'قيد المراجعة', size: 10.5, weight: FontWeight.w800, color: live ? d.tone : const Color(0xFF92400E)),
    );
  }

  Widget mineCard(Map<String, dynamic> ad, Widget actions) => card(col([
        Row(children: [
          pic(ad, width: 58, height: 58, radius: 12),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(_str(ad['name']), size: 13, weight: FontWeight.w800, lines: 1), price(ad)])),
          status(ad),
        ]),
        actions,
      ], gap: 9), pad: const EdgeInsets.all(10));

  Widget removeButton(Map<String, dynamic> ad) => button('حذف', () {
        if (sure('del ${ad['id']}')) send('item_remove', {'id': ad['id']});
      }, ghost: true, height: 38);

  Widget post() => col([
        header(editing.isEmpty ? 'أضف إعلان' : 'تعديل الإعلان', back: true),
        InkWell(
          onTap: addPhoto,
          child: Container(
            height: 120,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: d.soft, borderRadius: BorderRadius.circular(18), border: Border.all(color: _adPurple, width: 1.5)),
            child: photo.isEmpty
                ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.photo_camera_outlined, color: d.tone), text('أضف صورة', size: 12.5, weight: FontWeight.w800, color: d.tone)])
                : Image.network(AppData.instance.absolute(photo), fit: BoxFit.cover, width: double.infinity),
          ),
        ),
        field('name', 'عنوان الإعلان'),
        field('price', 'السعر بالجنيه', keyboard: TextInputType.number),
        drop('القسم', tag, [..._adCats.keys], (v) => tag = v),
        drop('المدينة', area, _adCities, (v) => area = v),
        field('phone', 'رقم الهاتف', keyboard: TextInputType.phone),
        field('about', 'وصف الإعلان', lines: 3),
        button(editing.isEmpty ? 'نشر الإعلان' : 'حفظ التعديل', () {
          send('item_save', {'id': editing, 'name': box('name'), 'about': box('about'), 'price': box('price').isEmpty ? '0' : box('price'), 'tag': tag, 'area': area, 'phone': box('phone'), 'photo': photo}, after: () => setState(clear));
        }),
        if (rows('item_mine').isNotEmpty) title('إعلاناتي'),
        for (final ad in rows('item_mine'))
          mineCard(ad, two(button('تعديل', () => setState(() => edit(ad)), height: 38), removeButton(ad))),
      ]);

  Widget message(Map<String, dynamic> m, bool incoming) => card(col([
        text(_str(m['title']), size: 13, weight: FontWeight.w800),
        if (incoming) muted('${_str(m['name'])} · ${_str(m['phone'])}'),
        text(_str(m['note']), size: 12.5),
        if (_str(m['reply']).isNotEmpty)
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7), decoration: BoxDecoration(color: d.soft, borderRadius: BorderRadius.circular(12)), child: text(_str(m['reply']), size: 12.5)),
        if (incoming && _str(m['reply']).isEmpty)
          Row(children: [
            Expanded(child: field('r${m['id']}', 'اكتب الرد')),
            const SizedBox(width: 8),
            button('رد', () => send('booking_reply', {'id': m['id'], 'reply': box('r${m['id']}')})),
          ]),
      ], gap: 5));

  Widget orders() {
    final mine = rows('booking_list').where((m) => m['customer'] == me?['uid']).toList();
    return col([
      header('الرسائل'),
      title('رسائل على إعلاناتي'),
      if (rows('booking_in').isEmpty) empty('لا توجد رسائل'),
      for (final m in rows('booking_in')) message(m, true),
      title('رسائلي'),
      if (mine.isEmpty) empty('لا توجد رسائل'),
      for (final m in mine) message(m, false),
    ]);
  }

  Widget row(IconData icon, String label, VoidCallback onTap) => card(
        Row(children: [Icon(icon, size: 19, color: d.tone), const SizedBox(width: 11), Expanded(child: text(label, size: 13, weight: FontWeight.w700))]),
        onTap: onTap,
        pad: const EdgeInsets.all(13),
      );

  Widget profile() => col([
        header('حسابي'),
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          text(_str(me?['name']), size: 16, weight: FontWeight.w800, color: Colors.white),
          text(_str(me?['email']), size: 11.5, color: const Color(0xFFD6CCFA)),
        ]), pad: const EdgeInsets.all(16), gradient: _grad),
        row(Icons.work_outline, 'إعلاناتي', () {
          clear();
          go('post');
        }),
        row(Icons.favorite_border, 'المفضلة', () => go('saved')),
        if (admin) row(Icons.shield_outlined, 'لوحة الإدارة', () => go('admin')),
        field('name', 'الاسم'),
        field('phone', 'رقم الهاتف', keyboard: TextInputType.phone),
        button('حفظ', () => send('me_save', {'name': box('name'), 'phone': box('phone'), 'address': ''})),
        button('تسجيل الخروج', () async {
          await AppData.instance.run({'type': 'logout'});
          go('login');
        }, ghost: true),
        button('حذف الحساب', () {
          if (sure('account')) {
            act(() async {
              await AppData.instance.deleteAccount();
              go('signup');
              return 'تم حذف الحساب';
            });
          }
        }, ghost: true),
      ]);

  Widget stat(int n, String label) => card(Column(mainAxisSize: MainAxisSize.min, children: [text('$n', size: 19, weight: FontWeight.w800, color: d.tone), text(label, size: 11, color: d.mut, lines: 1)]), pad: const EdgeInsets.all(10));

  Widget adminPage() {
    if (!admin) return col([header('لوحة الإدارة', back: true), empty('هذه الصفحة للمدير فقط')]);
    final all = rows('item_all');
    final waiting = all.where((a) => a['status'] != 'Live').toList();
    return col([
      header('لوحة الإدارة', back: true),
      grid([stat(all.length, 'إعلان'), stat(waiting.length, 'بانتظار الموافقة'), stat(rows('booking_list').length, 'رسالة')], 3),
      title('بانتظار الموافقة'),
      if (waiting.isEmpty) empty('لا توجد إعلانات جديدة'),
      for (final a in waiting) mineCard(a, two(button('موافقة', () => send('item_approve', {'id': a['id']}), height: 38), removeButton(a))),
      title('كل الإعلانات'),
      for (final a in all.where((a) => a['status'] == 'Live')) mineCard(a, two(button('عرض', () => open(a), height: 38), removeButton(a))),
    ]);
  }

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: switch (view) {
          'home' => home(),
          'ad' => detail(),
          'post' => post(),
          'orders' => orders(),
          'profile' => profile(),
          'admin' => adminPage(),
          _ => col([header('المفضلة'), adsList(rows('item_list').where((a) => isFav(a['id'])).toList(), 'rows')]),
        },
      );
}
