// The social and chat components: data-bound blocks for the fixed social backend. Mirrors web/src/SocialLeaves.jsx.
part of 'leaves.dart';

Widget? _socialLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  const parts = {'socfeed', 'soccompose', 'soccomments', 'socpeople', 'socprofile', 'socedit', 'socchats', 'socchat', 'socalerts', 'socsettings', 'socadmin'};
  if (!parts.contains(type)) return null;
  return _Social(key: ValueKey('$type ${p['source']} ${p['mine']}'), type: type, p: p, env: env, color: _c(p, 'color') ?? primary);
}

typedef _SocRows = List<Map<String, dynamic>>;

// The colours of the five glass designs: ink, muted, card, line, solid, on the accent, corner. Mirrors SOCIAL_SKINS in shared/socialApp.js.
const _socSkins = <String, (Color, Color, Color, Color, Color, Color, double)>{
  'aurora': (Color(0xFFF5F7FF), Color(0xFFA9B4D6), Color(0x14FFFFFF), Color(0x26FFFFFF), Color(0xFF1B1738), Color(0xFFFFFFFF), 24),
  'cinema': (Color(0xFFFBF6EA), Color(0xFFB8B0A0), Color(0x10FFFFFF), Color(0x33E9C982), Color(0xFF17130C), Color(0xFF1A1200), 16),
  'bento': (Color(0xFF0F1B33), Color(0xFF5B6785), Color(0xC7FFFFFF), Color(0xFFDCE4F7), Color(0xFFFFFFFF), Color(0xFFFFFFFF), 22),
  'ocean': (Color(0xFFEAFFFB), Color(0xFF8BB8C2), Color(0x177EE8FF), Color(0x2E7EE8FF), Color(0xFF08252F), Color(0xFF032420), 30),
  'royal': (Color(0xFF171A2C), Color(0xFF6F6852), Color(0xA8FFFFFF), Color(0x66C9A44C), Color(0xFFF8F2E4), Color(0xFFF6E3AB), 10),
};

String _ago(Object? v) {
  final at = v is num ? DateTime.fromMillisecondsSinceEpoch(v.toInt()) : DateTime.tryParse(_str(v));
  if (at == null) return '';
  final m = DateTime.now().difference(at).inMinutes;
  return m < 1 ? 'now' : m < 60 ? '${m}m' : m < 1440 ? '${m ~/ 60}h' : '${m ~/ 1440}d';
}

_SocRows _socList(Object? v) => v is List ? [for (final x in v) if (x is Map) x.cast<String, dynamic>()] : <Map<String, dynamic>>[];

class _Social extends StatefulWidget {
  const _Social({super.key, required this.type, required this.p, required this.env, required this.color});
  final String type;
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_Social> createState() => _SocialState();
}

class _SocialState extends State<_Social> {
  final data = <String, _SocRows>{}; // list API -> rows
  Map<String, dynamic> answer = {};
  Map<String, dynamic>? me;
  PickedRow? chosen;
  Timer? poll;
  bool busy = false, ready = false, sure = false, loading = false;
  int seen = -1;
  String search = '', image = '';
  bool? gridChosen; // a profile opens on its photos, a timeline on its posts
  String? reasonFor; // the post or person being reported
  String? menuFor;
  final inputs = <String, TextEditingController>{};

  String get type => widget.type;
  Color get color => widget.color;
  String get source => _s(widget.p, 'source', type == 'socpeople' ? 'search' : 'all');
  bool get mine => _b(widget.p, 'mine', true);
  String get look => _s(widget.p, 'look', 'photo'); // photo, timeline, messenger, pop, or one of _socSkins

  Color get ink => _socSkins[look]?.$1 ?? _shopInk;
  Color get mut => _socSkins[look]?.$2 ?? _shopMuted;
  Color get surface => _socSkins[look]?.$3 ?? Colors.white;
  Color get edge => _socSkins[look]?.$4 ?? _shopLine;
  Color get solid => _socSkins[look]?.$5 ?? Colors.white;
  Color get on => _socSkins[look]?.$6 ?? Colors.white;
  double? get corner => _socSkins[look]?.$7;
  String? get serif => look == 'royal' ? 'serif' : null;

  @override
  void initState() {
    super.initState();
    chosen = AppData.instance.picked;
    AppData.instance.addListener(_load);
    // New messages show up while the chat is open.
    if (type == 'socchat' || type == 'socchats') {
      poll = Timer.periodic(Duration(seconds: type == 'socchat' ? 4 : 8), (_) {
        if (mounted && (ModalRoute.of(context)?.isCurrent ?? true)) _load(again: true);
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    poll?.cancel();
    AppData.instance.removeListener(_load);
    for (final c in inputs.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController input(String key, [String start = '']) => inputs.putIfAbsent(key, () => TextEditingController(text: start));
  String typed(String key) => inputs[key]?.text.trim() ?? '';
  _SocRows rows(String name) => data[name] ?? const [];
  String pickedOf(String table) => chosen?.table == table ? _str(chosen!.row['id']) : '';

  Future<void> _get(String name, [Map<String, String> params = const {}]) async {
    try {
      data[name] = (await AppData.instance.page(name, {'limit': '200', ...params})).items;
    } on DataError catch (_) {
      data[name] ??= [];
    }
  }

  Future<void> _ask(String name, [Map<String, dynamic> body = const {}]) async {
    try {
      final res = await AppData.instance.api(name, method: 'POST', body: body, quiet: true);
      if (res is Map) answer = res.cast<String, dynamic>();
    } on DataError catch (_) {}
  }

  List<String> get _needs => switch (type) {
        'socfeed' => ['posts', 'likes_mine', 'saved_mine', 'blocks_mine', 'follows', 'profiles'],
        'socpeople' => ['profiles', 'follows', 'blocks_mine'],
        'socprofile' => ['profiles', 'posts', 'likes_mine', 'saved_mine', 'follows', 'blocks_mine'],
        'socchats' => ['profiles', 'blocks_mine'],
        'socalerts' => ['profiles', 'posts'],
        'socadmin' => ['report_all', 'posts'],
        _ => const [],
      };

  Future<void> _load({bool again = false}) async {
    final app = AppData.instance;
    if (!mounted || !app.hasBackend || !app.loggedIn || loading) return;
    if (!again && seen == app.version) return;
    seen = app.version;
    loading = true;
    try {
      // A repeat only asks for what can change while you watch.
      if (!again) {
        await Future.wait(_needs.map(_get));
        if (const {'socfeed', 'socpeople', 'socprofile', 'soccompose', 'socedit'}.contains(type)) {
          try {
            final res = await app.api('me', method: 'POST', body: {}, quiet: true);
            if (res is Map && res['profile'] is Map) me = (res['profile'] as Map).cast<String, dynamic>();
          } on DataError catch (_) {}
        }
      }
      if (type == 'soccomments') await _get('comments', {'post': pickedOf('post')});
      if (type == 'socchats') await _ask('chat_list');
      if (type == 'socchat' && pickedOf('chat').isNotEmpty) await _ask('chat_messages', {'chat': pickedOf('chat')});
      if (type == 'socalerts') await _ask('alerts');
    } finally {
      loading = false;
    }
    if (mounted) setState(() => ready = true);
  }

  // ---- actions ----

  void go(String screen) => widget.env.onAction({'type': 'screen', 'screen': screen});

  void open(String screen, String table, Map<String, dynamic> row) {
    AppData.instance.picked = PickedRow(screen, table, row);
    go(screen);
  }

  void say(String text, [bool bad = false]) {
    if (!mounted || text.isEmpty) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(text), backgroundColor: bad ? _shopRed : null));
  }

  Future<bool> act(Future<String> Function() job) async {
    if (busy) return false;
    setState(() => busy = true);
    try {
      say(await job());
      return true;
    } on DataError catch (e) {
      say(e.message, true);
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<String> send(String name, Map<String, dynamic> body) async => _str((await AppData.instance.api(name, method: 'POST', body: body))?['message']);

  Future<void> upload(void Function(String url) done) async {
    final bytes = await pickPhoto('gallery');
    if (bytes == null) return;
    await act(() async {
      done(await AppData.instance.upload(bytes));
      return '';
    });
  }

  // ---- small pieces ----

  Widget card(Widget child, {EdgeInsets pad = const EdgeInsets.all(14), VoidCallback? onTap, double? radius}) {
    final pop = look == 'pop';
    final r = BorderRadius.circular(radius ?? (pop ? 26 : corner ?? 20));
    final side = pop ? BorderSide(color: color.withValues(alpha: 0.2), width: 2) : _socSkins.containsKey(look) ? BorderSide(color: edge) : BorderSide.none;
    return Container(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: [if (pop) BoxShadow(color: color.withValues(alpha: 0.18), offset: const Offset(5, 5)) else if (!_socSkins.containsKey(look)) const BoxShadow(color: Color(0x140F172A), blurRadius: 14, offset: Offset(0, 4))],
      ),
      child: Material(
        color: surface,
        shape: RoundedRectangleBorder(borderRadius: r, side: side),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: pad, child: child)),
      ),
    );
  }

  Widget label(String t, {double size = 13, FontWeight weight = FontWeight.w400, Color? ink, int? lines, TextAlign? align, String? family}) =>
      Text(t, maxLines: lines, textAlign: align, overflow: lines == null ? null : TextOverflow.ellipsis, style: TextStyle(fontSize: size, fontWeight: weight, color: ink ?? this.ink, fontFamily: family, height: 1.35));

  Widget avatar(Object? src, Object? name, [double size = 40]) {
    final url = AppData.instance.absolute(_str(src));
    final first = _str(name).trim();
    final letter = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [color, color.withValues(alpha: 0.6)])),
      child: Text(first.isEmpty ? '?' : first.characters.first.toUpperCase(), style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size / 2.4)),
    );
    return url.startsWith('http') ? ClipOval(child: CachedNetworkImage(imageUrl: url, width: size, height: size, fit: BoxFit.cover, errorWidget: (context, url, error) => letter)) : letter;
  }

  Widget photo(Object? src, {double? w, double h = 230, double radius = 16}) {
    final url = AppData.instance.absolute(_str(src));
    if (!url.startsWith('http')) return const SizedBox.shrink();
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: CachedNetworkImage(imageUrl: url, width: w ?? double.infinity, height: h, fit: BoxFit.cover, errorWidget: (context, url, error) => const SizedBox.shrink()),
    );
  }

  Widget button(String t, VoidCallback? onTap, {Color? ink, bool outline = false}) {
    final c = ink ?? color;
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    final text = Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13));
    const pad = EdgeInsets.symmetric(horizontal: 14, vertical: 10);
    final tap = busy ? null : onTap;
    return outline
        ? OutlinedButton(onPressed: tap, style: OutlinedButton.styleFrom(foregroundColor: c, side: BorderSide(color: c, width: 1.5), shape: shape, padding: pad, minimumSize: const Size(0, 38)), child: text)
        : FilledButton(onPressed: tap, style: FilledButton.styleFrom(backgroundColor: c, foregroundColor: c == color ? on : Colors.white, shape: shape, padding: pad, minimumSize: const Size(0, 40)), child: text);
  }

  Widget field(String key, String hint, {int lines = 1, int max = 1000, String start = '', double radius = 14, IconData? icon, bool bare = false, ValueChanged<String>? changed, ValueChanged<String>? submitted}) => TextField(
        controller: input(key, start),
        minLines: lines,
        maxLines: lines == 1 ? 1 : lines + 3,
        onChanged: changed,
        onSubmitted: submitted,
        inputFormatters: [LengthLimitingTextInputFormatter(max)],
        style: TextStyle(fontSize: 14, color: ink),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: mut),
          prefixIcon: icon == null ? null : Icon(icon, color: color),
          isDense: true,
          filled: true,
          fillColor: bare ? Colors.transparent : surface,
          enabledBorder: bare ? InputBorder.none : OutlineInputBorder(borderRadius: BorderRadius.circular(radius), borderSide: BorderSide(color: edge)),
          focusedBorder: bare ? InputBorder.none : OutlineInputBorder(borderRadius: BorderRadius.circular(radius), borderSide: BorderSide(color: color, width: 1.5)),
        ),
      );

  /// A button with an icon before its words; only an icon when it has no words.
  Widget iconButton(IconData icon, VoidCallback? onTap, {String text = '', String? tip, Color? ink, bool soft = false, double height = 40}) {
    final c = ink ?? color;
    final fg = soft ? c : c == color ? on : Colors.white;
    final tap = busy ? null : onTap;
    return Semantics(
      button: true,
      label: tip ?? text,
      child: Opacity(
        opacity: tap == null ? 0.5 : 1,
        child: Material(
          color: soft ? c.withValues(alpha: 0.08) : c,
          borderRadius: BorderRadius.circular(13),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: tap,
            child: Container(
              height: height,
              constraints: BoxConstraints(minWidth: height),
              padding: EdgeInsets.symmetric(horizontal: text.isEmpty ? 0 : 8),
              child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, spacing: 4, children: [
                Icon(icon, size: 18, color: fg),
                if (text.isNotEmpty) Flexible(child: label(text, size: 12.5, weight: FontWeight.w700, ink: fg, lines: 1)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget pill(IconData icon, String text, VoidCallback onTap, {Color? ink, String tip = ''}) {
    final c = ink ?? mut;
    return Semantics(
      button: true,
      label: tip,
      child: Material(
        color: ink == null ? (_socSkins.containsKey(look) ? surface : const Color(0xFFF4F5F9)) : c.withValues(alpha: 0.1),
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [Icon(icon, size: 18, color: c), if (text.isNotEmpty) label(text, weight: FontWeight.w700, ink: c)]),
          ),
        ),
      ),
    );
  }

  Widget stack(List<Widget> children, [double gap = 10]) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, spacing: gap, children: children);

  Widget empty(IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 16),
        child: Column(children: [
          Container(width: 56, height: 56, decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(18)), child: Icon(icon, color: color)),
          const SizedBox(height: 10),
          label(text, ink: mut, align: TextAlign.center),
        ]),
      );

  Widget reasonBox(String id, Map<String, dynamic> body) => Row(spacing: 8, children: [
        Expanded(child: field('reason $id', 'Why are you reporting it?', max: 200)),
        button('Send', () async {
          if (typed('reason $id').isEmpty) return;
          if (await act(() => send('report', {...body, 'reason': typed('reason $id')})) && mounted) setState(() => reasonFor = null);
        }),
      ]);

  // ---- posts ----

  Widget post(Map<String, dynamic> x) {
    final id = _str(x['id']);
    final liked = rows('likes_mine').any((l) => l['post'] == id);
    final saved = rows('saved_mine').any((s) => s['post'] == id);
    final hasImage = _str(x['image']).isNotEmpty;
    final words = _str(x['text']);
    final name = _str(x['author_name']).isEmpty ? 'Member' : _str(x['author_name']);
    void openPost() => open('post', 'post', x);
    void openUser() => x['mine'] == true ? go('profile') : open('user', 'profile', {'id': x['author']});

    Widget who({bool light = false}) => InkWell(
          onTap: openUser,
          child: Row(spacing: 10, children: [
            avatar(x['author_photo'], name, 38),
            Expanded(child: stack([label(name, weight: FontWeight.w800, size: 14, lines: 1, ink: light ? Colors.white : this.ink), label(_ago(x['createdAt']), size: 11, ink: light ? Colors.white70 : mut)], 0)),
          ]),
        );
    Widget dots({Color? tone}) => InkWell(onTap: () => setState(() => menuFor = menuFor == id ? null : id), child: Padding(padding: const EdgeInsets.all(6), child: Icon(Icons.more_horiz, color: tone ?? mut)));
    final tools = [
      if (menuFor == id)
        Row(children: [
          x['mine'] == true
              ? iconButton(Icons.delete_outline, () => act(() => send('post_delete', {'post': id})), text: 'Delete post', ink: _shopRed, soft: true)
              : iconButton(Icons.flag_outlined, () => setState(() => reasonFor = id), text: 'Report post', soft: true),
        ]),
      if (reasonFor == id) reasonBox(id, {'post': id, 'user': ''}),
    ];
    Widget actions(String kind) {
      Widget one(IconData icon, String text, VoidCallback onTap, String tip, [Color? on]) {
        if (kind == 'soft') return pill(icon, text, onTap, ink: on, tip: tip);
        final glass = kind == 'glass';
        final ink = glass ? (on == null ? Colors.white : const Color(0xFFFDA4AF)) : on ?? mut;
        return Semantics(
          button: true,
          label: tip,
          child: Material(
            color: glass ? const Color(0x730F172A) : Colors.transparent,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: glass ? 13 : 4, vertical: glass ? 8 : 6),
                child: Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [Icon(icon, size: 18, color: ink), if (text.isNotEmpty) label(text, weight: FontWeight.w700, ink: ink)]),
              ),
            ),
          ),
        );
      }

      return Row(spacing: kind == 'flat' ? 24 : 8, children: [
        one(liked ? Icons.favorite : Icons.favorite_border, '${_n(x['likes']).toInt()}', () => act(() => send('like_toggle', {'post': id})), 'Like', liked ? const Color(0xFFE11D48) : null),
        one(Icons.chat_bubble_outline, '${_n(x['comments']).toInt()}', openPost, 'Comments'),
        const Spacer(),
        one(saved ? Icons.bookmark : Icons.bookmark_border, '', () => act(() => send('save_toggle', {'post': id})), 'Save', saved ? color : null),
      ]);
    }

    Widget banner(double height, double radius) => InkWell(
          onTap: openPost,
          child: Container(
            constraints: BoxConstraints(minHeight: height),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 56),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(radius), gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, const Color(0xFFF59E0B)])),
            child: label(words, size: 19, weight: FontWeight.w800, ink: Colors.white, align: TextAlign.center),
          ),
        );
    Widget body() => InkWell(onTap: openPost, child: label(words, size: 14.5));

    if (look == 'aurora' || look == 'bento' || look == 'royal') {
      return card(stack([
        Row(children: [Expanded(child: who()), dots()]),
        ...tools,
        hasImage ? InkWell(onTap: openPost, child: photo(x['image'], h: 290, radius: 18)) : banner(170, 18),
        if (hasImage && words.isNotEmpty) body(),
        actions('flat'),
      ], 8), pad: const EdgeInsets.all(12));
    }
    if (look == 'cinema' || look == 'ocean') {
      final reel = look == 'cinema';
      final url = AppData.instance.absolute(_str(x['image']));
      Widget hit(IconData icon, String n, VoidCallback onTap, String tip, [Color tone = Colors.white]) {
        final parts = <Widget>[Icon(icon, size: reel ? 28 : 21, color: tone, shadows: const [Shadow(blurRadius: 5)]), if (n.isNotEmpty) label(n, size: 11, weight: FontWeight.w700, ink: Colors.white)];
        return Semantics(button: true, label: tip, child: InkWell(onTap: onTap, child: reel ? Column(mainAxisSize: MainAxisSize.min, spacing: 2, children: parts) : Row(mainAxisSize: MainAxisSize.min, spacing: 5, children: parts)));
      }

      final like = hit(liked ? Icons.favorite : Icons.favorite_border, '${_n(x['likes']).toInt()}', () => act(() => send('like_toggle', {'post': id})), 'Like', liked ? const Color(0xFFFB7185) : Colors.white);
      final talk = hit(Icons.chat_bubble_outline, '${_n(x['comments']).toInt()}', openPost, 'Comments');
      final keep = hit(saved ? Icons.bookmark : Icons.bookmark_border, '', () => act(() => send('save_toggle', {'post': id})), 'Save', saved ? color : Colors.white);
      return stack([
        ClipRRect(
          borderRadius: BorderRadius.circular(reel ? 18 : 38),
          child: SizedBox(
            height: reel ? 500 : 350,
            child: Stack(fit: StackFit.expand, children: [
              DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color.withValues(alpha: 0.4), Colors.black]))),
              if (url.startsWith('http')) CachedNetworkImage(imageUrl: url, fit: BoxFit.cover),
              InkWell(onTap: openPost, child: const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0xD9000000)])))),
              Positioned(top: 6, right: 8, child: dots(tone: Colors.white)),
              Positioned(
                left: 16,
                right: reel ? 68 : 16,
                bottom: 14,
                child: stack([
                  who(light: true),
                  if (words.isNotEmpty) label(words, size: hasImage ? 14 : 19, ink: Colors.white, lines: 4),
                  if (!reel) Row(spacing: 18, children: [like, talk, const Spacer(), keep]),
                ], 8),
              ),
              if (reel) Positioned(right: 12, bottom: 18, child: Column(spacing: 18, children: [like, talk, keep])),
            ]),
          ),
        ),
        ...tools,
      ], 8);
    }
    if (look == 'timeline') {
      return Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        decoration: BoxDecoration(color: surface, border: Border(bottom: BorderSide(color: edge))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
          InkWell(onTap: openUser, child: avatar(x['author_photo'], name, 40)),
          Expanded(
            child: stack([
              Row(spacing: 6, children: [
                Flexible(child: label(name, weight: FontWeight.w800, size: 14, lines: 1)),
                label('· ${_ago(x['createdAt'])}', size: 12, ink: mut),
                const Spacer(),
                dots(),
              ]),
              ...tools,
              if (words.isNotEmpty) body(),
              if (hasImage) InkWell(onTap: openPost, child: photo(x['image'], h: 170, radius: 14)),
              actions('flat'),
            ], 6),
          ),
        ]),
      );
    }
    if (look == 'photo') {
      return card(
        stack([
          Stack(children: [
            hasImage ? InkWell(onTap: openPost, child: photo(x['image'], h: 340, radius: 0)) : banner(250, 0),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 12, 8, 34),
                decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x8C000000), Color(0x00000000)])),
                child: Row(children: [Expanded(child: who(light: true)), dots(tone: Colors.white)]),
              ),
            ),
            Positioned(left: 12, right: 12, bottom: 12, child: actions('glass')),
          ]),
          if (tools.isNotEmpty || (hasImage && words.isNotEmpty)) Padding(padding: const EdgeInsets.all(14), child: stack([...tools, if (hasImage && words.isNotEmpty) body()], 8)),
        ], 0),
        pad: EdgeInsets.zero,
        radius: 26,
      );
    }
    final pop = look == 'pop';
    return card(stack([
      Row(children: [Expanded(child: who()), dots()]),
      ...tools,
      if (words.isNotEmpty) pop && !hasImage ? banner(150, 20) : body(),
      if (hasImage) InkWell(onTap: openPost, child: photo(x['image'], radius: pop ? 22 : 16)),
      if (!pop) Divider(height: 1, color: edge),
      actions('soft'),
    ], 8));
  }

  Widget posts(_SocRows list, String none, {bool home = false}) {
    if (!ready) return empty(Icons.hourglass_empty, 'Loading…');
    if (list.isEmpty) return empty(Icons.forum_outlined, none);
    if (home && look == 'bento') return tiles(list);
    if (home && look == 'royal') return magazine(list);
    return stack([for (final x in list) post(x)], look == 'timeline' ? 0 : 12);
  }

  /// Bento home: two columns of tiles of different heights.
  Widget tiles(_SocRows list) {
    Widget tile(Map<String, dynamic> x, int i) {
      final image = _str(x['image']);
      return card(
        stack([
          if (image.isNotEmpty) photo(image, h: i % 3 == 0 ? 190 : 130, radius: 0),
          Padding(
            padding: const EdgeInsets.all(10),
            child: stack([
              if (_str(x['text']).isNotEmpty) label(_str(x['text']), size: image.isNotEmpty ? 12 : 15, weight: FontWeight.w600, lines: 3),
              Row(spacing: 5, children: [avatar(x['author_photo'], x['author_name'], 18), Expanded(child: label(_str(x['author_name']), size: 11, ink: mut, lines: 1)), Icon(Icons.favorite_border, size: 12, color: mut), label('${_n(x['likes']).toInt()}', size: 11, ink: mut)]),
            ], 7),
          ),
        ], 0),
        pad: EdgeInsets.zero,
        onTap: () => open('post', 'post', x),
      );
    }

    return Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
      for (var side = 0; side < 2; side++) Expanded(child: stack([for (var i = side; i < list.length; i += 2) tile(list[i], i)], 10)),
    ]);
  }

  /// Royal home: one lead story, then a numbered list.
  Widget magazine(_SocRows list) {
    final lead = list.first;
    final url = AppData.instance.absolute(_str(lead['image']));
    return stack([
      InkWell(
        onTap: () => open('post', 'post', lead),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            height: 270,
            child: Stack(fit: StackFit.expand, children: [
              ColoredBox(color: color),
              if (url.startsWith('http')) CachedNetworkImage(imageUrl: url, fit: BoxFit.cover),
              const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0xD9000000)]))),
              Positioned(
                left: 14,
                right: 14,
                bottom: 14,
                child: stack([
                  label(_str(lead['text']).isEmpty ? _str(lead['author_name']) : _str(lead['text']), size: 21, weight: FontWeight.w700, ink: Colors.white, lines: 3, family: serif),
                  label('By ${_str(lead['author_name'])} · ${_ago(lead['createdAt'])}', size: 11.5, ink: Colors.white),
                ], 4),
              ),
            ]),
          ),
        ),
      ),
      for (var i = 1; i < list.length; i++)
        InkWell(
          onTap: () => open('post', 'post', list[i]),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: edge))),
            child: Row(spacing: 12, children: [
              label('$i'.padLeft(2, '0'), size: 22, ink: const Color(0xFFB8892E), family: serif),
              Expanded(
                child: stack([
                  label(_str(list[i]['text']).isEmpty ? 'Photo' : _str(list[i]['text']), size: 14, weight: FontWeight.w700, lines: 2, family: serif),
                  label('${_str(list[i]['author_name'])} · ♥ ${_n(list[i]['likes']).toInt()}', size: 11, ink: mut),
                ], 2),
              ),
              if (_str(list[i]['image']).isNotEmpty) photo(list[i]['image'], w: 64, h: 64, radius: 8),
            ]),
          ),
        ),
    ], 2);
  }

  Widget feed() {
    var list = rows('posts').where((x) => !rows('blocks_mine').any((b) => b['target'] == x['author'])).toList();
    if (source == 'following') list = list.where((x) => rows('follows').any((f) => f['follower'] == me?['id'] && f['target'] == x['author'])).toList();
    if (source == 'saved') list = list.where((x) => rows('saved_mine').any((s) => s['post'] == x['id'])).toList();
    if (source == 'one') list = list.where((x) => x['id'] == pickedOf('post')).toList();
    final none = source == 'saved' ? 'Nothing saved yet' : source == 'following' ? 'Follow people to see their posts here' : source == 'one' ? 'This post was removed' : 'No posts yet. Be the first!';
    final made = _b(widget.p, 'header', false) ? _kindOf('social', _s(widget.p, 'made', '')) : null;
    return stack([
      if (made != null) _kindTop(made, bare: true, accent: color, name: '', place: '', onCta: () => go('create'), onProfile: () {}),
      if (source == 'all') ...[
        if (look == 'royal')
          Container(
            padding: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: color, width: 2))),
            child: label('THE DAILY EDIT', size: 14, weight: FontWeight.w800, align: TextAlign.center, family: serif),
          ),
        if (look == 'bento')
          Row(spacing: 10, children: [
            for (final (title, n, to) in [('My followers', me?['followers'], 'followers'), ('My posts', me?['posts'], 'profile')])
              Expanded(child: card(stack([label(title, size: 11, ink: mut), label('${_n(n).toInt()}', size: 26, weight: FontWeight.w800, ink: color)], 0), onTap: () => go(to))),
          ]),
        if (const {'photo', 'pop', 'aurora', 'bento', 'royal'}.contains(look))
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: look == 'pop' ? 10 : 12, children: [
              story(me?['photo'], me?['name'], 'New post', () => go('create'), add: true),
              for (final x in rows('profiles').where((x) => x['id'] != me?['id'] && x['banned'] != true && !blocked(x['id'])).take(12)) story(x['photo'], x['name'], _str(x['name']), () => open('user', 'profile', x)),
            ]),
          ),
        if (look == 'timeline')
          card(
            Row(spacing: 10, children: [avatar(me?['photo'], me?['name'], 34), Expanded(child: label('What is happening?', ink: mut)), iconButton(Icons.edit_outlined, () => go('create'), text: 'Post', height: 34)]),
            pad: const EdgeInsets.all(8),
            radius: 99,
            onTap: () => go('create'),
          ),
        if (look == 'messenger') iconButton(Icons.add, () => go('create'), text: 'Share an update', height: 44),
        Row(spacing: 8, children: [
          iconButton(Icons.auto_awesome, () {}, text: 'For you'),
          iconButton(Icons.group_outlined, () => go('following-feed'), text: 'Following', soft: true),
          const Spacer(),
          iconButton(Icons.notifications_none, () => go('alerts'), tip: 'Notifications', soft: true),
        ]),
      ],
      posts(list, none, home: source == 'all'),
    ], 12);
  }

  Widget story(Object? src, Object? name, String title, VoidCallback onTap, {bool add = false}) {
    if (look != 'pop') return ring(src, name, title, onTap, add: add);
    final url = AppData.instance.absolute(_str(src));
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 86,
        height: 122,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: LinearGradient(colors: [color, const Color(0xFFF59E0B)])),
        child: Stack(fit: StackFit.expand, children: [
          if (url.startsWith('http')) CachedNetworkImage(imageUrl: url, fit: BoxFit.cover),
          const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0xA6000000)]))),
          Positioned(left: 8, right: 8, bottom: 8, child: label(title, size: 11, weight: FontWeight.w800, ink: Colors.white, lines: 1)),
          if (add) Positioned(top: 8, left: 8, child: CircleAvatar(radius: 13, backgroundColor: Colors.white, child: Icon(Icons.add, size: 16, color: color))),
        ]),
      ),
    );
  }

  Widget ring(Object? src, Object? name, String title, VoidCallback onTap, {bool add = false}) => InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: SizedBox(
          width: 64,
          child: Column(children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(shape: BoxShape.circle, color: add ? edge : null, gradient: add ? null : LinearGradient(colors: [color, const Color(0xFFF59E0B)])),
                child: Container(padding: const EdgeInsets.all(2), decoration: BoxDecoration(color: solid, shape: BoxShape.circle), child: avatar(src, name, 50)),
              ),
              if (add)
                Positioned(
                  right: -1,
                  bottom: -1,
                  child: Container(width: 20, height: 20, decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: solid, width: 2)), child: Icon(Icons.add, size: 13, color: on)),
                ),
            ]),
            const SizedBox(height: 4),
            label(title, size: 10.5, weight: FontWeight.w600, lines: 1),
          ]),
        ),
      );

  Widget compose() => card(stack([
        Row(spacing: 10, children: [
          avatar(me?['photo'], me?['name']),
          Expanded(child: stack([label(_str(me?['name'] ?? 'You'), weight: FontWeight.w800), label('Members can see this', size: 11, ink: mut)], 0)),
        ]),
        field('post', 'Share something…', lines: 5, changed: (_) => setState(() {})),
        if (image.isNotEmpty) photo(image, h: 200),
        Divider(height: 1, color: edge),
        Row(spacing: 8, children: [
          iconButton(Icons.image_outlined, () => upload((url) => setState(() => image = url)), text: image.isEmpty ? 'Photo' : 'Change', soft: true),
          const Spacer(),
          label('${typed('post').length}/1000', size: 11, ink: mut),
          iconButton(Icons.send_rounded, () async {
            if (!await act(() => send('post_create', {'text': typed('post'), 'image': image}))) return;
            input('post').clear();
            if (mounted) setState(() => image = '');
            go('home');
          }, text: 'Post'),
        ]),
      ], 12));

  Widget comments() {
    final id = pickedOf('post');
    return stack([
      label('Comments', size: 17, weight: FontWeight.w800),
      if (ready && rows('comments').isEmpty) empty(Icons.chat_bubble_outline, 'No comments yet'),
      for (final x in rows('comments'))
        Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
          avatar(x['author_photo'], x['author_name'], 32),
          Expanded(child: card(stack([label('${_str(x['author_name'])}  ·  ${_ago(x['createdAt'])}', size: 11, weight: FontWeight.w700, ink: mut), label(_str(x['text']))], 2), pad: const EdgeInsets.all(10))),
        ]),
      Row(spacing: 8, children: [
        Expanded(child: field('comment', 'Write a comment', max: 500)),
        iconButton(Icons.send_rounded, () async {
          if (typed('comment').isEmpty) return;
          if (await act(() => send('comment_add', {'post': id, 'text': typed('comment')}))) input('comment').clear();
        }, tip: 'Send comment'),
      ]),
    ]);
  }

  // ---- people ----

  bool iFollow(Object? id) => rows('follows').any((f) => f['follower'] == me?['id'] && f['target'] == id);
  bool blocked(Object? id) => rows('blocks_mine').any((b) => b['target'] == id);
  Map<String, dynamic>? person(Object? id) {
    for (final x in rows('profiles')) {
      if (x['id'] == id) return x;
    }
    return null;
  }

  bool get _grid => const {'photo', 'pop', 'aurora', 'bento', 'ocean'}.contains(look);

  Widget people() {
    var list = rows('profiles').where((x) => x['id'] != me?['id'] && x['banned'] != true).toList();
    if (source == 'followers') {
      list = list.where((x) => rows('follows').any((f) => f['target'] == me?['id'] && f['follower'] == x['id'])).toList();
    } else if (source == 'following') {
      list = list.where((x) => iFollow(x['id'])).toList();
    } else if (source == 'blocked') {
      list = list.where((x) => blocked(x['id'])).toList();
    } else {
      list = list.where((x) => !blocked(x['id']) && _str(x['name']).toLowerCase().contains(search.toLowerCase())).toList();
    }
    return stack([
      if (source == 'search') field('search', 'Search people', max: 40, icon: Icons.search, changed: (v) => setState(() => search = v.trim())),
      if (source == 'search') label(search.isEmpty ? 'People you may know' : 'Results', size: 14.5, weight: FontWeight.w800),
      if (ready && list.isEmpty) empty(Icons.person_outline, source == 'blocked' ? 'You have not blocked anyone' : 'No people here yet'),
      if (source == 'search' && _grid)
        LayoutBuilder(
          builder: (context, box) => Wrap(spacing: 10, runSpacing: 10, children: [
            for (final x in list) SizedBox(width: (box.maxWidth - 10) / 2, child: suggestion(x)),
          ]),
        ),
      for (final x in source == 'search' && _grid ? const <Map<String, dynamic>>[] : list)
        card(
          Row(spacing: 10, children: [
            avatar(x['photo'], x['name'], 44),
            Expanded(child: stack([label(_str(x['name']), weight: FontWeight.w800, size: 14, lines: 1), label(_str(x['bio']).isEmpty ? '${_n(x['followers']).toInt()} followers' : _str(x['bio']), size: 11.5, ink: mut, lines: 1)], 0)),
            source == 'blocked'
                ? button('Unblock', () => act(() => send('block_toggle', {'user': x['id']})), outline: true)
                : button(iFollow(x['id']) ? 'Following' : 'Follow', () => act(() => send('follow_toggle', {'user': x['id']})), outline: iFollow(x['id'])),
          ]),
          pad: const EdgeInsets.all(12),
          onTap: () => open('user', 'profile', x),
        ),
    ]);
  }

  Widget suggestion(Map<String, dynamic> x) {
    final on = iFollow(x['id']);
    void follow() => act(() => send('follow_toggle', {'user': x['id']}));
    if (const {'photo', 'aurora', 'bento'}.contains(look)) {
      final url = AppData.instance.absolute(_str(x['photo']).replaceFirst('w=160', 'w=400'));
      return InkWell(
        onTap: () => open('user', 'profile', x),
        child: Container(
          height: 190,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: LinearGradient(colors: [color, color.withValues(alpha: 0.5)])),
          child: Stack(fit: StackFit.expand, children: [
            if (url.startsWith('http')) CachedNetworkImage(imageUrl: url, fit: BoxFit.cover),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0xC7000000)]))),
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: stack([
                label(_str(x['name']), size: 14, weight: FontWeight.w800, ink: Colors.white, lines: 1),
                label('${_n(x['followers']).toInt()} followers', size: 11, ink: Colors.white70),
                SizedBox(
                  height: 30,
                  child: FilledButton(
                    onPressed: busy ? null : follow,
                    style: FilledButton.styleFrom(backgroundColor: on ? Colors.white70 : Colors.white, foregroundColor: _shopInk, padding: EdgeInsets.zero),
                    child: Text(on ? 'Following' : 'Follow', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
                ),
              ], 2),
            ),
          ]),
        ),
      );
    }
    return card(
      stack([
        Center(child: avatar(x['photo'], x['name'], 62)),
        label(_str(x['name']), weight: FontWeight.w800, size: 13.5, lines: 1, align: TextAlign.center),
        label(_str(x['bio']).isEmpty ? 'New here' : _str(x['bio']), size: 11, ink: mut, lines: 1, align: TextAlign.center),
        label('${_n(x['followers']).toInt()} followers', size: 11, weight: FontWeight.w700, ink: color, align: TextAlign.center),
        iconButton(on ? Icons.check : Icons.add, follow, text: on ? 'Following' : 'Follow', soft: on, height: 34),
      ], 5),
      pad: const EdgeInsets.all(12),
      onTap: () => open('user', 'profile', x),
    );
  }

  Widget profile() {
    final id = mine ? _str(me?['id']) : pickedOf('profile');
    final who = person(id) ?? (mine ? me : null);
    if (who == null) return empty(Icons.person_outline, 'Loading…');
    final following = iFollow(who['id']);
    final theirs = rows('posts').where((x) => x['author'] == who['id']).toList();
    final photos = theirs.where((x) => _str(x['image']).isNotEmpty).toList();
    final grid = gridChosen ?? look != 'timeline';
    final left = const {'timeline', 'cinema', 'royal'}.contains(look);
    final cover = const {'photo', 'aurora', 'royal'}.contains(look) && photos.isNotEmpty ? photos.first['image'] : null;
    final band = cover != null ? 150.0 : look == 'timeline' || look == 'cinema' ? 56.0 : look == 'pop' ? 110.0 : look == 'ocean' ? 92.0 : 76.0;
    Widget stat(Object? n, String t, String? to) => Expanded(
          child: InkWell(onTap: to != null && mine ? () => go(to) : null, child: stack([label('${_n(n).toInt()}', size: 18, weight: FontWeight.w800, align: TextAlign.center), label(t, size: 11, ink: mut, align: TextAlign.center)], 0)),
        );
    Future<String> message() async {
      final res = await AppData.instance.api('chat_open', method: 'POST', body: {'user': who['id']}, quiet: true);
      open('chat', 'chat', {'id': (res['chat'] as Map)['id'], 'name': who['name'], 'photo': who['photo']});
      return '';
    }

    return stack([
      card(
        stack([
          SizedBox(
            height: band + 40,
            child: Stack(alignment: left ? Alignment.topLeft : Alignment.topCenter, children: [
              SizedBox(
                height: band,
                width: double.infinity,
                child: cover != null
                    ? photo(cover, h: band, radius: 0)
                    : DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [color, look == 'pop' ? const Color(0xFFF59E0B) : color.withValues(alpha: 0.55)]))),
              ),
              Positioned(top: band - 42, left: left ? 14 : null, child: Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: solid, shape: BoxShape.circle), child: avatar(who['photo'], who['name'], 74))),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: stack([
              label(_str(who['name']), size: 19, weight: FontWeight.w800, align: left ? TextAlign.left : TextAlign.center),
              if (_str(who['bio']).isNotEmpty) label(_str(who['bio']), size: 12.5, ink: mut, align: left ? TextAlign.left : TextAlign.center),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(16)),
                child: Row(children: [stat(who['posts'], 'Posts', null), stat(who['followers'], 'Followers', 'followers'), stat(who['following'], 'Following', 'following')]),
              ),
              if (mine)
                Row(spacing: 8, children: [
                  Expanded(child: iconButton(Icons.edit_outlined, () => go('edit-profile'), text: 'Edit profile')),
                  iconButton(Icons.bookmark_border, () => go('saved'), tip: 'Saved posts', soft: true),
                  iconButton(Icons.settings_outlined, () => go('settings'), tip: 'Settings', soft: true),
                ])
              else ...[
                Row(spacing: 8, children: [
                  Expanded(child: iconButton(following ? Icons.check : Icons.add, () => act(() => send('follow_toggle', {'user': who['id']})), text: following ? 'Following' : 'Follow', soft: following)),
                  Expanded(child: iconButton(Icons.chat_bubble_outline, () => act(message), text: 'Message', soft: true)),
                  iconButton(Icons.flag_outlined, () => setState(() => reasonFor = id), tip: 'Report', ink: mut, soft: true),
                  iconButton(Icons.block, () => act(() => send('block_toggle', {'user': who['id']})), tip: blocked(who['id']) ? 'Unblock' : 'Block', ink: _shopRed, soft: !blocked(who['id'])),
                ]),
                if (reasonFor == id) reasonBox(id, {'post': '', 'user': id}),
              ],
            ]),
          ),
        ], 6),
        pad: EdgeInsets.zero,
      ),
      if (!blocked(who['id'])) ...[
        card(
          Row(spacing: 5, children: [
            Expanded(child: iconButton(Icons.grid_view_rounded, () => setState(() => gridChosen = true), text: 'Photos', soft: !grid, height: 36)),
            Expanded(child: iconButton(Icons.view_agenda_outlined, () => setState(() => gridChosen = false), text: 'All posts', soft: grid, height: 36)),
          ]),
          pad: const EdgeInsets.all(5),
        ),
        if (!grid) posts(theirs, 'No posts yet'),
        if (grid && ready && photos.isEmpty) empty(Icons.photo_camera_outlined, 'No photos yet'),
        if (grid && photos.isNotEmpty)
          LayoutBuilder(
            builder: (context, box) {
              final across = look == 'bento' || look == 'royal' ? 2 : 3;
              final gap = look == 'bento' ? 8.0 : 4.0;
              final side = (box.maxWidth - gap * (across - 1)) / across;
              return Wrap(spacing: gap, runSpacing: gap, children: [
                for (final x in photos) InkWell(onTap: () => open('post', 'post', x), child: photo(x['image'], w: side, h: look == 'cinema' ? side * 1.5 : side, radius: look == 'ocean' ? 26 : look == 'royal' ? 6 : 12)),
              ]);
            },
          ),
      ],
    ], 12);
  }

  Widget editProfile() {
    if (me == null) return empty(Icons.person_outline, 'Loading…');
    return card(stack([
      Center(child: avatar(image.isEmpty ? me!['photo'] : image, me!['name'], 84)),
      button(image.isEmpty ? 'Change profile photo' : 'Photo ready. Tap Save', () => upload((url) => setState(() => image = url)), outline: true),
      field('name', 'Your name', max: 40, start: _str(me!['name'])),
      field('bio', 'About you', lines: 3, max: 200, start: _str(me!['bio'])),
      button('Save', () async {
        if (await act(() => send('profile_save', {'name': typed('name'), 'bio': typed('bio'), 'photo': image}))) go('profile');
      }),
    ]));
  }

  // ---- chat ----

  /// Ocean chats: people in a circle around one in the middle.
  Widget orbit(_SocRows people) {
    if (people.isEmpty) return const SizedBox.shrink();
    Widget face(Map<String, dynamic> x, double size) => Semantics(
          button: true,
          label: _str(x['name']),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => open('user', 'profile', x),
            child: Container(padding: const EdgeInsets.all(2), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color, width: 2)), child: avatar(x['photo'], x['name'], size)),
          ),
        );
    return SizedBox(
      height: 232,
      child: Stack(alignment: Alignment.center, children: [
        face(people.first, 66),
        for (var i = 1; i < people.length; i++)
          Transform.translate(offset: Offset.fromDirection((i - 1) / (people.length - 1) * 2 * 3.14159265, 86), child: face(people[i], 46)),
      ]),
    );
  }

  Widget chats() {
    final my = _str(answer['me']);
    final list = [..._socList(answer['mine']), ..._socList(answer['theirs'])]..sort((a, b) => _str(b['last_at']).compareTo(_str(a['last_at'])));
    final shown = [
      for (final c in list)
        if (person(c['a'] == my ? c['b'] : c['a']) case final other? when !blocked(other['id'])) (c, other)
    ];
    final found = shown.where((e) => _str(e.$2['name']).toLowerCase().contains(search.toLowerCase())).toList();
    final messenger = look == 'messenger';
    Widget row(Map<String, dynamic> c, Map<String, dynamic> other) => Row(spacing: 12, children: [
          avatar(other['photo'], other['name'], messenger ? 50 : 46),
          Expanded(child: stack([label(_str(other['name']), weight: FontWeight.w800, size: 14.5, lines: 1), label(_str(c['last']).isEmpty ? 'Say hello' : '${c['last_by'] == my ? 'You: ' : ''}${_str(c['last'])}', size: 12, ink: mut, lines: 1)], 2)),
          label(_ago(c['last_at']), size: 11, ink: mut),
        ]);
    void openChat(Map<String, dynamic> c, Map<String, dynamic> other) => open('chat', 'chat', {'id': c['id'], 'name': other['name'], 'photo': other['photo']});
    Widget face(Widget top, String name, VoidCallback onTap) => InkWell(onTap: onTap, child: SizedBox(width: 60, child: Column(spacing: 4, children: [top, label(name, size: 10.5, weight: FontWeight.w600, lines: 1)])));

    return stack([
      if (messenger) ...[
        field('search', 'Search chats', max: 40, icon: Icons.search, radius: 99, changed: (v) => setState(() => search = v.trim())),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
            face(CircleAvatar(radius: 26, backgroundColor: color, child: const Icon(Icons.add_comment_outlined, color: Colors.white)), 'New chat', () => go('explore')),
            for (final x in rows('profiles').where((x) => x['id'] != my && x['banned'] != true && !blocked(x['id'])).take(12)) face(avatar(x['photo'], x['name'], 52), _str(x['name']), () => open('user', 'profile', x)),
          ]),
        ),
      ],
      if (look == 'ocean') orbit(rows('profiles').where((x) => x['id'] != my && x['banned'] != true && !blocked(x['id'])).take(7).toList()),
      if (look == 'cinema')
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(spacing: 12, children: [for (final x in rows('profiles').where((x) => x['id'] != my && x['banned'] != true && !blocked(x['id'])).take(12)) ring(x['photo'], x['name'], _str(x['name']), () => open('user', 'profile', x))]),
        ),
      if (ready && shown.isEmpty) empty(Icons.chat_bubble_outline, 'No chats yet. Open a profile and tap Message.'),
      if (messenger && found.isNotEmpty)
        card(
          stack([
            for (final (c, other) in found)
              InkWell(onTap: () => openChat(c, other), child: Padding(padding: const EdgeInsets.all(12), child: row(c, other))),
          ], 0),
          pad: EdgeInsets.zero,
        ),
      if (!messenger)
        for (final (c, other) in found) card(row(c, other), pad: const EdgeInsets.all(12), onTap: () => openChat(c, other)),
    ]);
  }

  Widget chatRoom() {
    final id = pickedOf('chat');
    if (id.isEmpty) return empty(Icons.chat_bubble_outline, 'Open a chat from the Chats tab');
    final with_ = chosen!.row;
    final my = _str(answer['me']);
    final list = _socList(answer['messages']).reversed.toList();
    Future<void> post(String text, String photoUrl) async {
      if (await act(() => send('chat_send', {'chat': id, 'text': text, 'image': photoUrl}))) {
        if (photoUrl.isEmpty) input('message').clear();
        await _load(again: true);
      }
    }

    Widget bubble(Map<String, dynamic> m) {
      final out = m['sender'] == my;
      return Align(
        alignment: out ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 270),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            color: out ? color : surface,
            borderRadius: BorderRadius.only(topLeft: const Radius.circular(18), topRight: const Radius.circular(18), bottomLeft: Radius.circular(out ? 18 : 4), bottomRight: Radius.circular(out ? 4 : 18)),
            boxShadow: const [BoxShadow(color: Color(0x100F172A), blurRadius: 8, offset: Offset(0, 2))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
            if (_str(m['image']).isNotEmpty) photo(m['image'], w: 180, h: 180, radius: 12),
            if (_str(m['text']).isNotEmpty) label(_str(m['text']), size: 14, ink: out ? on : ink),
            Row(mainAxisSize: MainAxisSize.min, spacing: 3, children: [
              label(_ago(m['createdAt']), size: 9.5, ink: out ? on.withValues(alpha: 0.7) : mut),
              if (out) Icon(Icons.check, size: 11, color: on.withValues(alpha: 0.7)),
            ]),
          ]),
        ),
      );
    }

    return stack([
      card(
        Row(spacing: 10, children: [
          InkWell(onTap: () => go(look == 'messenger' ? 'home' : 'chats'), child: Padding(padding: EdgeInsets.all(4), child: Icon(Icons.arrow_back_ios_new, size: 20, color: ink))),
          avatar(with_['photo'], with_['name'], 38),
          Expanded(
            child: stack([
              label(_str(with_['name']), weight: FontWeight.w800, size: 14.5, lines: 1),
              Row(spacing: 3, children: [Icon(Icons.lock_outline, size: 11, color: mut), label('Private chat', size: 10.5, ink: mut)]),
            ], 0),
          ),
        ]),
        pad: const EdgeInsets.all(10),
      ),
      Container(
        constraints: const BoxConstraints(minHeight: 280),
        padding: look == 'messenger' || look == 'pop' ? const EdgeInsets.all(12) : EdgeInsets.zero,
        decoration: look == 'messenger' || look == 'pop' ? BoxDecoration(color: color.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(22)) : null,
        child: stack([
          if (ready && list.isEmpty) empty(Icons.waving_hand_outlined, 'Say hello'),
          for (final m in list) bubble(m),
        ], 6),
      ),
      card(
        Row(spacing: 6, children: [
          iconButton(Icons.photo_camera_outlined, () => upload((url) => WidgetsBinding.instance.addPostFrameCallback((_) => post('', url))), tip: 'Send a photo', soft: true),
          Expanded(child: field('message', 'Message', bare: true, submitted: (v) => v.trim().isEmpty ? null : post(v.trim(), ''))),
          iconButton(Icons.send_rounded, () => typed('message').isEmpty ? null : post(typed('message'), ''), tip: 'Send'),
        ]),
        pad: const EdgeInsets.all(6),
      ),
    ], 10);
  }

  Widget alertList() {
    const words = {'like': 'liked your post', 'comment': 'commented on your post', 'follow': 'started following you'};
    final list = _socList(answer['alerts']);
    return stack([
      if (ready && list.isEmpty) empty(Icons.notifications_none, 'No notifications yet'),
      for (final a in list)
        card(
          Row(spacing: 10, children: [
            Stack(clipBehavior: Clip.none, children: [
              avatar(person(a['actor'])?['photo'], person(a['actor'])?['name'], 44),
              Positioned(
                right: -3,
                bottom: -3,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(color: a['kind'] == 'like' ? const Color(0xFFE11D48) : color, shape: BoxShape.circle, border: Border.all(color: solid, width: 2)),
                  child: Icon(a['kind'] == 'like' ? Icons.favorite : a['kind'] == 'comment' ? Icons.chat_bubble : Icons.person, size: 10, color: Colors.white),
                ),
              ),
            ]),
            Expanded(child: label('${_str(person(a['actor'])?['name'] ?? 'Someone')} ${words[a['kind']] ?? ''}')),
            label(_ago(a['createdAt']), size: 11, ink: mut),
          ]),
          pad: const EdgeInsets.all(12),
          onTap: () {
            for (final x in rows('posts')) {
              if (x['id'] == a['post_id']) return open('post', 'post', x);
            }
            final who = person(a['actor']);
            if (who != null) open('user', 'profile', who);
          },
        ),
    ]);
  }

  Widget settings() {
    final links = [
      ('edit-profile', Icons.person_outline, 'Edit profile'),
      ('saved', Icons.bookmark_border, 'Saved posts'),
      ('alerts', Icons.notifications_none, 'Notifications'),
      ('blocked', Icons.lock_outline, 'Blocked people'),
      ('guidelines', Icons.group_outlined, 'Community rules'),
      ('privacy', Icons.visibility_outlined, 'Privacy'),
      if (AppData.instance.mayOpen('admin')) ('admin', Icons.admin_panel_settings_outlined, 'Moderation'),
    ];
    return stack([
      card(
        stack([
          for (final (to, icon, title) in links)
            InkWell(
              onTap: () => go(to),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(spacing: 12, children: [
                  Container(width: 34, height: 34, decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(11)), child: Icon(icon, size: 18, color: color)),
                  Expanded(child: label(title, size: 14, weight: FontWeight.w600)),
                  Icon(Icons.chevron_right, color: mut),
                ]),
              ),
            ),
        ], 0),
        pad: EdgeInsets.zero,
      ),
      iconButton(Icons.logout, () => widget.env.onAction({'type': 'logout'}), text: 'Log out', height: 44),
      button(sure ? 'Tap again to delete for good' : 'Delete my account', () {
        if (!sure) {
          setState(() => sure = true);
          return;
        }
        act(() async {
          await AppData.instance.api('erase_me', method: 'POST', body: {}, quiet: true);
          await AppData.instance.deleteAccount();
          go('login');
          return 'Account deleted';
        });
      }, ink: _shopRed, outline: true),
    ]);
  }

  Widget moderation() {
    final list = rows('report_all');
    return stack([
      if (ready && list.isEmpty) empty(Icons.verified_outlined, 'No reports. All good.'),
      for (final r in list)
        () {
          Map<String, dynamic>? found;
          for (final x in rows('posts')) {
            if (x['id'] == r['post_id']) found = x;
          }
          final user = _str(r['profile_id']).isNotEmpty ? _str(r['profile_id']) : _str(found?['author']);
          return card(stack([
            Row(spacing: 6, children: [const Icon(Icons.flag_outlined, size: 17, color: _shopRed), Expanded(child: label(_str(r['reason']), weight: FontWeight.w800))]),
            label('Reported by ${_str(r['by'])}${_str(r['excerpt']).isEmpty ? '' : ' · “${_str(r['excerpt'])}”'}', size: 12, ink: mut),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (found != null) iconButton(Icons.delete_outline, () => act(() => send('admin_remove_post', {'post': r['post_id']})), text: 'Remove post', ink: _shopRed),
              if (user.isNotEmpty) iconButton(Icons.block, () => act(() => send('admin_ban', {'user': user})), text: 'Block person', ink: _shopRed, soft: true),
              iconButton(Icons.check, () => act(() async {
                    await AppData.instance.remove('report_dismiss', _str(r['id']));
                    return 'Report closed';
                  }), text: 'Dismiss', soft: true),
            ]),
          ], 8));
        }(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    if (!AppData.instance.hasBackend) return card(label('Connect the backend to see this part working.', ink: mut, align: TextAlign.center));
    final part = switch (type) {
      'socfeed' => feed(),
      'soccompose' => compose(),
      'soccomments' => comments(),
      'socpeople' => people(),
      'socprofile' => profile(),
      'socedit' => editProfile(),
      'socchats' => chats(),
      'socchat' => chatRoom(),
      'socalerts' => alertList(),
      'socsettings' => settings(),
      _ => moderation(),
    };
    // The part rises into place when the screen opens.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      child: part,
      builder: (context, t, child) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 22 * (1 - t)), child: child)),
    );
  }
}
