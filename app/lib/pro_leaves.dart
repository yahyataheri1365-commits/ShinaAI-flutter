// "Pro UI" components: KPI card, balance card, quick actions, tile list, media card, greeting header,
// onboarding, bottom action bar, avatar group, loader, pricing plan, rating summary, progress card.
// Most have a built-in loading placeholder (shimmer shapes). Mirrors web/src/ProLeaves.jsx.
part of 'leaves.dart';

const _pInk = Color(0xFF0F172A);
const _pMuted = Color(0xFF64748B);

Widget? _proLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  final color = _c(p, 'color') ?? primary;
  switch (type) {
    case 'kpicard':
      return _ProLoadable(p: p, skeleton: _kpiSkeleton(), child: _Kpi(p: p, color: color));
    case 'balancecard':
      return _ProLoadable(p: p, skeleton: _balanceSkeleton(), child: _Balance(p: p, env: env, color: color));
    case 'iconmenu':
      return _ProLoadable(p: p, skeleton: _iconMenuSkeleton(p), child: _IconMenu(p: p, env: env, color: color));
    case 'tilelist':
      return _ProLoadable(p: p, skeleton: _tileSkeleton(p), child: _TileList(p: p, env: env, color: color));
    case 'mediacard':
      return _ProLoadable(p: p, skeleton: _mediaSkeleton(p), child: _MediaCard(p: p, env: env, color: color));
    case 'greetingheader':
      return _ProLoadable(p: p, skeleton: _greetingSkeleton(p), child: _Greeting(p: p, env: env, color: color));
    case 'onboarding':
      return _Onboarding(p: p, env: env, color: color);
    case 'stickycta':
      return _ProLoadable(p: p, skeleton: _stickySkeleton(), child: _StickyCta(p: p, env: env, color: color));
    case 'avatargroup':
      return _ProLoadable(p: p, skeleton: _avatarSkeleton(p), child: _AvatarGroup(p: p, color: color));
    case 'loader':
      return _ProLoader(p: p, color: color);
    case 'plancard':
      return _ProLoadable(p: p, skeleton: _planSkeleton(), child: _PlanCard(p: p, env: env, color: color));
    case 'ratingsummary':
      return _ProLoadable(p: p, skeleton: _ratingSkeleton(), child: _RatingSummary(p: p, color: color));
    case 'progresscard':
      return _ProLoadable(p: p, skeleton: _progressSkeleton(p), child: _ProgressCard(p: p, env: env, color: color));
    default:
      return null;
  }
}

BoxDecoration _proCardDec({Color border = const Color(0xFFE2E8F0), double width = 1, double radius = 18}) => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border, width: width),
      boxShadow: const [BoxShadow(color: Color(0x0F0F172A), blurRadius: 16, offset: Offset(0, 6))],
    );

/* ---- loading placeholder ---- */

/// Shows [skeleton] while the "loading" switch is on, or for the first "loadingMs" after the screen opens.
class _ProLoadable extends StatefulWidget {
  const _ProLoadable({required this.p, required this.skeleton, required this.child});
  final Map<String, dynamic> p;
  final Widget skeleton;
  final Widget child;
  @override
  State<_ProLoadable> createState() => _ProLoadableState();
}

class _ProLoadableState extends State<_ProLoadable> {
  Timer? _timer;
  bool _timed = false;

  @override
  void initState() {
    super.initState();
    final ms = _d(widget.p, 'loadingMs', 0).round();
    if (ms > 0) {
      _timed = true;
      _timer = Timer(Duration(milliseconds: ms), () {
        if (mounted) setState(() => _timed = false);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loading = _b(widget.p, 'loading', false) || _timed;
    return loading ? _ProPulse(child: widget.skeleton) : widget.child;
  }
}

class _ProPulse extends StatefulWidget {
  const _ProPulse({required this.child});
  final Widget child;
  @override
  State<_ProPulse> createState() => _ProPulseState();
}

class _ProPulseState extends State<_ProPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _ctl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1350))..repeat(reverse: true);

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(opacity: Tween<double>(begin: 1, end: .42).animate(CurvedAnimation(parent: _ctl, curve: Curves.easeInOut)), child: widget.child);
}

Widget _sk({double? w, double h = 12, double r = 8, Color c = const Color(0xFFE2E8F0)}) =>
    Container(width: w, height: h, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(r)));

Widget _pCol(List<Widget> kids, {double gap = 10, CrossAxisAlignment cross = CrossAxisAlignment.start}) {
  final out = <Widget>[];
  for (var i = 0; i < kids.length; i++) {
    if (i > 0) out.add(SizedBox(height: gap));
    out.add(kids[i]);
  }
  return Column(crossAxisAlignment: cross, mainAxisSize: MainAxisSize.min, children: out);
}

Widget _kpiSkeleton() => Container(
      padding: const EdgeInsets.all(16),
      decoration: _proCardDec(),
      child: _pCol([_sk(w: 90, h: 11), _sk(w: 130, h: 26, r: 10), _sk(w: 80, h: 11)]),
    );

Widget _balanceSkeleton() => Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(22)),
      child: _pCol([
        _sk(w: 80, h: 11, c: const Color(0xFFCBD5E1)),
        _sk(w: 150, h: 28, r: 10, c: const Color(0xFFCBD5E1)),
        _sk(w: 70, h: 11, c: const Color(0xFFCBD5E1)),
        Row(children: [
          Expanded(child: _sk(h: 38, r: 12, c: const Color(0xFFCBD5E1))),
          const SizedBox(width: 10),
          Expanded(child: _sk(h: 38, r: 12, c: const Color(0xFFCBD5E1))),
        ]),
      ], gap: 12),
    );

Widget _iconMenuSkeleton(Map<String, dynamic> p) {
  final cols = int.tryParse(_s(p, 'columns', '4')) ?? 4;
  final n = _objs(p, 'items').length.clamp(cols, cols * 2);
  return Wrap(
    spacing: 8,
    runSpacing: 14,
    children: [
      for (var i = 0; i < n; i++)
        SizedBox(width: 62, child: Column(children: [_sk(w: 52, h: 52, r: 16), const SizedBox(height: 8), _sk(w: 36, h: 9)])),
    ],
  );
}

Widget _tileSkeleton(Map<String, dynamic> p) {
  final n = _objs(p, 'items').length.clamp(3, 5);
  return Container(
    padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
    decoration: _proCardDec(),
    child: Column(children: [
      for (var i = 0; i < n; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(children: [
            _sk(w: 42, h: 42, r: 14),
            const SizedBox(width: 12),
            Expanded(child: _pCol([_sk(w: 120, h: 12), _sk(w: 70, h: 9)], gap: 7)),
            _sk(w: 44, h: 12),
          ]),
        ),
    ]),
  );
}

Widget _mediaSkeleton(Map<String, dynamic> p) {
  final horiz = _s(p, 'layout', 'vertical') == 'horizontal';
  final h = _d(p, 'imageHeight', 150);
  final text = Padding(padding: const EdgeInsets.all(14), child: _pCol([_sk(w: 150, h: 15), _sk(h: 10), _sk(w: 80, h: 10)], gap: 9));
  return Container(
    clipBehavior: Clip.antiAlias,
    decoration: _proCardDec(),
    child: horiz ? Row(children: [_sk(w: 120, h: 130, r: 0), Expanded(child: text)]) : Column(children: [_sk(h: h, r: 0), text]),
  );
}

Widget _greetingSkeleton(Map<String, dynamic> p) => _pCol([
      Row(children: [
        _sk(w: 48, h: 48, r: 99),
        const SizedBox(width: 12),
        Expanded(child: _pCol([_sk(w: 80, h: 11), _sk(w: 130, h: 16)], gap: 8)),
        _sk(w: 40, h: 40, r: 99),
      ]),
      if (_b(p, 'showSearch', true)) _sk(h: 46, r: 14),
    ], gap: 12, cross: CrossAxisAlignment.stretch);

Widget _stickySkeleton() => Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: _proCardDec(),
      child: Row(children: [
        Expanded(child: _pCol([_sk(w: 60, h: 10), _sk(w: 100, h: 18)], gap: 7)),
        _sk(w: 130, h: 44, r: 13),
      ]),
    );

Widget _avatarSkeleton(Map<String, dynamic> p) {
  final size = _proAvatarSize(_s(p, 'size', 'md'));
  return Row(mainAxisSize: MainAxisSize.min, children: [
    for (var i = 0; i < 4; i++) Padding(padding: EdgeInsets.only(left: i == 0 ? 0 : 0), child: Align(widthFactor: .72, child: _sk(w: size, h: size, r: 99))),
  ]);
}

Widget _planSkeleton() => Container(
      padding: const EdgeInsets.all(18),
      decoration: _proCardDec(),
      child: _pCol([
        _sk(w: 80, h: 13),
        _sk(w: 120, h: 30, r: 10),
        _sk(w: 180, h: 10),
        _sk(w: 190, h: 11),
        _sk(w: 170, h: 11),
        _sk(w: 150, h: 11),
        _sk(h: 44, r: 13),
      ], gap: 12, cross: CrossAxisAlignment.stretch),
    );

Widget _ratingSkeleton() => Container(
      padding: const EdgeInsets.all(16),
      decoration: _proCardDec(),
      child: Row(children: [
        _pCol([_sk(w: 64, h: 40, r: 10), _sk(w: 70, h: 10)], gap: 8, cross: CrossAxisAlignment.center),
        const SizedBox(width: 18),
        Expanded(child: _pCol([for (var i = 0; i < 5; i++) _sk(h: 7, r: 99)], gap: 9, cross: CrossAxisAlignment.stretch)),
      ]),
    );

Widget _progressSkeleton(Map<String, dynamic> p) => Container(
      padding: const EdgeInsets.all(16),
      decoration: _proCardDec(),
      child: Row(children: [
        if (_s(p, 'shape', 'ring') == 'ring') ...[_sk(w: 84, h: 84, r: 99), const SizedBox(width: 16)],
        Expanded(child: _pCol([_sk(w: 120, h: 14), _sk(w: 170, h: 10)], gap: 9)),
      ]),
    );

/* ---- helpers ---- */

Color _tint(Color c, double a) => c.withValues(alpha: a);

List<double> _proNums(String text) =>
    text.split(',').map((e) => double.tryParse(e.trim())).whereType<double>().take(24).toList();

String _proInitials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).take(2);
  return parts.map((w) => w.substring(0, 1).toUpperCase()).join();
}

double _proAvatarSize(String s) => s == 'sm' ? 28 : s == 'lg' ? 52 : 38;

Widget _proBtn(String label, Color bg, Color fg, VoidCallback onTap, {double v = 11, double h = 18}) => FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        elevation: 0,
        padding: EdgeInsets.symmetric(horizontal: h, vertical: v),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: onTap,
      child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
    );

IconData _proIcon(String name, [IconData fallback = Icons.star_outline]) => navIcons[name] ?? fallback;

/* ---- KPI card ---- */

class _Kpi extends StatelessWidget {
  const _Kpi({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  Widget build(BuildContext context) {
    const trends = {
      'up': [Color(0xFF047857), Color(0xFFECFDF5), '▲'],
      'down': [Color(0xFFB91C1C), Color(0xFFFEF2F2), '▼'],
      'flat': [Color(0xFF475569), Color(0xFFF1F5F9), '●'],
    };
    final t = trends[_s(p, 'trend', 'up')] ?? trends['up']!;
    final nums = _proNums(_s(p, 'spark'));
    final icon = _s(p, 'icon');
    final delta = _s(p, 'delta');
    final note = _s(p, 'note');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _proCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (icon.isNotEmpty)
            Container(
              width: 30, height: 30, margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(color: _tint(color, .12), borderRadius: BorderRadius.circular(10)),
              child: Icon(_proIcon(icon), size: 16, color: color),
            ),
          Expanded(child: Text(_s(p, 'label'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _pMuted))),
        ]),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: Text(_s(p, 'value'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: _pInk, letterSpacing: -.5, height: 1.1))),
          if (nums.length >= 2) SizedBox(width: 84, height: 34, child: CustomPaint(painter: _SparkPainter(nums, color))),
        ]),
        if (delta.isNotEmpty || note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
              if (delta.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(color: t[1] as Color, borderRadius: BorderRadius.circular(99)),
                  child: Text('${t[2]} $delta', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: t[0] as Color)),
                ),
              if (note.isNotEmpty) Text(note, style: const TextStyle(fontSize: 12, color: _pMuted)),
            ]),
          ),
      ]),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.nums, this.color);
  final List<double> nums;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final lo = nums.reduce((a, b) => a < b ? a : b);
    final hi = nums.reduce((a, b) => a > b ? a : b);
    final span = (hi - lo) == 0 ? 1.0 : hi - lo;
    final path = Path();
    for (var i = 0; i < nums.length; i++) {
      final x = i / (nums.length - 1) * size.width;
      final y = size.height - 3 - (nums[i] - lo) / span * (size.height - 6);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 2.2..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.nums != nums || old.color != color;
}

/* ---- Balance card ---- */

class _Balance extends StatefulWidget {
  const _Balance({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_Balance> createState() => _BalanceState();
}

class _BalanceState extends State<_Balance> {
  bool hidden = false;
  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final color = widget.color;
    final to = _c(p, 'colorTo') ?? _tint(color, .72);
    final badge = _s(p, 'badge');
    final b1 = _s(p, 'button');
    final b2 = _s(p, 'button2');
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, to]),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: _tint(color, .35), blurRadius: 26, offset: const Offset(0, 10))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(_s(p, 'title'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white70)),
          if (badge.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .2), borderRadius: BorderRadius.circular(99)),
              child: Text(badge, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Flexible(child: Text(hidden ? '••••••' : _s(p, 'amount'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -.5))),
          if (_b(p, 'hideToggle', true))
            Padding(
              padding: const EdgeInsets.only(left: 10),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => setState(() => hidden = !hidden),
                child: Container(
                  width: 30, height: 30,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), shape: BoxShape.circle),
                  child: Icon(hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 16, color: Colors.white),
                ),
              ),
            ),
        ]),
        if (_s(p, 'subtitle').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(_s(p, 'subtitle'), style: const TextStyle(fontSize: 12, color: Colors.white70, letterSpacing: .4))),
        if (b1.isNotEmpty || b2.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Row(children: [
              if (b1.isNotEmpty) Expanded(child: _proBtn(b1, Colors.white, color, () => _fireAction(widget.env, p['action']), v: 12)),
              if (b1.isNotEmpty && b2.isNotEmpty) const SizedBox(width: 10),
              if (b2.isNotEmpty) Expanded(child: _proBtn(b2, Colors.white.withValues(alpha: .2), Colors.white, () => _fireAction(widget.env, p['action2']), v: 12)),
            ]),
          ),
      ]),
    );
  }
}

/* ---- Quick actions grid ---- */

class _IconMenu extends StatelessWidget {
  const _IconMenu({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final cols = int.tryParse(_s(p, 'columns', '4')) ?? 4;
    final look = _s(p, 'look', 'soft');
    final items = _objs(p, 'items');
    final title = _s(p, 'title');
    Widget cell(Map<String, dynamic> it) {
      final col = _c(it, 'color') ?? color;
      final solid = look == 'solid';
      final badge = _s(it, 'badge');
      return InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _fireAction(env, it['action']),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Stack(clipBehavior: Clip.none, children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                color: solid ? col : look == 'outline' ? Colors.white : _tint(col, .12),
                borderRadius: BorderRadius.circular(16),
                border: look == 'outline' ? Border.all(color: _tint(col, .5), width: 1.5) : null,
              ),
              child: Icon(_proIcon(_s(it, 'icon', 'star')), size: 24, color: solid ? Colors.white : col),
            ),
            if (badge.isNotEmpty)
              Positioned(
                top: -5, right: -8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: const Color(0xFFEF4444), borderRadius: BorderRadius.circular(99), border: Border.all(color: Colors.white, width: 2)),
                  child: Text(badge, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
          ]),
          const SizedBox(height: 7),
          Text(_s(it, 'label'), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
        ]),
      );
    }

    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += cols) {
      final slice = items.skip(i).take(cols).toList();
      rows.add(Padding(
        padding: EdgeInsets.only(top: i == 0 ? 0 : 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var k = 0; k < cols; k++) Expanded(child: k < slice.length ? cell(slice[k]) : const SizedBox.shrink()),
        ]),
      ));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (title.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _pInk))),
      ...rows,
    ]);
  }
}

/* ---- Tile list ---- */

class _TileList extends StatelessWidget {
  const _TileList({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final items = _objs(p, 'items');
    final initial = _s(p, 'avatar', 'icon') == 'initial';
    final dividers = _b(p, 'dividers', true);
    final chevron = _b(p, 'showChevron', false);
    final title = _s(p, 'title');
    const tones = {'positive': Color(0xFF047857), 'negative': Color(0xFFB91C1C)};
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      decoration: _proCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (title.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _pInk))),
        for (var i = 0; i < items.length; i++)
          InkWell(
            onTap: () => _fireAction(env, items[i]['action']),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: BoxDecoration(border: i > 0 && dividers ? const Border(top: BorderSide(color: Color(0xFFF1F5F9))) : null),
              child: Row(children: [
                Stack(clipBehavior: Clip.none, children: [
                  Container(
                    width: 42, height: 42, alignment: Alignment.center,
                    decoration: BoxDecoration(color: _tint(color, .12), borderRadius: BorderRadius.circular(14)),
                    child: initial
                        ? Text(_s(items[i], 'title', '?').trim().isEmpty ? '?' : _s(items[i], 'title').trim().substring(0, 1).toUpperCase(), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: color))
                        : Icon(_proIcon(_s(items[i], 'icon', 'star')), size: 20, color: color),
                  ),
                  if (_b(items[i], 'unread', false))
                    Positioned(top: -2, right: -2, child: Container(width: 10, height: 10, decoration: BoxDecoration(color: const Color(0xFFEF4444), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)))),
                ]),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_s(items[i], 'title'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: _b(items[i], 'unread', false) ? FontWeight.w700 : FontWeight.w600, color: _pInk)),
                    if (_s(items[i], 'subtitle').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(_s(items[i], 'subtitle'), style: const TextStyle(fontSize: 12, color: _pMuted))),
                  ]),
                ),
                if (_s(items[i], 'value').isNotEmpty) Text(_s(items[i], 'value'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: tones[_s(items[i], 'tone')] ?? _pInk)),
                if (chevron) const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.chevron_right, size: 20, color: Color(0xFFCBD5E1))),
              ]),
            ),
          ),
      ]),
    );
  }
}

/* ---- Media card ---- */

class _MediaCard extends StatelessWidget {
  const _MediaCard({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final layout = _s(p, 'layout', 'vertical');
    final h = _d(p, 'imageHeight', 150);
    final tag = _s(p, 'tag');
    final price = _s(p, 'price');
    final btn = _s(p, 'button');
    Widget tagChip() => Positioned(
          top: 10, left: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99)),
            child: Text(tag, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        );
    if (layout == 'overlay') {
      return GestureDetector(
        onTap: () => _fireAction(env, p['action']),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: h + 70,
            child: Stack(fit: StackFit.expand, children: [
              Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, _tint(color, .6)]))),
              pictureOf(p, env, height: h + 70, width: double.infinity),
              Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Color(0x000F172A), Color(0xD10F172A)]))),
              if (tag.isNotEmpty) tagChip(),
              Positioned(
                left: 16, right: 16, bottom: 14,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(_s(p, 'title'), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white, height: 1.2)),
                  if (_s(p, 'subtitle').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(_s(p, 'subtitle'), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: Colors.white70))),
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Flexible(child: Text(_s(p, 'meta'), style: const TextStyle(fontSize: 12.5, color: Colors.white70))),
                      if (price.isNotEmpty) Text(price, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white)),
                    ]),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      );
    }
    final horiz = layout == 'horizontal';
    final body = Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(_s(p, 'title'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _pInk, height: 1.25)),
        if (_s(p, 'subtitle').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(_s(p, 'subtitle'), style: const TextStyle(fontSize: 13, color: Color(0xFF475569), height: 1.4))),
        if (_s(p, 'meta').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(_s(p, 'meta'), style: const TextStyle(fontSize: 12, color: _pMuted))),
        if (price.isNotEmpty || btn.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Flexible(child: Text(price, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _pInk))),
              if (btn.isNotEmpty) _proBtn(btn, color, Colors.white, () => _fireAction(env, p['action']), v: 8, h: 16),
            ]),
          ),
      ]),
    );
    final pic = Stack(children: [
      SizedBox(width: horiz ? 120 : double.infinity, height: horiz ? null : h, child: pictureOf(p, env, height: horiz ? null : h, width: horiz ? 120 : double.infinity)),
      if (tag.isNotEmpty) tagChip(),
    ]);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: _proCardDec(),
      child: horiz ? IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [SizedBox(width: 120, child: pic), Expanded(child: body)])) : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [pic, body]),
    );
  }
}

/* ---- Greeting header ---- */

class _Greeting extends StatelessWidget {
  const _Greeting({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final name = _s(p, 'name');
    final has = _s(p, 'srcUpload').isNotEmpty || _s(p, 'src').startsWith('http');
    final count = _s(p, 'bellCount');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        InkWell(
          customBorder: const CircleBorder(),
          onTap: () => _fireAction(env, p['action']),
          child: Container(
            width: 48, height: 48, alignment: Alignment.center, clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: _tint(color, .15), shape: BoxShape.circle),
            child: has ? pictureOf(p, env, height: 48, width: 48) : Text(name.trim().isEmpty ? '' : name.trim().substring(0, 1).toUpperCase(), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_s(p, 'greeting'), style: const TextStyle(fontSize: 13, color: _pMuted)),
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: _pInk)),
            if (_s(p, 'subtitle').isNotEmpty) Text(_s(p, 'subtitle'), style: const TextStyle(fontSize: 12, color: _pMuted)),
          ]),
        ),
        if (_b(p, 'showBell', true))
          InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _fireAction(env, p['bellAction']),
            child: Stack(clipBehavior: Clip.none, children: [
              Container(width: 42, height: 42, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: const Color(0xFFE2E8F0))), child: const Icon(Icons.notifications_none, size: 20, color: _pInk)),
              if (count.isNotEmpty)
                Positioned(
                  top: -3, right: -3,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: const Color(0xFFEF4444), borderRadius: BorderRadius.circular(99), border: Border.all(color: Colors.white, width: 2)),
                    child: Text(count, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white)),
                  ),
                ),
            ]),
          ),
      ]),
      if (_b(p, 'showSearch', true))
        Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            const Icon(Icons.search, size: 18, color: _pMuted),
            const SizedBox(width: 10),
            Expanded(child: Text(_s(p, 'searchPlaceholder'), style: const TextStyle(fontSize: 14, color: _pMuted))),
          ]),
        ),
    ]);
  }
}

/* ---- Onboarding slides ---- */

class _Onboarding extends StatefulWidget {
  const _Onboarding({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<_Onboarding> {
  int i = 0;
  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final color = widget.color;
    final slides = _objs(p, 'slides');
    final idx = slides.isEmpty ? 0 : i.clamp(0, slides.length - 1);
    final s = slides.isEmpty ? <String, dynamic>{} : slides[idx];
    final last = idx >= slides.length - 1;
    return Container(
      height: _d(p, 'height', 380),
      padding: const EdgeInsets.all(18),
      decoration: _proCardDec(),
      child: Column(children: [
        SizedBox(
          height: 28,
          child: Align(
            alignment: Alignment.centerRight,
            child: _b(p, 'showSkip', true) && !last ? InkWell(onTap: () => _fireAction(widget.env, p['action']), child: Text(_s(p, 'skipText', 'Skip'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _pMuted))) : null,
          ),
        ),
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 96, height: 96,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_tint(color, .18), _tint(color, .05)])),
              child: Icon(_proIcon(_s(s, 'icon', 'sparkles'), Icons.auto_awesome), size: 44, color: color),
            ),
            const SizedBox(height: 14),
            Text(_s(s, 'title'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _pInk, height: 1.2)),
            const SizedBox(height: 14),
            Text(_s(s, 'text'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: Color(0xFF475569), height: 1.5)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var k = 0; k < slides.length; k++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: k == idx ? 22 : 7, height: 7,
                decoration: BoxDecoration(color: k == idx ? color : const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(99)),
              ),
          ]),
        ),
        SizedBox(
          width: double.infinity,
          child: _proBtn(last ? _s(p, 'doneText', 'Get started') : _s(p, 'nextText', 'Next'), color, Colors.white, () {
            if (last) {
              _fireAction(widget.env, p['action']);
            } else {
              setState(() => i = idx + 1);
            }
          }, v: 14),
        ),
      ]),
    );
  }
}

/* ---- Bottom action bar ---- */

class _StickyCta extends StatelessWidget {
  const _StickyCta({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final label = _s(p, 'label');
    final value = _s(p, 'value');
    final note = _s(p, 'note');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: _b(p, 'raised', true) ? const [BoxShadow(color: Color(0x1A0F172A), blurRadius: 20, offset: Offset(0, -4))] : null,
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            if (label.isNotEmpty) Text(label, style: const TextStyle(fontSize: 12, color: _pMuted)),
            if (value.isNotEmpty) Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _pInk, height: 1.15)),
            if (note.isNotEmpty) Text(note, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
          ]),
        ),
        const SizedBox(width: 12),
        _proBtn(_s(p, 'button'), color, Colors.white, () => _fireAction(env, p['action']), v: 13, h: 26),
      ]),
    );
  }
}

/* ---- Avatar group ---- */

class _AvatarGroup extends StatelessWidget {
  const _AvatarGroup({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  Widget build(BuildContext context) {
    const palette = [Color(0xFF6366F1), Color(0xFFEC4899), Color(0xFFF59E0B), Color(0xFF10B981), Color(0xFF06B6D4), Color(0xFF8B5CF6), Color(0xFFEF4444), Color(0xFF3B82F6)];
    final size = _proAvatarSize(_s(p, 'size', 'md'));
    final items = _objs(p, 'items');
    final max = _d(p, 'max', 4).round().clamp(1, 8);
    final shown = items.take(max).toList();
    final extra = (items.length - shown.length) + _d(p, 'more', 0).round();
    Widget ring(Widget child, Color bg) => Align(
          widthFactor: .72,
          child: Container(
            width: size, height: size, alignment: Alignment.center, clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
            child: child,
          ),
        );
    final label = _s(p, 'label');
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < shown.length; i++)
        ring(
          _s(shown[i], 'src').startsWith('http')
              ? CachedNetworkImage(imageUrl: _s(shown[i], 'src'), fit: BoxFit.cover, width: size, height: size, errorWidget: (_, __, ___) => const SizedBox.shrink())
              : Text(_proInitials(_s(shown[i], 'name')), style: TextStyle(fontSize: size * .36, fontWeight: FontWeight.w700, color: Colors.white)),
          palette[i % palette.length],
        ),
      if (extra > 0) ring(Text('+$extra', style: TextStyle(fontSize: size * .34, fontWeight: FontWeight.w700, color: const Color(0xFF334155))), const Color(0xFFF1F5F9)),
      if (label.isNotEmpty) Padding(padding: const EdgeInsets.only(left: 18), child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF475569)))),
    ]);
  }
}

/* ---- Loader ---- */

class _ProLoader extends StatefulWidget {
  const _ProLoader({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_ProLoader> createState() => _ProLoaderState();
}

class _ProLoaderState extends State<_ProLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _ctl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final color = widget.color;
    final size = _d(p, 'size', 44);
    final variant = _s(p, 'variant', 'spinner');
    final msg = _s(p, 'message');
    final h = _d(p, 'height', 160);
    Widget body;
    if (variant == 'dots') {
      body = AnimatedBuilder(
        animation: _ctl,
        builder: (_, __) => Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 3; i++)
            Builder(builder: (_) {
              final t = ((_ctl.value - i * .16) % 1.0 + 1.0) % 1.0;
              final lift = t < .5 ? (t * 2) : (2 - t * 2);
              return Container(
                margin: EdgeInsets.symmetric(horizontal: size * .09),
                transform: Matrix4.translationValues(0, -size * .3 * lift, 0),
                width: size * .26, height: size * .26,
                decoration: BoxDecoration(color: color.withValues(alpha: .45 + .55 * lift), shape: BoxShape.circle),
              );
            }),
        ]),
      );
    } else if (variant == 'bar') {
      body = SizedBox(width: size * 3, child: ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(minHeight: (size * .12).clamp(4, 14), color: color, backgroundColor: _tint(color, .18))));
    } else if (variant == 'pulse') {
      body = AnimatedBuilder(
        animation: _ctl,
        builder: (_, __) {
          final t = _ctl.value < .5 ? _ctl.value * 2 : 2 - _ctl.value * 2;
          return Opacity(opacity: .5 + .5 * t, child: Container(width: size * (.55 + .45 * t), height: size * (.55 + .45 * t), decoration: BoxDecoration(color: color, shape: BoxShape.circle)));
        },
      );
    } else if (variant == 'ring') {
      body = SizedBox(width: size, height: size, child: CircularProgressIndicator(strokeWidth: (size * .1).clamp(3, 10), color: color, backgroundColor: _tint(color, .18)));
    } else {
      body = SizedBox(width: size, height: size, child: CircularProgressIndicator(strokeWidth: 3, strokeCap: StrokeCap.round, color: color));
    }
    return Container(
      height: h > 0 ? h : null,
      alignment: Alignment.center,
      padding: h > 0 ? null : const EdgeInsets.all(8),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        body,
        if (msg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(msg, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _pMuted))),
      ]),
    );
  }
}

/* ---- Pricing plan ---- */

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final hi = _b(p, 'highlight', true);
    final feats = _objs(p, 'features');
    final badge = _s(p, 'badge');
    final period = _s(p, 'period');
    final desc = _s(p, 'description');
    final card = Container(
      margin: EdgeInsets.only(top: badge.isNotEmpty ? 11 : 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: hi ? color : const Color(0xFFE2E8F0), width: hi ? 2 : 1),
        boxShadow: [BoxShadow(color: hi ? _tint(color, .18) : const Color(0x0F0F172A), blurRadius: hi ? 28 : 16, offset: const Offset(0, 8))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(_s(p, 'name'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _pMuted)),
        const SizedBox(height: 4),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Text(_s(p, 'price'), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: _pInk, letterSpacing: -1)),
          if (period.isNotEmpty) Padding(padding: const EdgeInsets.only(left: 5), child: Text(period, style: const TextStyle(fontSize: 13, color: _pMuted))),
        ]),
        if (desc.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(desc, style: const TextStyle(fontSize: 13, color: Color(0xFF475569)))),
        const SizedBox(height: 14),
        for (final f in feats)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Row(children: [
              Container(
                width: 18, height: 18, alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: _b(f, 'included', true) ? _tint(color, .14) : const Color(0xFFF1F5F9)),
                child: Text(_b(f, 'included', true) ? '✓' : '–', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _b(f, 'included', true) ? color : const Color(0xFF94A3B8))),
              ),
              const SizedBox(width: 9),
              Expanded(child: Text(_s(f, 'text'), style: TextStyle(fontSize: 13.5, color: _b(f, 'included', true) ? const Color(0xFF334155) : const Color(0xFF94A3B8), decoration: _b(f, 'included', true) ? null : TextDecoration.lineThrough))),
            ]),
          ),
        const SizedBox(height: 7),
        SizedBox(width: double.infinity, child: _proBtn(_s(p, 'button'), hi ? color : _tint(color, .1), hi ? Colors.white : color, () => _fireAction(env, p['action']), v: 13)),
      ]),
    );
    if (badge.isEmpty) return card;
    return Stack(clipBehavior: Clip.none, children: [
      card,
      Positioned(
        top: 0, left: 18,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99)),
          child: Text(badge, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
        ),
      ),
    ]);
  }
}

/* ---- Rating summary ---- */

class _RatingSummary extends StatelessWidget {
  const _RatingSummary({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final avg = double.tryParse(_s(p, 'average')) ?? 0;
    final bars = _s(p, 'distribution').split(',').map((e) => ((double.tryParse(e.trim()) ?? 0).clamp(0, 100)).toDouble()).toList();
    while (bars.length < 5) {
      bars.add(0);
    }
    final stars = [for (var n = 1; n <= 5; n++) avg >= n - .25 ? '★' : '☆'].join();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _proCardDec(),
      child: Row(children: [
        Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_s(p, 'average'), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: _pInk, height: 1)),
          Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(stars, style: const TextStyle(fontSize: 14, letterSpacing: 2, color: Color(0xFFF59E0B)))),
          Text(_s(p, 'total'), style: const TextStyle(fontSize: 11, color: _pMuted)),
        ]),
        const SizedBox(width: 18),
        Expanded(
          child: Column(children: [
            for (var i = 0; i < 5; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  SizedBox(width: 12, child: Text('${5 - i}', style: const TextStyle(fontSize: 11, color: _pMuted))),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(value: bars[i] / 100, minHeight: 7, color: color, backgroundColor: const Color(0xFFF1F5F9)),
                    ),
                  ),
                ]),
              ),
          ]),
        ),
      ]),
    );
  }
}

/* ---- Progress / goal card ---- */

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final pct = _d(p, 'value', 72).clamp(0, 100).toDouble();
    final ring = _s(p, 'shape', 'ring') == 'ring';
    final inside = _s(p, 'centerText').isNotEmpty ? _s(p, 'centerText') : '${pct.round()}%';
    final icon = _s(p, 'icon');
    final btn = _s(p, 'button');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _proCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          if (ring)
            SizedBox(
              width: 84, height: 84,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox(width: 84, height: 84, child: CircularProgressIndicator(value: pct / 100, strokeWidth: 9, strokeCap: StrokeCap.round, color: color, backgroundColor: _tint(color, .14))),
                Text(inside, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _pInk)),
              ]),
            ),
          if (ring) const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                if (icon.isNotEmpty) Padding(padding: const EdgeInsets.only(right: 7), child: Icon(_proIcon(icon), size: 16, color: color)),
                Expanded(child: Text(_s(p, 'title'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _pInk))),
              ]),
              if (_s(p, 'subtitle').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text(_s(p, 'subtitle'), style: const TextStyle(fontSize: 13, color: _pMuted))),
            ]),
          ),
          if (!ring) Text(inside, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _pInk)),
        ]),
        if (!ring)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: pct / 100, minHeight: 10, color: color, backgroundColor: _tint(color, .14))),
          ),
        if (btn.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 14), child: _proBtn(btn, _tint(color, .1), color, () => _fireAction(env, p['action']), v: 12)),
      ]),
    );
  }
}
