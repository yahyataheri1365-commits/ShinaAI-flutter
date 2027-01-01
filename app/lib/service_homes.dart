// The customer's home of a service app, laid out differently in each glass design. Mirrors web/src/ServiceHomes.jsx.
part of 'leaves.dart';

const _svHomes = ['aurora', 'obsidian', 'ocean', 'crystal', 'blush'];
const _svPink = Color(0xFFEC4899);

/// A section that rises into place when the home opens.
Widget _svRise(int i, Widget child) => TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 450 + 90 * (i > 4 ? 4 : i)),
      curve: Curves.easeOutCubic,
      builder: (_, t, c) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 16 * (1 - t)), child: c)),
      child: child,
    );

extension _SvHomes on _ServiceState {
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
  Widget shaded(int i, {required double height, required Widget child, required VoidCallback onTap, BorderRadius? round, List<Color> shade = const [Color(0x00000000), Color(0xE60B0A1C)], List<double>? stops, Alignment begin = Alignment.topCenter, Alignment end = Alignment.bottomCenter}) => pic(
        i,
        height: height,
        round: round ?? BorderRadius.circular(24),
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: LinearGradient(begin: begin, end: end, colors: shade, stops: stops)),
          child: Material(color: Colors.transparent, child: InkWell(onTap: onTap, child: child)),
        ),
      );

  Widget big(String v, double size, {Color? color, bool title = false, TextAlign? align}) => text(v, size: size, weight: title && serif != null ? FontWeight.w500 : FontWeight.w800, color: color, title: title, align: align);

  Widget avatar(Widget child, Gradient paint, {double size = 44, double radius = 16}) => Container(width: size, height: size, alignment: Alignment.center, decoration: BoxDecoration(gradient: paint, borderRadius: BorderRadius.circular(radius)), child: child);

  Widget glassHome(String design, String place, String first, _SvRow? next, List<_SvRow> services, _SvRow? offer, String rate, int count, void Function(_SvRow) pick) {
    final stage = next == null ? 0 : _n(next['stage']).toInt().clamp(0, steps.length - 1);
    final parts = switch (design) {
      'aurora' => aurora(place, first, next, stage, services, offer, rate, pick),
      'obsidian' => obsidian(place, first, next, stage, services, offer, rate, count, pick),
      'ocean' => ocean(place, first, next, stage, services, offer, pick),
      'crystal' => crystal(place, first, next, stage, services, offer, rate, count, pick),
      _ => blush(place, next, stage, services, offer, pick),
    };
    return col([for (var i = 0; i < parts.length; i++) _svRise(i, parts[i])], gap: 12);
  }

  // Aurora: the next booking as a boarding pass, then tiles of different sizes.
  List<Widget> aurora(String place, String first, _SvRow? next, int stage, List<_SvRow> services, _SvRow? offer, String rate, void Function(_SvRow) pick) {
    Widget notch(double? left, double? right) => Positioned(left: left, right: right, top: 0, child: Container(width: 18, height: 18, decoration: BoxDecoration(color: menu, shape: BoxShape.circle)));
    Widget small(int i) => i < services.length
        ? surface(
            Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [icon(_str(services[i]['icon']), size: 24), const SizedBox(height: 8), text(_str(services[i]['name']), size: 12.5, weight: FontWeight.w800), muted(_svMoney(services[i]['price']))]),
            onTap: () => pick(services[i]),
            edge: line,
          )
        : const SizedBox();
    return [
      Row(children: [
        avatar(text(initials(first), size: 14, weight: FontWeight.w800, color: Colors.white), LinearGradient(colors: [color, _svPink])),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [muted('Hello, $first'), big(place, 19)])),
        surface(Icon(Icons.person_outline, color: ink, size: 19), onTap: () => go('profile'), radius: 16, pad: const EdgeInsets.all(10), edge: line),
      ]),
      if (next != null)
        surface(
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [text('Your next visit', size: 12, color: Colors.white70), text(_svNice(next['day']), size: 12, color: Colors.white70)]),
                big(_str(next['slot']), 34, color: Colors.white),
                text(_str(next['title']), size: 14, weight: FontWeight.w700, color: Colors.white),
              ]),
            ),
            SizedBox(
              height: 18,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned(left: 16, right: 16, top: 8, child: Row(children: [for (var i = 0; i < 28; i++) Expanded(child: Container(height: 2, color: i.isEven ? Colors.white54 : Colors.transparent))])),
                notch(-9, null),
                notch(null, -9),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [for (var i = 0; i < steps.length; i++) Expanded(child: Container(height: 5, margin: EdgeInsets.only(left: i == 0 ? 0 : 5), decoration: BoxDecoration(color: i <= stage ? Colors.white : Colors.white30, borderRadius: BorderRadius.circular(5))))]),
                const SizedBox(height: 8),
                text(steps[stage], size: 12, color: Colors.white),
              ]),
            ),
          ]),
          onTap: () => go('bookings'),
          radius: 28,
          pad: EdgeInsets.zero,
          paint: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, const Color(0xFF6366F1), _svPink]),
          shadow: [BoxShadow(color: color.withValues(alpha: .45), blurRadius: 26, offset: const Offset(0, 14))],
        )
      else
        shaded(
          0,
          height: 210,
          round: BorderRadius.circular(28),
          onTap: () => go('book'),
          child: Padding(padding: const EdgeInsets.all(18), child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [big(_str(kind['head']), 24, color: Colors.white), text('${kind['action']}', size: 13, color: Colors.white)])),
        ),
      if (services.isNotEmpty)
        SizedBox(
          height: 236,
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              flex: 23,
              child: shaded(
                1,
                height: 236,
                onTap: () => pick(services.first),
                child: Padding(padding: const EdgeInsets.all(13), child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [big(_str(services.first['name']), 16, color: Colors.white), text(_svMoney(services.first['price']), size: 13, color: Colors.white70)])),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(flex: 20, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: small(1)), const SizedBox(height: 10), Expanded(child: small(2))])),
          ]),
        ),
      for (final x in services.skip(3))
        surface(
          Row(children: [
            avatar(icon(_str(x['icon'])), LinearGradient(colors: [soft, soft]), size: 42, radius: 14),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(_str(x['name']), size: 13, weight: FontWeight.w800), muted(_str(x['about']))])),
            text(_svMoney(x['price']), weight: FontWeight.w800),
          ]),
          onTap: () => pick(x),
          radius: 20,
          edge: line,
        ),
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(flex: 10, child: surface(Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [big(rate, 26, color: tone), muted('Customer rating')]), onTap: () => go('reviews'), radius: 22, edge: line)),
          if (offer != null) ...[
            const SizedBox(width: 10),
            Expanded(
              flex: 14,
              child: surface(
                Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [big('${offer['percent']}% off', 22, color: Colors.white), text('Code ${offer['code']}', size: 12, color: Colors.white)]),
                onTap: () => go('offers'),
                radius: 22,
                paint: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_svPink, color]),
              ),
            ),
          ],
        ]),
      ),
    ];
  }

  // Obsidian: a hotel concierge. One large picture, then a price card set like a menu.
  List<Widget> obsidian(String place, String first, _SvRow? next, int stage, List<_SvRow> services, _SvRow? offer, String rate, int count, void Function(_SvRow) pick) {
    const cream = Color(0xFFFBF6EA);
    Widget rule() => Expanded(child: Container(height: 1, decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.transparent, color, Colors.transparent]))));
    Widget dots() => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Row(children: [for (var i = 0; i < 24; i++) Expanded(child: Container(height: 2, margin: const EdgeInsets.symmetric(horizontal: 1), color: i.isEven ? line : Colors.transparent))])));
    return [
      shaded(
        0,
        height: 390,
        round: const BorderRadius.only(topLeft: Radius.circular(6), topRight: Radius.circular(6), bottomLeft: Radius.circular(180), bottomRight: Radius.circular(180)),
        shade: const [Color(0xBF0A0907), Color(0x1A0A0907), Color(0xF00A0907)],
        stops: const [0, .35, 1],
        onTap: () => go('book'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 34),
          child: Column(children: [
            Row(children: [rule(), Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: big(place, 17, color: cream, title: true)), rule()]),
            const Spacer(),
            big(_str(kind['head']), 27, color: cream, title: true, align: TextAlign.center),
            const SizedBox(height: 16),
            Container(padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 11), decoration: BoxDecoration(border: Border.all(color: color), borderRadius: BorderRadius.circular(99)), child: text('${kind['action']}', size: 13, weight: FontWeight.w700, color: color)),
          ]),
        ),
      ),
      InkWell(
        onTap: () => go(next != null ? 'bookings' : 'profile'),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 2),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: line), bottom: BorderSide(color: line))),
          child: Row(children: [
            next != null ? big(_str(next['slot']), 30, color: color, title: true) : Icon(Icons.person_outline, color: color, size: 26),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(next != null ? _str(next['title']) : 'Welcome, $first', weight: FontWeight.w800), muted(next != null ? '${_svNice(next['day'])}, ${steps[stage]}' : 'Your details and visits')])),
            Icon(Icons.arrow_forward, size: 17, color: ink),
          ]),
        ),
      ),
      col([
        big('Services', 21, title: true, align: TextAlign.center),
        for (final x in services)
          InkWell(
            onTap: () => pick(x),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [big(_str(x['name']), 16.5, title: true), dots(), big(_svMoney(x['price']), 17, color: color, title: true)]),
                muted(_str(x['about'])),
              ]),
            ),
          ),
      ], gap: 2),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 1; i <= 3; i++) ...[
          if (i > 1) const SizedBox(width: 8),
          Expanded(child: pic(i, height: i == 2 ? 172 : 130, round: const BorderRadius.only(topLeft: Radius.circular(80), topRight: Radius.circular(80), bottomLeft: Radius.circular(6), bottomRight: Radius.circular(6)))),
        ],
      ]),
      if (offer != null)
        surface(
          Column(children: [big('${offer['title']}', 21, color: const Color(0xFF231803), title: true, align: TextAlign.center), text('${offer['percent']}% off with code ${offer['code']}', size: 12.5, color: const Color(0xFF231803))]),
          onTap: () => go('offers'),
          radius: 8,
          pad: const EdgeInsets.all(18),
          paint: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF8A6A2F), Color(0xFFF1D9A0), Color(0xFFA57C33)]),
        ),
      InkWell(onTap: () => go('reviews'), child: text('$rate rating, $count reviews', size: 11.5, color: mut, align: TextAlign.center)),
    ];
  }

  // Ocean: a wave of colour, round service buttons and wide picture cards.
  List<Widget> ocean(String place, String first, _SvRow? next, int stage, List<_SvRow> services, _SvRow? offer, void Function(_SvRow) pick) {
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
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                text('Hello, $first', size: 12.5, color: Colors.white),
                surface(const Icon(Icons.person_outline, color: Colors.white, size: 18), onTap: () => go('profile'), radius: 38, fill: Colors.white24, pad: const EdgeInsets.all(10)),
              ]),
              const SizedBox(height: 8),
              big(_str(kind['head']), 27, color: Colors.white),
              text(place, size: 12.5, color: Colors.white70),
            ]),
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -16),
          child: surface(
            Row(children: [
              Expanded(child: text('${kind['action']}', weight: FontWeight.w700, color: const Color(0xFF06232B))),
              Container(width: 40, height: 40, decoration: BoxDecoration(color: color, shape: BoxShape.circle), child: const Icon(Icons.arrow_forward, size: 18, color: Color(0xFF06232B))),
            ]),
            onTap: () => go('book'),
            radius: 99,
            fill: Colors.white,
            pad: const EdgeInsets.fromLTRB(18, 8, 8, 8),
            shadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 22, offset: Offset(0, 10))],
          ),
        ),
      ]),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final x in services)
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: GestureDetector(
                onTap: () => pick(x),
                child: SizedBox(
                  width: 74,
                  child: Column(children: [
                    Container(width: 66, height: 66, decoration: BoxDecoration(color: soft, shape: BoxShape.circle, border: Border.all(color: line)), child: Center(child: icon(_str(x['icon']), size: 27))),
                    const SizedBox(height: 6),
                    text(_str(x['name']), size: 10.5, weight: FontWeight.w700, align: TextAlign.center),
                  ]),
                ),
              ),
            ),
        ]),
      ),
      if (next != null)
        surface(
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            text(_str(next['title']), size: 15, weight: FontWeight.w800),
            muted('${_svNice(next['day'])} at ${next['slot']}'),
            const SizedBox(height: 14),
            Row(children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0) Expanded(child: Container(height: 3, color: i <= stage ? color : line)),
                Container(width: 14, height: 14, decoration: BoxDecoration(color: i <= stage ? color : line, shape: BoxShape.circle, boxShadow: i == stage ? [BoxShadow(color: color.withValues(alpha: .45), spreadRadius: 5)] : null)),
              ],
            ]),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (var i = 0; i < steps.length; i++) text(steps[i], size: 10, weight: i == stage ? FontWeight.w800 : FontWeight.w500, color: i == stage ? tone : mut)]),
          ]),
          onTap: () => go('bookings'),
          radius: 30,
          edge: line,
          pad: const EdgeInsets.all(18),
        ),
      for (var i = 0; i < services.length && i < 4; i++)
        shaded(
          i,
          height: 142,
          round: BorderRadius.circular(30),
          shade: const [Color(0xE6031E2D), Color(0x1A031E2D)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          onTap: () => pick(services[i]),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [big(_str(services[i]['name']), 18, color: Colors.white), text(_str(services[i]['about']), size: 12, color: Colors.white70)])),
              Container(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7), decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99)), child: text(_svMoney(services[i]['price']), size: 13, weight: FontWeight.w800, color: const Color(0xFF032420))),
            ]),
          ),
        ),
      if (offer != null)
        surface(
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [text('${offer['percent']}% off your booking', size: 13, weight: FontWeight.w800), text('${offer['code']}', size: 13, weight: FontWeight.w800, color: tone)]),
          onTap: () => go('offers'),
          radius: 99,
          edge: line,
          pad: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        ),
    ];
  }

  // Crystal: a clean store with search and a two-column grid.
  List<Widget> crystal(String place, String first, _SvRow? next, int stage, List<_SvRow> services, _SvRow? offer, String rate, int count, void Function(_SvRow) pick) {
    const soft = [BoxShadow(color: Color(0x292547C2), blurRadius: 22, offset: Offset(0, 8))];
    Widget white(Widget child, {VoidCallback? onTap, EdgeInsets pad = const EdgeInsets.all(12)}) => surface(child, onTap: onTap, radius: 18, fill: Colors.white, pad: pad, shadow: soft);
    final find = box('find').toLowerCase();
    final found = [for (final x in services) if (_str(x['name']).toLowerCase().contains(find)) x];
    final cheapest = services.isEmpty ? '-' : _svMoney(services.map((s) => _n(s['price'])).reduce((a, b) => a < b ? a : b));
    final figures = [(rate, count == 0 ? 'Rating' : '$count reviews'), ('${services.length}', 'Services'), (cheapest, 'Starts at')];
    return [
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [big(place, 23), muted('What can we do for you, $first?')])),
          white(Icon(Icons.person_outline, color: ink, size: 19), onTap: () => go('profile')),
        ]),
        const SizedBox(height: 12),
        field('find', 'Search services'),
      ]),
      if (next != null)
        white(
          Row(children: [
            Container(
              width: 58,
              height: 62,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                big('${DateTime.tryParse(_str(next['day']))?.day ?? ''}', 22, color: Colors.white),
                text(_svMonths[(DateTime.tryParse(_str(next['day']))?.month ?? 1) - 1], size: 11, color: Colors.white),
              ]),
            ),
            const SizedBox(width: 13),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(_str(next['title']), size: 14, weight: FontWeight.w800), muted(_str(next['slot']))])),
            Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6), decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(99)), child: text(steps[stage], size: 11, weight: FontWeight.w800, color: const Color(0xFF166534))),
          ]),
          onTap: () => go('bookings'),
          pad: const EdgeInsets.all(10),
        ),
      white(Row(children: [for (final f in figures) Expanded(child: Column(children: [big(f.$1, 17), muted(f.$2)]))])),
      for (var at = 0; at < found.length; at += 2)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var i = at; i < at + 2; i++) ...[
            if (i > at) const SizedBox(width: 12),
            Expanded(
              child: i < found.length
                  ? white(
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        pic(services.indexOf(found[i]), height: 112, round: BorderRadius.circular(13)),
                        const SizedBox(height: 9),
                        SizedBox(height: 36, child: text(_str(found[i]['name']), size: 13, weight: FontWeight.w800)),
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          big(_svMoney(found[i]['price']), 15),
                          Container(width: 30, height: 30, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.add, size: 19, color: Colors.white)),
                        ]),
                      ]),
                      onTap: () => pick(found[i]),
                      pad: const EdgeInsets.all(7),
                    )
                  : const SizedBox(),
            ),
          ],
        ]),
      if (found.isEmpty && find.isNotEmpty) text('No service matches “${box('find')}”', size: 11.5, color: mut, align: TextAlign.center),
      if (offer != null)
        surface(
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text('${offer['title']}', size: 15, weight: FontWeight.w800), muted('${offer['percent']}% off')])),
            text('${offer['code']}', weight: FontWeight.w800, color: color),
          ]),
          onTap: () => go('offers'),
          radius: 18,
          edge: color,
          fill: Colors.transparent,
          pad: const EdgeInsets.all(15),
        ),
    ];
  }

  // Rose silk: a boutique. An arched picture, a ring for progress and a zig-zag list.
  List<Widget> blush(String place, _SvRow? next, int stage, List<_SvRow> services, _SvRow? offer, void Function(_SvRow) pick) {
    Widget line_(_SvRow x, int i) {
      final odd = i.isOdd;
      const big_ = Radius.circular(46), tip = Radius.circular(14);
      final parts = [
        pic(i + 1, width: 92, height: 92, round: BorderRadius.only(topLeft: big_, topRight: big_, bottomLeft: odd ? big_ : tip, bottomRight: odd ? tip : big_)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: odd ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
            big(_str(x['name']), 17, title: true),
            muted(_str(x['about'])),
            text(_svMoney(x['price']), size: 15, weight: FontWeight.w800, color: tone),
          ]),
        ),
      ];
      return InkWell(onTap: () => pick(x), child: Row(children: odd ? parts.reversed.toList() : parts));
    }

    return [
      Column(children: [
        big(place, 25, title: true, align: TextAlign.center),
        const SizedBox(height: 12),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(border: Border.all(color: color.withValues(alpha: .35)), borderRadius: const BorderRadius.only(topLeft: Radius.circular(200), topRight: Radius.circular(200), bottomLeft: Radius.circular(24), bottomRight: Radius.circular(24))),
          child: pic(0, height: 276, round: const BorderRadius.only(topLeft: Radius.circular(200), topRight: Radius.circular(200), bottomLeft: Radius.circular(18), bottomRight: Radius.circular(18))),
        ),
        const SizedBox(height: 14),
        big(_str(kind['head']), 22, title: true, align: TextAlign.center),
        const SizedBox(height: 12),
        surface(text('${kind['action']}', size: 13.5, weight: FontWeight.w700, color: Colors.white), onTap: () => go('book'), radius: 99, fill: color, pad: const EdgeInsets.symmetric(horizontal: 34, vertical: 13), shadow: [BoxShadow(color: color.withValues(alpha: .45), blurRadius: 20, offset: const Offset(0, 10))]),
      ]),
      if (next != null)
        surface(
          Row(children: [
            SizedBox(
              width: 68,
              height: 68,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox.expand(child: CircularProgressIndicator(value: (stage + 1) / steps.length, strokeWidth: 6, color: color, backgroundColor: color.withValues(alpha: .15))),
                big('${stage + 1}/${steps.length}', 15, title: true),
              ]),
            ),
            const SizedBox(width: 15),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(_str(next['title']), size: 14, weight: FontWeight.w800), muted('${steps[stage]}, ${_svNice(next['day'])} at ${next['slot']}')])),
          ]),
          onTap: () => go('bookings'),
          radius: 28,
          edge: line,
          pad: const EdgeInsets.all(15),
        ),
      col([for (var i = 0; i < services.length; i++) line_(services[i], i)], gap: 16),
      if (offer != null)
        surface(
          Row(children: [
            Container(width: 66, height: 66, alignment: Alignment.center, decoration: BoxDecoration(color: color, shape: BoxShape.circle), child: big('${offer['percent']}%', 19, color: Colors.white, title: true)),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [big('${offer['title']}', 16, title: true), muted('Use code ${offer['code']}')])),
          ]),
          onTap: () => go('offers'),
          round: const BorderRadius.horizontal(left: Radius.circular(50), right: Radius.circular(24)),
          fill: soft,
        ),
    ];
  }
}

/// The wave along the bottom of the Ocean header.
class _SvWave extends CustomClipper<Path> {
  @override
  Path getClip(Size s) {
    final w = s.width / 360, b = s.height - 40;
    return Path()
      ..lineTo(s.width, 0)
      ..lineTo(s.width, b + 14)
      ..cubicTo(290 * w, b + 52, 210 * w, b - 6, 130 * w, b + 20)
      ..cubicTo(80 * w, b + 38, 35 * w, b + 40, 0, b + 24)
      ..close();
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
