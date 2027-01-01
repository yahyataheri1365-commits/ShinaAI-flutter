// Phase 5 app components: product card, slider, quantity stepper, stories strip, audio player,
// chat thread, radio cards, time slots, swatch picker, month calendar, countdown, REST API list,
// empty state, copy code box, notifications/activity feed. Mirrors web/src/AppLeaves.jsx.
part of 'leaves.dart';

Widget? _appLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  final color = _c(p, 'color') ?? primary;
  switch (type) {
    case 'productcard':
      return _ProductCard(p: p, env: env, color: color);
    case 'slider':
      return _RangeSlider(p: p, color: color);
    case 'quantity':
      return _QuantityStepper(p: p, color: color);
    case 'stories':
      return _StoriesStrip(p: p, env: env, color: color);
    case 'audioplayer':
      return _AudioPlayer(p: p, env: env, color: color);
    case 'chatthread':
      return _ChatThread(p: p, color: color);
    case 'radiogroup':
      return _RadioCards(p: p, color: color);
    case 'timeslots':
      return _TimeSlots(p: p, color: color);
    case 'swatchpicker':
      return _SwatchPicker(p: p, color: color);
    case 'calendargrid':
      return _CalendarGrid(p: p, color: color);
    case 'countdown':
      return _CountdownTimer(p: p, color: color);
    case 'datalist':
      return _DataList(p: p, primary: primary, env: env);
    case 'apilist':
      return _ApiList(p: p, color: color);
    case 'emptystate':
      return _EmptyState(p: p, env: env, color: color);
    case 'copybox':
      return _CopyBox(p: p, color: color);
    case 'activityfeed':
      return _ActivityFeed(p: p, color: color);
    default:
      return null;
  }
}

BoxDecoration _appCardDec([Color bg = Colors.white, Color border = const Color(0xFFE2E8F0)]) => BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: border),
    );

void _fireAction(LeafEnv env, dynamic action) {
  if (action is Map) {
    final a = action.cast<String, dynamic>();
    if (a['type'] == 'navigate' && a['screen'] is String) {
      env.onNavigate(a['screen'] as String);
    } else if (a['type'] != 'none') {
      env.onAction(a);
    }
  }
}

/* 1. Product Card */
class _ProductCard extends StatefulWidget {
  const _ProductCard({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<_ProductCard> {
  int qty = 0;
  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final badge = _s(p, 'badge');
    final rating = _d(p, 'rating', 4.5);
    final mrp = _s(p, 'mrp');
    final sub = _s(p, 'subtitle');
    final qtyCtrl = _b(p, 'qtyControl', true);
    return Container(
      decoration: _appCardDec(),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Stack(children: [
          pictureOf(p, widget.env, height: 156, width: double.infinity),
          if (badge.isNotEmpty)
            Positioned(
              top: 10, left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: widget.color, borderRadius: BorderRadius.circular(99)),
                child: Text(badge, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ),
          if (rating > 0)
            Positioned(
              bottom: 8, right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xD10F172A), borderRadius: BorderRadius.circular(99)),
                child: Text('★ $rating', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
              ),
            ),
        ]),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_s(p, 'title', 'Product'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
            if (sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(sub, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)))),
            const SizedBox(height: 10),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Expanded(child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(_s(p, 'price', '₹999'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Color(0xFF0F172A))),
                if (mrp.isNotEmpty)
                  Padding(padding: const EdgeInsets.only(left: 6), child: Text(mrp, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8), decoration: TextDecoration.lineThrough))),
              ])),
              if (qtyCtrl && qty > 0)
                Container(
                  decoration: BoxDecoration(border: Border.all(color: widget.color, width: 1.5), borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    GestureDetector(onTap: () => setState(() => qty = math.max(0, qty - 1)), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text('−', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: widget.color)))),
                    Text('$qty', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: widget.color)),
                    GestureDetector(onTap: () => setState(() => qty++), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text('+', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: widget.color)))),
                  ]),
                )
              else
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: widget.color, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), minimumSize: Size.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  onPressed: () {
                    if (qtyCtrl) setState(() => qty = 1);
                    _fireAction(widget.env, p['action']);
                  },
                  child: Text(_s(p, 'button', 'Add to cart'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ),
            ]),
          ]),
        ),
      ]),
    );
  }
}

/* 2. Range Slider */
class _RangeSlider extends StatefulWidget {
  const _RangeSlider({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_RangeSlider> createState() => _RangeSliderState();
}

class _RangeSliderState extends State<_RangeSlider> {
  late double val;
  @override
  void initState() {
    super.initState();
    final mn = _d(widget.p, 'min', 0), mx = math.max(mn + 1, _d(widget.p, 'max', 1000));
    val = _d(widget.p, 'value', 450).clamp(mn, mx);
  }

  @override
  Widget build(BuildContext context) {
    final mn = _d(widget.p, 'min', 0), mx = math.max(mn + 1, _d(widget.p, 'max', 1000));
    final step = math.max(1.0, _d(widget.p, 'step', 25));
    final divs = math.max(1, ((mx - mn) / step).round());
    final pre = _s(widget.p, 'prefix'), suf = _s(widget.p, 'suffix');
    return Container(
      decoration: _appCardDec(),
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(child: Text(_s(widget.p, 'label', 'Budget'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(color: widget.color.withValues(alpha: .12), borderRadius: BorderRadius.circular(99)),
            child: Text('$pre${val.round()}$suf', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: widget.color)),
          ),
        ]),
        Slider(value: val.clamp(mn, mx), min: mn, max: mx, divisions: divs, activeColor: widget.color, onChanged: (v) => setState(() => val = v)),
        if (_b(widget.p, 'showBounds', true))
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('$pre${mn.round()}$suf', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
            Text('$pre${mx.round()}$suf', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
          ]),
      ]),
    );
  }
}

/* 3. Quantity Stepper */
class _QuantityStepper extends StatefulWidget {
  const _QuantityStepper({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_QuantityStepper> createState() => _QuantityStepperState();
}

class _QuantityStepperState extends State<_QuantityStepper> {
  late int val;
  @override
  void initState() {
    super.initState();
    final mn = _d(widget.p, 'min', 1).round(), mx = math.max(mn, _d(widget.p, 'max', 20).round());
    val = _d(widget.p, 'value', 1).round().clamp(mn, mx);
  }

  @override
  Widget build(BuildContext context) {
    final mn = _d(widget.p, 'min', 1).round(), mx = math.max(mn, _d(widget.p, 'max', 20).round());
    final step = math.max(1, _d(widget.p, 'step', 1).round());
    final unit = _s(widget.p, 'unit', 'items');
    Widget boxBtn(String t, bool enabled, VoidCallback onTap) => InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 34, height: 34, alignment: Alignment.center,
            decoration: BoxDecoration(color: enabled ? Colors.white : const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE2E8F0))),
            child: Text(t, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: enabled ? const Color(0xFF0F172A) : const Color(0xFFCBD5E1))),
          ),
        );
    return Container(
      decoration: _appCardDec(),
      padding: const EdgeInsets.all(12),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_s(widget.p, 'label', 'Quantity'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            if (unit.isNotEmpty) Text('$val $unit', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          ]),
        ),
        const SizedBox(width: 8),
        Row(mainAxisSize: MainAxisSize.min, spacing: 10, children: [
          boxBtn('−', val > mn, () => setState(() => val = math.max(mn, val - step))),
          Text('$val', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: widget.color)),
          boxBtn('+', val < mx, () => setState(() => val = math.min(mx, val + step))),
        ]),
      ]),
    );
  }
}

/* 4. Stories Strip */
class _StoriesStrip extends StatefulWidget {
  const _StoriesStrip({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_StoriesStrip> createState() => _StoriesStripState();
}

class _StoriesStripState extends State<_StoriesStrip> {
  final Set<int> seen = {};
  @override
  Widget build(BuildContext context) {
    final items = _objs(widget.p, 'items');
    final size = _d(widget.p, 'size', 62);
    return SizedBox(
      height: size + 24,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (ctx, i) {
          final it = items[i];
          final isSeen = seen.contains(i) || _b(it, 'seen', false);
          final name = _s(it, 'name', 'User');
          final hasPic = (it['srcUpload'] is String && (it['srcUpload'] as String).isNotEmpty) || _s(it, 'src').startsWith('http');
          return GestureDetector(
            onTap: () {
              setState(() => seen.add(i));
              showDialog<void>(
                context: context,
                builder: (d) => Dialog(
                  backgroundColor: const Color(0xFF0F172A),
                  clipBehavior: Clip.antiAlias,
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                        IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.of(d).pop()),
                      ]),
                    ),
                    pictureOf(it, widget.env, urlKey: _s(it, 'storySrc').isNotEmpty ? 'storySrc' : 'src', uploadKey: it['storyUpload'] != null ? 'storyUpload' : 'srcUpload', height: 280),
                    Padding(padding: const EdgeInsets.all(14), child: Text(_s(it, 'caption', name), style: const TextStyle(color: Color(0xFFCBD5E1)))),
                  ]),
                ),
              );
            },
            child: SizedBox(
              width: size + 8,
              child: Column(children: [
                Container(
                  width: size, height: size, padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: isSeen ? null : LinearGradient(colors: [widget.color, const Color(0xFFEC4899), const Color(0xFFF59E0B)]),
                    color: isSeen ? const Color(0xFFCBD5E1) : null,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: ClipOval(
                      child: hasPic
                          ? pictureOf(it, widget.env, height: size - 9, width: size - 9)
                          : Container(color: const Color(0xFFF1F5F9), alignment: Alignment.center, child: Text(name.substring(0, math.min(2, name.length)).toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w700))),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
              ]),
            ),
          );
        },
      ),
    );
  }
}

/* 5. Audio Player */
class _AudioPlayer extends StatefulWidget {
  const _AudioPlayer({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_AudioPlayer> createState() => _AudioPlayerState();
}

class _AudioPlayerState extends State<_AudioPlayer> {
  bool playing = false;
  double pct = 0.28;
  Timer? timer;

  @override
  void dispose() { timer?.cancel(); super.dispose(); }

  void _toggle() {
    setState(() => playing = !playing);
    timer?.cancel();
    if (playing) {
      timer = Timer.periodic(const Duration(milliseconds: 400), (_) {
        if (!mounted) return;
        setState(() => pct = pct >= 1.0 ? 0.0 : (pct + 0.02).clamp(0.0, 1.0));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final hasCover = (p['coverUpload'] is String && (p['coverUpload'] as String).isNotEmpty) || _s(p, 'cover').startsWith('http');
    return Container(
      decoration: _appCardDec(),
      padding: const EdgeInsets.all(12),
      child: Column(spacing: 10, children: [
        Row(spacing: 12, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 48, height: 48, color: widget.color.withValues(alpha: .12),
              child: hasCover ? pictureOf(p, widget.env, urlKey: 'cover', uploadKey: 'coverUpload', height: 48, width: 48) : Icon(Icons.music_note, color: widget.color),
            ),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_s(p, 'title', 'Podcast'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              Text(_s(p, 'artist', 'Studio FM'), style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
            ]),
          ),
          IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: widget.color),
            onPressed: _toggle,
            icon: Icon(playing ? Icons.pause : Icons.play_arrow, color: Colors.white),
          ),
        ]),
        Row(spacing: 8, children: [
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(trackHeight: 4, thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6)),
              child: Slider(value: pct, activeColor: widget.color, onChanged: (v) => setState(() => pct = v)),
            ),
          ),
          Text(_s(p, 'duration', '03:45'), style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
        ]),
      ]),
    );
  }
}

/* 6. Chat / AI Thread */
class _ChatThread extends StatefulWidget {
  const _ChatThread({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_ChatThread> createState() => _ChatThreadState();
}

class _ChatThreadState extends State<_ChatThread> {
  late List<Map<String, dynamic>> msgs;
  final ctrl = TextEditingController();
  bool sending = false;
  int? chatId;

  @override
  void initState() {
    super.initState();
    msgs = List<Map<String, dynamic>>.from(_objs(widget.p, 'messages'));
  }

  @override
  void dispose() { ctrl.dispose(); super.dispose(); }

  Future<bool> _ensureShinaLogin() async {
    if (await AppData.instance.shinaHasSession()) return true;
    final username = TextEditingController();
    final password = TextEditingController();
    final server = TextEditingController(text: AppData.defaultShinaUrl);
    final credentials = await showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('ورود به شینا'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: server, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'آدرس سرور شینا')),
          const SizedBox(height: 8),
          TextField(controller: username, autofocus: true, decoration: const InputDecoration(labelText: 'نام کاربری')),
          const SizedBox(height: 8),
          TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'رمز عبور')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, {
            'username': username.text, 'password': password.text, 'server': server.text,
          }), child: const Text('ورود')),
        ],
      ),
    );
    final u = username.text;
    final p = password.text;
    final s = server.text;
    username.dispose(); password.dispose(); server.dispose();
    if (credentials == null) return false;
    try {
      await AppData.instance.shinaLogin(username: credentials['username'] ?? u, password: credentials['password'] ?? p, baseUrl: credentials['server'] ?? s);
      return true;
    } on DataError catch (e) {
      if (mounted) setState(() => msgs.add({'sender': 'bot', 'text': e.message, 'time': 'خطا'}));
      return false;
    }
  }

  Future<void> _send(String text) async {
    final clean = text.trim();
    if (clean.isEmpty || sending) return;
    ctrl.clear();
    if (!await _ensureShinaLogin()) return;
    if (!mounted) return;
    setState(() {
      sending = true;
      msgs.add({'sender': 'user', 'text': clean, 'time': 'اکنون'});
    });
    try {
      final result = await AppData.instance.shinaSendMessage(clean, chatId: chatId);
      if (!mounted) return;
      setState(() {
        chatId = (result['chat_id'] as num?)?.toInt() ?? chatId;
        msgs.add({'sender': 'bot', 'text': '${result['reply'] ?? ''}', 'time': 'شینا'});
      });
    } on DataError catch (e) {
      if (mounted) setState(() => msgs.add({'sender': 'bot', 'text': e.message, 'time': 'خطا'}));
    } catch (_) {
      if (mounted) setState(() => msgs.add({'sender': 'bot', 'text': 'خطای غیرمنتظره در ارتباط با شینا.', 'time': 'خطا'}));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sugs = _strs(widget.p, 'suggestions', const []);
    return Container(
      decoration: _appCardDec(),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: const BoxDecoration(color: Color(0xFFF8FAFC), border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0)))),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Row(spacing: 8, children: [
              Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF16A34A), shape: BoxShape.circle)),
              Text(_s(widget.p, 'title', 'Assistant'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            ]),
            Text('${msgs.length} msgs', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(spacing: 8, children: [
            for (final m in msgs)
              Align(
                alignment: m['sender'] == 'user' ? Alignment.centerRight : Alignment.centerLeft,
                child: Column(crossAxisAlignment: m['sender'] == 'user' ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
                  Container(
                    constraints: const BoxConstraints(maxWidth: 260),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: m['sender'] == 'user' ? widget.color : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(_s(m, 'text'), style: TextStyle(fontSize: 13, color: m['sender'] == 'user' ? Colors.white : const Color(0xFF0F172A))),
                  ),
                  if (_s(m, 'time').isNotEmpty) Text(_s(m, 'time'), style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
                ]),
              ),
          ]),
        ),
        if (sugs.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: Row(spacing: 6, children: [
              for (final s in sugs) ActionChip(label: Text(s, style: const TextStyle(fontSize: 11)), onPressed: () => _send(s)),
            ]),
          ),
        if (_b(widget.p, 'composer', true))
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(color: Color(0xFFF8FAFC), border: Border(top: BorderSide(color: Color(0xFFE2E8F0)))),
            child: Row(spacing: 8, children: [
              Expanded(
                child: TextField(
                  controller: ctrl,
                  onSubmitted: _send,
                  decoration: InputDecoration(
                    hintText: _s(widget.p, 'placeholder', 'Type a message…'),
                    isDense: true, filled: true, fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              FilledButton(style: FilledButton.styleFrom(backgroundColor: widget.color), onPressed: sending ? null : () => _send(ctrl.text), child: sending ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('ارسال')),
            ]),
          ),
      ]),
    );
  }
}

/* 7. Radio Cards */
class _RadioCards extends StatefulWidget {
  const _RadioCards({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_RadioCards> createState() => _RadioCardsState();
}

class _RadioCardsState extends State<_RadioCards> {
  late int pick;
  @override
  void initState() { super.initState(); pick = _d(widget.p, 'selected', 0).round(); }

  @override
  Widget build(BuildContext context) {
    final opts = _objs(widget.p, 'options');
    final lbl = _s(widget.p, 'label');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (lbl.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(lbl, style: const TextStyle(fontWeight: FontWeight.w600))),
      for (var i = 0; i < opts.length; i++) ...[
        GestureDetector(
          onTap: () => setState(() => pick = i),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: pick == i ? widget.color.withValues(alpha: .06) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: pick == i ? widget.color : const Color(0xFFE2E8F0), width: 1.5),
            ),
            child: Row(spacing: 12, children: [
              Container(
                width: 18, height: 18,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: pick == i ? widget.color : const Color(0xFF94A3B8), width: 2)),
                child: pick == i ? Center(child: Container(width: 9, height: 9, decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle))) : null,
              ),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_s(opts[i], 'label'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  if (_s(opts[i], 'description').isNotEmpty) Text(_s(opts[i], 'description'), style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ]),
              ),
              if (_s(opts[i], 'meta').isNotEmpty) Text(_s(opts[i], 'meta'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: pick == i ? widget.color : const Color(0xFF475569))),
            ]),
          ),
        ),
      ],
    ]);
  }
}

/* 8. Time Slots */
class _TimeSlots extends StatefulWidget {
  const _TimeSlots({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_TimeSlots> createState() => _TimeSlotsState();
}

class _TimeSlotsState extends State<_TimeSlots> {
  int pick = -1;
  @override
  void initState() {
    super.initState();
    final slots = _strs(widget.p, 'slots', const []);
    final booked = _strs(widget.p, 'booked', const []).toSet();
    pick = slots.indexWhere((s) => !booked.contains(s));
  }

  @override
  Widget build(BuildContext context) {
    final slots = _strs(widget.p, 'slots', const []);
    final booked = _strs(widget.p, 'booked', const []).toSet();
    final cols = _d(widget.p, 'columns', 3).round().clamp(2, 4);
    return Container(
      decoration: _appCardDec(),
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(child: Text(_s(widget.p, 'label', 'Select time slot'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
          const SizedBox(width: 8),
          Text(_s(widget.p, 'dateText'), style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
        ]),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 2.5),
          itemCount: slots.length,
          itemBuilder: (_, i) {
            final s = slots[i];
            final dis = booked.contains(s), on = !dis && pick == i;
            return GestureDetector(
              onTap: dis ? null : () => setState(() => pick = i),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: dis ? const Color(0xFFF1F5F9) : on ? widget.color : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: on ? widget.color : const Color(0xFFE2E8F0), width: 1.5),
                ),
                child: Text(s, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: dis ? const Color(0xFF94A3B8) : on ? Colors.white : const Color(0xFF334155), decoration: dis ? TextDecoration.lineThrough : null)),
              ),
            );
          },
        ),
      ]),
    );
  }
}

/* 9. Swatch Picker */
class _SwatchPicker extends StatefulWidget {
  const _SwatchPicker({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_SwatchPicker> createState() => _SwatchPickerState();
}

class _SwatchPickerState extends State<_SwatchPicker> {
  late int pick;
  @override
  void initState() { super.initState(); pick = _d(widget.p, 'selected', 0).round(); }

  @override
  Widget build(BuildContext context) {
    final items = _objs(widget.p, 'items');
    final isColor = _s(widget.p, 'mode', 'text') == 'color';
    final active = items.isEmpty ? null : items[pick.clamp(0, items.length - 1)];
    return Container(
      decoration: _appCardDec(),
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(child: Text(_s(widget.p, 'label', 'Select variant'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
          const SizedBox(width: 8),
          if (active != null) Flexible(child: Text(_s(active, 'label'), style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)))),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < items.length; i++)
            GestureDetector(
              onTap: () => setState(() => pick = i),
              child: isColor
                  ? Container(
                      width: 30, height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _c(items[i], 'color') ?? widget.color,
                        border: Border.all(color: i == pick ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0), width: i == pick ? 2.5 : 1.5),
                      ),
                    )
                  : Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: i == pick ? widget.color.withValues(alpha: .1) : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: i == pick ? widget.color : const Color(0xFFE2E8F0), width: 1.5),
                      ),
                      child: Text(_s(items[i], 'label'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: i == pick ? widget.color : const Color(0xFF334155))),
                    ),
            ),
        ]),
      ]),
    );
  }
}

/* 10. Month Calendar Grid */
class _CalendarGrid extends StatefulWidget {
  const _CalendarGrid({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_CalendarGrid> createState() => _CalendarGridState();
}

class _CalendarGridState extends State<_CalendarGrid> {
  late int sel;
  @override
  void initState() { super.initState(); sel = _d(widget.p, 'selectedDay', 14).round(); }

  @override
  Widget build(BuildContext context) {
    final days = _d(widget.p, 'daysInMonth', 31).round().clamp(28, 31);
    final offset = _d(widget.p, 'startWeekday', 1).round().clamp(0, 6);
    final events = _objs(widget.p, 'events');
    final evMap = <int, String>{for (final e in events) _d(e, 'day', 1).round(): _s(e, 'label', 'Event')};

    return Container(
      decoration: _appCardDec(),
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(_s(widget.p, 'title', 'Calendar'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          Text('${events.length} events', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          for (final w in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
            Expanded(child: Center(child: Text(w, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF94A3B8))))),
        ]),
        const SizedBox(height: 6),
        GridView.builder(
          shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 4, crossAxisSpacing: 4),
          itemCount: offset + days,
          itemBuilder: (_, idx) {
            if (idx < offset) return const SizedBox.shrink();
            final d = idx - offset + 1;
            final on = d == sel, hasEv = evMap.containsKey(d);
            return GestureDetector(
              onTap: () => setState(() => sel = d),
              child: Container(
                decoration: BoxDecoration(
                  color: on ? widget.color : hasEv ? widget.color.withValues(alpha: .1) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('$d', style: TextStyle(fontSize: 12, fontWeight: on || hasEv ? FontWeight.w700 : FontWeight.w500, color: on ? Colors.white : const Color(0xFF0F172A))),
                  if (hasEv) Container(width: 4, height: 4, margin: const EdgeInsets.only(top: 2), decoration: BoxDecoration(shape: BoxShape.circle, color: on ? Colors.white : widget.color)),
                ]),
              ),
            );
          },
        ),
        if (evMap.containsKey(sel))
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: widget.color.withValues(alpha: .1), borderRadius: BorderRadius.circular(10)),
            child: Text('Day $sel: ${evMap[sel]}', style: TextStyle(color: widget.color, fontSize: 12, fontWeight: FontWeight.w600)),
          ),
      ]),
    );
  }
}

/* 11. Countdown Timer */
class _CountdownTimer extends StatefulWidget {
  const _CountdownTimer({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_CountdownTimer> createState() => _CountdownTimerState();
}

class _CountdownTimerState extends State<_CountdownTimer> {
  late int rem;
  late int initSec;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    initSec = _d(widget.p, 'hours', 12).round() * 3600 + _d(widget.p, 'minutes', 45).round() * 60 + _d(widget.p, 'seconds', 30).round();
    rem = initSec;
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => rem = rem > 0 ? rem - 1 : initSec);
    });
  }

  @override
  void dispose() { timer?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final h = '${rem ~/ 3600}'.padLeft(2, '0');
    final m = '${(rem % 3600) ~/ 60}'.padLeft(2, '0');
    final s = '${rem % 60}'.padLeft(2, '0');
    if (_s(widget.p, 'style', 'cards') == 'inline') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: widget.color.withValues(alpha: .1), borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(_s(widget.p, 'label'), style: TextStyle(fontWeight: FontWeight.w600, color: widget.color)),
          Text('$h:$m:$s', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, fontFamily: 'monospace', color: widget.color)),
        ]),
      );
    }
    Widget digit(String v, String unit) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(12)),
            child: Column(children: [
              Text(v, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700, fontFamily: 'monospace')),
              Text(unit, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
            ]),
          ),
        );
    return Container(
      decoration: _appCardDec(),
      padding: const EdgeInsets.all(12),
      child: Column(children: [
        if (_s(widget.p, 'label').isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(_s(widget.p, 'label'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF64748B)))),
        Row(spacing: 8, children: [digit(h, 'HRS'), digit(m, 'MIN'), digit(s, 'SEC')]),
      ]),
    );
  }
}

/* 12. REST API List */
class _ApiList extends StatefulWidget {
  const _ApiList({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_ApiList> createState() => _ApiListState();
}

class _ApiListState extends State<_ApiList> {
  late List<Map<String, dynamic>> rows;
  String status = 'sample';

  @override
  void initState() {
    super.initState();
    rows = _objs(widget.p, 'fallbackItems').take(_d(widget.p, 'limit', 4).round()).toList();
  }

  Future<void> _fetch() async {
    final url = _s(widget.p, 'url');
    if (url.isEmpty) return;
    setState(() => status = 'loading');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final req = await client.getUrl(Uri.parse(url));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode < 200 || res.statusCode >= 300) throw const HttpException('HTTP error');
      dynamic data = jsonDecode(body);
      final pathStr = _s(widget.p, 'itemsPath').trim();
      if (pathStr.isNotEmpty) {
        for (final seg in pathStr.split('.')) {
          if (data is Map) data = data[seg];
        }
      }
      if (data is! List) throw const FormatException('Not list');
      final tK = _s(widget.p, 'titleKey', 'title'), sK = _s(widget.p, 'subtitleKey', 'body');
      final lim = _d(widget.p, 'limit', 4).round();
      if (mounted) {
        setState(() {
          rows = data.take(lim).whereType<Map>().map((m) => {'title': '${m[tK] ?? 'Item'}', 'subtitle': '${m[sK] ?? ''}'}).toList();
          status = 'live';
        });
      }
    } catch (_) {
      if (mounted) setState(() => status = 'sample');
    } finally {
      client.close(force: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _appCardDec(),
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_s(widget.p, 'title', 'Live API'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            Text(status == 'live' ? 'Live JSON' : status == 'loading' ? 'Fetching…' : 'Preview data', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
          ]),
          OutlinedButton(onPressed: status == 'loading' ? null : _fetch, child: Text(status == 'loading' ? 'Loading…' : 'Fetch live')),
        ]),
        const SizedBox(height: 8),
        for (final r in rows)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE2E8F0))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_s(r, 'title'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              if (_s(r, 'subtitle').isNotEmpty) Text(_s(r, 'subtitle'), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
            ]),
          ),
      ]),
    );
  }
}

/* 13. Empty State */
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final btn = _s(p, 'button');
    return Container(
      decoration: _appCardDec(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Column(children: [
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(color: color.withValues(alpha: .12), shape: BoxShape.circle),
          child: Icon(navIcons[_s(p, 'icon', 'box')] ?? Icons.inbox_outlined, color: color, size: 24),
        ),
        const SizedBox(height: 10),
        Text(_s(p, 'title', 'Nothing here yet'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        if (_s(p, 'subtitle').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(_s(p, 'subtitle'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)))),
        if (btn.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: FilledButton(style: FilledButton.styleFrom(backgroundColor: color), onPressed: () => _fireAction(env, p['action']), child: Text(btn)),
          ),
      ]),
    );
  }
}

/* 14. Copy Code Box */
class _CopyBox extends StatefulWidget {
  const _CopyBox({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_CopyBox> createState() => _CopyBoxState();
}

class _CopyBoxState extends State<_CopyBox> {
  bool copied = false;
  @override
  Widget build(BuildContext context) {
    final code = _s(widget.p, 'code', 'WELCOME25');
    return Container(
      decoration: BoxDecoration(color: widget.color.withValues(alpha: .06), borderRadius: BorderRadius.circular(14), border: Border.all(color: widget.color, width: 1.5)),
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (_s(widget.p, 'label').isNotEmpty) Text(_s(widget.p, 'label').toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: widget.color)),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(child: Text(code, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, fontFamily: 'monospace'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: copied ? const Color(0xFF16A34A) : widget.color),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: code));
              setState(() => copied = true);
              Future.delayed(const Duration(milliseconds: 1500), () { if (mounted) setState(() => copied = false); });
            },
            child: Text(copied ? 'Copied!' : _s(widget.p, 'button', 'Copy')),
          ),
        ]),
        if (_s(widget.p, 'hint').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_s(widget.p, 'hint'), style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)))),
      ]),
    );
  }
}

/* 15. Notifications / Activity Feed */
class _ActivityFeed extends StatefulWidget {
  const _ActivityFeed({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_ActivityFeed> createState() => _ActivityFeedState();
}

class _ActivityFeedState extends State<_ActivityFeed> {
  late List<Map<String, dynamic>> items;
  @override
  void initState() {
    super.initState();
    items = _objs(widget.p, 'items').map((e) => Map<String, dynamic>.from(e)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final anyUnread = items.any((x) => _b(x, 'unread', false));
    return Container(
      decoration: _appCardDec(),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0)))),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(child: Text(_s(widget.p, 'title', 'Notifications'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
            if (_b(widget.p, 'markRead', true) && anyUnread)
              GestureDetector(
                onTap: () => setState(() { for (final x in items) x['unread'] = false; }),
                child: Text('Mark all read', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: widget.color)),
              ),
          ]),
        ),
        for (var i = 0; i < items.length; i++)
          InkWell(
            onTap: () => setState(() => items[i]['unread'] = false),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: _b(items[i], 'unread', false) ? widget.color.withValues(alpha: .05) : Colors.white,
                border: i < items.length - 1 ? const Border(bottom: BorderSide(color: Color(0xFFF1F5F9))) : null,
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
                Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(color: widget.color.withValues(alpha: .12), borderRadius: BorderRadius.circular(10)),
                  child: Icon(navIcons[_s(items[i], 'icon', 'bell')] ?? Icons.notifications_outlined, size: 16, color: widget.color),
                ),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Expanded(child: Text(_s(items[i], 'title'), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                      Text(_s(items[i], 'time'), style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                    ]),
                    if (_s(items[i], 'body').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(_s(items[i], 'body'), style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)))),
                  ]),
                ),
                if (_b(items[i], 'unread', false))
                  Container(width: 8, height: 8, margin: const EdgeInsets.only(top: 6), decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle)),
              ]),
            ),
          ),
      ]),
    );
  }
}

/* Rows of a table in the connected database. */
/// Rows from a list API as a list, cards, table, bar chart or one big number. Mirrors web/src/DataList.jsx.
class _DataList extends StatefulWidget {
  const _DataList({required this.p, required this.primary, required this.env});
  final Map<String, dynamic> p;
  final Color primary;
  final LeafEnv env;
  @override
  State<_DataList> createState() => _DataListState();
}

class _DataListState extends State<_DataList> {
  List<Map<String, dynamic>>? rows;
  String error = '';
  String seen = '';
  String query = ''; // the filters in use
  int pages = 1; // "Load more"
  bool more = false;
  int? total;
  Timer? wait;
  String search = ''; // typed in the list's own search box

  @override
  void initState() {
    super.initState();
    AppData.instance.addListener(_load);
    AppData.instance.typed.addListener(_typed);
    // After this frame, so the inputs on the screen have registered.
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    wait?.cancel();
    AppData.instance.removeListener(_load);
    AppData.instance.typed.removeListener(_typed);
    super.dispose();
  }

  void _typed() {
    wait?.cancel();
    wait = Timer(const Duration(milliseconds: 300), _load);
  }

  Map<String, dynamic>? get _api => AppData.instance.apiFor(_s(widget.p, 'collection'), 'list');

  Future<void> _load() async {
    if (!mounted) return;
    final data = AppData.instance;
    final api = _api;
    if (api == null || !data.hasBackend) {
      setState(() { rows = []; error = data.hasBackend ? 'Choose a list API for this component' : 'No database connected'; });
      return;
    }
    final params = <String, String>{'limit': '${_d(widget.p, 'limit', 20).round()}'};
    if (_b(widget.p, 'searchBox', false) && search.trim().isNotEmpty) params['q'] = search.trim();
    for (final k in (api['params'] as List? ?? const [])) {
      final v = '${data.fields['$k']?.value ?? ''}';
      if (v.isNotEmpty) params['$k'] = v;
    }
    final asked = '${api['name']}|$params';
    if (asked != query) {
      query = asked;
      pages = 1;
    }
    final key = '${data.version}|$asked|$pages';
    if (key == seen) return;
    seen = key;
    try {
      final next = <Map<String, dynamic>>[];
      var again = false;
      int? count;
      for (var page = 1; page <= pages; page++) {
        final res = await data.page('${api['name']}', {...params, if (page > 1) 'page': '$page'});
        next.addAll(res.items);
        again = res.more;
        count = res.total;
        if (!res.more) break;
      }
      if (mounted && key == seen) setState(() { rows = next; more = again; total = count; error = ''; });
    } on DataError catch (e) {
      if (mounted && key == seen) setState(() { rows = []; error = e.message; });
    }
  }

  // A "Link to table" field shows the linked row's name, not its id.
  List<String> get _links => (_api?['links'] as List? ?? const []).map((l) => '$l').toList();
  List<String> _keys(Map<String, dynamic> r) =>
      r.keys.where((k) => k != 'id' && k != 'createdAt' && k != 'updatedAt' && k != 'mine' && !_links.any((l) => k.startsWith('${l}_'))).toList();
  Object? _read(Map<String, dynamic> r, String k) => _links.contains(k) ? r['${k}_label'] : r[k];
  String _text(Object? v) => v is bool ? (v ? 'Yes' : 'No') : '${v ?? ''}';
  String _pick(Map<String, dynamic> r, String setting, int index) {
    final keys = _keys(r);
    final chosen = _s(widget.p, setting);
    final key = chosen.isNotEmpty ? chosen : (index >= 0 && index < keys.length ? keys[index] : '');
    return _text(_read(r, key));
  }

  double _number(Map<String, dynamic> r) => double.tryParse('${r[_s(widget.p, 'valueField')] ?? ''}') ?? 0;
  String _tidy(double n) => n == n.roundToDouble() ? n.round().toString() : n.toStringAsFixed(2);

  String _prefixed(String setting, String s) => s.isEmpty ? s : '${_s(widget.p, setting)}$s';

  void Function()? _opener(Map<String, dynamic> r) {
    final screen = widget.p['editScreen'];
    final api = _api;
    if (screen is! String || api == null) return null;
    return () {
      AppData.instance.picked = PickedRow(screen, '${api['table']}', r);
      widget.env.onAction({'type': 'screen', 'screen': screen});
    };
  }

  Widget? _trash(Map<String, dynamic> r) {
    if (!_b(widget.p, 'canDelete', true)) return null;
    final name = _s(widget.p, 'deleteApi');
    final api = AppData.instance.apiFor(name.isNotEmpty ? name : '${_api?['table']}', 'delete');
    if (api == null || (api['access'] == 'owner' && r['mine'] != true)) return null;
    return IconButton(
      tooltip: 'Delete',
      visualDensity: VisualDensity.compact,
      icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626), size: 20),
      onPressed: () async {
        if (!AppData.instance.confirmed('${r['id']}')) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text('Tap again to delete')));
          return;
        }
        try {
          await AppData.instance.remove('${api['name']}', '${r['id']}');
        } on DataError catch (e) {
          if (mounted) setState(() => error = e.message);
        }
      },
    );
  }

  Widget? _photo(Map<String, dynamic> r, double width, double height) {
    final field = _s(widget.p, 'imageField');
    if (field.isEmpty) return null;
    final url = '${r[field] ?? ''}';
    final blank = Container(width: width, height: height, color: widget.primary.withValues(alpha: .1), child: const Icon(Icons.image_outlined));
    return url.startsWith('http')
        ? CachedNetworkImage(imageUrl: url, width: width, height: height, fit: BoxFit.cover, errorWidget: (_, __, ___) => blank)
        : blank;
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final color = _c(p, 'color') ?? widget.primary;
    final title = _s(p, 'title', 'Saved items');
    final list = rows;
    // A banner strip with no heading and no empty text takes no space until it has rows.
    if (_s(p, 'emptyText', 'Nothing here yet').isEmpty && title.isEmpty && !_b(p, 'searchBox', false) && error.isEmpty && (list?.isEmpty ?? true)) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
          if (title.isNotEmpty) Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          if (_b(p, 'searchBox', false))
            TextField(
              decoration: const InputDecoration(hintText: 'Search…', prefixIcon: Icon(Icons.search), isDense: true),
              textInputAction: TextInputAction.search,
              onChanged: (v) {
                search = v;
                _typed();
              },
            ),
          if (error.isNotEmpty) Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12)),
          if (list == null)
            const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator()))
          else if (list.isEmpty)
            if (error.isEmpty) Text(_s(p, 'emptyText', 'Nothing here yet'), textAlign: TextAlign.center) else const SizedBox.shrink()
          else
            ..._body(list, color),
          if (more && pages < 20 && _s(p, 'layout', 'list') != 'total')
            OutlinedButton(onPressed: () { pages++; _load(); }, child: const Text('Load more')),
        ]),
      ),
    );
  }

  List<Widget> _body(List<Map<String, dynamic>> list, Color color) {
    final p = widget.p;
    final valueField = _s(p, 'valueField');
    switch (_s(p, 'layout', 'list')) {
      case 'total':
        final n = valueField.isEmpty ? (total ?? list.length).toDouble() : list.fold<double>(0, (s, r) => s + _number(r));
        return [Text(_tidy(n), style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: color))];
      case 'bars':
        final top = list.fold<double>(1, (m, r) => _number(r).abs() > m ? _number(r).abs() : m);
        return [
          for (final r in list)
            InkWell(
              onTap: _opener(r),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 3, children: [
                Row(children: [
                  Expanded(child: Text(_pick(r, 'titleField', 0), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
                  Text(_tidy(_number(r)), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ]),
                ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: _number(r).abs() / top, minHeight: 9, color: color, backgroundColor: color.withValues(alpha: .12))),
              ]),
            ),
        ];
      case 'table':
        final cols = _keys(list.first);
        final trash = [for (final r in list) _trash(r)];
        final deletable = trash.any((t) => t != null);
        return [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              showCheckboxColumn: false,
              columnSpacing: 18,
              headingRowColor: WidgetStatePropertyAll(color.withValues(alpha: .08)),
              columns: [for (final k in cols) DataColumn(label: Text(k.replaceAll('_', ' '))), if (deletable) const DataColumn(label: Text(''))],
              rows: [
                for (var i = 0; i < list.length; i++)
                  DataRow(
                    onSelectChanged: _opener(list[i]) == null ? null : (_) => _opener(list[i])!(),
                    cells: [
                      for (final k in cols)
                        DataCell('${_read(list[i], k)}'.startsWith('http')
                            ? ClipRRect(borderRadius: BorderRadius.circular(6), child: CachedNetworkImage(imageUrl: '${_read(list[i], k)}', width: 30, height: 30, fit: BoxFit.cover))
                            : Text(_text(_read(list[i], k)), maxLines: 1, overflow: TextOverflow.ellipsis)),
                      if (deletable) DataCell(trash[i] ?? const SizedBox.shrink()),
                    ],
                  ),
              ],
            ),
          ),
        ];
      case 'cards':
        return [
          LayoutBuilder(builder: (context, box) {
            final width = (box.maxWidth - 10) / 2;
            return Wrap(spacing: 10, runSpacing: 10, children: [for (final r in list) SizedBox(width: width, child: _card(r, width, color))]);
          }),
        ];
      default:
        return [for (final r in list) _row(r, color)];
    }
  }

  Widget _card(Map<String, dynamic> r, double width, Color color) {
    final sub = _prefixed('subtitlePrefix', _pick(r, 'subtitleField', 1));
    final badge = _s(widget.p, 'badgeField').isEmpty ? '' : _prefixed('badgePrefix', _pick(r, 'badgeField', -1));
    final photo = _photo(r, width, 96);
    final trash = _trash(r);
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _opener(r),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (photo != null) photo,
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
              Text(_pick(r, 'titleField', 0), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              if (sub.isNotEmpty) Text(sub, style: const TextStyle(fontSize: 11)),
              if (badge.isNotEmpty || trash != null)
                Row(children: [
                  Expanded(child: Text(badge, style: TextStyle(fontWeight: FontWeight.w700, color: color))),
                  if (trash != null) trash,
                ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _row(Map<String, dynamic> r, Color color) {
    final sub = _prefixed('subtitlePrefix', _pick(r, 'subtitleField', 1));
    final badge = _s(widget.p, 'badgeField').isEmpty ? '' : _prefixed('badgePrefix', _pick(r, 'badgeField', -1));
    final photo = _photo(r, 44, 44);
    final trash = _trash(r);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: _opener(r),
      leading: photo == null ? null : ClipRRect(borderRadius: BorderRadius.circular(8), child: photo),
      title: Text(_pick(r, 'titleField', 0)),
      subtitle: sub.isEmpty ? null : Text(sub),
      trailing: badge.isEmpty && trash == null
          ? null
          : Row(mainAxisSize: MainAxisSize.min, children: [
              if (badge.isNotEmpty) Text(badge, style: TextStyle(fontWeight: FontWeight.w700, color: color)),
              if (trash != null) trash,
            ]),
    );
  }
}
