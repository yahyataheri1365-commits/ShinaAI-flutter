// The customer's home of a business app, laid out differently in each glass design. Mirrors web/src/BizHomes.jsx.
part of 'leaves.dart';

class _BzItem {
  const _BzItem(this.name, this.about, this.price, this.tag, this.photo, this.open);
  final String name, about, price, tag, photo;
  final VoidCallback open;
}

/// What a glass home shows, the same for every engine.
class _BzModel {
  _BzModel({required this.design, required this.title, required this.sub, required this.head, required this.photo, required this.shots, required this.cta, required this.quick, required this.order, required this.cats, required this.items, required this.extra});
  final String design, title, sub, head, photo;
  final List<String> shots, cats;
  final (String, VoidCallback)? cta;
  final List<(String, VoidCallback)> quick;

  /// The newest open booking: title, day, status.
  final (String, String, String)? order;
  final List<_BzItem> items;
  final Widget? extra;
}

extension _BzHomes on _BizState {
  _BzModel glassModel(String design) {
    final card = engine == 'card';
    final items = rows('item_list');
    final orders = rows('booking_list');
    final fallback = widget.place.isEmpty ? _str(kind['name']) : widget.place;
    final who = info ?? {'title': fallback, 'role': kind['tagline']};
    final find = box('q').toLowerCase();
    final cats = card || strings('cats').isEmpty ? <String>[] : ['All', ...strings('cats')];
    final shown = items.where((i) => (cats.isEmpty || filter == 'All' || i['tag'] == filter) && '${i['name']} ${i['about']}'.toLowerCase().contains(find)).toList();
    final latest = card ? null : orders.where((o) => o['state'] == 'Open').firstOrNull;
    final phone = _bzDigits(who['phone']);
    final quick = <(String, VoidCallback)>[
      if (card) ...[
        if (phone.isNotEmpty) ('Call', () => link('tel:$phone')),
        if (phone.isNotEmpty) ('WhatsApp', () => link('https://wa.me/91${phone.length > 10 ? phone.substring(phone.length - 10) : phone}')),
        if (_str(who['email']).isNotEmpty) ('Email', () => link('mailto:${who['email']}')),
        if (_str(who['url']).isNotEmpty) ('Map', () => link(_str(who['url']))),
      ],
    ];
    (String, VoidCallback)? cta = card
        ? ('Send a message', () => go('contact'))
        : engine == 'courier'
            ? ('Track a parcel', () => go('orders'))
            : (_str(kind['action']), () => go(engine == 'project' ? 'items' : 'post'));
    if (engine == 'rent') cta = shown.isEmpty ? null : ('Book now', () => choose(_str(shown.first['id'])));
    final stage = latest == null || flow.isEmpty ? 0 : _n(latest['stage']).toInt().clamp(0, flow.length - 1);
    final slab = items.where((i) => i['id'] == open).firstOrNull ?? items.firstOrNull;
    final about = _str(who['about']);
    return _BzModel(
      design: design,
      title: _str(who['title']).isEmpty ? fallback : _str(who['title']),
      sub: card ? _str(who['role']) : _str(kind['tagline']),
      head: card && about.isNotEmpty ? about : _str(kind['head']),
      photo: _str(who['photo']).isEmpty ? kindPhoto(0) : _str(who['photo']),
      shots: [kindPhoto(0), kindPhoto(1), kindPhoto(2)],
      cta: cta,
      quick: quick,
      order: latest == null ? null : (_str(latest['title']), _bzNice(latest['day']), flow.isEmpty ? _str(latest['state']) : flow[stage]),
      cats: cats,
      items: [for (final it in shown) _BzItem(_str(it['name']), _str(it['about']), priceText(it), _str(it['tag']), photoOf(it), () => card ? go('items') : choose(_str(it['id'])))],
      extra: engine == 'courier'
          ? col([
              head('New parcel'),
              field('pickup', 'Pickup address'),
              field('dropat', 'Delivery address'),
              field('note', 'Receiver name and mobile'),
              field('name', 'Your name'),
              field('phone', 'Your mobile', number: true),
              grid([for (final it in items) button(_str(it['name']), () => choose(_str(it['id'])), ghost: slab?['id'] != it['id'])], 2),
              if (slab != null) this.card(spread(muted('Price'), text(_bzMoney(slab['price']), size: 21, weight: FontWeight.w800))),
              button('Book pickup', slab == null ? null : () => send('booking_add', {'item': slab['id'], 'name': box('name'), 'phone': box('phone'), 'pickup': box('pickup'), 'dropat': box('dropat'), 'note': box('note')}, after: booked)),
            ])
          : card && role == 'admin'
              ? grid([button('Edit my card', () => go('about'), ghost: true), button('Messages', () => go('orders'), ghost: true)], 2)
              : null,
    );
  }

  Widget glassHome(String design) {
    final m = glassModel(design);
    final parts = switch (design) {
      'aurora' => aurora(m),
      'obsidian' => obsidian(m),
      'ocean' => ocean(m),
      'crystal' => crystal(m),
      _ => blush(m),
    };
    return col([for (var i = 0; i < parts.length; i++) _svRise(i, parts[i])], gap: 12);
  }

  // ---- pieces ----

  /// Anything you can tap, with its own shape and paint.
  Widget surface(Widget child, {VoidCallback? onTap, double radius = 24, BorderRadius? round, Color? fill, Gradient? paint, Color? edge, EdgeInsets pad = const EdgeInsets.all(14), List<BoxShadow>? shadow}) {
    final r = round ?? BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: r, boxShadow: shadow),
      child: Material(
        color: paint == null ? fill ?? panel : Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: r, side: edge == null ? BorderSide.none : BorderSide(color: edge)),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(gradient: paint),
          child: InkWell(onTap: onTap, child: Padding(padding: pad, child: child)),
        ),
      ),
    );
  }

  /// A photo with a shade over it and words on the shade.
  Widget shaded(String src, {required double height, required Widget child, VoidCallback? onTap, double? width, BorderRadius? round, List<Color> shade = const [Color(0x00000000), Color(0xE6080810)], Alignment begin = Alignment.topCenter, Alignment end = Alignment.bottomCenter}) => ClipRRect(
        borderRadius: round ?? BorderRadius.circular(24),
        child: SizedBox(
          width: width ?? double.infinity,
          height: height,
          child: Stack(fit: StackFit.expand, children: [
            pic(src),
            DecoratedBox(
              decoration: BoxDecoration(gradient: LinearGradient(begin: begin, end: end, colors: shade)),
              child: Material(color: Colors.transparent, child: InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.all(15), child: child))),
            ),
          ]),
        ),
      );

  Widget rounded(String src, {double? width, double? height, required BorderRadius round}) => ClipRRect(borderRadius: round, child: pic(src, width: width, height: height));

  Widget big(String v, double size, {Color? color, bool title = false, TextAlign? align}) => text(v, size: size, weight: title && serif != null ? FontWeight.w500 : FontWeight.w800, color: color, title: title, align: align);

  Widget pill(String label, Color fill, Color fg, {Color? edge}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(99), border: edge == null ? null : Border.all(color: edge)),
        child: text(label, size: 12.5, weight: FontWeight.w800, color: fg),
      );

  Widget profileButton({Color? fill, Color? ink_, double radius = 16}) => surface(Icon(Icons.person_outline, color: ink_ ?? ink, size: 19), onTap: () => go('profile'), radius: radius, fill: fill, pad: const EdgeInsets.all(10));

  /// The category buttons in one scrolling line.
  Widget cats(_BzModel m, Widget Function(String label, bool on) look, {double gap = 10}) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final c in m.cats) Padding(padding: EdgeInsets.only(right: gap), child: GestureDetector(onTap: () => setFilter(c), child: look(c, c == filter))),
        ]),
      );

  /// Cards two to a row, each as tall as it needs.
  List<Widget> pairs(List<Widget> items, double gap) => [
        for (var at = 0; at < items.length; at += 2)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: items[at]),
            SizedBox(width: gap),
            Expanded(child: at + 1 < items.length ? items[at + 1] : const SizedBox()),
          ]),
      ];

  Widget zigzag(_BzItem it, int i) {
    final odd = i.isOdd;
    const r = Radius.circular(47), tip = Radius.circular(14);
    final parts = [
      rounded(it.photo, width: 94, height: 94, round: BorderRadius.only(topLeft: r, topRight: r, bottomLeft: odd ? r : tip, bottomRight: odd ? tip : r)),
      const SizedBox(width: 14),
      Expanded(
        child: Column(crossAxisAlignment: odd ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
          big(it.name, 17, title: true),
          muted(it.about),
          text(it.price, size: 14.5, weight: FontWeight.w800, color: tone),
        ]),
      ),
    ];
    return InkWell(onTap: it.open, child: Row(children: odd ? parts.reversed.toList() : parts));
  }

  // Aurora: a status ticket, a headline on the photo, then a staggered two-column wall.
  List<Widget> aurora(_BzModel m) {
    const pink = Color(0xFFEC4899);
    Widget column(int c) {
      final list = [for (var i = c; i < m.items.length; i += 2) m.items[i]];
      return col([
        for (var i = 0; i < list.length; i++)
          surface(
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              rounded(list[i].photo, height: (i + c).isOdd ? 112 : 160, round: BorderRadius.circular(19)),
              Padding(padding: const EdgeInsets.fromLTRB(6, 9, 6, 5), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(list[i].name, size: 13, weight: FontWeight.w800), text(list[i].price, weight: FontWeight.w800, color: tone)])),
            ]),
            onTap: list[i].open,
            edge: line,
            pad: const EdgeInsets.all(6),
          ),
      ]);
    }

    return [
      Row(children: [
        Container(width: 44, height: 44, decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), gradient: LinearGradient(colors: [color, pink])), child: Icon(_bzIcons[_str(kind['icon'])] ?? Icons.auto_awesome_outlined, size: 20, color: Colors.white)),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [big(m.title, 19), muted(m.sub)])),
        profileButton(),
      ]),
      if (m.order case (final title, final day, final status))
        surface(
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(title, size: 16, weight: FontWeight.w800, color: Colors.white), text(day, size: 12, color: Colors.white70)])),
            pill(status, Colors.white24, Colors.white),
          ]),
          onTap: () => go('orders'),
          paint: LinearGradient(colors: [color, const Color(0xFF6366F1), pink]),
          pad: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
        ),
      shaded(
        m.photo,
        height: 250,
        round: BorderRadius.circular(30),
        onTap: m.cta?.$2,
        child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [
          big(m.head, 25, color: Colors.white),
          if (m.cta != null) ...[const SizedBox(height: 12), pill(m.cta!.$1, Colors.white, const Color(0xFF111111))],
        ]),
      ),
      if (m.quick.isNotEmpty) grid([for (final (label, run) in m.quick) surface(text(label, size: 11.5, weight: FontWeight.w800, align: TextAlign.center), onTap: run, radius: 18, edge: line, pad: const EdgeInsets.symmetric(vertical: 12, horizontal: 2))], m.quick.length),
      if (m.extra != null) m.extra!,
      if (m.cats.isNotEmpty) cats(m, (c, on_) => pill(c, on_ ? color : soft, on_ ? on : ink)),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: column(0)), const SizedBox(width: 10), Expanded(child: column(1))]),
    ];
  }

  // Obsidian: a private showroom. An arched window, then one piece at a time.
  List<Widget> obsidian(_BzModel m) {
    const cream = Color(0xFFFBF6EA);
    Widget rule() => Expanded(child: Container(height: 1, decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.transparent, color, Colors.transparent]))));
    final edges = BoxDecoration(border: Border(top: BorderSide(color: line), bottom: BorderSide(color: line)));
    return [
      Row(children: [
        rule(),
        Flexible(flex: 3, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: big(m.title, 18, title: true, align: TextAlign.center))),
        rule(),
        IconButton(onPressed: () => go('profile'), icon: Icon(Icons.person_outline, color: color, size: 20)),
      ]),
      shaded(
        m.photo,
        height: 370,
        round: const BorderRadius.only(topLeft: Radius.circular(180), topRight: Radius.circular(180), bottomLeft: Radius.circular(8), bottomRight: Radius.circular(8)),
        shade: const [Color(0x000A0907), Color(0xF20A0907)],
        onTap: m.cta?.$2,
        child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
          big(m.head, 27, color: cream, title: true, align: TextAlign.center),
          if (m.cta != null) ...[const SizedBox(height: 16), pill(m.cta!.$1, Colors.transparent, color, edge: color)],
          const SizedBox(height: 6),
        ]),
      ),
      if (m.order case (final title, final day, final status))
        InkWell(
          onTap: () => go('orders'),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 2),
            decoration: edges,
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(title, weight: FontWeight.w800), muted(day)])),
              big(status, 17, color: color, title: true),
            ]),
          ),
        ),
      if (m.quick.isNotEmpty) Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (final (label, run) in m.quick) Padding(padding: const EdgeInsets.symmetric(horizontal: 11), child: InkWell(onTap: run, child: text(label, size: 12.5, weight: FontWeight.w700, color: color)))]),
      if (m.extra != null) m.extra!,
      if (m.cats.isNotEmpty)
        cats(
          m,
          (c, on_) => Container(padding: const EdgeInsets.only(bottom: 5), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: on_ ? color : Colors.transparent, width: 2))), child: text(c, size: 15, color: on_ ? color : mut, title: true)),
          gap: 22,
        ),
      for (final it in m.items)
        InkWell(
          onTap: it.open,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            rounded(it.photo, height: 176, round: BorderRadius.circular(6)),
            const SizedBox(height: 10),
            big(it.name, 18, title: true, align: TextAlign.center),
            text(it.about, size: 11.5, color: mut, align: TextAlign.center),
            big(it.price, 18, color: color, title: true, align: TextAlign.center),
          ]),
        ),
    ];
  }

  // Ocean: a wave header, big snapping cards to swipe and a tidy list under them.
  List<Widget> ocean(_BzModel m) {
    const blue = Color(0xFF2563EB);
    return [
      Column(children: [
        ClipPath(
          clipper: _SvWave(),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 52),
            decoration: BoxDecoration(borderRadius: const BorderRadius.vertical(top: Radius.circular(34)), gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, blue])),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: text(m.title, size: 14, weight: FontWeight.w800, color: Colors.white)), profileButton(fill: Colors.white24, ink_: Colors.white, radius: 40)]),
              const SizedBox(height: 8),
              big(m.head, 26, color: Colors.white),
            ]),
          ),
        ),
        if (m.cta != null)
          Transform.translate(
            offset: const Offset(0, -16),
            child: surface(
              Row(children: [
                Expanded(child: text(m.cta!.$1, weight: FontWeight.w700, color: const Color(0xFF06232B))),
                Container(width: 40, height: 40, decoration: BoxDecoration(color: color, shape: BoxShape.circle), child: Icon(_bzIcons[_str(kind['icon'])] ?? Icons.arrow_forward, size: 18, color: const Color(0xFF06232B))),
              ]),
              onTap: m.cta!.$2,
              radius: 99,
              fill: Colors.white,
              pad: const EdgeInsets.fromLTRB(18, 8, 8, 8),
              shadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 22, offset: Offset(0, 10))],
            ),
          ),
      ]),
      if (m.quick.isNotEmpty)
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          for (final (label, run) in m.quick)
            InkWell(
              onTap: run,
              customBorder: const CircleBorder(),
              child: Container(width: 66, height: 66, alignment: Alignment.center, decoration: BoxDecoration(color: soft, shape: BoxShape.circle, border: Border.all(color: line)), child: text(label, size: 10.5, weight: FontWeight.w800, color: tone)),
            ),
        ]),
      if (m.order case (final title, final day, final status))
        surface(
          Row(children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle, boxShadow: [BoxShadow(color: color.withValues(alpha: .25), spreadRadius: 6)])),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(title, size: 14, weight: FontWeight.w800), muted('$status, $day')])),
          ]),
          onTap: () => go('orders'),
          radius: 30,
          edge: line,
          pad: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        ),
      if (m.extra != null) m.extra!,
      if (m.cats.isNotEmpty) cats(m, (c, on_) => pill(c, on_ ? color : Colors.transparent, on_ ? on : ink, edge: line)),
      if (m.items.isNotEmpty)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final it in m.items.take(5))
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: shaded(
                  it.photo,
                  width: 216,
                  height: 270,
                  round: BorderRadius.circular(34),
                  shade: const [Color(0x00031E2D), Color(0xED031E2D)],
                  onTap: it.open,
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [big(it.name, 17, color: Colors.white), const SizedBox(height: 7), pill(it.price.isEmpty ? 'View' : it.price, color, const Color(0xFF032420))]),
                ),
              ),
          ]),
        ),
      for (final it in m.items)
        surface(
          Row(children: [
            rounded(it.photo, width: 54, height: 54, round: BorderRadius.circular(54)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(it.name, size: 13, weight: FontWeight.w800), Text(it.about, maxLines: 1, overflow: TextOverflow.ellipsis, style: style(11.5, color: mut))])),
            const SizedBox(width: 8),
            text(it.price, size: 13, weight: FontWeight.w800, color: tone),
          ]),
          onTap: it.open,
          radius: 99,
          edge: line,
          pad: const EdgeInsets.fromLTRB(8, 8, 18, 8),
        ),
    ];
  }

  // Crystal: a clean store with search and white cards.
  List<Widget> crystal(_BzModel m) {
    const lift = [BoxShadow(color: Color(0x292547C2), blurRadius: 22, offset: Offset(0, 8))];
    Widget white(Widget child, {VoidCallback? onTap, EdgeInsets pad = const EdgeInsets.all(12)}) => surface(child, onTap: onTap, radius: 18, fill: Colors.white, pad: pad, shadow: lift);
    return [
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [big(m.title, 23), muted(m.sub)])),
          profileButton(fill: Colors.white),
        ]),
        const SizedBox(height: 12),
        field('q', 'Search'),
      ]),
      shaded(
        m.photo,
        height: 168,
        round: BorderRadius.circular(22),
        shade: const [Color(0xE00A143C), Color(0x260A143C)],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        onTap: m.cta?.$2,
        child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [
          FractionallySizedBox(widthFactor: .8, child: big(m.head, 19, color: Colors.white)),
          if (m.cta != null) ...[const SizedBox(height: 10), pill(m.cta!.$1, color, on)],
        ]),
      ),
      if (m.quick.isNotEmpty) white(Row(children: [for (final (label, run) in m.quick) Expanded(child: InkWell(onTap: run, child: Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: text(label, size: 12, weight: FontWeight.w800, color: color, align: TextAlign.center))))]), pad: EdgeInsets.zero),
      if (m.order case (final title, final day, final status))
        white(
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(title, size: 14, weight: FontWeight.w800), muted(day)])),
            pill(status, const Color(0xFFDCFCE7), const Color(0xFF166534)),
          ]),
          onTap: () => go('orders'),
          pad: const EdgeInsets.all(13),
        ),
      if (m.extra != null) m.extra!,
      if (m.cats.isNotEmpty) white(cats(m, (c, on_) => pill(c, on_ ? color : Colors.transparent, on_ ? on : mut), gap: 2), pad: const EdgeInsets.all(4)),
      ...pairs([
        for (final it in m.items)
          white(
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              rounded(it.photo, height: 112, round: BorderRadius.circular(13)),
              const SizedBox(height: 9),
              SizedBox(height: 36, child: text(it.name, size: 13, weight: FontWeight.w800)),
              text(it.price.isEmpty ? it.tag : it.price, size: 14.5, weight: FontWeight.w800, color: color),
            ]),
            onTap: it.open,
            pad: const EdgeInsets.all(7),
          ),
      ], 12),
    ];
  }

  // Rose silk: a boutique. A collage of arches and round pictures down a zig-zag.
  List<Widget> blush(_BzModel m) {
    Widget arch(String src, double height) => rounded(src, height: height, round: const BorderRadius.only(topLeft: Radius.circular(120), topRight: Radius.circular(120), bottomLeft: Radius.circular(18), bottomRight: Radius.circular(18)));
    return [
      Row(children: [
        const SizedBox(width: 42),
        Expanded(child: big(m.title, 24, title: true, align: TextAlign.center)),
        IconButton(onPressed: () => go('profile'), icon: Icon(Icons.person_outline, color: color)),
      ]),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(flex: 10, child: arch(m.shots[1], 175)),
        const SizedBox(width: 8),
        Expanded(flex: 17, child: arch(m.photo, 250)),
        const SizedBox(width: 8),
        Expanded(flex: 10, child: arch(m.shots[2], 175)),
      ]),
      Column(children: [
        big(m.head, 22, title: true, align: TextAlign.center),
        if (m.cta != null) ...[
          const SizedBox(height: 12),
          surface(text(m.cta!.$1, size: 13.5, weight: FontWeight.w700, color: Colors.white), onTap: m.cta!.$2, radius: 99, fill: color, pad: const EdgeInsets.symmetric(horizontal: 34, vertical: 13), shadow: [BoxShadow(color: color.withValues(alpha: .45), blurRadius: 20, offset: const Offset(0, 10))]),
        ],
      ]),
      if (m.quick.isNotEmpty) Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 8, children: [for (final (label, run) in m.quick) GestureDetector(onTap: run, child: pill(label, soft, tone))]),
      if (m.order case (final title, final day, final status))
        surface(
          Row(children: [
            Container(width: 52, height: 52, decoration: BoxDecoration(color: color, shape: BoxShape.circle), child: const Icon(Icons.schedule, color: Colors.white, size: 20)),
            const SizedBox(width: 13),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(title, size: 14, weight: FontWeight.w800), muted('$status, $day')])),
          ]),
          onTap: () => go('orders'),
          round: const BorderRadius.horizontal(left: Radius.circular(40), right: Radius.circular(24)),
          edge: line,
          pad: const EdgeInsets.all(12),
        ),
      if (m.extra != null) m.extra!,
      if (m.cats.isNotEmpty) Center(child: cats(m, (c, on_) => pill(c, on_ ? color : Colors.transparent, on_ ? Colors.white : ink, edge: color.withValues(alpha: .35)))),
      col([for (var i = 0; i < m.items.length; i++) zigzag(m.items[i], i)], gap: 16),
    ];
  }
}
