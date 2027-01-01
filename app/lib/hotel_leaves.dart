// The hotel app components, driven by shared/hotelViews.js. Mirrors web/src/HotelLeaves.jsx.
// The pieces and the list screens come from the clinic components (clinic_leaves.dart).
part of 'leaves.dart';

const _htFlows = {'member_list', 'booking_list', 'ask_list', 'room_board', 'task_list', 'charge_list'};
final _htLooks = {
  for (final k in _kindsOf('hotel')) k.id: (accent: k.c('accent'), base: k.c('color'), bg: k.c('surface'), soft: k.c('soft'), ink: k.c('ink'), mut: k.c('mut'), line: k.c('line'), brass: k.c('accent')),
  'lake': (accent: Color(0xFF0E5A63), base: Color(0xFF0E5A63), bg: Color(0xFFFFFFFF), soft: Color(0xFFEEF3F2), ink: Color(0xFF10262A), mut: Color(0xFF667A7D), line: Color(0xFFE3EAE9), brass: Color(0xFFA8834A)),
  'dusk': (accent: Color(0xFFD9AE66), base: Color(0xFF9A7434), bg: Color(0xFF101A2B), soft: Color(0xFF1A2740), ink: Color(0xFFF1EDE4), mut: Color(0xFF94A0B4), line: Color(0xFF243352), brass: Color(0xFFD9AE66)),
  'stone': (accent: Color(0xFF9C3D4E), base: Color(0xFF9C3D4E), bg: Color(0xFFFFFAF9), soft: Color(0xFFF7EAE8), ink: Color(0xFF2E191D), mut: Color(0xFF86696D), line: Color(0xFFEFDEDC), brass: Color(0xFFB07A52)),
};
const _htRoles = {'user': 'Guest', 'desk': 'Front desk', 'housekeeping': 'Housekeeping', 'admin': 'Owner'};
const _htTones = {'Requested': _hxAmber, 'Confirmed': Color(0xFF1F6FD0), 'Checked in': _hxGreen, 'Checked out': Color(0xFF7D868C), 'Cancelled': _hxRed, 'New': _hxAmber, 'Done': _hxGreen, 'To do': _hxAmber};
const _htServices = [('Clean my room', 'At a time you choose', 'check'), ('Towels and toiletries', 'Free', 'drop'), ('Extra bed or pillow', 'Ask for the charge', 'bed'), ('Laundry', 'Back the same day', 'box'), ('Cab or airport drop', 'Fare told first', 'walk'), ('Wake up call', 'Tell us the time', 'bell'), ('Late check out', 'If the room is free', 'key')];
const _htLinks = {
  'user': ['trips', 'offers', 'reviews', 'about'],
  'desk': ['board', 'walkin', 'requests', 'trips'],
  'housekeeping': ['tasks', 'board', 'about'],
  'admin': ['reports', 'kinds', 'numbers', 'staff', 'expenses', 'about'],
};

final Map<String, dynamic> _htData = jsonDecode(_htConfig) as Map<String, dynamic>;
_HxRow? _htViewOf(String id) => (_htData['views'] as Map)[id] as _HxRow?;

/// The stay being planned and the booking being looked at.
DateTime? _htIn, _htOut;
int _htAdults = 2;
String _htKind = '', _htBooking = '';

DateTime _htToday() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

DateTime _htNext(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);

void _htTrip() {
  if (_htIn == null || _htIn!.isBefore(_htToday())) {
    _htIn = _htToday();
    _htOut = _htNext(_htIn!, 1);
  }
}

Widget? _hotelLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  if (type != 'hthome' && type != 'htview') return null;
  final view = type == 'hthome' ? 'home' : _s(p, 'view', 'rooms');
  final look = _s(p, 'look', 'lake');
  final base = _htLooks[look] ?? _htLooks['lake']!;
  // The accent of the design, until the owner picks another colour.
  final color = _c(p, 'color') ?? (primary.toARGB32() == base.base.toARGB32() ? base.accent : primary);
  return _Hotel(key: ValueKey('ht $view'), view: view, look: look, env: env, color: color, place: _s(p, 'place', 'Aravali House'));
}

class _Hotel extends _Clinic {
  const _Hotel({super.key, required super.view, required super.look, required super.env, required super.color, required this.place});
  final String place;
  @override
  State<_Clinic> createState() => _HotelState();
}

class _HotelState extends _ClinicState {
  bool filled = false;
  final Set<String> picked = {};
  final Map<String, int> qty = {};
  String get place => (widget as _Hotel).place;
  ({Color accent, Color base, Color bg, Color soft, Color ink, Color mut, Color line, Color brass}) get tone => _htLooks[widget.look] ?? _htLooks['lake']!;
  @override
  ({List<Color> hero, Color soft, Color card, Color ink, Color mut, Color line}) get skin => (hero: [const Color(0xFF0A2328), tone.base], soft: tone.soft, card: tone.bg, ink: tone.ink, mut: tone.mut, line: tone.line);
  @override
  Color get onAccent => widget.look == 'dusk' && color.toARGB32() == tone.accent.toARGB32() ? const Color(0xFF1B1406) : (color.toARGB32() == tone.accent.toARGB32() ? _kindOf('hotel', widget.look)?.c('on') : null) ?? Colors.white;
  @override
  _HxRow get config => _htViewOf(view) ?? const {};
  @override
  List<Widget> get listHead => [top('${config['title'] ?? ''}')];

  String get checkin => _hxDay(_htIn!);
  String get checkout => _hxDay(_htOut!);
  int get nights => (_htOut!.difference(_htIn!).inHours / 24).round();
  bool get deskRole => role == 'desk' || role == 'admin';

  _HxRow? get billBooking {
    final all = rows('booking_list');
    return all.where((b) => b['id'] == _htBooking).firstOrNull ?? current(mineOf(all)) ?? mineOf(all).firstOrNull;
  }

  List<_HxRow> mineOf(List<_HxRow> all) => all.where((b) => b['guest'] == me?['uid']).toList();
  _HxRow? current(List<_HxRow> list) => list.where((b) => b['status'] == 'Checked in').firstOrNull ?? list.where((b) => b['status'] == 'Confirmed' || b['status'] == 'Requested').firstOrNull;

  @override
  List<String> get needs {
    _htTrip();
    return switch (view) {
      'home' => ['info_list', 'kind_list', 'offer_list', 'review_list', 'booking_list', if (role != 'user') 'room_board', if (role == 'housekeeping') 'task_list'],
      'rooms' || 'room' => ['kind_list', 'special_list', 'free'],
      'book' => ['kind_list', 'special_list', 'extra_list', 'offer_list'],
      'stay' => ['booking_list', 'kind_list', 'ask_list'],
      'dining' => ['dish_list'],
      'service' || 'requests' => ['ask_list'],
      'bill' => ['booking_list', 'charge_list'],
      'manage' => ['booking_list', if (deskRole) 'room_board'],
      'walkin' => ['room_board', 'booking_list', 'kind_list'],
      'board' => ['room_board', 'booking_list'],
      'tasks' => ['task_list'],
      'reports' => ['booking_list', 'expense_list', 'room_board'],
      'profile' => [],
      _ => config.isEmpty ? [] : [_str(config['api'])],
    };
  }

  @override
  Future<List<_HxRow>> fetch(String name) async {
    if (name == 'free') {
      final res = await AppData.instance.api('free', method: 'POST', body: {'checkin': checkin, 'checkout': checkout}, quiet: true);
      return [(res as Map).cast<String, dynamic>()];
    }
    if (!_htFlows.contains(name)) return (await AppData.instance.page(name, {'limit': '200'})).items;
    var body = <String, dynamic>{};
    if (name == 'charge_list') {
      // The booking has to be known before its charges can be asked for.
      data['booking_list'] = await fetch('booking_list');
      final b = billBooking;
      if (b == null) return [];
      body = {'booking': b['id']};
    }
    final res = await AppData.instance.api(name, method: 'POST', body: body, quiet: true);
    return [for (final r in (res as Map)['items'] as List? ?? const []) (r as Map).cast<String, dynamic>()];
  }

  @override
  void press(_HxRow a, _HxRow row) {
    if (a['goto'] != null) {
      _htBooking = _str(row['id']);
      go('${a['goto']}');
    } else {
      super.press(a, row);
    }
  }

  // ---- pieces ----

  Widget title(String v, {double size = 18, Color? ink, TextAlign? align}) => Text(v, textAlign: align, style: TextStyle(fontFamily: 'serif', fontSize: size, color: ink ?? skin.ink, height: 1.25));

  @override
  Widget card(Widget child, {VoidCallback? onTap, EdgeInsets pad = const EdgeInsets.all(14), Color? edge}) => Material(
        color: skin.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: edge ?? skin.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: pad, child: child)),
      );

  @override
  Widget button(String label, VoidCallback? onTap, {bool ghost = false, Color? ink, double height = 46}) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(13));
    final child = Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13));
    final size = Size(0, height);
    const pad = EdgeInsets.symmetric(horizontal: 14);
    return ghost
        ? OutlinedButton(onPressed: busy ? null : onTap, style: OutlinedButton.styleFrom(foregroundColor: ink ?? skin.ink, side: BorderSide(color: skin.line), shape: shape, minimumSize: size, padding: pad), child: child)
        : FilledButton(onPressed: busy ? null : onTap, style: FilledButton.styleFrom(backgroundColor: ink ?? color, foregroundColor: onAccent, shape: shape, minimumSize: size, padding: pad, elevation: 0), child: child);
  }

  Widget top(String label, {String to = 'home', Widget? end}) => Row(children: [
        SizedBox(width: 40, height: 40, child: IconButton(onPressed: () => go(to), icon: Icon(Icons.chevron_left, color: skin.ink), style: IconButton.styleFrom(side: BorderSide(color: skin.line)), padding: EdgeInsets.zero)),
        const SizedBox(width: 12),
        Expanded(child: title(label, size: 20)),
        if (end != null) end,
      ]);

  Widget heading(String label, [String more = '', String to = '']) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(children: [
          Expanded(child: title(label)),
          if (more.isNotEmpty) InkWell(onTap: () => go(to), child: text(more, size: 12, weight: FontWeight.w800, ink: color)),
        ]),
      );

  Widget photo(Object? url, {double? width, double height = 180, double radius = 20}) {
    final fallback = Container(width: width ?? double.infinity, height: height, color: skin.soft, alignment: Alignment.center, child: Icon(Icons.bed_outlined, color: skin.mut));
    final src = _str(url);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: src.isEmpty ? fallback : Image.network(src, width: width ?? double.infinity, height: height, fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback),
    );
  }

  /// A photo in the shape of a haveli window.
  Widget arch(Object? url, double height, {Widget? over}) => LayoutBuilder(builder: (context, box) {
        final r = BorderRadius.vertical(top: Radius.circular(box.maxWidth / 2), bottom: const Radius.circular(18));
        return Container(
          decoration: BoxDecoration(borderRadius: r, border: Border.all(color: tone.brass)),
          padding: const EdgeInsets.all(5),
          child: ClipRRect(
            borderRadius: r,
            child: SizedBox(height: height, child: Stack(fit: StackFit.expand, children: [photo(url, height: height, radius: 0), if (over != null) over])),
          ),
        );
      });

  Widget entry(Widget lead, String label, String below, {Widget? end, VoidCallback? onTap}) => InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: skin.line))),
          child: Row(children: [
            lead,
            const SizedBox(width: 13),
            Expanded(child: col([text(label, weight: FontWeight.w800), if (below.isNotEmpty) sub(below)], gap: 1)),
            if (end != null) end,
          ]),
        ),
      );

  Widget sums(List<(String, String, bool)> lines) => col([
        for (final (label, value, strong) in lines)
          Container(
            padding: EdgeInsets.only(top: strong ? 8 : 0),
            decoration: strong ? BoxDecoration(border: Border(top: BorderSide(color: skin.line))) : null,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: text(label, size: strong ? 17 : 13, weight: strong ? FontWeight.w700 : FontWeight.w500, ink: strong ? skin.ink : skin.mut)),
              const SizedBox(width: 10),
              Flexible(child: text(value, size: strong ? 17 : 13, weight: FontWeight.w800, align: TextAlign.end)),
            ]),
          ),
      ], gap: 9);

  Widget numbers(List<(String, String)> items) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: skin.line))),
        child: Row(children: [
          for (final (value, label) in items) Expanded(child: Column(children: [title(value, size: 22), sub(label)])),
        ]),
      );

  Widget typing(String k, String hint, {bool number = false}) => field(k, hint, number: number, onChanged: (_) => setState(() {}));

  Future<String> send(String name, Map<String, dynamic> body) async {
    final res = await call(name, body);
    clear();
    return _str(res['message']);
  }

  Widget sure(String key, String label, Future<String> Function() job, {bool ghost = false, Color? ink}) => button(label, () {
        if (confirm(key)) act(job);
      }, ghost: ghost, ink: ink);

  Future<void> pickDate(bool arriving) async {
    final first = arriving ? _htToday() : _htNext(_htIn!, 1);
    final chosenDay = await showDatePicker(context: context, initialDate: arriving ? _htIn! : _htOut!, firstDate: first, lastDate: _htNext(_htToday(), 365));
    if (chosenDay == null || !mounted) return;
    setState(() {
      if (arriving) {
        _htIn = chosenDay;
        if (!_htOut!.isAfter(chosenDay)) _htOut = _htNext(chosenDay, 1);
      } else {
        _htOut = chosenDay;
      }
    });
    if (view == 'rooms' || view == 'room') refresh('free');
  }

  Widget dates() => Row(children: [
        for (final (label, value, arriving) in [('Check in', checkin, true), ('Check out', checkout, false)]) ...[
          if (!arriving) const SizedBox(width: 10),
          Expanded(child: card(col([sub(label), text(_hxNice(value), size: 14, weight: FontWeight.w800)], gap: 2), onTap: () => pickDate(arriving))),
        ],
      ]);

  Widget adults() => chips([for (var n = 1; n <= 5; n++) ('$n', '$n ${n == 1 ? 'adult' : 'adults'}')], '$_htAdults', (v) => _htAdults = int.parse(v));

  num priceOf(_HxRow k) {
    final special = rows('special_list').where((x) => x['kind'] == k['title'] && _str(x['start']).compareTo(checkin) <= 0 && _str(x['finish']).compareTo(checkin) >= 0).firstOrNull;
    return _n((special ?? k)['price']);
  }

  /// Rooms of a type still free on the chosen dates; null while loading.
  int? freeOf(Object? kind) {
    final f = rows('free').firstOrNull;
    if (f == null) return null;
    int count(String k) => (f[k] as List? ?? const []).where((x) => x == kind).length;
    return math.max(0, count('rooms') - count('taken'));
  }

  String roomPhotoOf(Object? kind) => _str(rows('kind_list').where((k) => k['title'] == kind).firstOrNull?['photo']);

  // ---- screens ----

  @override
  Widget home() {
    final guest = role == 'user';
    final info = rows('info_list').firstOrNull;
    final kinds = rows('kind_list'), bookings = rows('booking_list'), rooms = rows('room_board');
    final offer = rows('offer_list').where((o) => o['status'] != 'Off').firstOrNull;
    final review = rows('review_list').lastOrNull;
    final today = _hxDay(DateTime.now());
    final arriving = bookings.where((b) => (b['status'] == 'Requested' || b['status'] == 'Confirmed') && _str(b['checkin']).compareTo(today) <= 0).toList();
    final leaving = bookings.where((b) => b['status'] == 'Checked in' && _str(b['checkout']).compareTo(today) <= 0).toList();
    final full = bookings.where((b) => b['status'] == 'Checked in').length;
    final sales = bookings.where((b) => b['status'] == 'Checked out' && _str(b['paidday']).startsWith(today.substring(0, 7))).fold<num>(0, (t, b) => t + _n(b['total']));
    final booked = guest ? current(mineOf(bookings)) : null;
    final tiles = ((_htData['tiles'] as Map)[role] ?? (_htData['tiles'] as Map)['user']) as List;
    final first = _str(me?['name']).split(' ').first;
    void open(_HxRow b) {
      _htBooking = _str(b['id']);
      go('manage');
    }

    final kind = guest ? _kindOf('hotel', widget.look) : null;
    return col([
      if (kind != null)
        _kindTop(kind, accent: color, name: first.isEmpty ? 'there' : first, onProfile: () => go('profile'), place: place, listTitle: 'Our rooms', onCta: () => go('rooms'), rows: [for (final r in kinds) (title: _str(r['title']), sub: '${r['guests']} ${_n(r['guests']) == 1 ? 'guest' : 'guests'}', price: _hxMoney(r['price']), photo: _str(r['photo']), onTap: () {
          _htKind = _str(r['title']);
          go('room');
        })])
      else
      Row(children: [
        Expanded(child: col([sub(guest ? (_str(info?['address']).isEmpty ? 'Welcome, $first' : _str(info?['address'])) : (_htRoles[role] ?? '')), title(place, size: 24)], gap: 0)),
        IconButton(onPressed: () => go('about'), icon: Icon(Icons.phone_outlined, size: 19, color: skin.ink), style: IconButton.styleFrom(side: BorderSide(color: skin.line))),
      ]),
      if (guest) ...[
        if (kind == null) arch(_str(info?['photo']).isNotEmpty ? info!['photo'] : (kinds.isEmpty ? '' : kinds.first['photo']), 290,
            over: Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 56, 18, 18),
                decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xD1051416)])),
                child: title('Stay with us', size: 25, ink: Colors.white, align: TextAlign.center),
              ),
            )),
        if (booked != null) entry(icon('key', 42), booked['status'] == 'Checked in' ? 'You are in room ${booked['room']}' : 'Booking ${_str(booked['status']).toLowerCase()}', '${_hxNice(booked['checkin'])} to ${_hxNice(booked['checkout'])}', end: text('›', size: 18, ink: color), onTap: () => go('stay')),
        dates(),
        button('See rooms', () => go('rooms')),
        if (kind == null) ...[
        heading('Our rooms', 'All rooms', 'rooms'),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final k in kinds)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: SizedBox(
                  width: 112,
                  child: InkWell(
                    onTap: () {
                      _htKind = _str(k['title']);
                      go('room');
                    },
                    child: col([arch(k['photo'], 126), text(_str(k['title']), size: 11.5, weight: FontWeight.w800), sub(_hxMoney(k['price']))], gap: 4),
                  ),
                ),
              ),
          ]),
        ),
        ],
      ],
      if (deskRole) numbers(role == 'admin' ? [(_hxMoney(sales), 'This month'), ('$full/${rooms.length}', 'Rooms full')] : [('${arriving.length}', 'Arriving'), ('${leaving.length}', 'Leaving'), ('$full/${rooms.length}', 'Rooms full')]),
      if (role == 'housekeeping') numbers([('${rows('task_list').length}', 'To clean'), ('${rooms.where((r) => r['status'] == 'Free').length}', 'Ready')]),
      grid([
        for (final id in tiles)
          () {
            final v = (_htViewOf('$id') ?? (_htData['screens'] as Map)['$id']) as Map?;
            return Material(
              color: skin.soft,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () => go('$id'),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(_hxIcons[_str(v?['icon'])] ?? Icons.description_outlined, size: 21, color: color),
                  const SizedBox(height: 6),
                  Text(_str(v?['title']), maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: skin.ink, height: 1.2)),
                ]),
              ),
            );
          }(),
      ], 4, gap: 8, height: 78),
      if (deskRole && arriving.isNotEmpty) heading('Arriving'),
      if (deskRole)
        for (final b in arriving) entry(icon('user', 42), _str(b['name']), '${b['kind']}, ${b['nights']} ${_n(b['nights']) == 1 ? 'night' : 'nights'}', end: badge(_str(b['status']), _htTones[b['status']] ?? color), onTap: () => open(b)),
      if (deskRole && leaving.isNotEmpty) heading('Leaving'),
      if (deskRole)
        for (final b in leaving) entry(icon('out', 42), _str(b['name']), 'Room ${b['room']}, to pay ${_hxMoney(math.max(0, _n(b['total']) - _n(b['paid'])))}', end: text('›', size: 18, ink: color), onTap: () => open(b)),
      if (guest && offer != null) entry(icon('gift', 42), '${offer['percent']}% off with ${offer['code']}', '${offer['title']}, ${offer['nights']} nights or more', onTap: () => go('offers')),
      if (guest && review != null) ...[heading('Guests say', 'All reviews', 'reviews'), title('“${review['text']}”', size: 16), sub(_str(review['name']))],
    ]);
  }

  Widget roomsScreen() {
    final kinds = rows('kind_list').where((k) => _n(k['guests']) >= _htAdults).toList();
    return col([
      top('Choose a room'),
      dates(),
      adults(),
      sub('$nights ${nights == 1 ? 'night' : 'nights'}. Taxes are added when you reserve.'),
      if (ready && kinds.isEmpty) empty('bed', 'The owner has not added rooms yet'),
      for (final k in kinds)
        InkWell(
          onTap: () {
            _htKind = _str(k['title']);
            go('room');
          },
          child: col([
            photo(k['photo'], height: 185),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: col([title(_str(k['title']), size: 17), sub([_str(k['bed']), _str(k['size'])].where((x) => x.isNotEmpty).join(', '))], gap: 1)),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [text(_hxMoney(priceOf(k)), size: 16, weight: FontWeight.w800), sub('a night')]),
            ]),
            if (freeOf(k['title']) != null && freeOf(k['title'])! < 3) text(freeOf(k['title']) == 0 ? 'Full on your dates' : 'Only ${freeOf(k['title'])} left for your dates', size: 11.5, weight: FontWeight.w800, ink: const Color(0xFFC0521D)),
          ], gap: 8),
        ),
    ]);
  }

  _HxRow? get chosenKind => rows('kind_list').where((k) => k['title'] == _htKind).firstOrNull ?? rows('kind_list').firstOrNull;

  Widget room() {
    final k = chosenKind;
    if (k == null) return col([top('Room', to: 'rooms'), empty('bed', 'Choose a room first')]);
    final full = freeOf(k['title']) == 0;
    return col([
      top(_str(k['title']), to: 'rooms'),
      photo(k['photo'], height: 235),
      sub([_str(k['bed']), _str(k['size']), 'Up to ${k['guests']} guests'].where((x) => x.isNotEmpty).join(', ')),
      text(_str(k['about'])),
      if (_str(k['photo2']).isNotEmpty) photo(k['photo2'], height: 135, radius: 16),
      dates(),
      sums([('${_hxMoney(priceOf(k))} x $nights', _hxMoney(priceOf(k) * nights), true)]),
      button(full ? 'Full on these dates' : 'Reserve', full ? null : () {
        _htKind = _str(k['title']);
        go('book');
      }),
    ]);
  }

  Widget book() {
    final k = chosenKind;
    if (k == null) return col([top('Reserve', to: 'rooms'), empty('bed', 'Choose a room first')]);
    if (!filled && me != null) {
      boxes.putIfAbsent('phone', TextEditingController.new).text = _str(me?['phone']);
      filled = true;
    }
    final amount = priceOf(k) * nights;
    final extras = rows('extra_list');
    final extra = extras.where((x) => picked.contains(x['title'])).fold<num>(0, (t, x) => t + _n(x['price']));
    final offer = rows('offer_list').where((o) => o['status'] != 'Off' && o['code'] == box('code').toUpperCase() && nights >= _n(o['nights'])).firstOrNull;
    final off = offer == null ? 0 : (amount * _n(offer['percent']) / 100).round();
    final ok = box('phone').length >= 6;
    return col([
      top('Reserve', to: 'room'),
      entry(photo(k['photo'], width: 62, height: 62, radius: 14), _str(k['title']), '${_hxNice(checkin)} to ${_hxNice(checkout)}, $_htAdults adults'),
      typing('phone', 'Mobile number', number: true),
      field('arrival', 'Arriving around (time)'),
      field('note', 'A request'),
      if (extras.isNotEmpty) heading('Add to your stay'),
      for (final x in extras)
        entry(icon('gift', 42), _str(x['title']), _str(x['about']),
            end: Row(mainAxisSize: MainAxisSize.min, children: [
              text(_hxMoney(x['price']), size: 13, weight: FontWeight.w800),
              const SizedBox(width: 8),
              Icon(picked.contains(x['title']) ? Icons.check_box : Icons.check_box_outline_blank, color: picked.contains(x['title']) ? color : skin.mut),
            ]),
            onTap: () => setState(() => picked.contains(x['title']) ? picked.remove(x['title']) : picked.add(_str(x['title'])))),
      typing('code', 'Offer code'),
      sums([('Room, $nights ${nights == 1 ? 'night' : 'nights'}', _hxMoney(amount), false), if (extra > 0) ('Extras', _hxMoney(extra), false), if (off > 0) ('Offer', '−${_hxMoney(off)}', false), ('Before tax', _hxMoney(amount + extra - off), true)]),
      sub('You pay at the hotel by cash, UPI or card.'),
      button(
        ok ? 'Book now' : 'Write your mobile number',
        !ok
            ? null
            : () => act(() async {
                  final said = await send('book', {'kind': k['title'], 'checkin': checkin, 'checkout': checkout, 'adults': _htAdults, 'arrival': box('arrival'), 'note': box('note'), 'code': box('code'), 'phone': box('phone'), 'extras': picked.map((x) => '|$x|').join()});
                  picked.clear();
                  go('stay');
                  return said;
                }),
      ),
    ]);
  }

  Widget stay() {
    final b = current(mineOf(rows('booking_list')));
    if (b == null) return col([top('My stay'), empty('key', ready ? 'No booking yet' : 'Loading'), button('See rooms', () => go('rooms'))]);
    final staying = b['status'] == 'Checked in';
    final cover = roomPhotoOf(b['kind']);
    return col([
      top('My stay', end: badge(_str(b['status']), _htTones[b['status']] ?? color)),
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: const Color(0xFF0A2328),
          image: cover.isEmpty ? null : DecorationImage(image: NetworkImage(cover), fit: BoxFit.cover, colorFilter: const ColorFilter.mode(Color(0xB8061C20), BlendMode.srcOver)),
        ),
        child: col([
          text(_str(b['kind']), size: 12.5, ink: Colors.white70),
          title(staying ? _str(b['room']) : _hxNice(b['checkin']), size: staying ? 52 : 30, ink: Colors.white),
          text(staying ? 'Check out ${_hxNice(b['checkout'])}' : '${b['nights']} ${_n(b['nights']) == 1 ? 'night' : 'nights'}, ${_hxMoney(b['total'])}', size: 12.5, ink: Colors.white70),
        ], gap: 8),
      ),
      if (staying)
        grid([
          for (final (to, label, name) in const [('dining', 'Room service', 'food'), ('service', 'Ask for help', 'bell'), ('bill', 'My bill', 'bill')])
            card(
              Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(_hxIcons[name], color: color, size: 23), const SizedBox(height: 6), text(label, size: 11, weight: FontWeight.w700, align: TextAlign.center)]),
              onTap: () {
                _htBooking = _str(b['id']);
                go(to);
              },
              pad: const EdgeInsets.all(3),
            ),
        ], 3, gap: 9, height: 84)
      else ...[
        sums([('Check in', _hxNice(b['checkin']), false), ('Check out', _hxNice(b['checkout']), false), ('Total with tax', _hxMoney(b['total']), true)]),
        sub(b['status'] == 'Requested' ? 'The front desk will confirm your booking.' : 'Your room number shows here after check in.'),
        sure('cancel${b['id']}', 'Cancel booking', () => send('booking_status', {'id': b['id'], 'status': 'Cancelled'}), ghost: true, ink: _hxRed),
      ],
      if (staying)
        for (final a in rows('ask_list').where((a) => a['booking'] == b['id']).take(5))
          entry(icon(a['kind'] == 'Food' ? 'food' : 'bell', 42), _str(a['title']), _str(a['detail']), end: badge(_str(a['status']), _htTones[a['status']] ?? color)),
    ]);
  }

  Widget dining() => col([
        top('Room service', to: 'stay'),
        if (ready && rows('dish_list').isEmpty) empty('food', 'The kitchen menu is not added yet'),
        for (final d in rows('dish_list'))
          () {
            final id = _str(d['id']), n = qty[_str(d['id'])] ?? 1;
            final out = d['status'] == 'Sold out';
            return Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: skin.line))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                photo(d['photo'], width: 76, height: 76, radius: 14),
                const SizedBox(width: 13),
                Expanded(
                  child: col([
                    text(_str(d['title']), weight: FontWeight.w800),
                    sub(_str(d['about'])),
                    text(_hxMoney(d['price']), size: 13, weight: FontWeight.w800),
                    Row(children: [
                      if (!out) ...[
                        IconButton(onPressed: () => setState(() => qty[id] = math.max(1, n - 1)), icon: const Icon(Icons.remove, size: 16), visualDensity: VisualDensity.compact, color: skin.ink),
                        text('$n', weight: FontWeight.w800),
                        IconButton(onPressed: () => setState(() => qty[id] = math.min(20, n + 1)), icon: const Icon(Icons.add, size: 16), visualDensity: VisualDensity.compact, color: skin.ink),
                      ],
                      const Spacer(),
                      button(out ? 'Sold out' : 'Order', out ? null : () => act(() => send('order_food', {'id': id, 'qty': n})), ghost: true, ink: color, height: 34),
                    ]),
                  ], gap: 3),
                ),
              ]),
            );
          }(),
      ]);

  Widget service() {
    final waiting = rows('ask_list').where((a) => a['status'] == 'New').toList();
    return col([
      top('Ask for anything', to: 'stay'),
      field('detail', 'Add a detail, like a time'),
      for (final (label, below, name) in _htServices)
        entry(icon(name, 42), label, below, end: text('Ask', size: 12, weight: FontWeight.w800, ink: color), onTap: () => act(() => send('ask_add', {'title': label, 'detail': box('detail')}))),
      if (waiting.isNotEmpty) heading('Waiting'),
      for (final a in waiting) entry(icon('clock', 42), _str(a['title']), _str(a['detail']), end: button('Cancel', () => act(() => send('ask_status', {'id': a['id'], 'status': 'Cancelled'})), ghost: true, height: 34)),
    ]);
  }

  Widget billScreen() {
    final b = billBooking;
    final back = role == 'user' ? 'stay' : 'manage';
    if (b == null) return col([top('Bill', to: back), empty('bill', 'No bill yet')]);
    final charges = rows('charge_list');
    final extras = _str(b['extras']).replaceFirst(RegExp(r'\. $'), '');
    return col([
      top(_str(b['room']).isEmpty ? 'Bill' : 'Bill for room ${b['room']}', to: back),
      sub('${b['name']}, ${_hxNice(b['checkin'])} to ${_hxNice(b['checkout'])}'),
      sums([
        ('Room, ${b['nights']} ${_n(b['nights']) == 1 ? 'night' : 'nights'}', _hxMoney(b['amount']), false),
        if (_n(b['extra']) > 0) (extras.isEmpty ? 'Extras' : extras, _hxMoney(b['extra']), false),
        for (final c in charges) (_str(c['title']), _hxMoney(c['amount']), false),
        if (_n(b['discount']) > 0) ('Offer', '−${_hxMoney(b['discount'])}', false),
        ('GST', _hxMoney(b['tax']), false),
        ('Total', _hxMoney(b['total']), true),
        ('Paid', _hxMoney(b['paid']), false),
        ('To pay', _hxMoney(math.max(0, _n(b['total']) - _n(b['paid']))), true),
      ]),
    ]);
  }

  Widget manage() {
    final b = rows('booking_list').where((x) => x['id'] == _htBooking).firstOrNull;
    if (b == null) return col([top('Booking', to: 'trips'), empty('user', 'Choose a booking from the list')]);
    final waiting = b['status'] == 'Requested' || b['status'] == 'Confirmed';
    final inside = b['status'] == 'Checked in';
    final free = rows('room_board').where((r) => r['kind'] == b['kind'] && r['status'] == 'Free' && !rows('booking_list').any((x) => x['status'] == 'Checked in' && x['room'] == r['title'])).toList();
    final pay = chosen['pay'] ?? 'UPI';
    final room = chosen['room'] ?? '';
    Widget pays() => chips(const [('Cash', 'Cash'), ('UPI', 'UPI'), ('Card', 'Card')], pay, (v) => chosen['pay'] = v);
    return col([
      top(inside ? 'Room ${b['room']}' : 'Booking', to: 'trips', end: badge(_str(b['status']), _htTones[b['status']] ?? color)),
      entry(icon('user', 42), _str(b['name']), _str(b['phone'])),
      sums([
        ('Room type', _str(b['kind']), false),
        ('Stay', '${_hxNice(b['checkin'])} to ${_hxNice(b['checkout'])}', false),
        ('Guests', _str(b['adults']), false),
        if (_str(b['arrival']).isNotEmpty) ('Arriving', _str(b['arrival']), false),
        if (_str(b['extras']).isNotEmpty) ('Extras', _str(b['extras']), false),
        if (_str(b['note']).isNotEmpty) ('Request', _str(b['note']), false),
        ('Total', _hxMoney(b['total']), true),
        ('Paid', _hxMoney(b['paid']), false),
      ]),
      if (deskRole && b['status'] == 'Requested') button('Confirm booking', () => act(() => send('booking_status', {'id': b['id'], 'status': 'Confirmed'}))),
      if (deskRole && waiting) ...[
        heading('Check in'),
        if (free.isEmpty) sub('No clean ${b['kind']} is free right now.') else chips([for (final r in free) (_str(r['title']), _str(r['title']))], room, (v) => chosen['room'] = v),
        field('advance', 'Advance taken (₹)', number: true),
        pays(),
        button(room.isEmpty ? 'Choose a room' : 'Check in to $room', room.isEmpty ? null : () => act(() => send('check_in', {'id': b['id'], 'room': room, 'advance': box('advance'), 'pay': pay}))),
      ],
      if (deskRole && inside) ...[
        heading('Add to the bill', 'See bill', 'bill'),
        Row(children: [
          Expanded(child: typing('charge', 'Laundry, minibar')),
          const SizedBox(width: 8),
          SizedBox(width: 96, child: typing('amount', '₹', number: true)),
        ]),
        button('Add charge', box('charge').isEmpty || box('amount').isEmpty ? null : () => act(() => send('charge_add', {'booking': b['id'], 'title': box('charge'), 'amount': box('amount')})), ghost: true),
        heading('To collect ${_hxMoney(math.max(0, _n(b['total']) - _n(b['paid'])))}'),
        pays(),
        sure('out${b['id']}', 'Mark paid and check out', () => send('check_out', {'id': b['id'], 'pay': pay})),
      ],
      if (waiting) sure('cancel${b['id']}', 'Cancel booking', () => send('booking_status', {'id': b['id'], 'status': 'Cancelled'}), ghost: true, ink: _hxRed),
    ]);
  }

  Widget walkin() {
    final free = rows('room_board').where((r) => r['status'] == 'Free' && !rows('booking_list').any((b) => b['status'] == 'Checked in' && b['room'] == r['title'])).toList();
    final room = chosen['room'] ?? '';
    final pay = chosen['pay'] ?? 'Cash';
    // A walk in always starts today.
    if (_hxDay(_htIn!) != _hxDay(_htToday())) {
      _htIn = _htToday();
      _htOut = _htNext(_htIn!, 1);
    }
    return col([
      top('Walk in'),
      field('name', 'Guest name', onChanged: (_) => setState(() {})),
      field('phone', 'Mobile number', number: true),
      card(col([sub('Check out (from today)'), text(_hxNice(checkout), size: 14, weight: FontWeight.w800)], gap: 2), onTap: () => pickDate(false)),
      adults(),
      heading('Free rooms'),
      if (ready && free.isEmpty) empty('bed', 'No clean room is free'),
      for (final r in free)
        entry(photo(roomPhotoOf(r['kind']), width: 52, height: 52, radius: 12), 'Room ${r['title']}', '${r['kind']}, ${_hxMoney(rows('kind_list').where((k) => k['title'] == r['kind']).firstOrNull?['price'])} a night',
            end: Icon(room == r['title'] ? Icons.radio_button_checked : Icons.radio_button_off, color: room == r['title'] ? color : skin.mut),
            onTap: () => setState(() => chosen['room'] = _str(r['title']))),
      field('advance', 'Advance taken (₹)', number: true),
      chips(const [('Cash', 'Cash'), ('UPI', 'UPI'), ('Card', 'Card')], pay, (v) => chosen['pay'] = v),
      button(
        'Book and check in',
        box('name').isEmpty || room.isEmpty
            ? null
            : () => act(() async {
                  final said = await send('walkin', {'name': box('name'), 'phone': box('phone'), 'room': room, 'checkin': checkin, 'checkout': checkout, 'adults': _htAdults, 'advance': box('advance'), 'pay': pay});
                  go('board');
                  return said;
                }),
      ),
    ]);
  }

  Widget board() {
    final all = rows('room_board'), bookings = rows('booking_list');
    _HxRow? stayOf(_HxRow r) => bookings.where((b) => b['status'] == 'Checked in' && b['room'] == r['title']).firstOrNull;
    String state(_HxRow r) => stayOf(r) != null ? 'Full' : (_str(r['status']).isEmpty ? 'Free' : _str(r['status']));
    String floorOf(_HxRow r) => _str(r['floor']).isEmpty ? 'Rooms' : _str(r['floor']);
    final selected = all.where((r) => r['id'] == chosen['tile']).firstOrNull;
    return col([
      top('Room map'),
      numbers([for (final k in const ['Full', 'Free', 'Cleaning']) ('${all.where((r) => state(r) == k).length}', k)]),
      if (selected != null)
        card(col([
          title('Room ${selected['title']}'),
          sub(_str(selected['kind'])),
          Wrap(spacing: 8, children: [
            for (final s in ['Free', 'Cleaning', if (role != 'housekeeping') 'Blocked'])
              if (s != selected['status']) button(s, () => act(() => send('room_status', {'id': selected['id'], 'status': s})), ghost: true, height: 36),
          ]),
        ], gap: 6)),
      for (final floor in {for (final r in all) floorOf(r)}) ...[
        heading(floor),
        grid([
          for (final r in all.where((r) => floorOf(r) == floor))
            () {
              final st = state(r);
              const shape = BorderRadius.vertical(top: Radius.circular(60), bottom: Radius.circular(14));
              final ink = st == 'Full' ? onAccent : skin.ink;
              return Opacity(
                opacity: st == 'Blocked' ? 0.45 : 1,
                child: Material(
                  color: st == 'Full' ? color : skin.card,
                  shape: RoundedRectangleBorder(borderRadius: shape, side: BorderSide(color: st == 'Cleaning' ? _hxAmber : st == 'Full' ? color : skin.line, width: st == 'Cleaning' ? 1.5 : 1)),
                  child: InkWell(
                    onTap: () {
                      final b = stayOf(r);
                      if (b != null && role != 'housekeeping') {
                        _htBooking = _str(b['id']);
                        go('manage');
                      } else if (b == null) {
                        setState(() => chosen['tile'] = _str(r['id']));
                      }
                    },
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [title(_str(r['title']), size: 19, ink: ink), text(st, size: 10.5, weight: FontWeight.w700, ink: ink)]),
                  ),
                ),
              );
            }(),
        ], 3, gap: 9, height: 82),
      ],
    ]);
  }

  Widget requests() {
    final waiting = rows('ask_list').where((a) => a['status'] == 'New').toList();
    return col([
      top('Requests'),
      if (ready && waiting.isEmpty) empty('bell', 'Nothing is waiting'),
      for (final a in waiting)
        entry(icon(a['kind'] == 'Food' ? 'food' : 'bell', 42), 'Room ${a['room']}: ${a['title']}', _str(a['detail']).isNotEmpty ? _str(a['detail']) : (a['kind'] == 'Food' ? _hxMoney(a['amount']) : ''),
            end: button('Done', () => act(() => send('ask_status', {'id': a['id'], 'status': 'Done'})), ghost: true, height: 34)),
    ]);
  }

  Widget tasks() => col([
        top('Cleaning'),
        if (ready && rows('task_list').isEmpty) empty('check', 'Every room is ready'),
        for (final t in rows('task_list')) entry(icon('check', 42), 'Room ${t['room']}', _str(t['title']), end: button('Ready', () => act(() => send('task_done', {'id': t['id']})), height: 34)),
      ]);

  @override
  Widget reports() {
    final bookings = rows('booking_list');
    final month = _hxDay(DateTime.now()).substring(0, 7);
    num total(Iterable<_HxRow> l, String k) => l.fold<num>(0, (t, r) => t + _n(r[k]));
    final paid = bookings.where((b) => b['status'] == 'Checked out' && _str(b['paidday']).startsWith(month)).toList();
    final sales = total(paid, 'total');
    final cost = total(rows('expense_list').where((e) => _str(e['day']).startsWith(month)), 'amount');
    final sold = <String, num>{};
    for (final b in bookings.where((b) => b['status'] != 'Cancelled')) {
      sold[_str(b['kind'])] = (sold[_str(b['kind'])] ?? 0) + _n(b['nights']);
    }
    final ranked = sold.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final most = ranked.isEmpty ? 1 : math.max<num>(1, ranked.first.value);
    return col([
      top('Reports'),
      numbers([('${bookings.where((b) => b['status'] == 'Checked in').length}/${rows('room_board').length}', 'Rooms full'), ('${paid.length}', 'Check outs')]),
      sums([('Collected this month', _hxMoney(sales), false), ('Expenses', '−${_hxMoney(cost)}', false), ('Left with you', _hxMoney(sales - cost), true)]),
      heading('Nights booked by room type'),
      for (final e in ranked)
        col([
          Row(children: [Expanded(child: text(e.key, size: 12.5, weight: FontWeight.w700)), text('${e.value.round()}', size: 12.5, weight: FontWeight.w700)]),
          ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: e.value / most, minHeight: 6, color: color, backgroundColor: skin.soft)),
        ], gap: 5),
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
    final name = _str(me?['name']);
    final initials = name.split(' ').where((x) => x.isNotEmpty).map((x) => x[0]).take(2).join().toUpperCase();
    return col([
      top('Profile'),
      Center(child: Container(width: 92, height: 104, alignment: Alignment.center, decoration: BoxDecoration(color: skin.soft, borderRadius: const BorderRadius.vertical(top: Radius.circular(46), bottom: Radius.circular(18))), child: title(initials, size: 30, ink: color))),
      title(name, size: 22, align: TextAlign.center),
      sub('${_htRoles[role] ?? ''} · ${_str(me?['email'])}', align: TextAlign.center),
      for (final id in _htLinks[role] ?? _htLinks['user']!)
        () {
          final v = (_htViewOf(id) ?? (_htData['screens'] as Map)[id]) as Map?;
          return entry(icon(_str(v?['icon']), 42), _str(v?['title']), '', end: text('›', size: 18, ink: skin.mut), onTap: () => go(id));
        }(),
      heading('My details'),
      for (final (k, label) in keys) field(k, label, number: k == 'phone'),
      button('Save', () => act(() async => _str((await call('me_save', {for (final (k, _) in keys) k: box(k)}))['message']))),
      button('Log out', () async {
        _htKind = _htBooking = '';
        _htIn = _htOut = null;
        _htAdults = 2;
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
  Widget build(BuildContext context) {
    _htTrip();
    return switch (view) {
      'home' => home(),
      'rooms' => roomsScreen(),
      'room' => room(),
      'book' => book(),
      'stay' => stay(),
      'dining' => dining(),
      'service' => service(),
      'bill' => billScreen(),
      'manage' => manage(),
      'walkin' => walkin(),
      'board' => board(),
      'requests' => requests(),
      'tasks' => tasks(),
      'reports' => reports(),
      'profile' => profile(),
      _ => config.isEmpty ? const SizedBox.shrink() : list(),
    };
  }
}
