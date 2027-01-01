// The top of the home screen for one kind of app (shared/kinds.js), in one of five layouts.
// Mirrors web/src/KindTop.jsx. The designs come in kinds_data.dart (node scripts/kinds-dart.mjs).
part of 'leaves.dart';

final Map<String, dynamic> _kdData = jsonDecode(_kdConfig) as Map<String, dynamic>;

Color _kdHex(Object? v) => glassHex(v); // #RRGGBB, or #RRGGBBAA in the glass designs

class _Kind {
  _Kind(this.map);
  final Map<String, dynamic> map;
  String s(String k) => '${map[k] ?? ''}';
  Color c(String k) => _kdHex(map[k]);
  String get id => s('id');
  List<Color> get hero => [for (final x in map['hero'] as List) _kdHex(x)];
  List<String> get photos => [for (final x in map['photos'] as List) '$x'];
}

List<_Kind> _kindsOf(String cat) => [for (final k in _kdData[cat] as List) _Kind((k as Map).cast<String, dynamic>())];
_Kind? _kindOf(String cat, String id) => _kindsOf(cat).where((k) => k.id == id).firstOrNull;

typedef _KindRow = ({String title, String sub, String price, String photo, VoidCallback onTap});
typedef _KindNote = ({String title, String sub, VoidCallback onTap});

/// The header of a kind's home screen. [rows] come from the app's own data, so it is empty until the backend is connected.
Widget _kindTop(
  _Kind look, {
  required Color accent,
  required String name,
  required String place,
  required VoidCallback onCta,
  required VoidCallback onProfile,
  List<_KindRow> rows = const [],
  _KindNote? note,
  String listTitle = 'Popular',
  bool bare = false,
}) {
  final layout = look.s('layout'), serif = look.map['serif'] == true;
  final ink = look.c('ink'), mutInk = look.c('mut'), line = look.c('line'), panel = look.c('card'), soft = look.c('soft');
  final on = accent.toARGB32() == look.c('accent').toARGB32() ? look.c('on') : Colors.white;
  TextStyle heading(double size, [Color? color]) => TextStyle(fontFamily: serif ? 'serif' : null, fontSize: size, fontWeight: serif ? FontWeight.w500 : FontWeight.w800, color: color ?? ink, height: 1.2);
  TextStyle body(double size, {FontWeight weight = FontWeight.w800, Color? color}) => TextStyle(fontSize: size, fontWeight: weight, color: color ?? ink, height: 1.4);
  Widget one(String v, TextStyle style) => Text(v, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
  Widget small(String v) => one(v, body(11.5, weight: FontWeight.w500, color: mutInk));
  String shot(String own, int i) => own.isNotEmpty ? own : look.photos[i % look.photos.length];

  Widget pic(String src, {double? width, double? height, BorderRadius round = BorderRadius.zero, Widget? child}) => ClipRRect(
        borderRadius: round,
        child: Container(
          width: width ?? double.infinity,
          height: height,
          color: soft,
          child: Stack(fit: StackFit.expand, children: [
            Image.network(AppData.instance.absolute(src), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()),
            if (child != null) child,
          ]),
        ),
      );

  Widget box(Widget child, {VoidCallback? onTap, EdgeInsets pad = const EdgeInsets.all(12), Color? edge}) => Material(
        color: panel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: edge ?? line, width: edge == null ? 1 : 1.5)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: pad, child: child)),
      );

  Widget cta() => FilledButton(
        onPressed: onCta,
        style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: on, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)), padding: const EdgeInsets.symmetric(horizontal: 16), minimumSize: const Size(0, 42)),
        child: Text(look.s('action'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
      );

  Widget user() => SizedBox(
        width: 42,
        height: 42,
        child: box(Center(child: Text(name.isEmpty ? 'G' : name.substring(0, 1).toUpperCase(), style: body(14, color: accent))), onTap: onProfile, pad: EdgeInsets.zero),
      );

  Widget hello() => bare ? const SizedBox.shrink() : Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [small('Hi, $name'), one(place, heading(19))])),
        user(),
      ]);

  final today = note == null
      ? null
      : box(
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [one(note.title, body(13)), small(note.sub)]),
          onTap: note.onTap,
          edge: accent,
        );
  final heads = rows.isEmpty ? null : Text(listTitle, style: heading(16));
  Widget price(_KindRow r) => Text(r.price, style: body(13));

  final List<Widget> out;
  switch (layout) {
    case 'photo':
      out = [
        pic(look.photos.first, height: 232, round: BorderRadius.circular(24), child: Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x73000000), Color(0x1A000000), Color(0xD1000000)], stops: [0, 0.4, 1])),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (!bare) Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [one('Hi, $name', body(11.5, weight: FontWeight.w500, color: Colors.white)), one(place, heading(19, Colors.white))])),
              user(),
            ]),
            const Spacer(),
            Text(look.s('head'), maxLines: 2, overflow: TextOverflow.ellipsis, style: heading(23, Colors.white)),
            const SizedBox(height: 10),
            cta(),
          ]),
        )),
        if (today != null) today,
        if (heads != null) heads,
        for (final (i, r) in rows.take(3).indexed)
          box(
            Row(children: [
              pic(shot(r.photo, i + 1), width: 52, height: 52, round: BorderRadius.circular(14)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [one(r.title, body(13)), small(r.sub)])),
              price(r),
            ]),
            onTap: r.onTap,
            pad: const EdgeInsets.all(9),
          ),
      ];
    case 'market':
      final four = rows.take(4).toList();
      out = [
        hello(),
        box(
          SizedBox(
            height: 150,
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(look.s('head'), maxLines: 3, overflow: TextOverflow.ellipsis, style: heading(16)), cta()]),
                ),
              ),
              pic(look.photos.first, width: 112, height: 150),
            ]),
          ),
          pad: EdgeInsets.zero,
        ),
        if (today != null) today,
        if (heads != null) heads,
        for (var i = 0; i < four.length; i += 2)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var j = i; j < i + 2; j++) ...[
              if (j > i) const SizedBox(width: 10),
              Expanded(
                child: j >= four.length
                    ? const SizedBox()
                    : box(
                        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          pic(shot(four[j].photo, j + 1), height: 96),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [one(four[j].title, body(12)), one(four[j].price.isEmpty ? four[j].sub : four[j].price, body(12.5, color: accent))]),
                          ),
                        ]),
                        onTap: four[j].onTap,
                        pad: EdgeInsets.zero,
                      ),
              ),
            ],
          ]),
      ];
    case 'desk':
      out = [
        Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
          decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(26)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (!bare) Text('Hi, $name', style: body(12, weight: FontWeight.w500, color: on)),
            if (!bare) Text(place, style: heading(19, on)),
            if (!bare) const SizedBox(height: 16),
            Text(look.s('stat'), style: heading(30, on)),
            Text(look.s('statLabel'), style: body(12, weight: FontWeight.w500, color: on)),
          ]),
        ),
        if (today != null) today,
        Text(look.s('head'), style: heading(16)),
        for (final (i, r) in rows.take(4).indexed)
          InkWell(
            onTap: r.onTap,
            child: Row(children: [
              Container(width: 3, height: 34, decoration: BoxDecoration(color: i == 0 ? accent : line, borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [one(r.title, body(13)), small(r.sub)])),
              price(r),
            ]),
          ),
        cta(),
      ];
    case 'poster':
      final posters = rows.isEmpty ? [for (final p in look.photos) (title: '', sub: '', price: '', photo: p, onTap: onCta)] : rows.take(4).toList();
      out = [
        hello(),
        Text(look.s('head'), style: heading(30)),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final (i, r) in posters.indexed)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: InkWell(
                  onTap: r.onTap,
                  child: pic(shot(r.photo, i), width: 172, height: 196, round: BorderRadius.circular(22), child: r.title.isEmpty ? null : Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: double.infinity,
                      margin: const EdgeInsets.all(8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14)),
                      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [one(r.title, body(12)), one(r.price.isEmpty ? r.sub : r.price, body(12, color: accent))]),
                    ),
                  )),
                ),
              ),
          ]),
        ),
        if (today != null) today,
        cta(),
      ];
    default:
      out = [
        if (!bare) Row(children: [const SizedBox(width: 42), Expanded(child: Text(place, textAlign: TextAlign.center, style: heading(18))), user()]),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: pic(look.photos.first, height: 205, round: const BorderRadius.vertical(top: Radius.circular(160), bottom: Radius.circular(12)))),
        Text(look.s('head'), textAlign: TextAlign.center, style: heading(21)),
        Center(child: cta()),
        if (today != null) today,
        for (final r in rows.take(4))
          InkWell(
            onTap: r.onTap,
            child: Row(children: [
              Expanded(child: one(r.title, body(13))),
              Text(r.price.isEmpty ? r.sub : r.price, style: body(13)),
            ]),
          ),
      ];
  }
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
    for (var i = 0; i < out.length; i++) ...[if (i > 0) const SizedBox(height: 12), out[i]],
  ]);
}
