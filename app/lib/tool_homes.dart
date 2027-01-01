// How a tool app looks in each of its five designs: the top of the screen, its rows and its result panel. Mirrors web/src/ToolHomes.jsx.
part of 'leaves.dart';

const _tlFills = [Color(0xFFFFD84D), Color(0xFFFF9EC4), Color(0xFF8EE3C8), Color(0xFFA9C8FF), Color(0xFFFFB469)];
const _tlPink = Color(0xFFEC4899), _tlTeal = Color(0xFF14B8A6), _tlCyan = Color(0xFF67E8F9), _tlViolet = Color(0xFFA855F7);
const _tlDays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// What the top of a screen shows. A calculator or maker has no number of its own: [big] is null.
class _TlTopModel {
  const _TlTopModel({this.big, this.label = '', this.stats = const [], this.part, this.choices = const [], this.days = false, this.find});
  final String? big, find;
  final String label;
  final List<(String, String)> stats;
  final double? part;

  /// Filter buttons: label, how many, chosen, pick.
  final List<(String, int, bool, VoidCallback)> choices;
  final bool days;
}

extension _TlHomes on _ToolState {
  String get tlName => place.isEmpty ? _str(kind['name']) : place;
  String get tlToday {
    final now = DateTime.now();
    return '${_tlDays[now.weekday - 1]}, ${now.day} ${_tlMonths[now.month - 1]}';
  }

  Widget toolTop(_TlTopModel m) {
    final parts = switch (_str(d['id'])) {
      'mono' => tlMono(m),
      'midnight' => tlMidnight(m),
      'paper' => tlPaper(m),
      'pop' => tlPop(m),
      _ => tlAurora(m),
    };
    return col([for (var i = 0; i < parts.length; i++) _svRise(i, parts[i])], gap: 12);
  }

  // ---- pieces ----

  BoxDecoration tlCard(Color fill, {double r = 20, Color? edge, double width = 1, List<BoxShadow>? shadow, Gradient? paint}) =>
      BoxDecoration(color: paint == null ? fill : null, gradient: paint, borderRadius: BorderRadius.circular(r), border: edge == null ? null : Border.all(color: edge, width: width), boxShadow: shadow);

  Widget tlBig(String v, double size, {Color? color, bool title = false, double spacing = 0}) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(v, maxLines: 1, style: style(size, weight: title && serif != null ? FontWeight.w500 : FontWeight.w800, color: color, title: title).copyWith(letterSpacing: spacing, height: 1.1)),
      );

  Widget tlSearch(_TlTopModel m, BoxDecoration look) => Container(
        decoration: look,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TextField(
          controller: ctl('q'),
          onChanged: (_) => redraw(),
          style: style(13.5),
          decoration: InputDecoration(hintText: m.find, hintStyle: style(13, color: mut), border: InputBorder.none, isDense: true, contentPadding: const EdgeInsets.symmetric(vertical: 13)),
        ),
      );

  Widget tlChoices(_TlTopModel m, Widget Function(String label, bool on) look) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(children: [
          for (final (label, n, on, pick) in m.choices) Padding(padding: const EdgeInsets.only(right: 8), child: GestureDetector(onTap: pick, child: look(n > 0 ? '$label  $n' : label, on))),
        ]),
      );

  Widget tlChip(String label, {Color? fill, Color? ink_, Color? edge, double width = 1, List<BoxShadow>? shadow, double size = 12}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: tlCard(fill ?? Colors.transparent, r: 99, edge: edge, width: width, shadow: shadow),
        child: text(label, size: size, weight: FontWeight.w800, color: ink_),
      );

  Widget tlWeekStrip(Widget Function(String week, int number, bool on) look, {double gap = 6}) => Row(children: [
        for (var n = 0; n < 7; n++) ...[
          if (n > 0) SizedBox(width: gap),
          Expanded(child: GestureDetector(onTap: () => setDay(_tlDay(n)), child: look(_tlWeek[DateTime.parse(_tlDay(n)).weekday - 1], DateTime.parse(_tlDay(n)).day, day == _tlDay(n)))),
        ],
      ]);

  Widget tlDayText(String week, int number, Color color) => Column(mainAxisSize: MainAxisSize.min, children: [text(week, size: 10.5, color: color), text('$number', size: 16, weight: FontWeight.w800, color: color)]);

  Widget tlRing(double part, double size, double line_, Color track, Color fill, Widget child) => SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          SizedBox.expand(child: Padding(padding: EdgeInsets.all(line_ / 2), child: CircularProgressIndicator(value: part.clamp(0, 1).toDouble(), strokeWidth: line_, color: fill, backgroundColor: track))),
          Padding(padding: EdgeInsets.all(line_ + 4), child: FittedBox(fit: BoxFit.scaleDown, child: child)),
        ]),
      );

  /// Figures side by side, each as [look] draws it.
  Widget tlFigures(_TlTopModel m, double gap, Widget Function(int i, String value, String label) look) => Row(children: [
        for (var i = 0; i < m.stats.length; i++) ...[if (i > 0) SizedBox(width: gap), Expanded(child: look(i, m.stats[i].$1, m.stats[i].$2))],
      ]);

  List<Widget> tlAurora(_TlTopModel m) {
    BoxDecoration soft_([double r = 20]) => tlCard(panel, r: r, shadow: const [BoxShadow(color: Color(0x1F1E1B4B), blurRadius: 24, offset: Offset(0, 12))]);
    return [
      Row(children: [
        Container(width: 44, height: 44, decoration: tlCard(color, r: 16, paint: LinearGradient(colors: [color, _tlPink])), child: Icon(_tlIcons[_str(kind['icon'])], size: 21, color: Colors.white)),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(tlName, size: 19, weight: FontWeight.w800), muted(tlToday)])),
      ]),
      if (m.big != null)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: tlCard(color, r: 30, paint: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, deep, _tlPink]), shadow: [BoxShadow(color: color.withValues(alpha: .45), blurRadius: 30, offset: const Offset(0, 14))]),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [tlBig(m.big!, 52, color: Colors.white, spacing: -1.5), text(m.label, size: 13, color: Colors.white)])),
            if (m.part != null) ...[const SizedBox(width: 14), tlRing(m.part!, 92, 9, Colors.white24, Colors.white, text('${(m.part! * 100).round()}%', size: 17, weight: FontWeight.w800, color: Colors.white))],
          ]),
        ),
      if (m.stats.isNotEmpty)
        tlFigures(m, 10, (i, v, l) => Container(
              clipBehavior: Clip.antiAlias,
              decoration: soft_(),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                decoration: BoxDecoration(border: Border(top: BorderSide(color: [color, _tlPink, _tlTeal][i % 3], width: 3))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [tlBig(v, 20), muted(l)]),
              ),
            )),
      if (m.days) tlWeekStrip((w, n, on) => Container(padding: const EdgeInsets.symmetric(vertical: 8), decoration: on ? tlCard(color, r: 16) : soft_(16), child: tlDayText(w, n, on ? Colors.white : ink))),
      if (m.find != null) tlSearch(m, soft_(99)),
      if (m.choices.isNotEmpty) tlChoices(m, (t, on) => tlChip(t, fill: on ? ink : panel, ink_: on ? paper : ink)),
    ];
  }

  List<Widget> tlMono(_TlTopModel m) {
    BoxDecoration under(Color c, [double w = 1]) => BoxDecoration(border: Border(bottom: BorderSide(color: c, width: w)));
    return [
      Container(
        padding: const EdgeInsets.only(bottom: 14),
        decoration: under(ink, 3),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [Expanded(child: text(tlName, size: 14, weight: FontWeight.w800)), muted(tlToday)]),
          if (m.big != null) ...[
            const SizedBox(height: 16),
            Align(alignment: Alignment.centerLeft, child: tlBig(m.big!, 80, spacing: -4)),
            text(m.label, size: 14, weight: FontWeight.w700),
          ],
          if (m.part != null) ...[const SizedBox(height: 12), LinearProgressIndicator(value: m.part!.clamp(0, 1).toDouble(), minHeight: 6, color: color, backgroundColor: line)],
        ]),
      ),
      if (m.stats.isNotEmpty)
        Container(padding: const EdgeInsets.only(bottom: 11), decoration: under(line), child: tlFigures(m, 14, (i, v, l) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [tlBig(v, 24, color: color), muted(l)]))),
      if (m.days) tlWeekStrip((w, n, on) => Container(padding: const EdgeInsets.symmetric(vertical: 8), decoration: under(on ? color : Colors.transparent, 3), child: tlDayText(w, n, on ? ink : mut)), gap: 0),
      if (m.find != null) Container(decoration: under(ink, 1.5), child: tlSearch(m, const BoxDecoration())),
      if (m.choices.isNotEmpty) tlChoices(m, (t, on) => Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), color: on ? ink : null, child: text(t, size: 13, weight: FontWeight.w800, color: on ? paper : mut))),
    ];
  }

  List<Widget> tlMidnight(_TlTopModel m) {
    BoxDecoration glass([double r = 18]) => tlCard(panel, r: r, edge: color.withValues(alpha: .25));
    return [
      Column(children: [
        text(tlName, size: 16, weight: FontWeight.w800, align: TextAlign.center),
        muted(tlToday),
        if (m.big != null) ...[
          const SizedBox(height: 18),
          Container(
            width: 196,
            height: 196,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(shape: BoxShape.circle, gradient: SweepGradient(colors: m.part == null ? [color, const Color(0xFF22D3EE), _tlViolet, color] : [color, color, color.withValues(alpha: .18), color.withValues(alpha: .18)], stops: m.part == null ? null : [0, m.part!.clamp(0, 1).toDouble(), m.part!.clamp(0, 1).toDouble(), 1], transform: const GradientRotation(-math.pi / 2)), boxShadow: [BoxShadow(color: color.withValues(alpha: .55), blurRadius: 55)]),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              decoration: BoxDecoration(shape: BoxShape.circle, color: paper),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [tlBig(m.big!, 46), const SizedBox(height: 5), text(m.label, size: 11.5, color: mut, align: TextAlign.center)]),
            ),
          ),
        ],
      ]),
      if (m.stats.isNotEmpty) tlFigures(m, 10, (i, v, l) => Container(padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6), decoration: glass(), child: Column(children: [tlBig(v, 19, color: _tlCyan), muted(l)]))),
      if (m.days) tlWeekStrip((w, n, on) => Container(padding: const EdgeInsets.symmetric(vertical: 10), decoration: on ? tlCard(color, r: 99, shadow: [BoxShadow(color: color, blurRadius: 18)]) : glass(99), child: tlDayText(w, n, on ? Colors.white : ink))),
      if (m.find != null) tlSearch(m, glass(99)),
      if (m.choices.isNotEmpty) tlChoices(m, (t, on) => tlChip(t, ink_: on ? ink : mut, edge: on ? color : line, shadow: on ? [BoxShadow(color: color.withValues(alpha: .35), blurRadius: 14)] : null)),
    ];
  }

  List<Widget> tlPaper(_TlTopModel m) {
    final now = DateTime.now();
    return [
      Container(
        padding: const EdgeInsets.only(bottom: 13),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: mut.withValues(alpha: .35), width: 2))),
        child: Row(children: [
          Container(
            width: 60,
            clipBehavior: Clip.antiAlias,
            decoration: tlCard(panel, r: 8, edge: line, shadow: const [BoxShadow(color: Color(0x443C280A), blurRadius: 10, offset: Offset(0, 6))]),
            child: Column(children: [
              Container(width: double.infinity, color: color, padding: const EdgeInsets.symmetric(vertical: 3), child: text(_tlMonths[now.month - 1], size: 11, color: Colors.white, align: TextAlign.center)),
              text('${now.day}', size: 28, weight: FontWeight.w700, title: true),
            ]),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [text(tlName, size: 24, title: true), text(_tlDays[now.weekday - 1], size: 11.5, color: mut, title: true)])),
        ]),
      ),
      if (m.big != null)
        Column(children: [
          tlBig(m.big!, 60, color: color, title: true),
          text(m.label, size: 14, color: mut, title: true, align: TextAlign.center),
          if (m.part != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(30, 10, 30, 0),
              child: ClipRRect(borderRadius: BorderRadius.circular(9), child: LinearProgressIndicator(value: m.part!.clamp(0, 1).toDouble(), minHeight: 9, color: color, backgroundColor: line)),
            ),
        ]),
      if (m.stats.isNotEmpty)
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (final (v, l) in m.stats) Padding(padding: const EdgeInsets.symmetric(horizontal: 15), child: Column(children: [text(v, size: 22, weight: FontWeight.w700, title: true), muted(l)]))]),
      if (m.days) tlWeekStrip((w, n, on) => Container(padding: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(color: on ? color : panel, border: Border.all(color: line), borderRadius: const BorderRadius.vertical(top: Radius.circular(24), bottom: Radius.circular(4))), child: tlDayText(w, n, on ? Colors.white : ink))),
      if (m.find != null) tlSearch(m, tlCard(panel, r: 6, edge: line)),
      if (m.choices.isNotEmpty) tlChoices(m, (t, on) => Container(padding: const EdgeInsets.fromLTRB(5, 2, 5, 4), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: on ? color : Colors.transparent, width: 2))), child: text(t, size: 14, color: on ? ink : mut, title: true))),
    ];
  }

  List<Widget> tlPop(_TlTopModel m) {
    BoxDecoration hard(Color fill, {double r = 16, bool lift = true}) => tlCard(fill, r: r, edge: ink, width: 2.5, shadow: lift ? [BoxShadow(color: ink, offset: const Offset(4, 4))] : null);
    Widget side(Widget child) => Padding(padding: const EdgeInsets.only(right: 5, bottom: 4), child: child);
    return [
      side(Container(
        padding: const EdgeInsets.all(18),
        decoration: hard(color, r: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Transform.rotate(angle: -.035, child: tlChip(tlName, fill: Colors.white, ink_: ink, edge: ink, width: 2)),
          const SizedBox(height: 12),
          if (m.big == null)
            text(tlToday, size: 14, weight: FontWeight.w800, color: Colors.white)
          else
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [tlBig(m.big!, 60, color: Colors.white, spacing: -2), text(m.label, size: 14, weight: FontWeight.w800, color: Colors.white)])),
              if (m.part != null) ...[const SizedBox(width: 12), tlRing(m.part!, 88, 10, Colors.white30, _tlFills[0], text('${(m.part! * 100).round()}%', size: 16, weight: FontWeight.w800, color: Colors.white))],
            ]),
        ]),
      )),
      if (m.stats.isNotEmpty)
        side(tlFigures(m, 12, (i, v, l) => Transform.rotate(
              angle: i.isEven ? -.025 : .025,
              child: Container(padding: const EdgeInsets.all(12), decoration: hard(_tlFills[i % _tlFills.length]), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [tlBig(v, 24), text(l, size: 11.5, weight: FontWeight.w800)])),
            ))),
      if (m.days) side(tlWeekStrip((w, n, on) => Container(padding: const EdgeInsets.symmetric(vertical: 7), decoration: hard(on ? _tlFills[0] : Colors.white, r: 12, lift: on), child: tlDayText(w, n, ink)))),
      if (m.find != null) side(tlSearch(m, hard(Colors.white))),
      if (m.choices.isNotEmpty) tlChoices(m, (t, on) => tlChip(t, fill: on ? ink : Colors.white, ink_: on ? Colors.white : ink, edge: ink, width: 2)),
    ];
  }

  // ---- rows ----

  /// One row in this design's own shape.
  Widget rowLook(Widget child, int i) {
    Widget inner(EdgeInsets pad) => Material(type: MaterialType.transparency, child: Padding(padding: pad, child: child));
    switch (_str(d['id'])) {
      case 'aurora':
        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: tlCard(panel, r: 24, shadow: const [BoxShadow(color: Color(0x261E1B4B), blurRadius: 24, offset: Offset(0, 12))]),
          child: Container(decoration: BoxDecoration(border: Border(left: BorderSide(color: color, width: 5))), child: inner(const EdgeInsets.all(15))),
        );
      case 'midnight':
        return Stack(children: [
          Positioned(left: 4, top: 0, bottom: 0, child: Container(width: 2, color: color.withValues(alpha: .35))),
          Positioned(left: 0, top: 22, child: Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle, boxShadow: [BoxShadow(color: color, blurRadius: 12, spreadRadius: 1)]))),
          Padding(
            padding: const EdgeInsets.only(left: 20),
            child: Container(decoration: tlCard(panel, r: 20, edge: color.withValues(alpha: .35), paint: LinearGradient(colors: [Color.alphaBlend(color.withValues(alpha: .16), panel), panel], stops: const [0, .55])), child: inner(const EdgeInsets.all(13))),
          ),
        ]);
      case 'paper':
        return Container(
          decoration: BoxDecoration(color: panel, border: const Border(bottom: BorderSide(color: Color(0xFF9CB8D8)))),
          child: Container(margin: const EdgeInsets.only(left: 14), decoration: const BoxDecoration(border: Border(left: BorderSide(color: Color(0xFFE08A8A), width: 1.5))), child: inner(const EdgeInsets.fromLTRB(11, 13, 10, 13))),
        );
      case 'pop':
        return Padding(
          padding: const EdgeInsets.only(right: 5, bottom: 4),
          child: Transform.rotate(angle: i.isEven ? -.01 : .01, child: Container(decoration: tlCard(_tlFills[i % _tlFills.length], r: 20, edge: ink, width: 2, shadow: [BoxShadow(color: ink, offset: const Offset(4, 4))]), child: inner(const EdgeInsets.all(12)))),
        );
      default:
        return box(child, row: true);
    }
  }

  Widget toolRows(List<Widget> rows_) => col(rows_, gap: switch (_str(d['id'])) { 'mono' || 'paper' || 'midnight' => 0, 'pop' => 12, _ => 11 });

  // ---- the result of a calculator, converter, timer or generator ----

  Widget toolScreen(String top, String big_, Widget? under) {
    final id_ = _str(d['id']);
    final white = id_ == 'aurora' || id_ == 'midnight';
    final body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      text(top, size: 13, color: white ? Colors.white70 : mut, align: id_ == 'midnight' ? TextAlign.center : TextAlign.right),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: id_ == 'midnight' ? Alignment.center : Alignment.centerRight,
        child: text(big_, size: id_ == 'mono' ? 56 : 44, weight: FontWeight.w800, color: white ? Colors.white : id_ == 'paper' ? color : ink, title: true),
      ),
      if (under != null) under,
    ]);
    if (white && id_ == 'aurora') return painted(body);
    final look = switch (id_) {
      'mono' => BoxDecoration(border: Border(top: BorderSide(color: ink, width: 3), bottom: BorderSide(color: line))),
      'midnight' => tlCard(panel, r: 30, edge: color, shadow: [BoxShadow(color: color.withValues(alpha: .45), blurRadius: 40)]),
      'paper' => tlCard(panel, r: 6, edge: line, shadow: const [BoxShadow(color: Color(0x443C280A), blurRadius: 18, offset: Offset(0, 10))]),
      _ => tlCard(_tlFills[0], r: 24, edge: ink, width: 3, shadow: [BoxShadow(color: ink, offset: const Offset(6, 6))]),
    };
    return Container(
      margin: EdgeInsets.only(right: id_ == 'pop' ? 6 : 0, bottom: id_ == 'pop' ? 4 : 0),
      decoration: look,
      padding: EdgeInsets.symmetric(horizontal: id_ == 'mono' ? 0 : 18, vertical: 18),
      // Buttons under a result are drawn for the colour panel, so light designs give them one.
      child: under == null || id_ == 'midnight'
          ? body
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              text(top, size: 13, color: mut, align: TextAlign.right),
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: text(big_, size: id_ == 'mono' ? 56 : 44, weight: FontWeight.w800, color: id_ == 'paper' ? color : ink, title: true)),
              Container(margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.all(10), decoration: tlCard(color, r: 14), child: under),
            ]),
    );
  }
}
