// The home / vehicle service app components. Mirrors web/src/ServiceLeaves.jsx.
part of 'leaves.dart';

typedef _SvRow = Map<String, dynamic>;

const _svSlots = ['09:00', '11:00', '13:00', '15:00', '17:00', '19:00'];
const _svRed = Color(0xFFDC2626);
const _svIcons = <String, IconData>{
  'shirt': Icons.checkroom_outlined,
  'car': Icons.directions_car_outlined,
  'wrench': Icons.build_outlined,
  'spark': Icons.auto_awesome_outlined,
  'bolt': Icons.bolt_outlined,
  'drop': Icons.water_drop_outlined,
  'snow': Icons.ac_unit,
  'fan': Icons.mode_fan_off_outlined,
  'iron': Icons.iron_outlined,
  'sofa': Icons.chair_outlined,
  'batt': Icons.battery_charging_full_outlined,
  'shield': Icons.verified_user_outlined,
  'home': Icons.home_outlined,
  'tag': Icons.sell_outlined,
  'cal': Icons.event_outlined,
  'clock': Icons.schedule,
  'pin': Icons.location_on_outlined,
  'phone': Icons.phone_outlined,
  'star': Icons.star_outline,
  'user': Icons.person_outline,
  'check': Icons.check,
};

final List<_SvRow> _svKinds = [for (final k in jsonDecode(_svConfig) as List) (k as Map).cast<String, dynamic>()];
_SvRow _svKind(String id) => _svKinds.firstWhere((k) => k['id'] == id, orElse: () => _svKinds.first);

/// What the customer picked on the way to booking.
String _svPicked = '';

Widget? _serviceLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  if (type != 'svhome' && type != 'svview') return null;
  final view = type == 'svhome' ? 'home' : _s(p, 'view', 'book');
  final kind = glassKind(_svKind(_s(p, 'look', 'laundry')), p['design']);
  return _Service(key: ValueKey('sv $view ${kind['id']} ${p['design']}'), view: view, kind: kind, env: env, color: _c(p, 'color') ?? primary, place: _s(p, 'place', ''), design: _s(p, 'design', ''));
}

String _svDay(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String _svClock() {
  final d = DateTime.now();
  return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

const _svWeek = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _svMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
String _svNice(Object? day) {
  final d = DateTime.tryParse(_str(day));
  return d == null ? _str(day) : '${_svWeek[d.weekday - 1]}, ${d.day} ${_svMonths[d.month - 1]}';
}

String _svMoney(Object? n) => '₹${_n(n).round()}';
DateTime _svFirstDay() => _svClock().compareTo(_svSlots.last) >= 0 ? DateTime.now().add(const Duration(days: 1)) : DateTime.now();

class _Service extends StatefulWidget {
  const _Service({super.key, required this.view, required this.kind, required this.env, required this.color, this.place = '', this.design = ''});
  final String view, place, design;
  final _SvRow kind;
  final LeafEnv env;
  final Color color;
  @override
  State<_Service> createState() => _ServiceState();
}

class _ServiceState extends State<_Service> {
  final data = <String, List<_SvRow>>{};
  final boxes = <String, TextEditingController>{};
  final chosen = <String, String>{};
  _SvRow? me, result, form;
  String tab = 'Open', askId = '', armed = '', slot = '', service = _svPicked, day = _svDay(_svFirstDay());
  bool busy = false, ready = false, loading = false, again = false, filled = false;
  int seen = -1;

  String get view => widget.view;
  _SvRow get kind => widget.kind;
  Color get color => widget.color;
  Color hex(String k) => _kdHex(kind[k]);
  Color get ink => hex('ink');
  Color get mut => hex('mut');
  Color get line => hex('line');
  Color get panel => hex('card');
  Color get menu => kind['glass'] == true ? glassHex(kind['menu']) : panel;
  Color get soft => hex('soft');
  bool get dark => kind['dark'] == true;
  bool get own => color.toARGB32() == hex('color').toARGB32();
  Color get tone => kind['glass'] == true && own ? hex('tone') : dark || own ? (dark ? color : hex('tone')) : color;
  Color get on => own ? hex('on') : Colors.white;
  String? get serif => kind['serif'] == true ? 'serif' : null;
  List<String> get steps => [for (final s in kind['steps'] as List) '$s'];
  String get worker => _str(kind['worker']);
  String photo(int i) {
    final all = kind['photos'] as List;
    return '${all[i % all.length]}';
  }

  String get role => _str(me?['role']).isEmpty ? 'user' : _str(me?['role']);
  List<_SvRow> rows(String name) => data[name] ?? const [];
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

  List<String> get needs => switch (view) {
        'home' => ['service_list', 'job_list', 'offer_list', 'review_list'],
        'book' => ['service_list', 'offer_list'],
        'bookings' => ['job_list', if (role == 'admin') 'member_list'],
        'services' => ['service_list'],
        'offers' => ['offer_list'],
        'reviews' => ['review_list'],
        'about' => ['info_list'],
        'reports' => ['job_list'],
        _ => [],
      };

  Future<List<_SvRow>> fetch(String name) async {
    final app = AppData.instance;
    if (name == 'job_list') {
      final res = await app.api(name, method: 'POST', body: {}, quiet: true);
      return [for (final r in (res as Map)['items'] as List? ?? const []) (r as Map).cast<String, dynamic>()];
    }
    return (await app.page(name, {'limit': '200'})).items;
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
    if ((view == 'book' || view == 'profile') && !filled && me != null) {
      for (final k in ['name', 'phone', 'address']) {
        boxes.putIfAbsent(k, TextEditingController.new).text = _str(me?[k]);
      }
      filled = true;
    }
    setState(() => ready = true);
    if (again) _load();
  }

  // ---- actions ----

  void go(String screen) => widget.env.onAction({'type': 'screen', 'screen': screen});

  void say(String text, [bool bad = false]) {
    if (!mounted || text.isEmpty) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(text), backgroundColor: bad ? _svRed : null));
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

  Future<Map<String, dynamic>> call(String name, Map<String, dynamic> body, {String method = 'POST', String? id}) async {
    final res = await AppData.instance.api(name, method: method, body: body, id: id);
    return res is Map ? res.cast<String, dynamic>() : {};
  }

  void send(String name, Map<String, dynamic> body) => act(() async {
        final res = await call(name, body);
        askId = '';
        return _str(res['message']).isEmpty ? 'Saved' : _str(res['message']);
      });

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

  Widget card(Widget child, {VoidCallback? onTap, EdgeInsets pad = const EdgeInsets.all(13), Color? edge}) {
    final r = BorderRadius.circular(18);
    return Material(
      color: panel,
      shape: RoundedRectangleBorder(borderRadius: r, side: BorderSide(color: edge ?? line, width: edge == null ? 1 : 1.5)),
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
            height: height,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14),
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
  Widget icon(String name, {double size = 20, Color? ink}) => Icon(_svIcons[name] ?? Icons.auto_awesome_outlined, size: size, color: ink ?? tone);
  String initials(Object? name) => _str(name).split(' ').where((w) => w.isNotEmpty).take(2).map((w) => w[0]).join().toUpperCase();

  Widget empty(String name, String message) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 22),
        child: Column(mainAxisSize: MainAxisSize.min, children: [circle(icon(name, size: 26), size: 62), const SizedBox(height: 10), text(message, size: 13, color: mut, align: TextAlign.center)]),
      );

  Widget pic(int i, {double? width, double? height, BorderRadius round = BorderRadius.zero, Widget? child}) => ClipRRect(
        borderRadius: round,
        child: Container(
          width: width ?? double.infinity,
          height: height,
          color: soft,
          child: Stack(fit: StackFit.expand, children: [
            Image.network(AppData.instance.absolute(photo(i)), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()),
            if (child != null) child,
          ]),
        ),
      );

  InputDecoration deco(String hint) {
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: line, width: 1.5));
    return InputDecoration(hintText: hint, hintStyle: style(13, color: mut), isDense: true, filled: true, fillColor: panel, border: border, enabledBorder: border);
  }

  Widget field(String k, String hint, {bool number = false}) => TextField(
        controller: boxes.putIfAbsent(k, TextEditingController.new),
        onChanged: (_) => setState(() {}),
        keyboardType: number ? TextInputType.number : null,
        style: style(13),
        decoration: deco(hint),
      );

  Widget dropdown(String k, String label, List<(String, String)> options) => DropdownButtonFormField<String>(
        key: ValueKey('$k ${chosen[k]} ${options.length}'),
        initialValue: options.any((o) => o.$1 == chosen[k]) ? chosen[k] : null,
        isExpanded: true,
        dropdownColor: menu,
        decoration: deco(label),
        hint: Text(label, style: style(13, color: mut)),
        items: [for (final o in options) DropdownMenuItem(value: o.$1, child: Text(o.$2, style: style(13)))],
        onChanged: (v) => setState(() => chosen[k] = v ?? ''),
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

  Widget timeline(int stage) => col([
        for (var i = 0; i < steps.length; i++)
          Row(children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(color: i <= stage ? color : Colors.transparent, shape: BoxShape.circle, border: Border.all(color: i <= stage ? color : line, width: 2)),
              child: i <= stage ? Icon(Icons.check, size: 11, color: on) : null,
            ),
            const SizedBox(width: 10),
            text(steps[i], size: 12.5, weight: i <= stage ? FontWeight.w700 : FontWeight.w500),
          ]),
      ], gap: 8);

  // ---- screens ----

  Widget banner() {
    final layout = _str(kind['layout']);
    Widget cta(Color bg, Color fg) => Material(
          color: bg,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => go('book'),
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9), child: text('${kind['action']}  →', size: 12.5, weight: FontWeight.w800, color: fg)),
          ),
        );
    Widget title(Color fg, [TextAlign? align]) => text(_str(kind['head']), size: 22, weight: FontWeight.w800, color: fg, title: true, align: align);
    if (layout == 'split') {
      return ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: ColoredBox(
          color: color,
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(flex: 6, child: Padding(padding: const EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [title(on), const SizedBox(height: 12), cta(Colors.white, Colors.black87)]))),
              Expanded(flex: 4, child: Image.network(AppData.instance.absolute(photo(0)), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox())),
            ]),
          ),
        ),
      );
    }
    if (layout == 'arch') {
      return Container(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
        decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(28), border: kind['glass'] == true ? Border.all(color: line) : null),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          title(ink, TextAlign.center),
          const SizedBox(height: 12),
          cta(color, on),
          const SizedBox(height: 14),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: pic(0, height: 130, round: const BorderRadius.vertical(top: Radius.circular(110)))),
        ]),
      );
    }
    final full = layout == 'full';
    return pic(
      0,
      height: full ? 280 : 230,
      round: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [.25, 1], colors: [Color(0x00000000), Color(0xDB000000)])),
        child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [title(Colors.white), const SizedBox(height: 12), full ? cta(color, on) : cta(Colors.white, Colors.black87)]),
      ),
    );
  }

  Widget home() {
    final services = rows('service_list'), jobs = rows('job_list'), offers = rows('offer_list'), reviews = rows('review_list');
    final open = jobs.where((j) => j['state'] == 'Open').toList()..sort((a, b) => '${a['day']} ${a['slot']}'.compareTo('${b['day']} ${b['slot']}'));
    final next = open.isEmpty ? null : open.first;
    final place = widget.place.isEmpty ? _str(kind['name']) : widget.place;
    final first = _str(me?['name']).isEmpty ? 'there' : _str(me?['name']).split(' ').first;
    final top = Row(children: [
      circle(role == 'user' ? icon(_str(kind['icon'])) : text(initials(me?['name']), size: 13, weight: FontWeight.w800, color: tone)),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(place, size: 15, weight: FontWeight.w800, title: true), muted(role == 'user' ? 'Hello, $first' : role == 'admin' ? 'Owner' : worker)])),
      IconButton(onPressed: () => go('profile'), icon: Icon(Icons.person_outline, color: ink)),
    ]);
    Widget? now;
    if (next != null) {
      final stage = _n(next['stage']).toInt().clamp(0, steps.length - 1);
      now = Material(
        color: color,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => go('bookings'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: col([
              text('${role == 'user' ? 'Your booking' : 'Next job'} · ${_svNice(next['day'])}, ${next['slot']}', size: 11.5, color: on),
              text(_str(next['title']), size: 18, weight: FontWeight.w800, color: on, title: true),
              text(role == 'user' ? steps[stage] : '${next['name']} · ${next['address']}', size: 12, color: on),
            ], gap: 3),
          ),
        ),
      );
    }

    if (role != 'user') {
      final today = _svDay(DateTime.now());
      final value = jobs.where((j) => j['state'] != 'Cancelled' && j['day'] == today).fold<double>(0, (a, j) => a + _n(j['total']));
      Widget stat(String v, String l) => card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(v, size: 18, weight: FontWeight.w800), muted(l)]));
      return col([
        top,
        now ?? empty('check', 'No open jobs'),
        grid([stat('${open.length}', 'Open'), stat('${jobs.where((j) => j['state'] == 'Done').length}', 'Done'), role == 'admin' ? stat(_svMoney(value), "Today's value") : stat('${jobs.length}', 'All jobs')], 3),
        head('Manage'),
        grid(
            role == 'admin'
                ? [tile('bookings', 'cal', 'Bookings'), tile('services', 'tag', 'Services'), tile('reports', 'star', 'Reports'), tile('offers', 'spark', 'Offers'), tile('reviews', 'star', 'Reviews'), tile('about', 'pin', 'Contact'), tile('book', 'phone', 'Add booking'), tile('profile', 'user', 'Profile')]
                : [tile('bookings', 'cal', 'My jobs'), tile('services', 'tag', 'Services'), tile('about', 'pin', 'Contact'), tile('profile', 'user', 'Profile')],
            4),
      ]);
    }

    final cheapest = services.isEmpty ? 0 : services.map((s) => _n(s['price'])).reduce((a, b) => a < b ? a : b);
    final stars = reviews.isEmpty ? 'New' : (reviews.fold<double>(0, (a, r) => a + _n(r['stars'])) / reviews.length).toStringAsFixed(1);
    void pick(_SvRow s) {
      _svPicked = _str(s['id']);
      go('book');
    }

    if (_svHomes.contains(widget.design)) {
      return glassHome(widget.design, place, first, next, services, offers.isEmpty ? null : offers.first, stars, reviews.length, pick);
    }

    Widget figure(String v, String l) => Column(mainAxisSize: MainAxisSize.min, children: [text(v, size: 15.5, weight: FontWeight.w800), muted(l)]);
    return col([
      top,
      if (now != null) now,
      banner(),
      card(Row(children: [Expanded(child: figure(stars, reviews.isEmpty ? 'No reviews yet' : '${reviews.length} reviews')), Expanded(child: figure('${services.length}', 'Services')), Expanded(child: figure(_svMoney(cheapest), 'Starts at'))])),
      head('What do you need?'),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: i >= services.length
                ? const SizedBox()
                : GestureDetector(
                    onTap: () => pick(services[i]),
                    child: Column(children: [
                      Container(height: 56, alignment: Alignment.center, decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(18)), child: icon(_str(services[i]['icon']), size: 23)),
                      const SizedBox(height: 6),
                      text(_str(services[i]['name']), size: 10.5, weight: FontWeight.w700, align: TextAlign.center),
                    ]),
                  ),
          ),
        ],
      ]),
      if (services.isNotEmpty) head('Popular'),
      if (services.isNotEmpty)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = 0; i < services.length && i < 6; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: SizedBox(
                    width: 160,
                    child: card(
                      Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                        pic(i + 1, height: 96),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(11, 9, 11, 11),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            text(_str(services[i]['name']), size: 12.5, weight: FontWeight.w800),
                            muted(_str(services[i]['about'])),
                            const SizedBox(height: 7),
                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [text(_svMoney(services[i]['price']), size: 14, weight: FontWeight.w800), tag('Book')]),
                          ]),
                        ),
                      ]),
                      onTap: () => pick(services[i]),
                      pad: EdgeInsets.zero,
                    ),
                  ),
                ),
            ]),
          ),
        ),
      if (offers.isNotEmpty)
        Material(
          color: color,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => go('offers'),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(_str(offers.first['title']), size: 15, weight: FontWeight.w800, color: on), text('${_n(offers.first['percent']).round()}% off your booking', size: 12, color: on)])),
                Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(border: Border.all(color: on), borderRadius: BorderRadius.circular(9)), child: text(_str(offers.first['code']), size: 12, weight: FontWeight.w800, color: on)),
              ]),
            ),
          ),
        ),
      grid([
        for (final (name, label) in const [('tag', 'Price before you book'), ('check', 'Pay after the work'), ('clock', 'Follow it live'), ('phone', 'Easy to rebook')])
          card(Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [icon(name), const SizedBox(height: 6), text(label, size: 11.5, weight: FontWeight.w700)])),
      ], 2),
      grid([tile('services', 'tag', 'Services'), tile('offers', 'spark', 'Offers'), tile('reviews', 'star', 'Reviews'), tile('about', 'pin', 'Contact')], 4),
    ]);
  }

  Widget book() {
    final services = rows('service_list');
    final picked = services.where((s) => _str(s['id']) == service).firstOrNull;
    final code = box('code').toUpperCase();
    final offer = rows('offer_list').where((o) => _str(o['code']) == code && code.isNotEmpty).firstOrNull;
    final price = _n(picked?['price']);
    final off = picked != null && offer != null ? (price * _n(offer['percent']) / 100).round() : 0;
    final fee = picked != null && price < 499 ? 49 : 0;
    final filledIn = box('name').isNotEmpty && box('phone').isNotEmpty && box('address').isNotEmpty;
    final ok = picked != null && slot.isNotEmpty && filledIn;

    if (result != null) {
      return col([
        empty('check', 'Booked for ${_svNice(day)} at $slot. Pay ${_svMoney(result!['total'])} after the work.'),
        button('Follow my booking', () => go('bookings')),
      ]);
    }
    final first = _svFirstDay();
    final today = _svDay(DateTime.now());
    Widget bill(String a, String b, {bool total = false}) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(child: text(a, size: total ? 16 : 13, weight: total ? FontWeight.w800 : FontWeight.w500)),
          text(b, size: total ? 16 : 13, weight: total ? FontWeight.w800 : FontWeight.w500),
        ]);
    return col([
      if (!ready && services.isEmpty) empty('clock', 'Loading'),
      for (var i = 0; i < services.length; i++)
        card(
          Row(children: [
            pic(i, width: 56, height: 56, round: BorderRadius.circular(13)),
            const SizedBox(width: 11),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(_str(services[i]['name']), weight: FontWeight.w800), muted(_str(services[i]['about'])), text(_svMoney(services[i]['price']), size: 13, weight: FontWeight.w800)])),
            Icon(_str(services[i]['id']) == service ? Icons.radio_button_checked : Icons.radio_button_off, color: _str(services[i]['id']) == service ? color : line),
          ]),
          onTap: () => setState(() => service = _str(services[i]['id'])),
          pad: const EdgeInsets.all(9),
          edge: _str(services[i]['id']) == service ? color : null,
        ),
      head('Pick a day'),
      Row(children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(width: 7),
          Expanded(
            child: Builder(builder: (_) {
              final d = first.add(Duration(days: i));
              final v = _svDay(d);
              return button('${_svWeek[d.weekday - 1]}\n${d.day}', () => setState(() {
                    day = v;
                    slot = '';
                  }), ghost: day != v, height: 50);
            }),
          ),
        ],
      ]),
      head('Pick a time'),
      grid([
        for (final t in _svSlots)
          Opacity(
            opacity: day == today && t.compareTo(_svClock()) <= 0 ? .35 : 1,
            child: button(t, day == today && t.compareTo(_svClock()) <= 0 ? null : () => setState(() => slot = t), ghost: slot != t, height: 40),
          ),
      ], 3),
      head('Your details'),
      field('name', 'Your name'),
      field('phone', 'Mobile number', number: true),
      field('address', 'House, street, area'),
      field('code', 'Coupon code (optional)'),
      if (picked != null)
        card(col([
          bill(_str(picked['name']), _svMoney(price)),
          bill('Visit charge', fee > 0 ? _svMoney(fee) : 'Free'),
          if (off > 0) bill('Coupon $code', '-${_svMoney(off)}'),
          Divider(color: line, height: 8),
          bill('Total', _svMoney(price + fee - off), total: true),
        ], gap: 5)),
      Opacity(
        opacity: ok ? 1 : .5,
        child: button(
            picked == null
                ? 'Choose a service'
                : slot.isEmpty
                    ? 'Pick a time'
                    : !filledIn
                        ? 'Fill your details'
                        : 'Confirm booking',
            !ok
                ? null
                : () => act(() async {
                      final res = await call('book', {'service': service, 'day': day, 'slot': slot, 'name': box('name'), 'phone': box('phone'), 'address': box('address'), 'code': box('code')});
                      _svPicked = '';
                      if (mounted) setState(() => result = res);
                      return _str(res['message']);
                    }),
            height: 50),
      ),
    ]);
  }

  Widget jobCard(_SvRow j) {
    final id = _str(j['id']);
    final open = j['state'] == 'Open';
    final stage = _n(j['stage']).toInt().clamp(0, steps.length - 1);
    final workers = rows('member_list').where((m) => m['role'] == 'technician').toList();
    return card(col([
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(_str(j['title']), size: 15, weight: FontWeight.w800, title: true), if (role != 'user') muted('${j['name']} · ${j['phone']}'), muted(_str(j['address']))])),
        const SizedBox(width: 8),
        tag('${_svNice(j['day'])}, ${j['slot']}'),
      ]),
      if (open) timeline(stage),
      Divider(color: line, height: 4),
      Row(children: [
        Expanded(child: muted('${_str(j['who']).isEmpty ? 'Not assigned yet' : '$worker: ${j['who']}'}${_str(j['pay']).isEmpty ? '' : ' · ${j['pay']}'}')),
        text(_svMoney(j['total']), size: 15, weight: FontWeight.w800),
      ]),
      if (role == 'admin' && open && workers.isNotEmpty)
        DropdownButtonFormField<String>(
          key: ValueKey('give $id ${j['worker']} ${workers.length}'),
          initialValue: workers.any((m) => m['uid'] == j['worker']) ? _str(j['worker']) : null,
          isExpanded: true,
          dropdownColor: menu,
          decoration: deco('Give to ${worker.toLowerCase()}'),
          hint: Text('Give to ${worker.toLowerCase()}', style: style(13, color: mut)),
          items: [for (final m in workers) DropdownMenuItem(value: _str(m['uid']), child: Text(_str(m['name']), style: style(13)))],
          onChanged: (v) {
            if (v != null) send('job_assign', {'id': id, 'worker': v});
          },
        ),
      if (role == 'admin' && open && workers.isEmpty) muted('Make someone a technician in the Control Panel to give them this job.'),
      if (role != 'user' && open && askId == id) ...[
        field('amount', 'Final amount (now ${_svMoney(j['total'])})', number: true),
        dropdown('pay', 'Paid by', const [('Cash', 'Cash'), ('UPI', 'UPI'), ('Card', 'Card')]),
        button('Finish job', () => send('job_next', {'id': id, 'amount': box('amount'), 'pay': chosen['pay'] ?? ''})),
      ],
      if (role != 'user' && open && askId != id && stage < steps.length - 1)
        button('Mark as ${steps[stage + 1].toLowerCase()}', () {
          if (stage >= 2) {
            setState(() {
              askId = id;
              boxes['amount']?.clear();
              chosen.remove('pay');
            });
          } else {
            send('job_next', {'id': id, 'amount': '', 'pay': ''});
          }
        }),
      if (role != 'technician' && open && stage == 0)
        button('Cancel booking', () {
          if (confirm('cancel $id')) send('job_cancel', {'id': id});
        }, ghost: true),
      if (role == 'user' && j['state'] == 'Done' && askId == id) ...[
        dropdown('stars', 'Stars', const [('5', '5 stars'), ('4', '4 stars'), ('3', '3 stars'), ('2', '2 stars'), ('1', '1 star')]),
        field('words', 'Your words'),
        button('Send review', () => send('review_add', {'job': id, 'stars': int.tryParse(chosen['stars'] ?? '') ?? 5, 'text': box('words')})),
      ],
      if (role == 'user' && j['state'] == 'Done' && askId != id)
        button('Rate this visit', () => setState(() {
              askId = id;
              boxes['words']?.clear();
              chosen['stars'] = '5';
            }), ghost: true),
    ], gap: 9));
  }

  Widget bookings() {
    final list = rows('job_list').where((j) => j['state'] == tab).toList()..sort((a, b) => '${a['day']} ${a['slot']}'.compareTo('${b['day']} ${b['slot']}'));
    return col([
      Row(children: [
        for (final (i, t) in const ['Open', 'Done', 'Cancelled'].indexed) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: button(t, () => setState(() => tab = t), ghost: tab != t, height: 38))],
      ]),
      if (!ready) empty('clock', 'Loading'),
      if (ready && list.isEmpty) empty('cal', role == 'technician' ? 'No jobs given to you here' : 'Nothing here yet'),
      if (ready && list.isEmpty && role == 'user') button(_str(kind['action']), () => go('book')),
      for (final j in list) jobCard(j),
    ]);
  }

  // The plain lists an owner manages.
  Widget manage() {
    final (name, emptyText, iconName, fields) = switch (view) {
      'services' => ('service', 'No services yet', 'tag', const [('name', 'Service'), ('about', 'Time or unit'), ('price', 'Price')]),
      'offers' => ('offer', 'No offers now', 'spark', const [('title', 'Title'), ('code', 'Code, in capital letters'), ('percent', 'Discount %')]),
      'about' => ('info', 'The owner adds the address and timings here', 'pin', const [('title', 'Business name'), ('address', 'Address'), ('phone', 'Phone'), ('timing', 'Open timings'), ('url', 'Google Maps link')]),
      _ => ('review', 'No reviews yet', 'star', const <(String, String)>[]),
    };
    final list = rows('${name}_list');
    final admin = role == 'admin';
    (String, String) words(_SvRow r) => switch (view) {
          'services' => ('${r['name']} · ${_svMoney(r['price'])}', _str(r['about'])),
          'offers' => ('${r['title']} · ${_n(r['percent']).round()}% off', 'Use code ${r['code']}'),
          'about' => (_str(r['title']), [r['address'], r['timing'], r['phone']].map(_str).where((v) => v.isNotEmpty).join('\n')),
          _ => ('${r['name']} · ${'★' * _n(r['stars']).toInt().clamp(0, 5)}', [r['title'], r['text']].map(_str).where((v) => v.isNotEmpty).join('\n')),
        };
    void openForm(_SvRow row) => setState(() {
          form = row;
          for (final (k, _) in fields) {
            boxes.putIfAbsent(k, TextEditingController.new).text = _str(row[k]);
          }
        });

    return col([
      if (admin && fields.isNotEmpty && form != null)
        card(col([
          for (final (k, label) in fields) field(k, label, number: k == 'price' || k == 'percent'),
          button('Save', () => act(() async {
                final id = _str(form!['id']);
                final body = <String, dynamic>{for (final (k, _) in fields) k: box(k)};
                await call('${name}_${id.isEmpty ? 'add' : 'edit'}', body, method: id.isEmpty ? 'POST' : 'PUT', id: id.isEmpty ? null : id);
                form = null;
                return 'Saved';
              })),
          button('Close', () => setState(() => form = null), ghost: true),
        ], gap: 8)),
      if (admin && fields.isNotEmpty && form == null && !(view == 'about' && list.isNotEmpty)) button('+ Add new', () => openForm({})),
      if (!ready) empty('clock', 'Loading'),
      if (ready && list.isEmpty) empty(iconName, emptyText),
      for (final r in list)
        card(col([
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            circle(icon(_str(r['icon']).isEmpty ? iconName : _str(r['icon']))),
            const SizedBox(width: 11),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(words(r).$1, weight: FontWeight.w800), muted(words(r).$2)])),
          ]),
          if (_str(r['url']).isNotEmpty) button('Directions', () => widget.env.onAction({'type': 'url', 'url': _str(r['url'])})),
          if (admin)
            Row(children: [
              if (fields.isNotEmpty) ...[button('Edit', () => openForm(r), ghost: true, height: 38), const SizedBox(width: 8)],
              button('Delete', () {
                if (confirm('$name${r['id']}')) {
                  act(() async {
                    await call('${name}_remove', {}, method: 'DELETE', id: _str(r['id']));
                    return 'Deleted';
                  });
                }
              }, ghost: true, tint: _svRed, height: 38),
            ]),
        ], gap: 9)),
    ]);
  }

  Widget reports() {
    final done = rows('job_list').where((j) => j['state'] == 'Done').toList();
    double sum(Iterable<_SvRow> list) => list.fold(0, (a, j) => a + _n(j['total']));
    final month = done.where((j) => _str(j['day']).startsWith(_svDay(DateTime.now()).substring(0, 7))).toList();
    final week = [for (var i = 6; i >= 0; i--) DateTime.now().subtract(Duration(days: i))];
    final values = [for (final d in week) sum(done.where((j) => j['day'] == _svDay(d)))];
    final max = values.fold<double>(1, (a, v) => v > a ? v : a);
    final sales = <String, double>{};
    for (final j in done) {
      sales[_str(j['title'])] = (sales[_str(j['title'])] ?? 0) + _n(j['total']);
    }
    final best = sales.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return col([
      card(
          col([
            muted('This month'),
            text(_svMoney(sum(month)), size: 29, weight: FontWeight.w800, title: true),
            muted('${month.length} jobs finished'),
            SizedBox(
              height: 112,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (var i = 0; i < 7; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [Container(height: 5 + values[i] / max * 82, decoration: BoxDecoration(color: i == 6 ? color : soft, borderRadius: BorderRadius.circular(7))), muted(_svWeek[week[i].weekday - 1][0])])),
                ],
              ]),
            ),
          ], gap: 4),
          pad: const EdgeInsets.all(16)),
      head('Top services'),
      if (ready && best.isEmpty) empty('star', 'Sales show here once jobs are finished'),
      for (final e in best.take(5)) card(Row(children: [Expanded(child: text(e.key)), text(_svMoney(e.value), weight: FontWeight.w800)])),
    ]);
  }

  Widget profile() {
    final links = role == 'admin'
        ? const [('reports', 'Reports'), ('services', 'Services and prices'), ('offers', 'Offers'), ('about', 'Business details')]
        : [('bookings', role == 'technician' ? 'My jobs' : 'My bookings'), ('offers', 'Offers'), ('about', 'Contact us')];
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
      button('Save', () => act(() async => _str((await call('me_save', {'name': box('name'), 'phone': box('phone'), 'address': box('address')}))['message']))),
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
      }, ghost: true, tint: _svRed),
    ]);
  }

  @override
  Widget build(BuildContext context) => switch (view) {
        'home' => home(),
        'book' => book(),
        'bookings' => bookings(),
        'reports' => reports(),
        'profile' => profile(),
        _ => manage(),
      };
}
