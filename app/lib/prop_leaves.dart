// The property app components, driven by shared/propViews.js. Mirrors web/src/PropLeaves.jsx.
// The pieces and the list screens come from the clinic components (clinic_leaves.dart).
part of 'leaves.dart';

const _prFlows = {'listing_list', 'my_posts', 'waiting_list', 'visit_list', 'lead_list', 'saved_list', 'member_list'};
typedef _PrTone = ({Color accent, Color base, Color bg, Color card, Color soft, Color ink, Color mut, Color line, Color on, bool dark});
const Map<String, _PrTone> _prLooks = {
  'dealer': (accent: Color(0xFF2447D8), base: Color(0xFF2447D8), bg: Color(0xFFFFFFFF), card: Color(0xFFFFFFFF), soft: Color(0xFFEEF1FD), ink: Color(0xFF131722), mut: Color(0xFF6A7080), line: Color(0xFFE6E8EE), on: Color(0xFFFFFFFF), dark: false),
  'rental': (accent: Color(0xFF00796B), base: Color(0xFF00796B), bg: Color(0xFFF5FAF9), card: Color(0xFFFFFFFF), soft: Color(0xFFE0F2EF), ink: Color(0xFF131722), mut: Color(0xFF6A7080), line: Color(0xFFE6E8EE), on: Color(0xFFFFFFFF), dark: false),
  'builder': (accent: Color(0xFFD9B465), base: Color(0xFF8A6D2F), bg: Color(0xFF0D241D), card: Color(0xFF14332A), soft: Color(0xFF1D4034), ink: Color(0xFFF3EEDF), mut: Color(0xFF9DB3AA), line: Color(0xFF27493D), on: Color(0xFF14210F), dark: true),
  'commercial': (accent: Color(0xFFFFC400), base: Color(0xFFFFC400), bg: Color(0xFFFFFFFF), card: Color(0xFFFFFFFF), soft: Color(0xFFFFF4C9), ink: Color(0xFF131313), mut: Color(0xFF6B6B6B), line: Color(0xFFE4E4E4), on: Color(0xFF131313), dark: false),
  'plots': (accent: Color(0xFF3F6B22), base: Color(0xFF3F6B22), bg: Color(0xFFF6F4EA), card: Color(0xFFFFFFFF), soft: Color(0xFFE7EDD6), ink: Color(0xFF222613), mut: Color(0xFF77755F), line: Color(0xFFE2DEC9), on: Color(0xFFFFFFFF), dark: false),
};
const _prRoles = {'user': 'Buyer', 'agent': 'Agent', 'admin': 'Owner'};
const _prSlots = ['10:00', '11:30', '13:00', '15:00', '16:30', '18:00'];
const _prHeadline = {'dealer': 'Find your next home', 'rental': 'Rooms and flats on rent', 'commercial': 'Space for business', 'plots': 'Choose your plot'};
const _prIcons = {'home': Icons.home_outlined, 'cal': Icons.calendar_today_outlined, 'chat': Icons.chat_bubble_outline, 'bell': Icons.notifications_none, 'check': Icons.task_alt, 'file': Icons.description_outlined, 'team': Icons.group_outlined, 'phone': Icons.call_outlined, 'star': Icons.star_border_rounded};
const _prLinks = {
  'user': ['posts', 'visits', 'saved', 'updates', 'about'],
  'agent': ['leads', 'visits', 'approvals', 'about'],
  'admin': ['leads', 'approvals', 'listings', 'updates', 'team', 'about'],
};

final Map<String, dynamic> _prData = jsonDecode(_prConfig) as Map<String, dynamic>;
_HxRow? _prViewOf(String id) => (_prData['views'] as Map)[id] as _HxRow?;
_HxRow? _prScreenOf(String id) => _prViewOf(id) ?? (_prData['screens'] as Map)[id] as _HxRow?;

/// The property being looked at, and the filter a home screen asked the list for.
String _prListing = '', _prFilter = '';

String _prGroups(int n) {
  final s = '$n';
  if (s.length <= 3) return s;
  final head = s.substring(0, s.length - 3).replaceAllMapped(RegExp(r'\B(?=(\d{2})+(?!\d))'), (m) => ',');
  return '$head,${s.substring(s.length - 3)}';
}

/// ₹2.35 Cr, ₹86 L, ₹24,000: the way people say a price here.
String _prRupees(Object? n) {
  final v = _n(n).toDouble();
  String short(double x) => x.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  if (v >= 1e7) return '₹${short(v / 1e7)} Cr';
  if (v >= 1e5) return '₹${short(v / 1e5)} L';
  return '₹${_prGroups(v.round())}';
}

String _prPrice(_HxRow x) => '${_prRupees(x['price'])}${x['deal'] == 'Sale' || _str(x['deal']).isEmpty ? '' : '/mo'}';
String _prUnit(_HxRow x) => x['type'] == 'Plot' ? 'gaj' : 'sq ft';
String _prSize(_HxRow x) => [
      if (_n(x['beds']) > 0 && x['type'] != 'PG' && x['type'] != 'Room') '${_n(x['beds']).round()} BHK',
      if (_n(x['area']) > 0) '${_prGroups(_n(x['area']).round())} ${_prUnit(x)}',
      if (_str(x['locality']).isNotEmpty) _str(x['locality']),
    ].join(' · ');
bool _prSold(_HxRow x) => x['status'] == 'Sold';

Widget? _propLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  if (type != 'prhome' && type != 'prview') return null;
  final view = type == 'prhome' ? 'home' : _s(p, 'view', 'search');
  final look = _s(p, 'look', 'dealer');
  final base = _prLooks[look] ?? _prLooks['dealer']!;
  // The accent of the design, until the owner picks another colour.
  final color = _c(p, 'color') ?? (primary.toARGB32() == base.base.toARGB32() ? base.accent : primary);
  return _Prop(key: ValueKey('pr $view'), view: view, look: look, env: env, color: color, place: _s(p, 'place', 'Makaan Point'));
}

class _Prop extends _Clinic {
  const _Prop({super.key, required super.view, required super.look, required super.env, required super.color, required this.place});
  final String place;
  @override
  State<_Clinic> createState() => _PropState();
}

class _PropState extends _ClinicState {
  String kind = 'Flat', unitId = '', deal = '', day2 = '', time = '', photoUrl = '', postDeal = 'Sale', postType = 'Flat';
  double part = 80;
  bool enquiring = false, filtered = false;
  String get place => (widget as _Prop).place;
  _PrTone get tone => _prLooks[widget.look] ?? _prLooks['dealer']!;
  @override
  ({List<Color> hero, Color soft, Color card, Color ink, Color mut, Color line}) get skin => (hero: [tone.dark ? const Color(0xFF0A1C16) : tone.ink, tone.base], soft: tone.soft, card: tone.card, ink: tone.ink, mut: tone.mut, line: tone.line);
  @override
  Color get onAccent => color.toARGB32() == tone.accent.toARGB32() ? tone.on : Colors.white;
  /// The accent is for fills; on a light page small text and icons use the ink, so yellow stays readable.
  Color get mark => tone.dark ? color : tone.ink;
  @override
  _HxRow get config => _prViewOf(view) ?? const {};
  @override
  List<Widget> get listHead => [top('${config['title'] ?? ''}')];
  bool get staffRole => role == 'agent' || role == 'admin';

  List<_HxRow> get shown => rows('listing_list').where((x) => x['status'] != 'Waiting' && x['status'] != 'Rejected').toList();
  _HxRow? get info => rows('info_list').firstOrNull;

  @override
  List<String> get needs => switch (view) {
        'home' => ['listing_list', 'info_list', if (role != 'user') 'lead_list', if (role != 'user') 'visit_list', if (role != 'user') 'waiting_list'],
        'search' || 'visit' => ['listing_list'],
        'detail' => ['listing_list', 'saved_list', 'info_list'],
        'saved' => ['listing_list', 'saved_list'],
        'post' || 'profile' => [],
        _ => config.isEmpty ? [] : [_str(config['api'])],
      };

  @override
  Future<List<_HxRow>> fetch(String name) async {
    if (!_prFlows.contains(name)) return (await AppData.instance.page(name, {'limit': '200'})).items;
    final res = await AppData.instance.api(name, method: 'POST', body: {}, quiet: true);
    return [for (final r in (res as Map)['items'] as List? ?? const []) (r as Map).cast<String, dynamic>()];
  }

  // ---- pieces ----

  Widget title(String v, {double size = 18}) => Text(v, style: TextStyle(fontFamily: widget.look == 'builder' ? 'serif' : null, fontSize: size, fontWeight: widget.look == 'builder' ? FontWeight.w400 : FontWeight.w800, color: skin.ink, height: 1.2));

  @override
  Widget card(Widget child, {VoidCallback? onTap, EdgeInsets pad = const EdgeInsets.all(14), Color? edge}) => Material(
        color: skin.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: edge ?? skin.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: pad, child: child)),
      );

  Widget big(String label, VoidCallback? onTap, {bool ghost = false}) => button(label, onTap, ghost: ghost, height: 48);

  Widget top(String label, {String to = 'home', Widget? end}) => Row(children: [
        SizedBox(width: 40, height: 40, child: IconButton(onPressed: () => go(to), icon: Icon(Icons.chevron_left, color: skin.ink), style: IconButton.styleFrom(side: BorderSide(color: skin.line)), padding: EdgeInsets.zero)),
        const SizedBox(width: 12),
        Expanded(child: title(label)),
        if (end != null) end,
      ]);

  Widget photo(Object? url, {double? width, double height = 170, double radius = 18, String tag = ''}) {
    final fallback = Container(width: width ?? double.infinity, height: height, color: skin.soft, alignment: Alignment.center, child: Icon(Icons.home_outlined, color: skin.mut));
    final src = _str(url);
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: src.isEmpty ? fallback : Image.network(AppData.instance.absolute(src), width: width ?? double.infinity, height: height, fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback),
    );
    if (tag.isEmpty) return image;
    return Stack(children: [
      image,
      Positioned(left: 10, top: 10, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)), child: Text(tag, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF131722))))),
    ]);
  }

  void open(_HxRow x) {
    _prListing = _str(x['id']);
    go('detail');
  }

  void visitFor(_HxRow x) {
    _prListing = _str(x['id']);
    go('visit');
  }

  Widget bigCard(_HxRow x, {double height = 160}) => card(
        col([
          photo(x['photo'], height: height, radius: 0, tag: _prSold(x) ? 'Sold' : _str(x['type'])),
          Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 12), child: col([text(_prPrice(x), size: 18, weight: FontWeight.w800), text(_str(x['title']), size: 13, weight: FontWeight.w800), sub(_prSize(x))], gap: 2)),
        ]),
        pad: EdgeInsets.zero,
        onTap: () => open(x),
      );

  Widget lineCard(_HxRow x) => card(
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          photo(x['photo'], width: 92, height: 92, radius: 14),
          const SizedBox(width: 12),
          Expanded(
            child: col([
              text(_prPrice(x), size: 16, weight: FontWeight.w800),
              text(_str(x['title']), size: 12.5, weight: FontWeight.w800),
              sub(_n(x['deposit']) > 0 ? 'Deposit ${_prRupees(x['deposit'])} · ${_str(x['locality'])}' : _prSize(x)),
              if (_prSold(x)) sub('Sold'),
            ], gap: 2),
          ),
        ]),
        pad: const EdgeInsets.all(9),
        onTap: () => open(x),
      );

  Widget tap(String label, bool on, VoidCallback onTap, {double height = 40, Color? fill}) => Material(
        color: on ? color : fill ?? skin.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: skin.line)),
        child: InkWell(
          onTap: onTap,
          child: SizedBox(height: height, child: Center(child: Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: on ? onAccent : skin.ink, height: 1.35)))),
        ),
      );

  Widget across(List<Widget> children, {double gap = 6}) => Row(children: [
        for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(width: gap), Expanded(child: children[i])],
      ]);

  // ---- the five home screens ----

  List<Widget> dealerHome() => [
        Row(children: [
          Expanded(child: field('q', 'Locality, society or landmark')),
          const SizedBox(width: 8),
          button('Search', () {
            _prFilter = box('q');
            go('search');
          }),
        ]),
        chips(const [('Sale', 'Buy'), ('Rent', 'Rent'), ('Flat', 'Flat'), ('Villa', 'Villa'), ('House', 'House')], '', (v) {
          _prFilter = v;
          go('search');
        }),
        for (final x in shown.take(4)) bigCard(x),
      ];

  List<Widget> rentalHome() {
    final list = shown.where((x) => x['type'] == kind).toList();
    return [
      across([for (final (v, label) in const [('Flat', 'Flats'), ('PG', 'PG'), ('Room', 'Rooms')]) tap(label, kind == v, () => setState(() => kind = v), fill: skin.soft)]),
      if (list.isEmpty) empty('home', 'Nothing here yet'),
      for (final x in list) lineCard(x),
    ];
  }

  List<Widget> builderHome() {
    final flats = shown.where((x) => _str(x['floor']).isNotEmpty).toList();
    final floors = flats.map((x) => _str(x['floor'])).toSet().toList()..sort((a, b) => (int.tryParse(b) ?? 0).compareTo(int.tryParse(a) ?? 0));
    final flat = flats.where((x) => x['id'] == unitId).firstOrNull ?? flats.where((x) => !_prSold(x)).firstOrNull ?? flats.firstOrNull;
    final progress = _n(info?['progress']).toDouble().clamp(0, 100).toDouble();
    return [
      ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(90), bottom: Radius.circular(16)), child: photo(info?['photo'] ?? flats.firstOrNull?['photo'], height: 168, radius: 0)),
      if (progress > 0) ...[
        Row(children: [Expanded(child: text('Construction', size: 12, weight: FontWeight.w800)), sub('${progress.round()}%')]),
        ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: progress / 100, minHeight: 7, color: color, backgroundColor: skin.soft)),
      ],
      title('Pick your flat', size: 17),
      if (flats.isEmpty) empty('home', 'The owner has not added flats yet'),
      for (final floor in floors)
        Row(children: [
          SizedBox(width: 30, child: sub('${floor}F')),
          Expanded(
            child: across([
              for (final x in flats.where((x) => _str(x['floor']) == floor).toList()..sort((a, b) => _str(a['code']).compareTo(_str(b['code']))))
                _prSold(x)
                    ? SizedBox(height: 32, child: Center(child: Text(_str(x['code']), style: TextStyle(fontSize: 10.5, color: skin.mut, decoration: TextDecoration.lineThrough))))
                    : tap(_str(x['code']), flat?['id'] == x['id'], () => setState(() => unitId = _str(x['id'])), height: 32, fill: skin.soft),
            ], gap: 5),
          ),
        ]),
      if (flat != null) ...[
        card(
          Row(children: [
            Expanded(child: col([text('Flat ${_str(flat['code'])}', size: 14, weight: FontWeight.w800), sub('${_n(flat['beds']).round()} BHK · ${_n(flat['area']).round()} sq ft')], gap: 1)),
            text(_prPrice(flat), size: 18, weight: FontWeight.w800),
          ]),
          onTap: () => open(flat),
        ),
        big('Book a site visit', () => visitFor(flat)),
      ],
    ];
  }

  List<Widget> commercialHome() {
    final list = shown.where((x) => chip.isEmpty || x['type'] == chip).toList();
    return [
      Text('Offices ready to move in.', style: TextStyle(fontSize: 29, fontWeight: FontWeight.w800, height: 1.08, letterSpacing: -.5, color: skin.ink)),
      chips(const [('', 'All'), ('Office', 'Office'), ('Shop', 'Shop'), ('Warehouse', 'Warehouse')], chip, (v) => chip = v),
      if (list.isEmpty) empty('home', 'Nothing here yet') else bigCard(list.first, height: 140),
      for (final x in list.skip(1))
        InkWell(
          onTap: () => open(x),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: skin.line))),
            child: Row(children: [
              Expanded(child: col([text(_str(x['title']), size: 13, weight: FontWeight.w800), sub('${_prGroups(_n(x['area']).round())} sq ft · ${_str(x['locality'])}')], gap: 1)),
              text(_prPrice(x), size: 13, weight: FontWeight.w800),
            ]),
          ),
        ),
    ];
  }

  List<Widget> plotsHome() {
    final plots = shown.where((x) => x['type'] == 'Plot').toList()..sort((a, b) => (int.tryParse(_str(a['code'])) ?? 0).compareTo(int.tryParse(_str(b['code'])) ?? 0));
    final plot = plots.where((x) => x['id'] == unitId).firstOrNull ?? plots.where((x) => !_prSold(x)).firstOrNull ?? plots.firstOrNull;
    bool corner(_HxRow x) => _str(x['facing']).toLowerCase().contains('corner');
    Widget road() => Container(width: double.infinity, padding: const EdgeInsets.all(3), decoration: BoxDecoration(color: const Color(0xFF8B8D7C), borderRadius: BorderRadius.circular(4)), child: const Text('Road', textAlign: TextAlign.center, style: TextStyle(fontSize: 9.5, color: Colors.white)));
    Widget cell(_HxRow x) {
      final on = plot?['id'] == x['id'], gone = _prSold(x);
      return Material(
        color: gone ? const Color(0xFFB7B9A0) : on ? color : corner(x) ? const Color(0xFFFFE29A) : Colors.white,
        borderRadius: BorderRadius.circular(5),
        child: InkWell(
          onTap: gone ? null : () => setState(() => unitId = _str(x['id'])),
          child: SizedBox(height: 44, child: Center(child: Text(_str(x['code']), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: gone || on ? Colors.white : const Color(0xFF222613))))),
        ),
      );
    }

    return [
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: const Color(0xFFDDE5C4), borderRadius: BorderRadius.circular(18)),
        child: col([
          for (var i = 0; i < plots.length; i += 5) ...[
            if (i % 10 == 0) road(),
            across([for (var j = i; j < i + 5; j++) j < plots.length ? cell(plots[j]) : const SizedBox(height: 44)], gap: 5),
          ],
        ], gap: 5),
      ),
      if (plots.isEmpty) empty('home', 'The owner has not added plots yet'),
      Row(children: [
        for (final (label, fill) in const [('Open', Colors.white), ('Corner', Color(0xFFFFE29A)), ('Sold', Color(0xFFB7B9A0))])
          Padding(padding: const EdgeInsets.only(right: 12), child: Row(children: [Container(width: 10, height: 10, decoration: BoxDecoration(color: fill, border: Border.all(color: const Color(0xFFCCCCCC)), borderRadius: BorderRadius.circular(3))), const SizedBox(width: 4), sub(label)])),
      ]),
      if (plot != null) ...[
        card(
          Row(children: [
            Expanded(child: col([text(_str(plot['title']), size: 17, weight: FontWeight.w800), sub(['${_n(plot['area']).round()} gaj', if (_str(plot['facing']).isNotEmpty) _str(plot['facing'])].join(' · '))], gap: 1)),
            text(_prPrice(plot), size: 18, weight: FontWeight.w800),
          ]),
          onTap: () => open(plot),
        ),
        big('Book a free site visit', () => visitFor(plot)),
      ],
    ];
  }

  Widget tiles() {
    final ids = ((_prData['tiles'] as Map)[role] ?? (_prData['tiles'] as Map)['user']) as List;
    return grid([
      for (final id in ids)
        Material(
          color: skin.soft,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => go('$id'),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(_prIcons[_prScreenOf('$id')?['icon']] ?? Icons.description_outlined, size: 21, color: mark),
              const SizedBox(height: 6),
              Text(_str(_prScreenOf('$id')?['title']), textAlign: TextAlign.center, maxLines: 2, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: skin.ink, height: 1.2)),
            ]),
          ),
        ),
    ], 4, gap: 8, height: 74);
  }

  Widget homeScreen() {
    final name = _str(me?['name']).isEmpty ? place : _str(me?['name']);
    final coming = rows('visit_list').where((v) => (v['status'] == 'Requested' || v['status'] == 'Confirmed') && _str(v['day']).compareTo(_hxDay(DateTime.now())) >= 0).toList()..sort((a, b) => '${a['day']}${a['slot']}'.compareTo('${b['day']}${b['slot']}'));
    return col([
      Row(children: [
        Expanded(
          child: col([
            sub(staffRole ? _prRoles[role] ?? '' : widget.look == 'builder' ? _str(info?['address']) : place),
            title(staffRole ? 'Today' : widget.look == 'builder' ? place : _prHeadline[widget.look] ?? place, size: widget.look == 'builder' ? 25 : 19),
          ], gap: 1),
        ),
        const SizedBox(width: 12),
        InkWell(onTap: () => go('profile'), child: Container(width: 40, height: 40, alignment: Alignment.center, decoration: BoxDecoration(color: skin.soft, borderRadius: BorderRadius.circular(13)), child: text(name.isEmpty ? 'P' : name[0].toUpperCase(), weight: FontWeight.w800, ink: mark))),
      ]),
      if (staffRole) ...[
        across([
          for (final (n, label, to) in [
            (rows('lead_list').where((x) => x['status'] == 'New').length, 'New leads', 'leads'),
            (coming.length, 'Visits', 'visits'),
            (rows('waiting_list').length, 'To approve', 'approvals'),
          ])
            card(col([text('$n', size: 21, weight: FontWeight.w800), sub(label)], gap: 0), pad: const EdgeInsets.all(11), onTap: () => go(to)),
        ], gap: 8),
        for (final v in coming.take(3))
          card(
            Row(children: [
              icon('cal', 40),
              const SizedBox(width: 11),
              Expanded(child: col([text(_str(v['name']), size: 13, weight: FontWeight.w800), sub('${_hxNice(v['day'])} ${_str(v['slot'])} · ${_str(v['title'])}')], gap: 1)),
              badge(_str(v['status']), v['status'] == 'Confirmed' ? _hxGreen : _hxAmber),
            ]),
            onTap: () => go('visits'),
          ),
      ] else
        ...switch (widget.look) {
          'rental' => rentalHome(),
          'builder' => builderHome(),
          'commercial' => commercialHome(),
          'plots' => plotsHome(),
          _ => dealerHome(),
        },
      tiles(),
    ]);
  }

  // ---- the other screens ----

  Widget searchScreen() {
    if (!filtered) {
      filtered = true;
      if (_prFilter.isNotEmpty) boxes.putIfAbsent('q', TextEditingController.new).text = _prFilter;
      _prFilter = '';
    }
    final q = box('q').toLowerCase();
    final types = shown.map((x) => _str(x['type'])).where((t) => t.isNotEmpty).toSet().toList();
    final deals = shown.map((x) => _str(x['deal'])).where((t) => t.isNotEmpty).toSet().toList();
    final list = shown.where((x) => (deal.isEmpty || x['deal'] == deal) && (q.isEmpty || '${x['title']} ${x['locality']} ${x['type']} ${x['deal']} ${_n(x['beds']) > 0 ? '${_n(x['beds']).round()} BHK' : ''}'.toLowerCase().contains(q))).toList();
    return col([
      top('Browse'),
      field('q', 'Locality, type or 2 BHK', onChanged: (_) => setState(() {})),
      if (types.length > 1) chips([('', 'All'), for (final t in types) (t, t)], box('q'), (v) => boxes['q']!.text = v),
      if (deals.length > 1) chips([('', 'Any'), for (final d in deals) (d, d == 'Sale' ? 'To buy' : 'On ${d.toLowerCase()}')], deal, (v) => deal = v),
      sub('${list.length} ${list.length == 1 ? 'property' : 'properties'}'),
      if (list.isEmpty) empty('home', 'Nothing matches. Try another word'),
      for (final x in list) lineCard(x),
    ]);
  }

  Widget loan(double price) {
    final amount = price * part / 100;
    const r = 8.5 / 1200;
    var growth = 1.0;
    for (var i = 0; i < 240; i++) {
      growth *= 1 + r;
    }
    return card(col([
      sub('Monthly EMI at 8.5% for 20 years (estimate)'),
      text('₹${_prGroups((amount * r * growth / (growth - 1)).round())}', size: 26, weight: FontWeight.w800),
      Slider(value: part, min: 10, max: 90, activeColor: color, inactiveColor: skin.soft, onChanged: (v) => setState(() => part = v)),
      sub('Loan ${_prRupees(amount)}, down payment ${_prRupees(price - amount)}'),
    ], gap: 4));
  }

  Widget detailScreen() {
    final x = rows('listing_list').where((r) => r['id'] == _prListing).firstOrNull ?? shown.firstOrNull;
    if (x == null) return col([top('Property', to: 'search'), empty('home', 'Choose a property first')]);
    final id = _str(x['id']);
    final kept = rows('saved_list').any((r) => r['listing'] == id);
    final facts = [
      if (_n(x['beds']) > 0) ('${_n(x['beds']).round()}', 'Bedrooms'),
      if (_n(x['area']) > 0) (_prGroups(_n(x['area']).round()), _prUnit(x)),
      if (_str(x['floor']).isNotEmpty) (_str(x['floor']), 'Floor'),
      if (_str(x['facing']).isNotEmpty) (_str(x['facing']), 'Facing'),
      if (_n(x['deposit']) > 0) (_prRupees(x['deposit']), 'Deposit'),
    ].take(3).toList();
    return col([
      top(_str(x['title']), to: 'search', end: IconButton(
        tooltip: kept ? 'Remove from saved' : 'Save',
        onPressed: () => act(() async {
          final res = await call('save_toggle', {'listing': id});
          await refresh('saved_list');
          return _str(res['message']);
        }),
        icon: Icon(kept ? Icons.star_rounded : Icons.star_border_rounded, color: kept ? mark : skin.ink),
      )),
      photo(x['photo'], height: 220, tag: _prSold(x) ? 'Sold' : _str(x['type'])),
      Row(children: [
        Expanded(child: text(_prPrice(x), size: 24, weight: FontWeight.w800)),
        if (x['deal'] == 'Sale' && _n(x['area']) > 0) sub('₹${_prGroups((_n(x['price']) / _n(x['area'])).round())} per ${_prUnit(x)}'),
      ]),
      sub(_str(x['locality'])),
      if (facts.isNotEmpty)
        across([
          for (final (value, label) in facts)
            Container(padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4), decoration: BoxDecoration(color: skin.soft, borderRadius: BorderRadius.circular(14)), child: col([text(value, weight: FontWeight.w800, align: TextAlign.center), sub(label, align: TextAlign.center)], gap: 0)),
        ], gap: 8),
      if (_str(x['about']).isNotEmpty) text(_str(x['about'])),
      if (_str(x['photo2']).isNotEmpty) photo(x['photo2'], height: 140, radius: 16),
      if (x['deal'] == 'Sale') loan(_n(x['price']).toDouble()),
      if (staffRole)
        big(_prSold(x) ? 'Mark as available' : x['deal'] == 'Sale' ? 'Mark as sold' : 'Mark as taken', () => act(() async {
              final res = await call('listing_status', {'id': id, 'status': _prSold(x) ? 'Available' : 'Sold'});
              await refresh('listing_list');
              return _str(res['message']);
            }), ghost: true),
      if (!_prSold(x)) ...[
        big('Book a site visit', () => visitFor(x)),
        if (!enquiring)
          big('Send an enquiry', () => setState(() {
                boxes.putIfAbsent('phone', TextEditingController.new).text = _str(me?['phone']);
                enquiring = true;
              }), ghost: true)
        else
          card(col([
            field('phone', 'Your phone number', number: true),
            field('message', 'Your question'),
            big('Send', () => act(() async {
                  final res = await call('enquire', {'listing': id, 'phone': box('phone'), 'message': box('message')});
                  if (mounted) setState(() => enquiring = false);
                  return _str(res['message']);
                })),
          ], gap: 8)),
      ],
      if (_str(info?['phone']).isNotEmpty) big('Call ${_str(info?['title'])}', () => widget.env.onAction({'type': 'url', 'url': 'tel:${_str(info?['phone'])}'}), ghost: true),
    ]);
  }

  Widget visitScreen() {
    final x = shown.where((r) => r['id'] == _prListing).firstOrNull ?? shown.where((r) => !_prSold(r)).firstOrNull;
    if (x == null) return col([top('Book a visit'), empty('cal', 'Choose a property first')]);
    final now = DateTime.now();
    final clock = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final days = [for (var i = 0; i < 6; i++) DateTime(now.year, now.month, now.day + i)].where((d) => d.day != now.day || clock.compareTo(_prSlots.last) < 0).take(5).toList();
    if (day2.isEmpty) day2 = _hxDay(days.first);
    if (boxes['phone'] == null && me != null) boxes['phone'] = TextEditingController(text: _str(me?['phone']));
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return col([
      top('Book a visit', to: 'detail'),
      lineCard(x),
      across([
        for (final d in days)
          tap('${names[d.weekday - 1]}\n${d.day}', day2 == _hxDay(d), () => setState(() {
                day2 = _hxDay(d);
                time = '';
              }), height: 48),
      ]),
      grid([
        for (final t in _prSlots.where((t) => day2 != _hxDay(now) || t.compareTo(clock) > 0)) tap(t, time == t, () => setState(() => time = t)),
      ], 3, gap: 7, height: 40),
      field('phone', 'Your phone number', number: true),
      field('note', 'Anything to tell us? Pickup, timing'),
      big('Confirm visit', () => act(() async {
            if (time.isEmpty) return 'Choose a time';
            final res = await call('visit_book', {'listing': _str(x['id']), 'day': day2, 'slot': time, 'phone': box('phone'), 'note': box('note')});
            go('visits');
            return _str(res['message']);
          })),
    ]);
  }

  Future<void> addPhoto() async {
    final bytes = await pickPhoto('gallery');
    if (bytes == null) return;
    await act(() async {
      final url = await AppData.instance.upload(bytes);
      if (mounted) setState(() => photoUrl = url);
      return 'Photo added';
    });
  }

  Widget postScreen() {
    if (boxes['phone'] == null && me != null) boxes['phone'] = TextEditingController(text: _str(me?['phone']));
    return col([
      top('Post a property'),
      chips(const [('Sale', 'Sell'), ('Rent', 'Rent out'), ('Lease', 'Lease')], postDeal, (v) => postDeal = v),
      chips([for (final t in const ['Flat', 'House', 'Villa', 'Plot', 'PG', 'Room', 'Office', 'Shop']) (t, t)], postType, (v) => postType = v),
      if (photoUrl.isNotEmpty) photo(photoUrl, height: 130, radius: 12),
      big(photoUrl.isEmpty ? 'Add a photo' : 'Change photo', addPhoto, ghost: true),
      field('title', 'Title, like 2 BHK near City Centre'),
      field('locality', 'Locality'),
      field('price', postDeal == 'Sale' ? 'Expected price in ₹' : 'Monthly rent in ₹', number: true),
      field('area', postType == 'Plot' ? 'Size in gaj' : 'Size in sq ft', number: true),
      field('about', 'A few lines about it'),
      field('phone', 'Your phone number', number: true),
      big('Send for approval', () => act(() async {
            final res = await call('post', {
              'title': box('title'), 'deal': postDeal, 'type': postType, 'locality': box('locality'), 'about': box('about'), 'photo': photoUrl, 'phone': box('phone'),
              'price': double.tryParse(box('price').replaceAll(',', '')) ?? 0, 'area': double.tryParse(box('area').replaceAll(',', '')) ?? 0,
            });
            clear();
            photoUrl = '';
            go('posts');
            return _str(res['message']);
          })),
    ]);
  }

  Widget savedScreen() {
    final list = shown.where((x) => rows('saved_list').any((r) => r['listing'] == x['id'])).toList();
    return col([
      top('Saved'),
      if (list.isEmpty) empty('star', 'Tap the star on a property to keep it here'),
      for (final x in list) lineCard(x),
      big('Browse properties', () => go('search'), ghost: true),
    ]);
  }

  Widget profileScreen() => col([
        top('Profile'),
        Column(children: [title(_str(me?['name']), size: 21), sub('${_prRoles[role] ?? ''} · ${_str(me?['email'])}')]),
        for (final id in _prLinks[role] ?? _prLinks['user']!)
          InkWell(
            onTap: () => go(id),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Container(width: 38, height: 38, decoration: BoxDecoration(color: skin.soft, borderRadius: BorderRadius.circular(13)), child: Icon(_prIcons[_prScreenOf(id)?['icon']] ?? Icons.description_outlined, size: 19, color: mark)),
                const SizedBox(width: 13),
                Expanded(child: text(_str(_prScreenOf(id)?['title']), weight: FontWeight.w800)),
                Icon(Icons.chevron_right, color: skin.mut),
              ]),
            ),
          ),
        field('name', 'Name'),
        field('phone', 'Mobile', number: true),
        big('Save', () => act(() async => _str((await call('me_save', {'name': box('name'), 'phone': box('phone')}))['message']))),
        big('Log out', () {
          _prListing = '';
          _prFilter = '';
          AppData.instance.run({'type': 'logout'});
          go('login');
        }, ghost: true),
        TextButton(
          onPressed: () {
            if (!confirm('account')) return;
            act(() async {
              await AppData.instance.deleteAccount();
              go('login');
              return 'Account deleted';
            });
          },
          child: const Text('Delete my account', style: TextStyle(color: _hxRed, fontWeight: FontWeight.w800, fontSize: 12.5)),
        ),
      ]);

  @override
  Widget build(BuildContext context) => switch (view) {
        'home' => homeScreen(),
        'search' => searchScreen(),
        'detail' => detailScreen(),
        'visit' => visitScreen(),
        'post' => postScreen(),
        'saved' => savedScreen(),
        'profile' => profileScreen(),
        _ => config.isEmpty ? const SizedBox.shrink() : list(),
      };
}
