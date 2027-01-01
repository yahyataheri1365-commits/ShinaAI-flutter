// The home of a learning app, laid out differently in each of the five designs. Mirrors web/src/EduHomes.jsx.
part of 'leaves.dart';

const _edCovers = [Color(0xFF0F9D8A), Color(0xFFE0527A), Color(0xFFD9822B), Color(0xFF3B6FE0), Color(0xFF8A52D1)];
const _edBooks = [Color(0xFF7C3A2D), Color(0xFF1F4E5F), Color(0xFF4D5B31), Color(0xFF6B4C7A), Color(0xFF8A6423), Color(0xFF2F3E66)];
const _edFills = [Color(0xFFFFD84D), Color(0xFFFF9EC4), Color(0xFF8EE3C8), Color(0xFFA9C8FF), Color(0xFFFFB469)];
const _edPink = Color(0xFFEC4899), _edCyan = Color(0xFF67E8F9), _edViolet = Color(0xFFA855F7);

class _EdItem {
  const _EdItem(this.title, this.about, this.chip, this.open);
  final String title, about, chip;
  final VoidCallback open;
}

class _EdSession {
  const _EdSession(this.title, this.sub, this.done, this.tick, this.open);
  final String title, sub;
  final bool done;
  final VoidCallback tick, open;
}

/// What a home shows: a catalogue of courses, quizzes, decks or books, or the week of a study planner.
class _EdModel {
  const _EdModel({required this.big, required this.label, this.stats = const [], this.find = '', this.tags = const [], this.items = const [], this.days = false, this.sessions = const []});
  final String big, label, find;
  final List<(String, String)> stats;
  final List<String> tags;
  final List<_EdItem> items;
  final bool days;
  final List<_EdSession> sessions;
}

extension _EdHomes on _EduState {
  Widget edHome(_EdModel m) {
    final parts = switch (_str(d['id'])) {
      'mono' => edMono(m),
      'midnight' => edMidnight(m),
      'paper' => edPaper(m),
      'pop' => edPop(m),
      _ => edAurora(m),
    };
    return col([for (var i = 0; i < parts.length; i++) _svRise(i, parts[i])], gap: 13);
  }

  // ---- pieces ----

  IconData get edIcon => _tlIcons[_str(kind['icon'])] ?? Icons.menu_book_outlined;

  /// Anything you can tap, with its own shape and paint.
  Widget tap(Widget child, {VoidCallback? onTap, BoxDecoration? look, EdgeInsets pad = const EdgeInsets.all(14)}) {
    final decoration = look ?? const BoxDecoration();
    final r = decoration.borderRadius?.resolve(TextDirection.ltr);
    return DecoratedBox(
      decoration: decoration,
      child: Material(type: MaterialType.transparency, child: InkWell(borderRadius: r, onTap: onTap, child: Padding(padding: pad, child: child))),
    );
  }

  BoxDecoration card_(Color fill, {double r = 20, Color? edge, double width = 1, List<BoxShadow>? shadow, Gradient? paint}) => BoxDecoration(color: paint == null ? fill : null, gradient: paint, borderRadius: BorderRadius.circular(r), border: edge == null ? null : Border.all(color: edge, width: width), boxShadow: shadow);

  Widget disc(double size, {Color? fill, Color? ink_, Color? edge, double r = 99, double icon = 20, Gradient? paint}) => Container(
        width: size,
        height: size,
        decoration: card_(fill ?? soft, r: r, edge: edge, width: 1.5, paint: paint),
        child: Icon(edIcon, size: icon, color: ink_ ?? tone),
      );

  Widget big(String v, double size, {Color? color, bool title = false, TextAlign? align, double spacing = 0}) => Text(v, textAlign: align, style: style(size, weight: title && serif != null ? FontWeight.w500 : FontWeight.w800, color: color, title: title).copyWith(letterSpacing: spacing, height: 1.15));

  Widget search(_EdModel m, BoxDecoration look) => Container(
        decoration: look,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TextField(
          controller: ctl('q'),
          onChanged: (_) => redraw(),
          style: style(13.5),
          decoration: InputDecoration(hintText: m.find, hintStyle: style(13, color: mut), border: InputBorder.none, isDense: true, contentPadding: const EdgeInsets.symmetric(vertical: 13)),
        ),
      );

  Widget tags(_EdModel m, Widget Function(String label, bool on) look) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(bottom: 3),
        child: Row(children: [
          for (final t in m.tags) Padding(padding: const EdgeInsets.only(right: 8), child: GestureDetector(onTap: () => setTag(t), child: look(t, t == tag))),
        ]),
      );

  Widget chip(String label, {Color? fill, Color? ink_, Color? edge, double width = 1, List<BoxShadow>? shadow, double size = 12}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: card_(fill ?? Colors.transparent, r: 99, edge: edge, width: width, shadow: shadow),
        child: text(label, size: size, weight: FontWeight.w800, color: ink_),
      );

  /// The seven days of a study planner.
  Widget days(Widget Function(String week, int number, bool on) look, {double gap = 6}) => Row(children: [
        for (var n = 0; n < 7; n++) ...[
          if (n > 0) SizedBox(width: gap),
          Expanded(child: GestureDetector(onTap: () => setDay(_tlDay(n)), child: look(_tlWeek[DateTime.parse(_tlDay(n)).weekday - 1], DateTime.parse(_tlDay(n)).day, day == _tlDay(n)))),
        ],
      ]);

  Widget dayText(String week, int number, Color color) => Column(mainAxisSize: MainAxisSize.min, children: [text(week, size: 10.5, color: color), text('$number', size: 16, weight: FontWeight.w800, color: color)]);

  /// One planned session; the box ticks it off, the words open it.
  Widget session(_EdSession t, Color tick, {Color? words}) => Row(children: [
        InkWell(
          onTap: t.tick,
          customBorder: const CircleBorder(),
          child: Container(width: 28, height: 28, decoration: BoxDecoration(shape: BoxShape.circle, color: t.done ? tick : Colors.transparent, border: Border.all(color: tick, width: 2)), child: t.done ? Icon(Icons.check, size: 16, color: paper) : null),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: t.open,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.title, style: style(14, weight: FontWeight.w800, color: (words ?? ink).withValues(alpha: t.done ? .55 : 1)).copyWith(decoration: t.done ? TextDecoration.lineThrough : null)),
              text(t.sub, size: 11.5, color: (words ?? ink).withValues(alpha: .65)),
            ]),
          ),
        ),
      ]);

  // Aurora: a glowing banner, then a wall of colourful covers.
  List<Widget> edAurora(_EdModel m) {
    BoxDecoration soft_([double r = 22]) => card_(panel, r: r, shadow: const [BoxShadow(color: Color(0x1F1E1B4B), blurRadius: 24, offset: Offset(0, 12))]);
    final rest = m.items.skip(1).toList();
    Widget cover(_EdItem u, Color c) => tap(
          SizedBox(
            height: 120,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              disc(40, fill: Colors.white24, ink_: Colors.white, r: 14),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(u.title, size: 14, weight: FontWeight.w800, color: Colors.white), Text(u.chip.isEmpty ? u.about : u.chip, maxLines: 1, overflow: TextOverflow.ellipsis, style: style(11, color: Colors.white70))]),
            ]),
          ),
          onTap: u.open,
          look: card_(c, paint: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c, Color.lerp(c, const Color(0xFF0B0B18), .45)!]), r: 24),
        );
    return [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: card_(color, r: 30, paint: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, deep, _edPink]), shadow: [BoxShadow(color: color.withValues(alpha: .45), blurRadius: 30, offset: const Offset(0, 14))]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          text(place, size: 12.5, color: Colors.white70),
          const SizedBox(height: 6),
          big(m.big, 38, color: Colors.white),
          text(m.label, size: 13, color: Colors.white),
          if (m.stats.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(children: [
              for (var i = 0; i < m.stats.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9), decoration: card_(Colors.white24, r: 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [big(m.stats[i].$1, 18, color: Colors.white), text(m.stats[i].$2, size: 11, color: Colors.white)]))),
              ],
            ]),
          ],
        ]),
      ),
      if (m.days) days((w, n, on) => Container(padding: const EdgeInsets.symmetric(vertical: 8), decoration: on ? card_(color, r: 16) : soft_(16), child: dayText(w, n, on ? Colors.white : ink))) else search(m, soft_(99)),
      if (m.tags.isNotEmpty) tags(m, (t, on) => chip(t, fill: on ? ink : panel, ink_: on ? paper : ink)),
      for (final t in m.sessions) Container(padding: const EdgeInsets.all(14), decoration: soft_(), child: session(t, color)),
      if (m.items.isNotEmpty)
        tap(
          Row(children: [
            disc(76, paint: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, _edPink]), ink_: Colors.white, r: 18, icon: 34),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(m.items.first.title, size: 16, weight: FontWeight.w800), muted(m.items.first.about)])),
          ]),
          onTap: m.items.first.open,
          look: soft_(),
          pad: const EdgeInsets.all(12),
        ),
      for (var i = 0; i < rest.length; i += 2)
        Row(children: [
          Expanded(child: cover(rest[i], _edCovers[i % _edCovers.length])),
          const SizedBox(width: 12),
          Expanded(child: i + 1 < rest.length ? cover(rest[i + 1], _edCovers[(i + 1) % _edCovers.length]) : const SizedBox()),
        ]),
    ];
  }

  // Mono: an editorial index. Type does all the work.
  List<Widget> edMono(_EdModel m) {
    BoxDecoration under(Color c, [double w = 1]) => BoxDecoration(border: Border(bottom: BorderSide(color: c, width: w)));
    return [
      Container(
        padding: const EdgeInsets.only(bottom: 14),
        decoration: under(ink, 3),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          text(place, size: 14, weight: FontWeight.w800),
          const SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            big(m.big, 72, spacing: -3),
            const SizedBox(width: 12),
            Flexible(child: Padding(padding: const EdgeInsets.only(bottom: 6), child: text(m.label, size: 13, weight: FontWeight.w700))),
          ]),
        ]),
      ),
      if (m.stats.isNotEmpty)
        Container(
          padding: const EdgeInsets.only(bottom: 11),
          decoration: under(line),
          child: Row(children: [for (final (v, l) in m.stats) Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [big(v, 22, color: color), muted(l)]))]),
        ),
      if (m.days)
        days((w, n, on) => Container(padding: const EdgeInsets.symmetric(vertical: 8), decoration: under(on ? color : Colors.transparent, 3), child: dayText(w, n, on ? ink : mut)), gap: 0)
      else
        Container(decoration: under(ink, 1.5), child: search(m, const BoxDecoration())),
      if (m.tags.isNotEmpty) tags(m, (t, on) => Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4), color: on ? ink : null, child: text(t, size: 13, weight: FontWeight.w800, color: on ? paper : mut))),
      col([
        for (final t in m.sessions) Container(padding: const EdgeInsets.symmetric(vertical: 15), decoration: under(line), child: session(t, color)),
        for (final u in m.items)
          tap(
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [big(u.title, 21, spacing: -.5), const SizedBox(height: 4), muted([u.chip, u.about].where((x) => x.isNotEmpty).join(', '))])),
              const SizedBox(width: 14),
              disc(40, fill: Colors.transparent, ink_: ink, edge: ink, icon: 18),
            ]),
            onTap: u.open,
            look: under(line),
            pad: const EdgeInsets.symmetric(vertical: 17),
          ),
      ], gap: 0),
    ];
  }

  // Midnight: a glowing ring, cards you swipe and quiet rows.
  List<Widget> edMidnight(_EdModel m) {
    BoxDecoration glass([double r = 20]) => card_(panel, r: r, edge: color.withValues(alpha: .25));
    return [
      Column(children: [
        text(place, size: 15, weight: FontWeight.w800),
        const SizedBox(height: 16),
        Container(
          width: 176,
          height: 176,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: SweepGradient(colors: [color, const Color(0xFF22D3EE), _edViolet, color]), boxShadow: [BoxShadow(color: color.withValues(alpha: .6), blurRadius: 50)]),
          child: Container(
            decoration: BoxDecoration(shape: BoxShape.circle, color: paper),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [big(m.big, 40), const SizedBox(height: 4), SizedBox(width: 110, child: text(m.label, size: 11.5, color: mut, align: TextAlign.center))]),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(alignment: WrapAlignment.center, spacing: 10, children: [
          for (final (v, l) in m.stats)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
              decoration: glass(99),
              child: Text.rich(TextSpan(children: [TextSpan(text: '$v ', style: style(12, weight: FontWeight.w800, color: _edCyan)), TextSpan(text: l, style: style(12))])),
            ),
        ]),
      ]),
      if (m.days) days((w, n, on) => Container(padding: const EdgeInsets.symmetric(vertical: 10), decoration: on ? card_(color, r: 99, shadow: [BoxShadow(color: color, blurRadius: 18)]) : glass(99), child: dayText(w, n, on ? Colors.white : ink))) else search(m, glass(99)),
      if (m.tags.isNotEmpty) tags(m, (t, on) => chip(t, ink_: on ? ink : mut, edge: on ? color : line, shadow: on ? [BoxShadow(color: color.withValues(alpha: .35), blurRadius: 14)] : null)),
      for (final t in m.sessions) Container(padding: const EdgeInsets.all(14), decoration: glass(), child: session(t, color)),
      if (m.items.isNotEmpty)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (var i = 0; i < m.items.length && i < 4; i++)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: tap(
                  SizedBox(
                    width: 150,
                    height: 198,
                    child: Stack(children: [
                      Positioned(top: -14, right: -18, child: Icon(edIcon, size: 120, color: Colors.white.withValues(alpha: .2))),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [
                        text(m.items[i].title, size: 17, weight: FontWeight.w800, color: Colors.white),
                        const SizedBox(height: 5),
                        Text(m.items[i].chip.isEmpty ? m.items[i].about : m.items[i].chip, maxLines: 2, overflow: TextOverflow.ellipsis, style: style(11.5, color: Colors.white70)),
                      ]),
                    ]),
                  ),
                  onTap: m.items[i].open,
                  look: card_(panel, r: 28, edge: i == 0 ? color : _edCovers[(i - 1) % _edCovers.length], paint: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [i == 0 ? color : _edCovers[(i - 1) % _edCovers.length], const Color(0xFF07070F)])),
                  pad: const EdgeInsets.all(16),
                ),
              ),
          ]),
        ),
      for (final u in m.items)
        tap(
          Row(children: [
            disc(44, fill: color.withValues(alpha: .33), ink_: Colors.white, r: 14),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(u.title, weight: FontWeight.w800), Text(u.about, maxLines: 1, overflow: TextOverflow.ellipsis, style: style(11.5, color: mut))])),
            Icon(Icons.play_arrow_rounded, size: 18, color: ink),
          ]),
          onTap: u.open,
          look: glass(),
          pad: const EdgeInsets.all(11),
        ),
    ];
  }

  // Paper: a library. Books stand on wooden shelves.
  List<Widget> edPaper(_EdModel m) {
    Widget book(_EdItem u, int at, double height) => SizedBox(
          height: height,
          child: tap(
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Expanded(child: Text(u.title, overflow: TextOverflow.fade, style: style(13.5, color: const Color(0xFFFBF3E2), title: true))),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.only(top: 6),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0x80FBF3E2)))),
                child: u.chip.isEmpty ? Icon(edIcon, size: 16, color: const Color(0xFFFBF3E2)) : Text(u.chip, maxLines: 1, overflow: TextOverflow.ellipsis, style: style(10, color: const Color(0xFFFBF3E2))),
              ),
            ]),
            onTap: u.open,
            look: BoxDecoration(
              gradient: LinearGradient(colors: [Color.lerp(_edBooks[at % _edBooks.length], Colors.black, .35)!, Color.lerp(_edBooks[at % _edBooks.length], Colors.white, .18)!, _edBooks[at % _edBooks.length]], stops: const [0, .08, .14]),
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(3), right: Radius.circular(10)),
              boxShadow: const [BoxShadow(color: Color(0x553C280A), blurRadius: 8, offset: Offset(5, 3))],
            ),
            pad: const EdgeInsets.fromLTRB(13, 12, 9, 10),
          ),
        );
    return [
      Container(
        padding: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: line))),
        child: Column(children: [
          big(place, 27, title: true, align: TextAlign.center),
          const SizedBox(height: 6),
          text('${m.big} ${m.label}', size: 14, color: mut, title: true, align: TextAlign.center),
          if (m.stats.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (final (v, l) in m.stats) Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: Column(children: [big(v, 24, color: color, title: true), muted(l)]))]),
          ],
        ]),
      ),
      if (m.days)
        days((w, n, on) => Container(padding: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(color: on ? color : panel, border: Border.all(color: line), borderRadius: const BorderRadius.vertical(top: Radius.circular(24), bottom: Radius.circular(4))), child: dayText(w, n, on ? Colors.white : ink)))
      else
        search(m, card_(panel, r: 6, edge: line)),
      if (m.tags.isNotEmpty) tags(m, (t, on) => Container(padding: const EdgeInsets.fromLTRB(4, 2, 4, 4), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: on ? color : Colors.transparent, width: 2))), child: text(t, size: 14, color: on ? ink : mut, title: true))),
      for (final t in m.sessions)
        Container(
          decoration: card_(panel, r: 4, edge: line),
          child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13), decoration: BoxDecoration(border: Border(left: BorderSide(color: color, width: 6))), child: session(t, color)),
        ),
      for (var at = 0; at < m.items.length; at += 3)
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: at + i < m.items.length ? book(m.items[at + i], at + i, const [164.0, 150.0, 172.0][(i + at ~/ 3) % 3]) : const SizedBox()),
              ],
            ]),
          ),
          Container(height: 11, decoration: card_(panel, r: 3, paint: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFB98D55), Color(0xFF7E5A2E)]), shadow: const [BoxShadow(color: Color(0x663C280A), blurRadius: 10, offset: Offset(0, 8))])),
        ]),
    ];
  }

  // Pop: loud blocks, thick lines and hard shadows.
  List<Widget> edPop(_EdModel m) {
    BoxDecoration hard(Color fill, {double r = 16, bool lift = true}) => card_(fill, r: r, edge: ink, width: 2.5, shadow: lift ? [BoxShadow(color: ink, offset: const Offset(4, 4))] : null);
    Widget side(Widget child) => Padding(padding: const EdgeInsets.only(right: 5, bottom: 4), child: child);
    return [
      side(Container(
        padding: const EdgeInsets.all(18),
        decoration: hard(color, r: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          chip(place, fill: Colors.white, ink_: ink, edge: ink, width: 2),
          const SizedBox(height: 12),
          big(m.big, 54, color: Colors.white, spacing: -2),
          text(m.label, size: 14, weight: FontWeight.w800, color: Colors.white),
        ]),
      )),
      if (m.stats.isNotEmpty)
        side(Row(children: [
          for (var i = 0; i < m.stats.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(
              child: Transform.rotate(
                angle: i.isEven ? -.025 : .025,
                child: Container(padding: const EdgeInsets.all(12), decoration: hard(_edFills[i % _edFills.length]), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [big(m.stats[i].$1, 24), text(m.stats[i].$2, size: 11.5, weight: FontWeight.w800)])),
              ),
            ),
          ],
        ])),
      if (m.days)
        side(days((w, n, on) => Container(padding: const EdgeInsets.symmetric(vertical: 7), decoration: hard(on ? _edFills[0] : Colors.white, r: 12, lift: on), child: dayText(w, n, ink))))
      else
        side(search(m, hard(Colors.white))),
      if (m.tags.isNotEmpty) tags(m, (t, on) => chip(t, fill: on ? ink : Colors.white, ink_: on ? Colors.white : ink, edge: ink, width: 2)),
      for (var i = 0; i < m.sessions.length; i++) side(Container(padding: const EdgeInsets.all(14), decoration: hard(m.sessions[i].done ? Colors.white : _edFills[i % _edFills.length]), child: session(m.sessions[i], ink))),
      for (var i = 0; i < m.items.length; i++)
        side(tap(
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                big(m.items[i].title, 18, spacing: -.3),
                const SizedBox(height: 3),
                text(m.items[i].about, size: 12, weight: FontWeight.w600),
                if (m.items[i].chip.isNotEmpty) ...[const SizedBox(height: 9), chip(m.items[i].chip, fill: ink, ink_: Colors.white, size: 11)],
              ]),
            ),
            const SizedBox(width: 14),
            disc(54, fill: Colors.white, ink_: ink, edge: ink, icon: 26),
          ]),
          onTap: m.items[i].open,
          look: hard(_edFills[i % _edFills.length], r: 22),
          pad: const EdgeInsets.all(15),
        )),
    ];
  }
}
