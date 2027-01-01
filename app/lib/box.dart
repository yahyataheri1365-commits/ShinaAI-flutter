// Box / Container: the universal parent component. Mirrors web/src/box.js and BoxView.jsx.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'box_grid.dart';

import 'navbar.dart' show NavbarConfig;
import 'topbar.dart' show uploadProvider;

/* ---------- safe readers ---------- */

Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};
List<Map<String, dynamic>> _list(dynamic v) =>
    v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : <Map<String, dynamic>>[];
double _d(dynamic v, [double f = 0]) => v is num ? v.toDouble() : f;
double? _dn(dynamic v) => v is num ? v.toDouble() : null;
String _s(dynamic v, [String f = '']) => v is String ? v : f;
bool _b(dynamic v) => v == true;
List<double> _quad(dynamic v) => v is List && v.length == 4 ? v.map((e) => _d(e)).toList() : [0, 0, 0, 0];

Color _hex(dynamic v, [Color f = Colors.transparent]) {
  if (v is! String || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(v)) return f;
  return Color(int.parse(v.substring(1), radix: 16) | 0xFF000000);
}

Color _alpha(Color c, double opacity) => c.withValues(alpha: (opacity / 100).clamp(0.0, 1.0));

bool isBoxComponent(Map<String, dynamic> c) => c['type'] == 'box';

/// A "canvas" box is a free design, drawn at a fixed width and scaled to the phone (web: FitWidth).
bool isCanvasBox(Map<String, dynamic> c) => isBoxComponent(c) && _m(c['props'])['containerType'] == 'canvas';

Widget fitCanvas(Map<String, dynamic> c, Widget box) {
  final size = _m(_m(c['props'])['size']);
  final w = _d(_m(size['width'])['value'], 360), h = _d(_m(size['height'])['value'], 720);
  return AspectRatio(
    aspectRatio: w / h,
    child: FittedBox(fit: BoxFit.fill, child: SizedBox(width: w, height: h, child: box)),
  );
}

const _families = <String, String>{
  'sans': 'sans-serif',
  'serif': 'serif',
  'mono': 'monospace',
  'condensed': 'sans-serif-condensed',
};

/// Box settings with this device's responsive overrides applied (web: resolveBox).
Map<String, dynamic> resolveBox(Map<String, dynamic> props, String device) {
  final p = <String, dynamic>{for (final e in props.entries) e.key: e.value is Map ? Map<String, dynamic>.from(e.value as Map) : e.value};
  final o = _m(_m(props['responsive'])[device]);
  for (final e in o.entries) {
    final parts = e.key.split('.');
    if (parts.length == 2 && p[parts[0]] is Map && e.value != null) (p[parts[0]] as Map)[parts[1]] = e.value;
  }
  final layout = p['layout'] as Map;
  if (device == 'mobile' && layout['stackOnMobile'] == true) {
    if (layout['type'] == 'grid') {
      (p['grid'] as Map)['columns'] = 1;
      (p['grid'] as Map)['template'] = '';
    } else if (_s(layout['direction']).startsWith('row')) {
      layout['direction'] = 'column';
    }
  }
  return p;
}

/// Typography a box hands down to text inside it (and to boxes inside it).
class BoxText extends InheritedWidget {
  const BoxText({super.key, required this.style, this.align, this.transform, this.ellipsis = false, required super.child});
  final TextStyle style;
  final TextAlign? align;
  final String? transform;
  final bool ellipsis;

  static BoxText? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<BoxText>();

  @override
  bool updateShouldNotify(BoxText old) =>
      style != old.style || align != old.align || transform != old.transform || ellipsis != old.ellipsis;
}

String applyCase(String text, String? mode) {
  switch (mode) {
    case 'uppercase':
      return text.toUpperCase();
    case 'lowercase':
      return text.toLowerCase();
    case 'capitalize':
      return text.replaceAllMapped(RegExp(r'(^|\s)(\S)'), (m) => '${m[1]}${m[2]!.toUpperCase()}');
    default:
      return text;
  }
}

/// What a box needs from the screen.
class BoxEnv {
  const BoxEnv({
    required this.device,
    required this.screen,
    required this.uploads,
    required this.onAction,
    required this.leaf,
  });
  final String device;
  final Size screen;
  final Map<String, dynamic> uploads;
  final Future<void> Function(Map<String, dynamic> action) onAction;
  final Widget Function(BuildContext context, Map<String, dynamic> c) leaf;

  static BoxEnv of(BuildContext context, {
    required Map<String, dynamic> uploads,
    required Future<void> Function(Map<String, dynamic>) onAction,
    required Widget Function(BuildContext, Map<String, dynamic>) leaf,
  }) {
    final size = MediaQuery.sizeOf(context);
    return BoxEnv(device: NavbarConfig.deviceFor(size.width), screen: size, uploads: uploads, onAction: onAction, leaf: leaf);
  }
}

/// The invisible box a styled component (any non-box with a "style") is drawn in.
Map<String, dynamic> styledBoxOf(Map<String, dynamic> c) {
  final st = _m(c['style']);
  final size = _m(st['size']);
  return {
    'id': '${c['id']}~style',
    'type': 'box',
    'props': {
      'name': 'Style',
      'layout': {'type': 'flex', 'direction': 'column', 'align': 'stretch', 'justify': 'start', 'wrap': false, 'stackOnMobile': false},
      'grid': <String, dynamic>{},
      'position': {'type': 'static'},
      'overflow': {'mode': 'visible'},
      'states': {'cursor': 'auto'},
      'animation': {'entrance': 'none', 'loop': 'none'},
      'responsive': <String, dynamic>{},
      'locked': false,
      'hidden': false,
      ...st,
      'size': {
        'width': size['width'] ?? {'mode': 'fill', 'value': 100},
        'height': size['height'] ?? {'mode': 'auto', 'value': 100},
        ...size,
      },
    },
    'children': [{...c}..remove('style')],
  };
}

bool boxShownOn(Map<String, dynamic> c, String device) {
  if (!isBoxComponent(c)) {
    // A styled component can be hidden on some devices.
    final devices = (_m(_m(c['style'])['visibility'])['devices'] as List?);
    return devices == null || devices.contains(device);
  }
  final p = _m(c['props']);
  if (_b(p['hidden'])) return false;
  final devices = (_m(p['visibility'])['devices'] as List?) ?? const ['mobile', 'tablet', 'desktop'];
  return devices.contains(device);
}

/* ---------- placing children ---------- */

/// How the parent arranges its children: decides Expanded / Align / spans for each child.
class _Parent {
  const _Parent({required this.type, required this.row, required this.boundedMain, required this.width, required this.p});
  final String type; // flex | grid | stack
  final bool row;
  final bool boundedMain; // the main axis has a fixed size: fill / grow can share the free space
  final double? width; // content width, when known
  final Map<String, dynamic> p; // resolved parent box props
  String get align => _s(_m(p['layout'])['align'], 'stretch');
}

Alignment _alignOf(String h, String v) {
  double x(String s) => s == 'start' ? -1 : s == 'end' ? 1 : 0;
  return Alignment(x(h), x(v));
}

/// A child placed in its parent box: sizing that depends on the parent (fill, percent, grow, align).
Widget _place(BuildContext context, Map<String, dynamic> c, Widget w, _Parent parent, BoxEnv env) {
  final it = _m(c['item']);
  final grow = _d(it['grow']).round();
  final self = _s(it['alignSelf'], 'auto');
  final box = isBoxComponent(c);
  final p = box ? resolveBox(_m(c['props']), env.device) : const <String, dynamic>{};
  final size = _m(p['size']);
  final wMode = box ? _s(_m(size['width'])['mode'], 'fill') : '';
  final wVal = _d(_m(size['width'])['value']);
  final hMode = box ? _s(_m(size['height'])['mode'], 'auto') : '';

  if (parent.type == 'grid') {
    // Spans and alignment are handled by BoxGrid; only percent widths need help here.
    if (box && wMode == 'percent') return FractionallySizedBox(widthFactor: (wVal / 100).clamp(0.0, 1.0), alignment: Alignment.topLeft, child: w);
    return w;
  }
  if (parent.type == 'stack') return w;

  if (parent.row) {
    final fill = (box && wMode == 'fill') || grow > 0;
    if (fill && parent.boundedMain) return Expanded(flex: math.max(grow, 1), child: w);
    if (box && wMode == 'percent' && parent.width != null) return SizedBox(width: parent.width! * wVal / 100, child: w);
    if (!box) {
      // Text, inputs, images, cards and lists need a width in a row: they shrink like CSS when there
      // is room to share, or get a sensible width in a horizontally scrolling row.
      if (parent.width != null) return Flexible(child: w);
      return SizedBox(width: c['type'] == 'text' || c['type'] == 'button' ? null : 240, child: w);
    }
    return w;
  }
  // Column
  if ((box && hMode == 'fill') || grow > 0) {
    if (parent.boundedMain) return Expanded(flex: math.max(grow, 1), child: _crossFit(w, self, wMode, wVal, box, parent));
  }
  return _crossFit(w, self, wMode, wVal, box, parent);
}

// Cross-axis (width) of a child in a column.
Widget _crossFit(Widget w, String self, String wMode, double wVal, bool box, _Parent parent) {
  if (parent.width == null) return w; // unbounded width (e.g. a fit-content floating box): nothing to stretch to
  final align = self != 'auto' ? self : parent.align;
  final x = align == 'center' ? 0.0 : align == 'end' ? 1.0 : -1.0;
  if (box && wMode == 'percent') {
    return FractionallySizedBox(widthFactor: (wVal / 100).clamp(0.0, 1.0), alignment: Alignment(x, -1), child: w);
  }
  if (box && wMode == 'fill') return align == 'stretch' || parent.align == 'stretch' ? w : SizedBox(width: double.infinity, child: w);
  if (self == 'stretch') return SizedBox(width: double.infinity, child: w);
  if (box || self != 'auto') {
    // Fit-content / fixed widths keep their size in a stretching column.
    if (align == 'stretch' && !box) return w;
    return Align(alignment: Alignment(align == 'stretch' ? -1 : x, -1), child: w);
  }
  return w;
}

List<GridTrack> _gridColumns(Map<String, dynamic> p) {
  final grid = _m(p['grid']);
  return GridTrack.parse(_s(grid['template']), _d(grid['columns'], 2).round());
}

/* ---------- the box ---------- */

class BoxWidget extends StatefulWidget {
  const BoxWidget({super.key, required this.c, required this.env, this.topLevel = false});
  final Map<String, dynamic> c;
  final BoxEnv env;
  final bool topLevel;

  @override
  State<BoxWidget> createState() => _BoxWidgetState();
}

class _BoxWidgetState extends State<BoxWidget> with TickerProviderStateMixin {
  bool hovered = false;
  bool pressed = false;
  bool focused = false;
  bool? collapsed;
  AnimationController? entrance;
  AnimationController? loop;
  bool started = false;
  ScrollPosition? watched;
  final scrollCtl = ScrollController();
  final hScrollCtl = ScrollController();
  final childKeys = <String, GlobalKey>{};

  Map<String, dynamic> get props => _m(widget.c['props']);
  Map<String, dynamic> get anim => _m(props['animation']);

  @override
  void initState() {
    super.initState();
    _setupAnimation();
  }

  @override
  void didUpdateWidget(BoxWidget old) {
    super.didUpdateWidget(old);
    final a = _m(_m(old.c['props'])['animation']);
    if (a.toString() != anim.toString()) {
      entrance?.dispose();
      loop?.dispose();
      entrance = null;
      loop = null;
      started = false;
      _setupAnimation();
    }
    final was = _b(_m(_m(old.c['props'])['visibility'])['collapsed']);
    final now = _b(_m(props['visibility'])['collapsed']);
    if (was != now) collapsed = null;
  }

  void _setupAnimation() {
    final a = anim;
    final duration = Duration(milliseconds: _d(a['duration'], 500).round());
    if (_s(a['entrance'], 'none') != 'none') entrance = AnimationController(vsync: this, duration: duration);
    if (_s(a['loop'], 'none') != 'none') {
      final loopMs = math.max(_d(a['duration'], 500), ['float', 'pulse'].contains(a['loop']) ? 1500.0 : 600.0);
      loop = AnimationController(vsync: this, duration: Duration(milliseconds: loopMs.round()));
    }
    if (entrance == null && loop == null) return;
    if (_s(a['trigger']) == 'scroll') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _watchScroll());
    } else {
      _start();
    }
  }

  void _watchScroll() {
    if (!mounted || started) return;
    if (_inView()) { _start(); return; }
    watched = Scrollable.maybeOf(context)?.position;
    watched?.addListener(_onScroll);
    if (watched == null) _start();
  }

  void _onScroll() {
    if (mounted && !started && _inView()) {
      watched?.removeListener(_onScroll);
      _start();
    }
  }

  bool _inView() {
    final ro = context.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize) return false;
    final top = ro.localToGlobal(Offset.zero).dy;
    final h = MediaQuery.sizeOf(context).height;
    return top < h * 0.92 && top + ro.size.height > 0;
  }

  Future<void> _start() async {
    if (started) return;
    started = true;
    final a = anim;
    final delay = Duration(milliseconds: _d(a['delay']).round());
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (!mounted) return;
    if (entrance != null) await entrance!.forward().orCancel.catchError((_) {});
    if (!mounted || loop == null) return;
    final times = _d(a['iterations']).round();
    if (times == 0) {
      loop!.repeat();
    } else {
      loop!.repeat(count: times);
    }
  }

  @override
  void dispose() {
    watched?.removeListener(_onScroll);
    entrance?.dispose();
    loop?.dispose();
    scrollCtl.dispose();
    hScrollCtl.dispose();
    super.dispose();
  }

  Curve get _curve {
    switch (_s(anim['easing'], 'easeOut')) {
      case 'linear':
        return Curves.linear;
      case 'ease':
        return Curves.ease;
      case 'easeIn':
        return Curves.easeIn;
      case 'easeInOut':
        return Curves.easeInOut;
      case 'spring':
        return Curves.easeOutBack;
      default:
        return Curves.easeOut;
    }
  }

  void _run(Map<String, dynamic> action) {
    if (_s(action['type']) == 'toggle') {
      setState(() => collapsed = !(collapsed ?? _b(_m(props['visibility'])['collapsed'])));
    } else {
      widget.env.onAction(action);
    }
  }

  @override
  Widget build(BuildContext context) {
    final env = widget.env;
    final p = resolveBox(props, env.device);
    final kids = _list(widget.c['children']).where((k) => boxShownOn(k, env.device)).toList();
    final size = _m(p['size']);
    final width = _m(size['width']);
    final height = _m(size['height']);
    final overflow = _m(p['overflow']);
    final vis = _m(p['visibility']);
    final states = _m(p['states']);
    final action = _m(p['action']);
    final disabled = _b(states['disabled']);
    final isCollapsed = collapsed ?? _b(vis['collapsed']);
    final scroll = _s(overflow['mode']) == 'scroll';
    final axis = _s(overflow['axis'], 'vertical');

    // 1. Children laid out (flex / grid / stack), plus "free inside parent" children on top.
    Widget content = LayoutBuilder(builder: (context, cons) => _layout(context, p, kids, cons));
    // A component placed on a canvas has a fixed size, and the phone can draw it a little taller than the
    // editor did (fonts, buttons, pictures). It is then shrunk to fit instead of being cut off.
    if (_s(p['containerType']).startsWith('cv-widget') && kids.length == 1 && _s(_m(_m(_m(kids.first['props'])['size'])['height'])['mode']) != 'fill') {
      content = LayoutBuilder(
        builder: (context, cons) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.topCenter,
          child: SizedBox(width: cons.maxWidth, child: _layout(context, p, kids, BoxConstraints(maxWidth: cons.maxWidth))),
        ),
      );
    }
    if (_b(vis['collapsible'])) content = _collapsible(p, content, isCollapsed);

    // 2. Padding (the border is drawn inside the padding, like CSS border-box).
    final border = _m(p['border']);
    final bw = _b(border['enabled']) ? _d(border['width']) * (border['style'] == 'double' ? 1 : 1) : 0.0;
    final sides = _m(border['sides']);
    final pad = _quad(_m(p['spacing'])['padding']);
    final padding = EdgeInsets.fromLTRB(
      pad[3] + (_b(sides['left']) ? bw : 0),
      pad[0] + (_b(sides['top']) ? bw : 0),
      pad[1] + (_b(sides['right']) ? bw : 0),
      pad[2] + (_b(sides['bottom']) ? bw : 0),
    );
    content = Padding(padding: padding, child: content);

    // 3. Scrolling.
    if (scroll) content = _scroll(content, overflow, axis);

    // 4. Look: background, border, shadows, overlay, pattern, outline, hover / pressed colours.
    final radius = _quad(border['radius']);
    final br = BorderRadius.only(
      topLeft: Radius.circular(radius[0]),
      topRight: Radius.circular(radius[1]),
      bottomRight: Radius.circular(radius[2]),
      bottomLeft: Radius.circular(radius[3]),
    );
    final hover = _m(states['hover']);
    final press = _m(states['pressed']);
    final bg = _m(p['background']);
    Color? stateBg;
    if (hovered && hover['bg'] != null) stateBg = _hex(hover['bg']);
    if (pressed && press['bg'] != null) stateBg = _hex(press['bg']);
    final shadow = _m(p['shadow']);
    final shadows = <BoxShadow>[
      if (hovered && _b(hover['shadow']))
        BoxShadow(color: const Color(0x2E0F172A), offset: Offset(0, 10 + _d(hover['lift'])), blurRadius: 28)
      else if (_b(shadow['enabled']) && !_b(shadow['inner']))
        BoxShadow(
          color: _alpha(_hex(shadow['color'], Colors.black), _d(shadow['opacity'], 12)),
          offset: Offset(_d(shadow['x']), _d(shadow['y'])),
          blurRadius: _d(shadow['blur']),
          spreadRadius: _d(shadow['spread']),
        ),
    ];
    final decoration = _decoration(bg, br, shadows, stateBg);
    final clip = _s(overflow['mode']) != 'visible';
    content = CustomPaint(
      painter: _BackgroundPainter(bg: bg, radius: br),
      foregroundPainter: _BorderPainter(
        border: border,
        color: hovered && hover['borderColor'] != null ? _hex(hover['borderColor']) : null,
        radius: br,
        inner: _b(shadow['enabled']) && _b(shadow['inner']) ? shadow : null,
        focus: focused ? _hex(states['focusRing'], const Color(0xFF2563EB)) : null,
      ),
      child: clip ? ClipRRect(borderRadius: br, child: content) : content,
    );

    final transform = _m(p['transform']);
    final effects = _m(p['effects']);
    final lift = hovered ? _d(hover['lift']) : 0.0;
    final scale = (_d(transform['scale'], 100) / 100) *
        (hovered ? _d(hover['scale'], 100) / 100 : 1) *
        (pressed ? _d(press['scale'], 100) / 100 : 1);
    final rotate = _d(transform['rotate']) + (hovered ? _d(hover['rotate']) : 0);
    final matrix = Matrix4.identity()
      ..translateByDouble(0.0, -lift, 0.0, 1.0)
      ..rotateZ(rotate * math.pi / 180)
      ..scaleByDouble(scale, scale, 1.0, 1.0);
    final skewX = _d(transform['skewX']), skewY = _d(transform['skewY']);
    if (skewX != 0 || skewY != 0) {
      matrix.multiply(Matrix4.skew(skewX * math.pi / 180, skewY * math.pi / 180));
    }
    Widget boxed = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      decoration: decoration,
      transform: matrix,
      transformAlignment: Alignment.center,
      child: content,
    );
    final backdrop = _d(effects['backdropBlur']);
    if (backdrop > 0) {
      boxed = ClipRRect(borderRadius: br, child: BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: backdrop / 2, sigmaY: backdrop / 2), child: boxed));
    }

    // 5. Size.
    boxed = _sized(boxed, size, width, height, overflow, scroll);

    // 6. Effects.
    final matrixFilter = _colorMatrix(effects);
    if (matrixFilter != null) boxed = ColorFiltered(colorFilter: ColorFilter.matrix(matrixFilter), child: boxed);
    final blur = _d(effects['blur']);
    if (blur > 0) boxed = ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: blur / 2, sigmaY: blur / 2, tileMode: TileMode.decal), child: boxed);
    var opacity = _d(effects['opacity'], 100) / 100;
    if (hovered && hover['opacity'] != null) opacity *= _d(hover['opacity'], 100) / 100;
    if (disabled) opacity *= 0.5;
    if (opacity < 1) boxed = AnimatedOpacity(duration: const Duration(milliseconds: 200), opacity: opacity.clamp(0.0, 1.0), child: boxed);

    // 7. Animation.
    if (entrance != null || loop != null) boxed = _animated(boxed);

    // 8. Text style handed down.
    boxed = _typography(context, p, boxed);

    // 9. Interaction: tap / double tap / long press, hover, pressed, keyboard focus, cursor.
    final type = _s(action['type'], 'none');
    final active = type != 'none' && !disabled;
    final trigger = _s(action['trigger'], 'tap');
    final hasHover = hover.entries.any((e) => e.key == 'shadow' ? e.value == true : e.value != null && e.value != 100 && e.value != 0);
    final cursor = _cursor(_s(states['cursor'], 'auto'), active);
    if (active) {
      boxed = FocusableActionDetector(
        mouseCursor: cursor,
        onShowFocusHighlight: (v) => setState(() => focused = v),
        onShowHoverHighlight: hasHover ? (v) => setState(() => hovered = v) : null,
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) { _run(action); return null; })},
        child: Semantics(
          button: true,
          label: _s(p['name']),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: trigger == 'tap' ? () => _run(action) : null,
            onDoubleTap: trigger == 'double' ? () => _run(action) : null,
            onLongPress: trigger == 'long' ? () => _run(action) : null,
            onTapDown: (_) => setState(() => pressed = true),
            onTapUp: (_) => setState(() => pressed = false),
            onTapCancel: () => setState(() => pressed = false),
            child: boxed,
          ),
        ),
      );
    } else if (hasHover || cursor != MouseCursor.defer) {
      boxed = MouseRegion(
        cursor: cursor,
        onEnter: hasHover ? (_) => setState(() => hovered = true) : null,
        onExit: hasHover ? (_) => setState(() => hovered = false) : null,
        child: Listener(
          onPointerDown: press['bg'] != null || _d(press['scale'], 100) != 100 ? (_) => setState(() => pressed = true) : null,
          onPointerUp: (_) { if (pressed) setState(() => pressed = false); },
          onPointerCancel: (_) { if (pressed) setState(() => pressed = false); },
          child: boxed,
        ),
      );
    }
    if (disabled) boxed = IgnorePointer(child: boxed);

    // 10. Position "shifted" and margin.
    final pos = _m(p['position']);
    if (_s(pos['type']) == 'relative') {
      final dx = _dn(pos['left']) ?? (_dn(pos['right']) != null ? -_dn(pos['right'])! : 0.0);
      final dy = _dn(pos['top']) ?? (_dn(pos['bottom']) != null ? -_dn(pos['bottom'])! : 0.0);
      boxed = Transform.translate(offset: Offset(dx, dy), child: boxed);
    }
    final m = _quad(_m(p['spacing'])['margin']);
    if (m.any((v) => v != 0)) {
      boxed = Padding(
        padding: EdgeInsets.fromLTRB(math.max(0, m[3]), math.max(0, m[0]), math.max(0, m[1]), math.max(0, m[2])),
        child: boxed,
      );
      // Negative margins pull the box (CSS); Flutter has no negative padding, so shift it.
      if (m[3] < 0 || m[0] < 0) boxed = Transform.translate(offset: Offset(math.min(0, m[3]), math.min(0, m[0])), child: boxed);
    }
    return boxed;
  }

  /* ----- layout ----- */

  Widget _layout(BuildContext context, Map<String, dynamic> p, List<Map<String, dynamic>> kids, BoxConstraints cons) {
    final env = widget.env;
    final layout = _m(p['layout']);
    final spacing = _m(p['spacing']);
    final type = _s(layout['type'], 'flex');
    final gap = _d(spacing['gap'], 12);
    final rowGap = _dn(spacing['rowGap']) ?? gap;
    final colGap = _dn(spacing['colGap']) ?? gap;
    final size = _m(p['size']);
    final wMode = _s(_m(size['width'])['mode'], 'fill');
    final hMode = _s(_m(size['height'])['mode'], 'auto');

    bool absolute(Map<String, dynamic> k) {
      if (!isBoxComponent(k)) return false;
      final t = _s(_m(_m(k['props'])['position'])['type']);
      return t == 'absolute' || t == 'fixed';
    }

    final flow = type == 'stack' ? <Map<String, dynamic>>[] : kids.where((k) => !absolute(k)).toList();
    final free = type == 'stack' ? kids : kids.where(absolute).toList();
    Widget node(Map<String, dynamic> k) {
      final w = isBoxComponent(k) ? BoxWidget(key: ValueKey(k['id']), c: k, env: env) : env.leaf(context, k);
      if (_b(_m(p['overflow'])['snap'])) return KeyedSubtree(key: childKeys.putIfAbsent(_s(k['id']), GlobalKey.new), child: w);
      return w;
    }

    Widget? body;
    if (type == 'grid') {
      final grid = _m(p['grid']);
      final columns = _gridColumns(p);
      final cells = placeGrid(
        [for (final k in flow) (_d(_m(k['item'])['colSpan'], 1).round(), _d(_m(k['item'])['rowSpan'], 1).round())],
        columns.length,
        dense: _b(grid['dense']),
        byColumn: _s(grid['flow']) == 'column',
      );
      final parent = _Parent(type: 'grid', row: false, boundedMain: false, width: cons.hasBoundedWidth ? cons.maxWidth : null, p: p);
      (String, String) alignOf(Map<String, dynamic> k) {
        final self = _s(_m(k['item'])['alignSelf'], 'auto');
        var h = self != 'auto' ? self : _s(grid['justifyItems'], 'stretch');
        final v = self != 'auto' ? self : _s(grid['alignItems'], 'stretch');
        // Fit-content and fixed-width boxes keep their width (start-aligned) like CSS.
        if (h == 'stretch' && isBoxComponent(k) && ['auto', 'px', 'vw'].contains(_s(_m(_m(_m(k['props'])['size'])['width'])['mode']))) h = 'start';
        return (h, v);
      }
      if (flow.isNotEmpty) {
        body = BoxGrid(
          tracks: columns,
          cells: cells,
          aligns: [for (final k in flow) alignOf(k)],
          rowHeight: _dn(grid['rowHeight']),
          colGap: _dn(grid['colGap']) ?? colGap,
          rowGap: _dn(grid['rowGap']) ?? rowGap,
          children: [for (final k in flow) _place(context, k, node(k), parent, env)],
        );
      }
    } else if (type == 'flex') {
      final dir = _s(layout['direction'], 'column');
      final row = dir.startsWith('row');
      final reverse = dir.endsWith('reverse');
      final bounded = row ? cons.hasBoundedWidth : cons.hasBoundedHeight;
      final mainMax = bounded && (row ? wMode != 'auto' : hMode != 'auto');
      final parent = _Parent(type: 'flex', row: row, boundedMain: mainMax, width: cons.hasBoundedWidth ? cons.maxWidth : null, p: p);
      final justify = _s(layout['justify'], 'start');
      final align = _s(layout['align'], 'stretch');
      if (_b(layout['wrap'])) {
        body = Wrap(
          direction: row ? Axis.horizontal : Axis.vertical,
          spacing: row ? colGap : rowGap,
          runSpacing: row ? rowGap : colGap,
          alignment: _wrapAlign(justify),
          crossAxisAlignment: align == 'center' ? WrapCrossAlignment.center : align == 'end' ? WrapCrossAlignment.end : WrapCrossAlignment.start,
          textDirection: row && reverse ? TextDirection.rtl : TextDirection.ltr,
          verticalDirection: !row && reverse ? VerticalDirection.up : VerticalDirection.down,
          children: [
            for (final k in flow) _wrapChild(k, node(k), row, cons),
          ],
        );
      } else if (flow.isNotEmpty) {
        // A stretched row needs a fixed height (CSS stretches to the tallest child; Flutter can't measure first).
        final crossBounded = row ? cons.hasBoundedHeight && hMode != 'auto' : cons.hasBoundedWidth;
        var cross = _crossAlign(align, row, crossBounded);
        final children = <Widget>[for (final k in flow) _place(context, k, node(k), parent, env)];
        body = Flex(
          direction: row ? Axis.horizontal : Axis.vertical,
          mainAxisSize: mainMax ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: _justify(justify),
          crossAxisAlignment: cross,
          textBaseline: cross == CrossAxisAlignment.baseline ? TextBaseline.alphabetic : null,
          textDirection: row && reverse ? TextDirection.rtl : TextDirection.ltr,
          verticalDirection: !row && reverse ? VerticalDirection.up : VerticalDirection.down,
          spacing: row ? colGap : rowGap,
          children: children,
        );
        if (row && reverse) body = Directionality(textDirection: TextDirection.ltr, child: body);
      }
    }

    if (free.isEmpty) return body ?? const SizedBox(width: double.infinity);

    // Stack layout, or "free inside parent" children over the normal ones.
    final h = _s(layout['justify'], 'start');
    final v = _s(layout['align'], 'stretch');
    final sorted = [...free]..sort((a, b) => _d(_m(_m(a['props'])['position'])['z']).compareTo(_d(_m(_m(b['props'])['position'])['z'])));
    final bounded = cons.hasBoundedWidth && cons.hasBoundedHeight;
    return Stack(
      clipBehavior: Clip.none,
      alignment: type == 'stack' ? _alignOf(h == 'between' ? 'start' : h, v == 'stretch' || v == 'baseline' ? 'start' : v) : AlignmentDirectional.topStart,
      fit: type == 'stack' && bounded && (h == 'between' || v == 'stretch') ? StackFit.expand : StackFit.loose,
      children: [
        if (body != null) body,
        for (final k in sorted) _positioned(context, k, node(k), cons, type == 'stack'),
      ],
    );
  }

  Widget _wrapChild(Map<String, dynamic> k, Widget w, bool row, BoxConstraints cons) {
    if (!isBoxComponent(k)) return w;
    final width = _m(_m(_m(k['props'])['size'])['width']);
    final mode = _s(width['mode'], 'fill');
    if (!cons.hasBoundedWidth) return w;
    if (mode == 'fill') return SizedBox(width: cons.maxWidth, child: w);
    if (mode == 'percent') return SizedBox(width: cons.maxWidth * _d(width['value']) / 100, child: w);
    return w;
  }

  Widget _positioned(BuildContext context, Map<String, dynamic> k, Widget w, BoxConstraints cons, bool stackLayout) {
    if (!isBoxComponent(k)) return w;
    final pos = _m(resolveBox(_m(k['props']), widget.env.device)['position']);
    final t = _s(pos['type']);
    if (!(t == 'absolute' || t == 'fixed')) return w; // a normal child of a stack box
    if (_b(pos['center'])) return Positioned.fill(child: Align(child: w));
    final width = _m(_m(_m(k['props'])['size'])['width']);
    final fill = _s(width['mode']) == 'fill';
    var left = _dn(pos['left']), right = _dn(pos['right']);
    if (fill && left == null && right == null) { left = 0; right = 0; }
    if (left == null && right == null) left = 0;
    var top = _dn(pos['top']);
    final bottom = _dn(pos['bottom']);
    if (top == null && bottom == null) top = 0;
    return Positioned(left: left, right: right, top: top, bottom: bottom, child: w);
  }

  Widget _collapsible(Map<String, dynamic> p, Widget content, bool isCollapsed) {
    final title = _s(_m(p['visibility'])['title'], 'Section');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: () => setState(() => collapsed = !isCollapsed),
          child: Semantics(
            button: true,
            expanded: !isCollapsed,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))),
                AnimatedRotation(turns: isCollapsed ? 0 : 0.25, duration: const Duration(milliseconds: 200), child: const Icon(Icons.chevron_right)),
              ]),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: isCollapsed ? const SizedBox(width: double.infinity) : Padding(padding: const EdgeInsets.only(top: 8), child: content),
        ),
      ],
    );
  }

  Widget _scroll(Widget content, Map<String, dynamic> overflow, String axis) {
    final bar = _s(overflow['scrollbar'], 'auto');
    final snap = _b(overflow['snap']);
    Widget view(Axis dir, Widget child, ScrollController ctl) {
      Widget s = SingleChildScrollView(scrollDirection: dir, controller: ctl, child: child);
      if (snap) {
        s = NotificationListener<ScrollEndNotification>(
          onNotification: (n) { _snap(ctl, dir); return false; },
          child: s,
        );
      }
      if (bar == 'hidden') {
        s = ScrollConfiguration(behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false), child: s);
      } else if (bar == 'custom') {
        s = RawScrollbar(controller: ctl, thumbColor: _hex(overflow['scrollbarColor'], Colors.grey), radius: const Radius.circular(3), thickness: 6, child: s);
      }
      return s;
    }

    if (axis == 'horizontal') return view(Axis.horizontal, content, hScrollCtl);
    final vertical = LayoutBuilder(builder: (context, cons) {
      // Nothing to scroll in an unbounded height: show everything.
      if (!cons.hasBoundedHeight) return axis == 'both' ? view(Axis.horizontal, content, hScrollCtl) : content;
      return view(Axis.vertical, axis == 'both' ? view(Axis.horizontal, content, hScrollCtl) : content, scrollCtl);
    });
    return vertical;
  }

  void _snap(ScrollController ctl, Axis dir) {
    if (!ctl.hasClients) return;
    final current = ctl.offset;
    double? best;
    for (final key in childKeys.values) {
      final ro = key.currentContext?.findRenderObject();
      if (ro == null) continue;
      final viewport = RenderAbstractViewport.maybeOf(ro);
      if (viewport == null) continue;
      final target = viewport.getOffsetToReveal(ro, 0).offset.clamp(0.0, ctl.position.maxScrollExtent);
      if (best == null || (target - current).abs() < (best - current).abs()) best = target;
    }
    if (best != null && (best - current).abs() > 1) {
      Future.microtask(() => ctl.animateTo(best!, duration: const Duration(milliseconds: 250), curve: Curves.easeOut));
    }
  }

  Widget _sized(Widget w, Map<String, dynamic> size, Map<String, dynamic> width, Map<String, dynamic> height, Map<String, dynamic> overflow, bool scroll) {
    final env = widget.env;
    double? wPx, hPx;
    switch (_s(width['mode'])) {
      case 'px':
        wPx = _d(width['value']);
        break;
      case 'vw':
        wPx = env.screen.width * _d(width['value']) / 100;
        break;
    }
    switch (_s(height['mode'])) {
      case 'px':
        hPx = _d(height['value']);
        break;
      case 'vh':
        hPx = env.screen.height * _d(height['value']) / 100;
        break;
    }
    if (scroll && _dn(overflow['height']) != null) hPx = _dn(overflow['height']);
    if (wPx != null || hPx != null) w = SizedBox(width: wPx, height: hPx, child: w);
    final c = BoxConstraints(
      minWidth: _dn(size['minWidth']) ?? 0,
      maxWidth: _dn(size['maxWidth']) ?? double.infinity,
      minHeight: _dn(size['minHeight']) ?? 0,
      maxHeight: _dn(size['maxHeight']) ?? double.infinity,
    );
    if (c != const BoxConstraints()) {
      w = ConstrainedBox(constraints: c, child: w);
      // Max width + fill: centred, like CSS margin: auto.
      if (_dn(size['maxWidth']) != null && _s(width['mode']) == 'fill') {
        w = Center(widthFactor: 1, heightFactor: 1, child: SizedBox(width: double.infinity, child: w));
        w = Align(alignment: Alignment.topCenter, heightFactor: 1, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: _dn(size['maxWidth'])!), child: w));
      }
    }
    final aspect = _dn(size['aspect']);
    if (aspect != null && hPx == null) {
      w = LayoutBuilder(builder: (context, cons) => cons.hasBoundedWidth || wPx != null ? AspectRatio(aspectRatio: aspect, child: w) : w);
    }
    return w;
  }

  BoxDecoration _decoration(Map<String, dynamic> bg, BorderRadius br, List<BoxShadow> shadows, Color? stateBg) {
    final type = _s(bg['type'], 'none');
    final opacity = _d(bg['opacity'], 100);
    final g = _m(bg['gradient']);
    final colors = [
      _alpha(_hex(g['from']), opacity),
      if (g['via'] != null) _alpha(_hex(g['via']), opacity),
      _alpha(_hex(g['to']), opacity),
    ];
    final center = _bgAlign(_s(bg['position'], 'center'));
    Gradient? gradient;
    final angle = _d(g['angle'], 135) * math.pi / 180;
    if (type == 'linear') {
      final end = Alignment(math.sin(angle), -math.cos(angle));
      gradient = LinearGradient(begin: -end, end: end, colors: colors);
    } else if (type == 'radial') {
      gradient = RadialGradient(center: center, radius: 1.2, colors: colors);
    } else if (type == 'conic') {
      gradient = SweepGradient(center: center, colors: [...colors, colors.first], transform: GradientRotation(angle - math.pi / 2));
    }
    DecorationImage? image;
    if (type == 'image') {
      final upload = bg['imageUpload'];
      final url = _s(bg['imageUrl']);
      final ImageProvider? provider = upload is String ? uploadProvider(upload) : (url.startsWith('http') ? NetworkImage(url) : null);
      if (provider != null) {
        final size = _s(bg['size'], 'cover');
        final repeat = _s(bg['repeat'], 'no-repeat');
        image = DecorationImage(
          image: provider,
          fit: size == 'contain' ? BoxFit.contain : size == 'stretch' ? BoxFit.fill : size == 'auto' ? BoxFit.none : BoxFit.cover,
          alignment: center,
          opacity: opacity / 100,
          repeat: repeat == 'repeat' ? ImageRepeat.repeat : repeat == 'repeat-x' ? ImageRepeat.repeatX : repeat == 'repeat-y' ? ImageRepeat.repeatY : ImageRepeat.noRepeat,
          onError: (_, __) {},
        );
      }
    }
    return BoxDecoration(
      color: stateBg ?? (type == 'solid' ? _alpha(_hex(bg['color'], Colors.white), opacity) : null),
      gradient: gradient,
      image: image,
      borderRadius: br,
      boxShadow: shadows,
    );
  }

  Widget _animated(Widget child) {
    final kind = _s(anim['entrance'], 'none');
    final loopKind = _s(anim['loop'], 'none');
    final listen = Listenable.merge([if (entrance != null) entrance!, if (loop != null) loop!]);
    return AnimatedBuilder(
      animation: listen,
      child: child,
      builder: (context, child) {
        var w = child!;
        final l = loop;
        if (l != null && l.isAnimating) {
          final u = l.value;
          final wave = math.sin(math.pi * u);
          switch (loopKind) {
            case 'pulse':
              w = Transform.scale(scale: 1 + 0.04 * wave, child: w);
              break;
            case 'float':
              w = Transform.translate(offset: Offset(0, -8 * wave), child: w);
              break;
            case 'bounce':
              w = Transform.translate(offset: Offset(0, -12 * wave), child: w);
              break;
            case 'spin':
              w = Transform.rotate(angle: 2 * math.pi * u, child: w);
              break;
            case 'shake':
              final x = u < 0.2 ? -4 * u / 0.2 : u < 0.4 ? -4 + 8 * (u - 0.2) / 0.2 : u < 0.6 ? 4 - 8 * (u - 0.4) / 0.2 : u < 0.8 ? -4 + 8 * (u - 0.6) / 0.2 : 4 - 4 * (u - 0.8) / 0.2;
              w = Transform.translate(offset: Offset(x, 0), child: w);
              break;
          }
        }
        final e = entrance;
        if (e == null) return w;
        final raw = e.value;
        final t = _curve.transform(raw);
        final inv = 1 - t;
        switch (kind) {
          case 'slide-up':
            w = Transform.translate(offset: Offset(0, 28 * inv), child: w);
            break;
          case 'slide-down':
            w = Transform.translate(offset: Offset(0, -28 * inv), child: w);
            break;
          case 'slide-left':
            w = Transform.translate(offset: Offset(28 * inv, 0), child: w);
            break;
          case 'slide-right':
            w = Transform.translate(offset: Offset(-28 * inv, 0), child: w);
            break;
          case 'zoom-in':
            w = Transform.scale(scale: 0.8 + 0.2 * t, child: w);
            break;
          case 'zoom-out':
            w = Transform.scale(scale: 1.2 - 0.2 * t, child: w);
            break;
          case 'rotate':
            w = Transform.rotate(angle: -12 * math.pi / 180 * inv, child: w);
            break;
          case 'flip':
            w = Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()..setEntry(3, 2, 1 / 600)..rotateX(80 * math.pi / 180 * inv),
              child: w,
            );
            break;
          case 'bounce':
            final s = raw < 0.6 ? 0.6 + 0.46 * (raw / 0.6) : raw < 0.8 ? 1.06 - 0.09 * ((raw - 0.6) / 0.2) : 0.97 + 0.03 * ((raw - 0.8) / 0.2);
            return Opacity(opacity: (raw / 0.6).clamp(0.0, 1.0), child: Transform.scale(scale: s, child: w));
        }
        return Opacity(opacity: t.clamp(0.0, 1.0), child: w);
      },
    );
  }

  Widget _typography(BuildContext context, Map<String, dynamic> p, Widget child) {
    final y = _m(p['typography']);
    final has = y.entries.any((e) => e.value != null && e.value != false);
    if (!has) return child;
    final parent = BoxText.of(context);
    final weight = _dn(y['weight']);
    final family = y['family'] is String && y['family'] != 'default' ? _families[y['family']] : null;
    final style = TextStyle(
      fontFamily: family,
      fontSize: _dn(y['size']),
      fontWeight: weight == null ? null : FontWeight.values[((weight / 100).round() - 1).clamp(0, 8)],
      color: y['color'] != null ? _hex(y['color']) : null,
      letterSpacing: _dn(y['letterSpacing']),
      height: _dn(y['lineHeight']),
      decoration: y['decoration'] == 'underline' ? TextDecoration.underline : y['decoration'] == 'line-through' ? TextDecoration.lineThrough : y['decoration'] == 'none' ? TextDecoration.none : null,
      fontStyle: y['italic'] == null ? null : (_b(y['italic']) ? FontStyle.italic : FontStyle.normal),
      shadows: _b(y['shadow']) ? const [Shadow(color: Color(0x59000000), offset: Offset(0, 1), blurRadius: 3)] : null,
    );
    TextAlign? align;
    switch (y['align']) {
      case 'left':
        align = TextAlign.left;
        break;
      case 'center':
        align = TextAlign.center;
        break;
      case 'right':
        align = TextAlign.right;
        break;
      case 'justify':
        align = TextAlign.justify;
        break;
    }
    return BoxText(
      style: (parent?.style ?? const TextStyle()).merge(style),
      align: align ?? parent?.align,
      transform: y['transform'] is String ? y['transform'] as String : parent?.transform,
      ellipsis: _b(y['ellipsis']) || (parent?.ellipsis ?? false),
      child: DefaultTextStyle.merge(style: style, textAlign: align, child: child),
    );
  }
}

/* ---------- helpers ---------- */

MainAxisAlignment _justify(String j) {
  switch (j) {
    case 'center':
      return MainAxisAlignment.center;
    case 'end':
      return MainAxisAlignment.end;
    case 'between':
      return MainAxisAlignment.spaceBetween;
    case 'around':
      return MainAxisAlignment.spaceAround;
    case 'evenly':
      return MainAxisAlignment.spaceEvenly;
    default:
      return MainAxisAlignment.start;
  }
}

WrapAlignment _wrapAlign(String j) {
  switch (j) {
    case 'center':
      return WrapAlignment.center;
    case 'end':
      return WrapAlignment.end;
    case 'between':
      return WrapAlignment.spaceBetween;
    case 'around':
      return WrapAlignment.spaceAround;
    case 'evenly':
      return WrapAlignment.spaceEvenly;
    default:
      return WrapAlignment.start;
  }
}

CrossAxisAlignment _crossAlign(String a, bool row, bool crossBounded) {
  switch (a) {
    case 'center':
      return CrossAxisAlignment.center;
    case 'end':
      return CrossAxisAlignment.end;
    case 'start':
      return CrossAxisAlignment.start;
    case 'baseline':
      return row ? CrossAxisAlignment.baseline : CrossAxisAlignment.start;
    default: // stretch
      return !crossBounded ? CrossAxisAlignment.start : CrossAxisAlignment.stretch;
  }
}

Alignment _bgAlign(String pos) {
  switch (pos) {
    case 'top-left':
      return Alignment.topLeft;
    case 'top':
      return Alignment.topCenter;
    case 'top-right':
      return Alignment.topRight;
    case 'left':
      return Alignment.centerLeft;
    case 'right':
      return Alignment.centerRight;
    case 'bottom-left':
      return Alignment.bottomLeft;
    case 'bottom':
      return Alignment.bottomCenter;
    case 'bottom-right':
      return Alignment.bottomRight;
    default:
      return Alignment.center;
  }
}

MouseCursor _cursor(String c, bool active) {
  switch (c) {
    case 'pointer':
      return SystemMouseCursors.click;
    case 'grab':
      return SystemMouseCursors.grab;
    case 'text':
      return SystemMouseCursors.text;
    case 'not-allowed':
      return SystemMouseCursors.forbidden;
    default:
      return active ? SystemMouseCursors.click : MouseCursor.defer;
  }
}

/// CSS filter functions as one colour matrix (brightness … invert, applied in that order).
List<double>? _colorMatrix(Map<String, dynamic> e) {
  final b = _d(e['brightness'], 100) / 100, c = _d(e['contrast'], 100) / 100, s = _d(e['saturate'], 100) / 100;
  final g = _d(e['grayscale']) / 100, sp = _d(e['sepia']) / 100, h = _d(e['hue']) * math.pi / 180, inv = _d(e['invert']) / 100;
  if (b == 1 && c == 1 && s == 1 && g == 0 && sp == 0 && h == 0 && inv == 0) return null;
  List<double> sat(double v) => [
        0.213 + 0.787 * v, 0.715 - 0.715 * v, 0.072 - 0.072 * v, 0, 0,
        0.213 - 0.213 * v, 0.715 + 0.285 * v, 0.072 - 0.072 * v, 0, 0,
        0.213 - 0.213 * v, 0.715 - 0.715 * v, 0.072 + 0.928 * v, 0, 0,
        0, 0, 0, 1, 0,
      ];
  final steps = <List<double>>[
    [b, 0, 0, 0, 0, 0, b, 0, 0, 0, 0, 0, b, 0, 0, 0, 0, 0, 1, 0],
    [c, 0, 0, 0, (0.5 - 0.5 * c) * 255, 0, c, 0, 0, (0.5 - 0.5 * c) * 255, 0, 0, c, 0, (0.5 - 0.5 * c) * 255, 0, 0, 0, 1, 0],
    sat(s),
    sat(1 - g),
    () {
      final a = 1 - sp;
      return <double>[
        0.393 + 0.607 * a, 0.769 - 0.769 * a, 0.189 - 0.189 * a, 0, 0,
        0.349 - 0.349 * a, 0.686 + 0.314 * a, 0.168 - 0.168 * a, 0, 0,
        0.272 - 0.272 * a, 0.534 - 0.534 * a, 0.131 + 0.869 * a, 0, 0,
        0, 0, 0, 1, 0,
      ];
    }(),
    () {
      final cs = math.cos(h), sn = math.sin(h);
      return <double>[
        0.213 + cs * 0.787 - sn * 0.213, 0.715 - cs * 0.715 - sn * 0.715, 0.072 - cs * 0.072 + sn * 0.928, 0, 0,
        0.213 - cs * 0.213 + sn * 0.143, 0.715 + cs * 0.285 + sn * 0.140, 0.072 - cs * 0.072 - sn * 0.283, 0, 0,
        0.213 - cs * 0.213 - sn * 0.787, 0.715 - cs * 0.715 + sn * 0.715, 0.072 + cs * 0.928 + sn * 0.072, 0, 0,
        0, 0, 0, 1, 0,
      ];
    }(),
    [1 - 2 * inv, 0, 0, 0, inv * 255, 0, 1 - 2 * inv, 0, 0, inv * 255, 0, 0, 1 - 2 * inv, 0, inv * 255, 0, 0, 0, 1, 0],
  ];
  // result = last * … * first
  var m = steps.first;
  for (final next in steps.skip(1)) {
    m = _mul(next, m);
  }
  return m;
}

List<double> _mul(List<double> a, List<double> b) {
  // 4x5 matrices as 5x5 with an implicit [0 0 0 0 1] last row.
  double at(List<double> m, int r, int c) => r == 4 ? (c == 4 ? 1 : 0) : m[r * 5 + c];
  final out = List<double>.filled(20, 0);
  for (var r = 0; r < 4; r++) {
    for (var c = 0; c < 5; c++) {
      var v = 0.0;
      for (var k = 0; k < 5; k++) {
        v += at(a, r, k) * at(b, k, c);
      }
      out[r * 5 + c] = v;
    }
  }
  return out;
}

/// Overlay colour and pattern, under the children.
class _BackgroundPainter extends CustomPainter {
  _BackgroundPainter({required this.bg, required this.radius});
  final Map<String, dynamic> bg;
  final BorderRadius radius;

  @override
  void paint(Canvas canvas, Size size) {
    final overlay = _m(bg['overlay']);
    final pattern = _s(bg['pattern'], 'none');
    final strength = _d(overlay['opacity']);
    if (strength <= 0 && pattern == 'none') return;
    final rrect = radius.toRRect(Offset.zero & size);
    canvas.save();
    canvas.clipRRect(rrect);
    if (pattern != 'none') {
      final color = _hex(bg['patternColor'], const Color(0xFFCBD5E1));
      final paint = Paint()..color = color.withValues(alpha: pattern == 'dots' ? 0.7 : 0.6)..strokeWidth = 1;
      if (pattern == 'dots') {
        for (var y = 7.0; y < size.height; y += 14) {
          for (var x = 7.0; x < size.width; x += 14) {
            canvas.drawCircle(Offset(x - 7, y - 7), 1.2, paint);
          }
        }
      } else if (pattern == 'grid') {
        for (var x = 0.0; x < size.width; x += 18) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
        }
        for (var y = 0.0; y < size.height; y += 18) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
        }
      } else {
        for (var d = -size.height; d < size.width; d += 10) {
          canvas.drawLine(Offset(d, size.height), Offset(d + size.height, 0), paint);
        }
      }
    }
    if (strength > 0) canvas.drawRRect(rrect, Paint()..color = _alpha(_hex(overlay['color'], Colors.black), strength));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BackgroundPainter old) => old.bg.toString() != bg.toString() || old.radius != radius;
}

/// Border (any style, per side, rounded), inner shadow, outline and keyboard focus ring.
class _BorderPainter extends CustomPainter {
  _BorderPainter({required this.border, required this.radius, this.color, this.inner, this.focus});
  final Map<String, dynamic> border;
  final BorderRadius radius;
  final Color? color;
  final Map<String, dynamic>? inner;
  final Color? focus;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = radius.toRRect(rect);
    final sh = inner;
    if (sh != null) {
      canvas.save();
      canvas.clipRRect(rrect);
      final spread = _d(sh['spread']);
      final hole = rrect.deflate(spread).shift(Offset(_d(sh['x']), _d(sh['y'])));
      final path = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(rect.inflate(200))
        ..addRRect(hole);
      canvas.drawPath(path, Paint()
        ..color = _alpha(_hex(sh['color'], Colors.black), _d(sh['opacity'], 12))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, _d(sh['blur']) / 2));
      canvas.restore();
    }

    if (_b(border['enabled']) && _d(border['width']) > 0) {
      final style = _s(border['style'], 'solid');
      final w = style == 'double' ? math.max(3.0, _d(border['width'])) : _d(border['width']);
      final paint = Paint()
        ..color = color ?? _hex(border['color'], const Color(0xFFE2E8F0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = style == 'double' ? w / 3 : w
        ..strokeCap = style == 'dotted' ? StrokeCap.round : StrokeCap.butt;
      final sides = _m(border['sides']);
      final all = ['top', 'right', 'bottom', 'left'].every((k) => _b(sides[k]));
      void stroke(Path path) {
        if (style == 'dashed' || style == 'dotted') {
          final on = style == 'dashed' ? math.max(4.0, w * 3) : 0.01;
          final off = style == 'dashed' ? math.max(4.0, w * 2) : w * 2;
          for (final metric in path.computeMetrics()) {
            var d = 0.0;
            while (d < metric.length) {
              canvas.drawPath(metric.extractPath(d, math.min(d + on, metric.length)), paint);
              d += on + off;
            }
          }
        } else {
          canvas.drawPath(path, paint);
        }
      }

      final insets = style == 'double' ? [w / 6, w - w / 6] : [w / 2];
      for (final inset in insets) {
        if (all) {
          stroke(Path()..addRRect(rrect.deflate(inset)));
        } else {
          final r = rect.deflate(inset);
          if (_b(sides['top'])) stroke(Path()..moveTo(rect.left, r.top)..lineTo(rect.right, r.top));
          if (_b(sides['right'])) stroke(Path()..moveTo(r.right, rect.top)..lineTo(r.right, rect.bottom));
          if (_b(sides['bottom'])) stroke(Path()..moveTo(rect.left, r.bottom)..lineTo(rect.right, r.bottom));
          if (_b(sides['left'])) stroke(Path()..moveTo(r.left, rect.top)..lineTo(r.left, rect.bottom));
        }
      }
    }

    final outline = _m(border['outline']);
    final ow = _d(outline['width']);
    if (ow > 0) {
      canvas.drawRRect(
        rrect.inflate(_d(outline['offset']) + ow / 2),
        Paint()..color = _hex(outline['color'], const Color(0xFF2563EB))..style = PaintingStyle.stroke..strokeWidth = ow,
      );
    }
    final f = focus;
    if (f != null) {
      canvas.drawRRect(rrect.inflate(3), Paint()..color = f..style = PaintingStyle.stroke..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(_BorderPainter old) =>
      old.border.toString() != border.toString() || old.radius != radius || old.color != color || old.inner?.toString() != inner?.toString() || old.focus != focus;
}
