// Rental, project, courier, visiting card, directory and marketplace components. Mirrors web/src/BizLeaves.jsx.
part of 'leaves.dart';

typedef _BzRow = Map<String, dynamic>;

const _bzRed = Color(0xFFDC2626);
const _bzIcons = <String, IconData>{
  'car': Icons.directions_car_outlined,
  'bike': Icons.two_wheeler_outlined,
  'sofa': Icons.chair_outlined,
  'spark': Icons.auto_awesome_outlined,
  'heart': Icons.favorite_border,
  'camera': Icons.photo_camera_outlined,
  'globe': Icons.public,
  'box': Icons.inventory_2_outlined,
  'user': Icons.person_outline,
  'pin': Icons.location_on_outlined,
  'tag': Icons.sell_outlined,
  'cal': Icons.event_outlined,
  'clock': Icons.schedule,
  'mail': Icons.mail_outline,
  'chart': Icons.bar_chart,
  'plus': Icons.add,
};

final List<_BzRow> _bzKinds = [for (final k in jsonDecode(_bzConfig) as List) (k as Map).cast<String, dynamic>()];
_BzRow _bzKind(String id) => _bzKinds.firstWhere((k) => k['id'] == id, orElse: () => _bzKinds.first);

/// What the customer opened last, carried to the next screen.
String _bzPicked = '';

Widget? _bizLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  if (type != 'bzhome' && type != 'bzview') return null;
  final view = type == 'bzhome' ? 'home' : _s(p, 'view', 'items');
  final kind = glassKind(_bzKind(_s(p, 'look', 'carrental')), p['design']);
  return _Biz(key: ValueKey('bz $view ${kind['id']} ${p['design']}'), view: view, kind: kind, env: env, color: _c(p, 'color') ?? primary, place: _s(p, 'place', ''), design: _s(p, 'design', ''));
}

String _bzDay(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String _bzNice(Object? day) {
  final d = DateTime.tryParse(_str(day));
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return d == null ? _str(day) : '${d.day} ${months[d.month - 1]}';
}

/// ₹1,80,000: the Indian way of grouping.
String _bzMoney(Object? n) {
  var s = _n(n).round().toString();
  if (s.length <= 3) return '₹$s';
  var out = s.substring(s.length - 3);
  s = s.substring(0, s.length - 3);
  while (s.length > 2) {
    out = '${s.substring(s.length - 2)},$out';
    s = s.substring(0, s.length - 2);
  }
  return '₹$s,$out';
}

String _bzDigits(Object? phone) => _str(phone).replaceAll(RegExp(r'[^0-9+]'), '');

class _Biz extends StatefulWidget {
  const _Biz({super.key, required this.view, required this.kind, required this.env, required this.color, this.place = '', this.design = ''});
  final String view, place, design;
  final _BzRow kind;
  final LeafEnv env;
  final Color color;
  @override
  State<_Biz> createState() => _BizState();
}

class _BizState extends State<_Biz> {
  final data = <String, List<_BzRow>>{};
  final boxes = <String, TextEditingController>{};
  _BzRow? me, editing;
  String open = _bzPicked, filter = 'All', tab = 'Open', armed = '', days = '2', slot = '', itemTag = '', photo = '';
  DateTime day = DateTime.now().add(const Duration(days: 1));
  bool busy = false, ready = false, loading = false, again = false, filled = false;
  int seen = -1;

  String get view => widget.view;
  _BzRow get kind => widget.kind;
  Color get color => widget.color;
  String get engine => _str(kind['engine']);
  bool get listing => engine == 'listing';
  bool get priced => kind['id'] != 'directory';
  Color hex(String k) => _kdHex(kind[k]);
  Color get ink => hex('ink');
  Color get mut => hex('mut');
  Color get line => hex('line');
  Color get panel => hex('card');
  Color get menu => kind['glass'] == true ? glassHex(kind['menu']) : panel;
  Color get soft => hex('soft');
  bool get own => color.toARGB32() == hex('color').toARGB32();
  Color get tone => kind['glass'] == true && own ? hex('tone') : kind['dark'] == true || !own ? color : hex('tone');
  Color get on => own ? hex('on') : Colors.white;
  String? get serif => kind['serif'] == true ? 'serif' : null;
  List<String> strings(String k) => [for (final s in kind[k] as List) '$s'];
  List<String> get flow => strings('flow');
  String get staff => _str(kind['staff']);
  double get deposit => _n(kind['deposit']);

  String get role => _str(me?['role']).isEmpty ? 'user' : _str(me?['role']);
  List<_BzRow> rows(String name) => data[name] ?? const [];
  TextEditingController ctl(String k) => boxes.putIfAbsent(k, TextEditingController.new);
  String box(String k) => boxes[k]?.text.trim() ?? '';
  _BzRow? get info => rows('info_list').firstOrNull;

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

  List<String> get needs => switch (view) {
        'home' => engine == 'card' ? ['item_list', 'info_list'] : ['item_list', 'booking_list', 'info_list', if (listing) 'fav_list', if (listing && role == 'admin') 'item_all'],
        'items' => [role == 'admin' && listing ? 'item_all' : 'item_list', 'booking_list'],
        'orders' => ['booking_list', 'item_list', if (role == 'admin' && !listing && engine != 'card') 'member_list', if (listing) 'booking_in'],
        'saved' => ['item_list', 'fav_list'],
        'post' => ['item_mine'],
        'about' => ['info_list'],
        'reports' => ['booking_list'],
        _ => [],
      };

  static const _flows = ['item_list', 'item_all', 'item_mine', 'booking_list', 'booking_in', 'fav_list'];

  Future<List<_BzRow>> fetch(String name) async {
    final app = AppData.instance;
    if (_flows.contains(name)) {
      final res = await app.api(name, method: 'POST', body: {}, quiet: true);
      return [for (final r in (res as Map)['items'] as List? ?? const []) (r as Map).cast<String, dynamic>()];
    }
    return (await app.page(name, {'limit': '200'})).items;
  }

  Future<void> _load() async {
    final app = AppData.instance;
    // A visiting card opens without an account; the others wait for a login.
    if (!mounted || !app.hasBackend || (!app.loggedIn && engine != 'card')) return;
    if (loading) {
      again = true;
      return;
    }
    if (!again && seen == app.version) return;
    seen = app.version;
    loading = true;
    again = false;
    try {
      if (app.loggedIn) {
        try {
          final res = await app.api('me', method: 'POST', body: {}, quiet: true);
          me = ((res as Map)['me'] as Map?)?.cast<String, dynamic>();
        } on DataError catch (_) {}
      } else {
        me = null;
      }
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
    if (!filled && me != null) {
      for (final k in ['name', 'phone', 'address']) {
        if (box(k).isEmpty) ctl(k).text = _str(me?[k]);
      }
      filled = true;
    }
    setState(() => ready = true);
    if (again) _load();
  }

  // ---- actions ----

  void go(String screen) => widget.env.onAction({'type': 'screen', 'screen': screen});
  void link(String url) => widget.env.onAction({'type': 'url', 'url': url});

  void say(String text, [bool bad = false]) {
    if (!mounted || text.isEmpty) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(text), backgroundColor: bad ? _bzRed : null));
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

  void send(String name, Map<String, dynamic> body, {String method = 'POST', String? id, VoidCallback? after}) => act(() async {
        final res = await AppData.instance.api(name, method: method, body: body, id: id);
        after?.call();
        final message = res is Map ? _str(res['message']) : '';
        return message.isEmpty ? 'Saved' : message;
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
    say('Tap again to confirm');
    return false;
  }

  void remove(String name, Object? id) {
    if (sure('$name $id')) send(name, {}, method: 'DELETE', id: _str(id));
  }

  Future<void> addPhoto(void Function(String url) done) async {
    final bytes = await pickPhoto('gallery');
    if (bytes == null) return;
    await act(() async {
      final url = await AppData.instance.upload(bytes);
      if (mounted) setState(() => done(url));
      return 'Photo added';
    });
  }

  // ---- pieces ----

  Widget col(List<Widget> children, {double gap = 10}) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: gap), children[i]],
        ],
      );

  TextStyle style(double size, {FontWeight weight = FontWeight.w500, Color? color, bool title = false}) => TextStyle(fontSize: size, fontWeight: weight, color: color ?? ink, height: 1.35, fontFamily: title ? serif : null);
  Widget text(String v, {double size = 13.5, FontWeight weight = FontWeight.w500, Color? color, TextAlign? align, bool title = false}) => Text(v, textAlign: align, style: style(size, weight: weight, color: color, title: title));
  Widget muted(String v) => text(v, size: 11.5, color: mut);
  Widget head(String v) => Padding(padding: const EdgeInsets.only(top: 8), child: text(v, size: 16, weight: FontWeight.w800, title: true));
  Widget spread(Widget left, Widget right) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.start, children: [Flexible(child: left), const SizedBox(width: 8), right]);

  Widget card(Widget child, {VoidCallback? onTap, EdgeInsets pad = const EdgeInsets.all(13)}) {
    final r = BorderRadius.circular(18);
    return Material(
      color: panel,
      shape: RoundedRectangleBorder(borderRadius: r, side: BorderSide(color: line)),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(gradient: glassShine(kind['glass'] == true, kind['dark'] == true)),
        child: InkWell(onTap: onTap, child: Padding(padding: pad, child: child)),
      ),
    );
  }

  Widget button(String label, VoidCallback? onTap, {bool ghost = false, Color? tint, double height = 44}) => Material(
        color: ghost ? (tint == null ? soft : Colors.transparent) : color,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: busy ? null : onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: height),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Text(label, textAlign: TextAlign.center, maxLines: 2, style: style(13, weight: FontWeight.w800, color: ghost ? tint ?? tone : on)),
          ),
        ),
      );

  Widget tag(String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(99)),
        child: text(label, size: 10.5, weight: FontWeight.w800, color: tone),
      );

  Widget circle(Widget child, {double size = 40}) => Container(width: size, height: size, alignment: Alignment.center, decoration: BoxDecoration(color: soft, shape: BoxShape.circle), child: child);
  Widget icon(String name, {double size = 20}) => Icon(_bzIcons[name] ?? Icons.auto_awesome_outlined, size: size, color: tone);
  String initials(Object? name) => _str(name).split(' ').where((w) => w.isNotEmpty).take(2).map((w) => w[0]).join().toUpperCase();

  Widget empty(String name, String message) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 22),
        child: Column(mainAxisSize: MainAxisSize.min, children: [circle(icon(name, size: 26), size: 62), const SizedBox(height: 10), text(message, size: 13, color: mut, align: TextAlign.center)]),
      );

  String kindPhoto(int i) {
    final all = strings('photos');
    return all.isEmpty ? '' : all[i % all.length];
  }

  String photoOf(_BzRow it) {
    if (_str(it['photo']).isNotEmpty) return _str(it['photo']);
    final at = strings('items').indexOf(_str(it['name']));
    return at < 0 ? '' : kindPhoto(at);
  }

  Widget pic(String src, {double? width, double? height, double radius = 0, Widget? child}) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          width: width ?? double.infinity,
          height: height,
          color: soft,
          child: Stack(fit: StackFit.expand, children: [
            if (src.isNotEmpty) Image.network(AppData.instance.absolute(src), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()),
            if (child != null) child,
          ]),
        ),
      );

  InputDecoration deco(String hint) {
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: line, width: 1.5));
    return InputDecoration(hintText: hint, hintStyle: style(13, color: mut), isDense: true, filled: true, fillColor: panel, border: border, enabledBorder: border);
  }

  Widget field(String k, String hint, {bool number = false, int lines = 1}) => TextField(
        controller: ctl(k),
        maxLines: lines,
        onChanged: (_) => setState(() {}),
        keyboardType: number ? TextInputType.phone : null,
        style: style(13),
        decoration: deco(hint),
      );

  Widget pills(List<String> list, String value, void Function(String) pick) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final x in list) Padding(padding: const EdgeInsets.only(right: 8), child: button(x, () => setState(() => pick(x)), ghost: x != value, height: 36)),
        ]),
      );

  Widget grid(List<Widget> items, int across) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var at = 0; at < items.length; at += across)
            Padding(
              padding: EdgeInsets.only(top: at == 0 ? 0 : 8),
              child: IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (var i = 0; i < across; i++) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: at + i < items.length ? items[at + i] : const SizedBox())],
                ]),
              ),
            ),
        ],
      );

  Widget tile(String to, String name, String label) => card(
        Column(mainAxisSize: MainAxisSize.min, children: [icon(name, size: 22), const SizedBox(height: 6), text(label, size: 10.5, weight: FontWeight.w700, align: TextAlign.center)]),
        onTap: () => go(to),
        pad: const EdgeInsets.symmetric(vertical: 11, horizontal: 3),
      );

  String priceText(_BzRow it) => !priced
      ? _str(it['area'])
      : engine == 'rent'
          ? '${_bzMoney(it['price'])}/day'
          : _bzMoney(it['price']);

  Widget bigCard(_BzRow it) => card(
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          pic(photoOf(it), height: 140),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              spread(text(_str(it['name']), size: 15.5, weight: FontWeight.w800, title: true), text(priceText(it), size: 15.5, weight: FontWeight.w800)),
              muted([_str(it['tag']), _str(it['about'])].where((v) => v.isNotEmpty).join(' · ')),
            ]),
          ),
        ]),
        onTap: () => choose(_str(it['id'])),
        pad: EdgeInsets.zero,
      );

  Widget rowCard(_BzRow it) => card(
        Row(children: [
          pic(photoOf(it), width: 68, height: 68, radius: 13),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(_str(it['name']), weight: FontWeight.w800), muted([_str(it['tag']), _str(it['about'])].where((v) => v.isNotEmpty).join(' · ')), text(priceText(it), size: 13, weight: FontWeight.w800)])),
        ]),
        onTap: () => choose(_str(it['id'])),
        pad: const EdgeInsets.all(10),
      );

  // ---- the item a customer opened: book, enquire or write ----

  void choose(String id) => setState(() => _bzPicked = open = id);
  void setFilter(String c) => setState(() => filter = c);

  void booked() {
    _bzPicked = open = '';
    for (final k in ['note', 'pickup', 'dropat']) {
      boxes[k]?.clear();
    }
    go('orders');
  }

  Widget detail(_BzRow it) {
    final count = int.tryParse(days) ?? 2;
    final id = _str(it['id']);
    final fav = rows('fav_list').any((f) => f['item'] == id);
    final price = _n(it['price']);
    final phone = _bzDigits(it['phone']);
    Widget bill(String a, String b, {bool total = false}) => spread(text(a, size: total ? 16 : 13, weight: total ? FontWeight.w800 : FontWeight.w500), text(b, size: total ? 16 : 13, weight: total ? FontWeight.w800 : FontWeight.w500));
    return col([
      pic(photoOf(it), height: 210, radius: 22),
      text(_str(it['name']), size: 21, weight: FontWeight.w800, title: true),
      spread(tag(_str(it['tag']).isEmpty ? _str(kind['label']) : _str(it['tag'])), text(priceText(it), size: 19, weight: FontWeight.w800)),
      muted(_str(it['about'])),
      if (listing && phone.isNotEmpty)
        grid([
          button('Call', () => link('tel:$phone'), ghost: true),
          button('WhatsApp', () => link('https://wa.me/91${phone.length > 10 ? phone.substring(phone.length - 10) : phone}'), ghost: true),
        ], 2),
      if (engine == 'rent') head('How many days?'),
      if (engine == 'rent') pills(const ['1', '2', '3', '5', '7'], days, (d) => days = d),
      head(listing ? 'Write to them' : 'Your details'),
      field('name', 'Your name'),
      field('phone', 'Mobile number', number: true),
      if (engine == 'rent' || engine == 'project')
        button('${engine == 'rent' ? 'Pickup' : 'Date'}: ${_bzNice(_bzDay(day))}  (change)', () async {
          final d = await showDatePicker(context: context, initialDate: day, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)));
          if (d != null && mounted) setState(() => day = d);
        }, ghost: true),
      if (strings('slots').isNotEmpty) head('Pick a time'),
      if (strings('slots').isNotEmpty) grid([for (final t in strings('slots')) button(t, () => setState(() => slot = t), ghost: slot != t, height: 38)], 4),
      if (engine != 'rent') field('note', listing ? (priced ? 'Is this still available?' : 'What do you want to ask?') : 'Tell us what you need', lines: 3),
      if (engine == 'rent')
        card(col([
          bill('${_bzMoney(price)} × $count', _bzMoney(price * count)),
          bill('Refundable deposit', _bzMoney(deposit)),
          bill('Pay at pickup', _bzMoney(price * count + deposit), total: true),
        ], gap: 5)),
      button(engine == 'rent' ? 'Request booking' : listing ? 'Send message' : strings('slots').isNotEmpty ? 'Request appointment' : 'Send enquiry',
          () => send('booking_add', {'item': id, 'name': box('name'), 'phone': box('phone'), 'day': _bzDay(day), 'qty': '$count', 'note': box('note'), 'pickup': slot}, after: booked)),
      if (listing) button(fav ? 'Remove from saved' : 'Save', () => send('fav_toggle', {'item': id}), ghost: true),
      button('Back', () => choose(''), ghost: true),
    ]);
  }

  // ---- screens ----

  Widget header(String title, String sub) => Row(children: [
        circle(icon(_str(kind['icon']))),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(title, size: 16, weight: FontWeight.w800, title: true), muted(sub)])),
        IconButton(onPressed: () => go('profile'), icon: Icon(Icons.person_outline, color: ink)),
      ]);

  Widget hero() => pic(
        _str(info?['photo']).isEmpty ? kindPhoto(0) : _str(info?['photo']),
        height: 225,
        radius: 24,
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [.25, 1], colors: [Color(0x00000000), Color(0xDB000000)])),
          child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [
            text(_str(kind['head']), size: 23, weight: FontWeight.w800, color: Colors.white, title: true),
            if (engine != 'courier') const SizedBox(height: 12),
            if (engine != 'courier')
              Material(
                color: Colors.white,
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => go(engine == 'project' ? 'items' : 'post'),
                  child: Padding(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9), child: text('${kind['action']} →', size: 12.5, weight: FontWeight.w800, color: Colors.black87)),
                ),
              ),
          ]),
        ),
      );

  Widget stats(List<(String, String)> list) => grid([
        for (final (v, l) in list) card(Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [text(v, size: v.length > 7 ? 14.5 : 18, weight: FontWeight.w800), muted(l)])),
      ], list.length);

  Widget team() {
    final orders = rows('booking_list');
    final every = rows('item_all');
    final active = orders.where((o) => o['state'] == 'Open').toList();
    final waiting = every.where((i) => i['status'] != 'Live').toList();
    final title = _str(info?['title']).isEmpty ? (widget.place.isEmpty ? _str(kind['name']) : widget.place) : _str(info?['title']);
    final admin = role == 'admin';
    return col([
      header(title, admin ? 'Owner' : staff),
      listing
          ? stats([('${every.length - waiting.length}', 'Live'), ('${waiting.length}', 'Waiting'), ('${orders.length}', 'Messages')])
          : stats([
              ('${active.length}', 'Open'),
              ('${orders.where((o) => o['state'] == 'Done').length}', 'Done'),
              admin ? (_bzMoney(active.fold<double>(0, (a, o) => a + _n(o['total']))), 'Open value') : ('${orders.length}', 'All'),
            ]),
      if (listing && waiting.isNotEmpty) head('To approve'),
      if (listing)
        for (final it in waiting)
          card(col([
            spread(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(_str(it['name']), weight: FontWeight.w800), muted([_str(it['tag']), _str(it['area']), _str(it['phone'])].where((v) => v.isNotEmpty).join(' · '))]), tag('New')),
            muted(_str(it['about'])),
            grid([button('Approve', () => send('item_approve', {'id': it['id']})), button('Reject', () => remove('item_remove', it['id']), ghost: true)], 2),
          ], gap: 8)),
      head('Manage'),
      grid(
          admin
              ? [
                  tile('orders', 'cal', listing ? 'Messages' : 'Bookings'),
                  tile('items', 'tag', listing ? 'Posts' : engine == 'rent' ? 'Fleet' : engine == 'courier' ? 'Rates' : 'Packages'),
                  tile('about', 'pin', 'Contact'),
                  tile('profile', 'user', 'Profile'),
                  if (!listing) tile('reports', 'chart', 'Reports'),
                  if (listing) tile('post', 'plus', 'Add post'),
                ]
              : [tile('orders', 'cal', 'My work'), tile('about', 'pin', 'Contact'), tile('profile', 'user', 'Profile')],
          4),
    ]);
  }

  Widget cardHome() {
    final who = info ?? {'title': widget.place.isEmpty ? _str(kind['name']) : widget.place, 'role': kind['tagline']};
    final phone = _bzDigits(who['phone']);
    final actions = <(String, String)>[
      if (phone.isNotEmpty) ('Call', 'tel:$phone'),
      if (phone.isNotEmpty) ('WhatsApp', 'https://wa.me/91${phone.length > 10 ? phone.substring(phone.length - 10) : phone}'),
      if (_str(who['email']).isNotEmpty) ('Email', 'mailto:${who['email']}'),
      if (_str(who['url']).isNotEmpty) ('Map', _str(who['url'])),
    ];
    final src = _str(who['photo']).isEmpty ? kindPhoto(0) : _str(who['photo']);
    return col([
      card(
        Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            height: 164,
            child: Stack(alignment: Alignment.topCenter, children: [
              Container(height: 110, decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, const Color(0xFF111111)]))),
              Positioned(bottom: 0, child: Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: panel, width: 5)), child: pic(src, width: 100, height: 100, radius: 100))),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            child: Column(children: [
              text(_str(who['title']), size: 23, weight: FontWeight.w800, title: true, align: TextAlign.center),
              muted(_str(who['role'])),
              const SizedBox(height: 9),
              text(_str(who['about']), size: 13, align: TextAlign.center),
            ]),
          ),
        ]),
        pad: EdgeInsets.zero,
      ),
      if (actions.isNotEmpty) grid([for (final (label, url) in actions) button(label, () => link(url), ghost: true)], actions.length),
      button('Send a message', () => go('contact')),
      button('See my work', () => go('items'), ghost: true),
      if (_str(who['address']).isNotEmpty)
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text('Address', size: 13, weight: FontWeight.w800), muted([_str(who['address']), _str(who['timing'])].where((v) => v.isNotEmpty).join(' · '))])),
      if (role == 'admin') grid([button('Edit my card', () => go('about'), ghost: true), button('Messages', () => go('orders'), ghost: true)], 2),
    ]);
  }

  Widget home() {
    final glass = _svHomes.contains(widget.design);
    if (glass && (engine == 'card' || (role == 'user' && !(rows('item_list').any((i) => i['id'] == open) && engine != 'courier')))) return glassHome(widget.design);
    if (engine == 'card') return cardHome();
    if (role != 'user') return team();
    final items = rows('item_list');
    final title = _str(info?['title']).isEmpty ? (widget.place.isEmpty ? _str(kind['name']) : widget.place) : _str(info?['title']);
    final chosen = items.where((i) => i['id'] == open).firstOrNull;
    final sub = _str(kind['tagline']);
    if (chosen != null && engine != 'courier') return detail(chosen);
    if (engine == 'rent') {
      final list = items.where((i) => filter == 'All' || i['tag'] == filter).toList();
      return col([
        header(title, sub),
        pills(['All', ...strings('cats')], filter, (x) => filter = x),
        if (!ready) empty('clock', 'Loading'),
        for (final it in list) bigCard(it),
        if (ready && list.isEmpty) empty(_str(kind['icon']), 'Nothing here yet'),
      ]);
    }
    if (engine == 'project') {
      final how = strings('how');
      return col([
        header(title, sub),
        hero(),
        head(strings('slots').isNotEmpty ? 'Our place' : 'Recent work'),
        grid([for (var i = 1; i < 4; i++) pic(kindPhoto(i), height: 105, radius: 16)], 3),
        head('How it works'),
        card(col([
          for (var i = 0; i < how.length; i++)
            Row(children: [circle(text('${i + 1}', weight: FontWeight.w800, color: tone), size: 34), const SizedBox(width: 10), Expanded(child: text(how[i], size: 13, weight: FontWeight.w700))]),
        ])),
        head(strings('slots').isNotEmpty ? 'Services' : 'Packages'),
        for (final it in items.take(2)) bigCard(it),
        button(_str(kind['action']), () => go('items')),
      ]);
    }
    if (engine == 'courier') {
      final slab = chosen ?? items.firstOrNull;
      return col([
        header(title, sub),
        hero(),
        head('New parcel'),
        field('pickup', 'Pickup address'),
        field('dropat', 'Delivery address'),
        field('note', 'Receiver name and mobile'),
        field('name', 'Your name'),
        field('phone', 'Your mobile', number: true),
        grid([for (final it in items) button(_str(it['name']), () => choose(_str(it['id'])), ghost: slab?['id'] != it['id'])], 2),
        if (slab != null) card(spread(muted('Price'), text(_bzMoney(slab['price']), size: 21, weight: FontWeight.w800))),
        button('Book pickup',
            slab == null ? null : () => send('booking_add', {'item': slab['id'], 'name': box('name'), 'phone': box('phone'), 'pickup': box('pickup'), 'dropat': box('dropat'), 'note': box('note')}, after: booked)),
      ]);
    }
    final q = box('q').toLowerCase();
    final list = items.where((i) => (filter == 'All' || i['tag'] == filter) && '${i['name']} ${i['about']}'.toLowerCase().contains(q)).toList();
    return col([
      header(title, sub),
      field('q', priced ? 'Search products' : 'Search shops and services'),
      pills(['All', ...strings('cats')], filter, (x) => filter = x),
      if (!ready) empty('clock', 'Loading'),
      if (priced)
        grid([
          for (final it in list)
            card(
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                pic(photoOf(it), height: 105),
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(_bzMoney(it['price']), size: 15, weight: FontWeight.w800), text(_str(it['name']), size: 12.5, weight: FontWeight.w700), muted([_str(it['tag']), _str(it['area'])].where((v) => v.isNotEmpty).join(' · '))]),
                ),
              ]),
              onTap: () => choose(_str(it['id'])),
              pad: EdgeInsets.zero,
            ),
        ], 2)
      else
        for (final it in list) rowCard(it),
      if (ready && list.isEmpty) empty(_str(kind['icon']), 'Nothing found'),
      button(_str(kind['action']), () => go('post')),
    ]);
  }

  // ---- add or change an item: the owner, or anyone posting in a directory or marketplace ----

  Widget itemForm(String label, String id, VoidCallback done) {
    final tags = engine == 'rent' || listing ? strings('cats') : <String>[];
    if (tags.isNotEmpty && !tags.contains(itemTag)) itemTag = tags.first;
    return card(col([
      field('i name', listing ? (priced ? 'What are you selling?' : 'Business name') : 'Name'),
      field('i about', 'Details'),
      if (priced) field('i price', engine == 'rent' ? 'Price per day' : 'Price in ₹', number: true),
      if (tags.isNotEmpty) pills(tags, itemTag, (x) => itemTag = x) else field('i tag', engine == 'courier' ? 'Weight' : 'Short label'),
      if (listing) field('i area', 'Area'),
      if (listing) field('i phone', 'Mobile number', number: true),
      button(photo.isEmpty ? 'Add a photo' : 'Photo added. Change', () => addPhoto((url) => photo = url), ghost: true),
      button(label, () {
        send('item_save', {
          'id': id,
          'name': box('i name'),
          'about': box('i about'),
          'price': box('i price'),
          'tag': tags.isNotEmpty ? itemTag : box('i tag'),
          'area': box('i area'),
          'phone': box('i phone'),
          'photo': photo,
        }, after: () {
          fillItem({});
          done();
        });
      }),
    ], gap: 8));
  }

  void fillItem(_BzRow it) {
    for (final k in ['name', 'about', 'price', 'tag', 'area', 'phone']) {
      ctl('i $k').text = _str(it[k]);
    }
    itemTag = _str(it['tag']);
    photo = _str(it['photo']);
  }

  Widget itemsView() {
    final admin = role == 'admin';
    final list = rows(admin && listing ? 'item_all' : 'item_list');
    final chosen = list.where((i) => i['id'] == open).firstOrNull;
    if (!admin && engine == 'project') {
      if (chosen != null) return detail(chosen);
      return col([if (!ready) empty('clock', 'Loading'), for (final it in list) bigCard(it)]);
    }
    final orders = rows('booking_list');
    return col([
      if (admin && editing != null) itemForm('Save', _str(editing!['id']), () => editing = null),
      if (admin && editing != null) button('Close', () => setState(() => editing = null), ghost: true),
      if (admin && editing == null)
        button('+ Add new', () => setState(() {
              fillItem({});
              editing = {};
            })),
      if (ready && list.isEmpty) empty(_str(kind['icon']), 'Nothing here yet'),
      for (final it in list)
        card(
            col([
              Row(children: [
                if (engine != 'courier' && engine != 'card') pic(photoOf(it), width: 58, height: 58, radius: 12),
                if (engine != 'courier' && engine != 'card') const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(_str(it['name']), weight: FontWeight.w800), muted([_str(it['tag']), _str(it['about'])].where((v) => v.isNotEmpty).join(' · '))])),
                const SizedBox(width: 8),
                text(priceText(it), size: 13, weight: FontWeight.w800),
              ]),
              if (engine == 'rent' && admin)
                Align(alignment: Alignment.centerLeft, child: tag(orders.any((o) => o['item'] == it['id'] && o['state'] == 'Open' && _n(o['stage']) >= 2) ? 'On rent' : 'Free')),
              if (admin)
                grid([
                  button('Edit', () => setState(() {
                        fillItem(it);
                        editing = it;
                      }), ghost: true, height: 38),
                  button('Delete', () => remove('item_remove', it['id']), ghost: true, tint: _bzRed, height: 38),
                ], 2),
            ], gap: 9),
            pad: const EdgeInsets.all(11)),
    ]);
  }

  Widget timeline(int stage) => col([
        for (var i = 0; i < flow.length; i++)
          Row(children: [
            Container(
              width: 17,
              height: 17,
              decoration: BoxDecoration(color: i <= stage ? color : Colors.transparent, shape: BoxShape.circle, border: Border.all(color: i <= stage ? color : line, width: 2)),
              child: i <= stage ? Icon(Icons.check, size: 10, color: on) : null,
            ),
            const SizedBox(width: 10),
            text(flow[i], size: 12.5, weight: i <= stage ? FontWeight.w700 : FontWeight.w500),
          ]),
      ], gap: 8);

  Widget orderCard(_BzRow o, {bool incoming = false}) {
    final id = _str(o['id']);
    final openNow = o['state'] == 'Open';
    final stage = flow.isEmpty ? 0 : _n(o['stage']).toInt().clamp(0, flow.length - 1);
    final workers = rows('member_list').where((m) => m['role'] == 'staff').toList();
    final lines = [
      if (role != 'user' || incoming) '${_str(o['name'])} · ${_str(o['phone'])}',
      if (engine == 'courier') '${_str(o['pickup'])} → ${_str(o['dropat'])}',
      if (engine == 'rent') '${_bzNice(o['day'])} · ${_n(o['qty']).round()} day${_n(o['qty']) > 1 ? 's' : ''}' else '${_bzNice(o['day'])}${strings('slots').isNotEmpty && _str(o['pickup']).isNotEmpty ? ', ${o['pickup']}' : ''}',
    ];
    return card(col([
      spread(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(_str(o['title']), size: 14.5, weight: FontWeight.w800, title: true), for (final l in lines) muted(l)]),
          text(_n(o['total']) > 0 ? _bzMoney(o['total']) : '', size: 14.5, weight: FontWeight.w800)),
      if (_str(o['note']).isNotEmpty) text(_str(o['note']), size: 12.5),
      if (_str(o['reply']).isNotEmpty) Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(12)), child: text(_str(o['reply']), size: 12.5)),
      if (flow.isNotEmpty && openNow) timeline(stage),
      if (flow.isNotEmpty && !openNow) Align(alignment: Alignment.centerLeft, child: tag(o['state'] == 'Done' ? flow.last : 'Cancelled')),
      if (_str(o['who']).isNotEmpty) muted('$staff: ${o['who']}'),
      if (role == 'admin' && openNow && flow.isNotEmpty && workers.isNotEmpty)
        DropdownButtonFormField<String>(
          key: ValueKey('give $id ${o['worker']} ${workers.length}'),
          initialValue: workers.any((m) => m['uid'] == o['worker']) ? _str(o['worker']) : null,
          isExpanded: true,
          dropdownColor: menu,
          decoration: deco('Give to ${staff.toLowerCase()}'),
          hint: Text('Give to ${staff.toLowerCase()}', style: style(13, color: mut)),
          items: [for (final m in workers) DropdownMenuItem(value: _str(m['uid']), child: Text(_str(m['name']), style: style(13)))],
          onChanged: (v) {
            if (v != null) send('booking_assign', {'id': id, 'worker': v});
          },
        ),
      if (role != 'user' && openNow && stage < flow.length - 1) button('Mark: ${flow[stage + 1]}', () => send('booking_next', {'id': id})),
      if (role != 'staff' && openNow && stage == 0 && flow.isNotEmpty)
        button('Cancel', () {
          if (sure('cancel $id')) send('booking_cancel', {'id': id});
        }, ghost: true),
      if (incoming) field('reply $id', 'Your reply'),
      if (incoming) button('Send reply', () => send('booking_reply', {'id': id, 'reply': box('reply $id')}, after: () => boxes['reply $id']?.clear()), ghost: true),
      if (role == 'admin' && flow.isEmpty && !incoming) button('Delete', () => remove('booking_remove', id), ghost: true, tint: _bzRed, height: 36),
    ], gap: 7));
  }

  Widget ordersView() {
    final orders = rows('booking_list');
    if (flow.isEmpty) {
      final mine = rows('booking_in');
      return col([
        if (listing && mine.isNotEmpty) head('For my posts'),
        for (final o in mine) orderCard(o, incoming: true),
        if (listing) head(role == 'admin' ? 'All messages' : 'Sent by me'),
        if (ready && orders.isEmpty) empty('mail', 'No messages yet'),
        for (final o in orders) orderCard(o),
      ]);
    }
    final list = orders.where((o) => o['state'] == tab).toList();
    return col([
      grid([for (final t in const ['Open', 'Done', 'Cancelled']) button(t, () => setState(() => tab = t), ghost: tab != t, height: 38)], 3),
      if (!ready) empty('clock', 'Loading'),
      if (ready && list.isEmpty) empty(_str(kind['icon']), role == 'staff' ? 'Nothing given to you here' : 'Nothing here yet'),
      for (final o in list) orderCard(o),
    ]);
  }

  Widget savedView() {
    final items = rows('item_list');
    final chosen = items.where((i) => i['id'] == open).firstOrNull;
    if (chosen != null) return detail(chosen);
    final list = items.where((i) => rows('fav_list').any((f) => f['item'] == i['id'])).toList();
    return col([if (ready && list.isEmpty) empty('heart', 'Nothing saved yet'), for (final it in list) rowCard(it)]);
  }

  Widget postView() {
    final mine = rows('item_mine');
    return col([
      muted('It shows to everyone after the admin approves it.'),
      itemForm('Submit', '', () {}),
      head('My posts'),
      if (mine.isEmpty) muted('Nothing posted yet.'),
      for (final it in mine)
        card(Row(children: [
          Expanded(child: text(_str(it['name']), size: 13, weight: FontWeight.w800)),
          tag(it['status'] == 'Live' ? 'Live' : 'Waiting'),
          const SizedBox(width: 6),
          button('Delete', () => remove('item_remove', it['id']), ghost: true, tint: _bzRed, height: 34),
        ])),
    ]);
  }

  Widget contactView() => col([
        muted('I reply as soon as I can.'),
        field('name', 'Your name'),
        field('phone', 'Mobile number', number: true),
        field('note', 'What do you need?', lines: 3),
        button('Send', () => send('booking_add', {'name': box('name'), 'phone': box('phone'), 'note': box('note')}, after: () => boxes['note']?.clear())),
      ]);

  Widget aboutView() {
    final isCard = engine == 'card';
    final keys = [('title', isCard ? 'Your name' : 'Business name'), ('role', isCard ? 'Your title' : 'What you do'), ('about', 'About'), ('phone', 'Phone'), ('email', 'Email'), ('address', 'Address'), ('timing', 'Open timings'), ('url', 'Google Maps link')];
    final row = info;
    if (role == 'admin') {
      // Fill the boxes once the saved details arrive.
      if (row != null && editing?['id'] != row['id']) {
        for (final (k, _) in keys) {
          ctl('a $k').text = _str(row[k]);
        }
        photo = _str(row['photo']);
        editing = row;
      }
      return col([
        for (final (k, label) in keys) field('a $k', label),
        button(photo.isEmpty ? 'Add a photo' : 'Change photo', () => addPhoto((url) => photo = url), ghost: true),
        button('Save', () => send(row == null ? 'info_add' : 'info_edit', {for (final (k, _) in keys) k: box('a $k'), 'photo': photo}, method: row == null ? 'POST' : 'PUT', id: row == null ? null : _str(row['id']))),
      ]);
    }
    if (row == null) return empty('pin', 'The owner adds the address and timings here');
    final phone = _bzDigits(row['phone']);
    return col([
      card(col([
        text(_str(row['title']), size: 17, weight: FontWeight.w800, title: true),
        for (final k in ['role', 'address', 'timing', 'phone', 'email'])
          if (_str(row[k]).isNotEmpty) muted(_str(row[k])),
      ], gap: 2)),
      if (phone.isNotEmpty) button('Call', () => link('tel:$phone')),
      if (_str(row['url']).isNotEmpty) button('Directions', () => link(_str(row['url'])), ghost: true),
    ]);
  }

  Widget reports() {
    final orders = rows('booking_list');
    final done = orders.where((o) => o['state'] == 'Done').toList();
    double sum(Iterable<_BzRow> list) => list.fold(0, (a, o) => a + _n(o['total']));
    final month = done.where((o) => _str(o['day']).startsWith(_bzDay(DateTime.now()).substring(0, 7))).toList();
    final by = <String, double>{};
    for (final o in done) {
      by[_str(o['title'])] = (by[_str(o['title'])] ?? 0) + _n(o['total']);
    }
    final best = by.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return col([
      card(col([muted('This month'), text(_bzMoney(sum(month)), size: 29, weight: FontWeight.w800, title: true), muted('${month.length} finished')], gap: 4)),
      stats([('${orders.where((o) => o['state'] == 'Open').length}', 'Open'), ('${done.length}', 'Finished'), (_bzMoney(sum(done)), 'All time')]),
      head('Best sellers'),
      if (ready && best.isEmpty) empty('chart', 'Sales show here once work is finished'),
      for (final e in best.take(5)) card(spread(text(e.key, size: 13), text(_bzMoney(e.value), size: 13, weight: FontWeight.w800))),
    ]);
  }

  Widget profile() {
    if (!AppData.instance.loggedIn) return col([empty('user', 'Log in to manage this app'), button('Log in', () => go('login'))]);
    final admin = role == 'admin';
    final links = engine == 'card'
        ? (admin ? const [('about', 'Edit my card'), ('items', 'My services'), ('orders', 'Messages')] : const [('items', 'My work')])
        : admin
            ? [('items', 'Manage prices'), ('orders', listing ? 'Messages' : 'Bookings'), ('about', 'Business details')]
            : [('orders', listing ? 'Messages' : 'My bookings'), if (listing) ('post', 'My posts'), ('about', 'Contact us')];
    return col([
      card(Row(children: [
        circle(text(initials(me?['name']), size: 14, weight: FontWeight.w800, color: tone), size: 48),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(_str(me?['name']).isEmpty ? 'My profile' : _str(me?['name']), size: 15, weight: FontWeight.w800), muted(_str(me?['email']))])),
      ])),
      for (final (to, label) in links) card(Row(children: [Expanded(child: text(label, weight: FontWeight.w700)), Icon(Icons.arrow_forward, size: 16, color: tone)]), onTap: () => go(to)),
      head('My details'),
      field('name', 'Name'),
      field('phone', 'Mobile', number: true),
      field('address', 'Address'),
      button('Save', () => send('me_save', {'name': box('name'), 'phone': box('phone'), 'address': box('address')})),
      button('Log out', () async {
        await AppData.instance.run({'type': 'logout'});
        go(engine == 'card' ? 'home' : 'login');
      }, ghost: true),
      button('Delete my account', () {
        if (sure('account')) {
          act(() async {
            await AppData.instance.deleteAccount();
            go(engine == 'card' ? 'home' : 'login');
            return '';
          });
        }
      }, ghost: true, tint: _bzRed),
    ]);
  }

  @override
  Widget build(BuildContext context) => switch (view) {
        'home' => home(),
        'items' => itemsView(),
        'orders' => ordersView(),
        'saved' => savedView(),
        'post' => postView(),
        'contact' => contactView(),
        'about' => aboutView(),
        'reports' => reports(),
        'profile' => profile(),
        _ => home(),
      };
}
