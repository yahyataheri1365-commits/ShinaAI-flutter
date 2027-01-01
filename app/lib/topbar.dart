import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'navbar.dart' show hexColor, navIcons, fontWeights, NavbarConfig;

/// Top Bar rendered from app.json "topbar". Mirrors web/src/TopbarPreview.jsx.
/// Three independent sections (left / center / right) hold the elements.

double _d(dynamic v, double fallback) => v is num ? v.toDouble() : fallback;
Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};
List<Map<String, dynamic>> _l(dynamic v) =>
    v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : <Map<String, dynamic>>[];
String _s(dynamic v, [String fallback = '']) => v is String ? v : fallback;
bool _b(dynamic v) => v == true;

// Android system font families.
const _families = <String, String>{
  'sans': 'sans-serif',
  'serif': 'serif',
  'mono': 'monospace',
  'condensed': 'sans-serif-condensed',
};

const _slate = Color(0xFF334155);

/// Where uploaded pictures come from: packed into assets/uploads in a built app, or loaded from the
/// computer's live preview server in the Live Preview app (set by live_main.dart).
class UploadSource {
  static String? networkBase; // e.g. http://192.168.1.5:3002
  static String? url(String id) => networkBase == null ? null : '$networkBase/api/uploads/$id';
}

/// Image provider for an uploaded PNG / JPG / WebP (backgrounds, icons).
ImageProvider uploadProvider(String id) {
  final url = UploadSource.url(id);
  return url != null ? NetworkImage(url) : AssetImage('assets/uploads/$id') as ImageProvider;
}

/// An uploaded picture (SVG or PNG/JPG/WebP).
Widget uploadImage(String id, Map<String, dynamic> uploads, {double? width, double? height, BoxFit fit = BoxFit.contain}) {
  final url = UploadSource.url(id);
  Widget empty(BuildContext _) => SizedBox(width: width, height: height);
  if (uploads[id] == 'image/svg+xml') {
    return url != null
        ? SvgPicture.network(url, width: width, height: height, fit: fit, placeholderBuilder: empty)
        : SvgPicture.asset('assets/uploads/$id', width: width, height: height, fit: fit);
  }
  return Image(image: uploadProvider(id), width: width, height: height, fit: fit,
      errorBuilder: (_, __, ___) => SizedBox(width: width, height: height));
}

String _transform(String text, String mode) {
  switch (mode) {
    case 'uppercase':
      return text.toUpperCase();
    case 'lowercase':
      return text.toLowerCase();
    case 'capitalize':
      return text.replaceAllMapped(RegExp(r'\b\w'), (m) => m[0]!.toUpperCase());
    default:
      return text;
  }
}

class TopbarConfig {
  TopbarConfig(this.json);
  final Map<String, dynamic> json;

  Map<String, dynamic> get(String key) => _m(json[key]);
  bool get enabled => _b(json['enabled']);
  String get position => _s(json['position'], 'top');
  String get behavior => _s(json['behavior'], 'fixed');
  double get floatMargin => _d(json['floatMargin'], 10);
  Duration get duration => Duration(milliseconds: _d(get('animation')['duration'], 250).round());

  bool visibleOn(String screenId, double width) {
    if (!enabled) return false;
    final v = get('visibility');
    final devices = (v['devices'] as List?) ?? const ['mobile', 'tablet', 'desktop'];
    if (!devices.contains(NavbarConfig.deviceFor(width))) return false;
    final list = (v['screens'] as List?) ?? const [];
    switch (v['screensMode']) {
      case 'only':
        return list.contains(screenId);
      case 'except':
        return !list.contains(screenId);
      default:
        return true;
    }
  }

  Map<String, dynamic> _resp(double width) => _m(get('responsive')[NavbarConfig.deviceFor(width)]);

  double heightFor(double width) {
    final h = _d(_resp(width)['height'], _d(json['height'], 60));
    return h.clamp(_d(json['minHeight'], 32), _d(json['maxHeight'], 300)).toDouble();
  }

  double gapFor(double width) => _d(_resp(width)['gap'], _d(get('spacing')['itemGap'], 8));
  double? paddingXFor(double width) {
    final v = _resp(width)['paddingX'];
    return v is num ? v.toDouble() : null;
  }

  bool get singleRow {
    final l = get('layout');
    return l['direction'] != 'vertical' && !_b(l['multiRow']) && l['overflow'] != 'wrap';
  }

  List<Map<String, dynamic>> section(String name) => _l(get('sections')[name]);
  List<Map<String, dynamic>> get allElements => [...section('left'), ...section('center'), ...section('right')];
}

class AppTopbar extends StatelessWidget {
  const AppTopbar({
    super.key,
    required this.config,
    required this.screen,
    required this.screens,
    required this.appName,
    required this.primary,
    required this.uploads,
    required this.canGoBack,
    required this.onBack,
    required this.onTab,
    required this.onPush,
    this.onMenu,
  });

  final TopbarConfig config;
  final Map<String, dynamic> screen;
  final List<Map<String, dynamic>> screens;
  final String appName;
  final Color primary;
  final Map<String, dynamic> uploads;
  final bool canGoBack;
  final VoidCallback onBack;
  final void Function(String screenId) onTab; // nav items, logo: like tabs
  final void Function(String screenId) onPush; // buttons, notification, menus
  final VoidCallback? onMenu; // opens the sidebar drawer instead of the top bar's own menu

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final b = _Builder(this, context, width);
    return _Entrance(config: config, child: b.bar());
  }
}

/// Builds the bar for one frame (keeps the many style lookups in one place).
class _Builder {
  _Builder(this.w, this.context, this.width)
      : c = w.config,
        device = NavbarConfig.deviceFor(width) {
    items = c.get('items');
    states = c.get('states');
    anim = c.get('animation');
    spacing = c.get('spacing');
    responsive = c.get('responsive');
    family = _families[c.get('typography')['family']];
    gap = c.gapFor(width);
  }

  final AppTopbar w;
  final BuildContext context;
  final double width;
  final TopbarConfig c;
  final String device;
  late final Map<String, dynamic> items, states, anim, spacing, responsive;
  late final String? family;
  late final double gap;

  bool get mobile => device == 'mobile';
  String get screenId => _s(w.screen['id']);
  Duration get dur => c.duration;
  double get iconSize => _d(items['iconSize'], 20);
  Color get iconColor => hexColor(items['iconColor'], _slate);

  void _go(String? id, {bool tab = false}) {
    if (id == null || id.isEmpty) return;
    tab ? w.onTab(id) : w.onPush(id);
  }

  // ---------- elements ----------

  bool _shown(Map<String, dynamic> el) {
    final devices = (el['devices'] as List?) ?? const ['mobile', 'tablet', 'desktop'];
    if (!devices.contains(device)) return false;
    final type = el['type'];
    if (mobile && _b(responsive['mobileMenu']) && type == 'nav') return false;
    if (mobile && type == 'search' && responsive['searchMobile'] == 'hide') return false;
    if (type == 'logo' && !_b(c.get('logo')['show'])) return false;
    return true;
  }

  List<_Built> _elements(String name) {
    var list = c.section(name).where(_shown).toList();
    if (name == 'left') {
      final hasNav = c.allElements.any((e) => e['type'] == 'nav');
      final hasMenu = c.allElements.any((e) => e['type'] == 'menu' && _shown(e));
      final needed = (mobile && _b(responsive['mobileMenu']) && hasNav) || w.onMenu != null;
      if (needed && !hasMenu) list = [<String, dynamic>{'id': '__menu', 'type': 'menu'}, ...list];
    }
    final out = <_Built>[];
    for (final el in list) {
      final built = _element(el);
      if (built == null) continue;
      final margin = _d(spacing['itemMargin'], 0);
      out.add(_Built(margin > 0 ? Padding(padding: EdgeInsets.all(margin), child: built.widget) : built.widget, flex: built.flex));
    }
    return out;
  }

  _Built? _element(Map<String, dynamic> el) {
    switch (el['type']) {
      case 'logo':
        return _Built(_logo());
      case 'back':
        return _Built(_iconButton(
          icon: Icons.arrow_back,
          label: 'Back',
          color: iconColor,
          disabled: !w.canGoBack,
          onTap: (_) => w.onBack(),
        ));
      case 'menu':
        return _Built(_iconButton(icon: Icons.menu, label: 'Open menu', color: iconColor, onTap: (_) => w.onMenu != null ? w.onMenu!() : _openDrawer()));
      case 'title':
        return _Built(_title(el), flex: true);
      case 'search':
        return _search();
      case 'nav':
        return _Built(_nav(el));
      case 'button':
        return _Built(_button(el));
      case 'notification':
        return _Built(_notification());
      case 'profile':
        return _Built(_profile());
      default:
        return null;
    }
  }

  Widget _iconButton({
    required IconData icon,
    required String label,
    required Color color,
    required void Function(Rect) onTap,
    bool disabled = false,
    Widget Function(Color fg)? builder,
  }) {
    return _TbTap(
      states: states,
      hover: _s(anim['hover'], 'none'),
      duration: dur,
      disabled: disabled,
      disabledOpacity: 0.35,
      label: label,
      foreground: color,
      radius: 10,
      size: const Size(40, 40),
      onTap: onTap,
      builder: builder ?? (fg) => Icon(icon, size: iconSize + 2, color: fg),
    );
  }

  Widget _logo() {
    final lg = c.get('logo');
    final lw = _d(lg['width'], 32), lh = _d(lg['height'], 32);
    final variant = _s(lg['variant'], 'auto');
    final dark = variant == 'dark' || (variant == 'auto' && _darkBackground());
    final light = lg['lightUpload'], darkUp = lg['darkUpload'], mob = lg['mobileUpload'];
    String? id = (mobile && mob is String) ? mob : null;
    id ??= dark ? (darkUp ?? light) as String? : (light ?? darkUp) as String?;
    Widget img = id != null
        ? uploadImage(id, w.uploads, width: lw, height: lh)
        : Container(
            width: lh,
            height: lh,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: w.primary, borderRadius: BorderRadius.circular(8)),
            child: Text(
              w.appName.isEmpty ? 'A' : w.appName.substring(0, 1).toUpperCase(),
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: lh * 0.45),
            ),
          );
    img = _LogoAnim(kind: _s(anim['logo'], 'none'), duration: dur * 3, delay: _delay(), child: img);
    final action = _s(lg['action'], 'home');
    return Padding(
      padding: EdgeInsets.all(_d(spacing['logoMargin'], 0)),
      child: Semantics(
        button: action != 'none',
        label: '${w.appName} home',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: action == 'none'
              ? null
              : () => action == 'home'
                  ? _go(w.screens.isNotEmpty ? _s(w.screens.first['id']) : null, tab: true)
                  : _go(lg['screen'] as String?, tab: true),
          child: Padding(padding: EdgeInsets.all(_d(lg['padding'], 0)), child: img),
        ),
      ),
    );
  }

  bool _darkBackground() {
    final bg = c.get('background');
    double lum(dynamic hex) {
      final col = hexColor(hex, Colors.white);
      return 0.299 * (col.r * 255) / 255 + 0.587 * (col.g * 255) / 255 + 0.114 * (col.b * 255) / 255;
    }

    if (bg['type'] == 'gradient') return lum(_m(bg['gradient'])['from']) < 0.5;
    if (bg['type'] == 'solid') return lum(bg['color']) < 0.5 && _d(bg['opacity'], 100) > 40;
    return false;
  }

  Duration _delay() => Duration(milliseconds: _d(anim['delay'], 0).round());

  TextStyle _titleStyle() {
    final t = c.get('typography');
    final deco = {'underline': TextDecoration.underline, 'line-through': TextDecoration.lineThrough}[t['decoration']];
    return TextStyle(
      fontFamily: family,
      fontSize: _d(t['size'], 18),
      fontWeight: fontWeights[t['weight']] ?? FontWeight.w600,
      color: hexColor(t['color'], const Color(0xFF0F172A)),
      letterSpacing: _d(t['letterSpacing'], 0),
      height: _d(t['lineHeight'], 1.2),
      decoration: deco ?? TextDecoration.none,
    );
  }

  Widget _title(Map<String, dynamic> el) {
    final t = c.get('typography');
    String text;
    if (el['mode'] == 'custom') {
      text = _s(el['text']);
    } else {
      text = _s(w.screen['name']);
      for (final comp in _l(w.screen['components'])) {
        if (comp['type'] == 'appbar') {
          text = _s(_m(comp['props'])['text'], text);
          break;
        }
      }
    }
    final align = {'center': TextAlign.center, 'right': TextAlign.right}[t['align']] ?? TextAlign.left;
    return Semantics(
      header: true,
      child: Text(
        _transform(text, _s(t['transform'], 'none')),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: align,
        style: _titleStyle(),
      ),
    );
  }

  _Built _search() {
    final s = c.get('search');
    final placeholder = _s(s['placeholder'], 'Search');
    final fontSize = _d(s['fontSize'], 14);
    if (mobile && responsive['searchMobile'] == 'icon') {
      return _Built(_iconButton(icon: Icons.search, label: placeholder, color: iconColor, onTap: (_) => _openSearch(placeholder)));
    }
    final iconRight = s['iconPosition'] == 'right';
    final icon = Icon(Icons.search, size: fontSize * 1.25, color: const Color(0xFF64748B));
    final field = Expanded(
      child: TextField(
        textInputAction: TextInputAction.search,
        style: TextStyle(fontSize: fontSize, fontFamily: family, color: const Color(0xFF0F172A)),
        decoration: InputDecoration.collapsed(hintText: placeholder),
      ),
    );
    final bw = _d(s['borderWidth'], 0);
    final box = Container(
      width: _d(s['width'], 200),
      height: _d(s['height'], 36),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: hexColor(s['bg'], const Color(0xFFF1F5F9)),
        borderRadius: BorderRadius.circular(_d(s['radius'], 18)),
        border: bw > 0 ? Border.all(color: hexColor(s['borderColor'], Colors.grey), width: bw) : null,
      ),
      child: Row(children: [
        if (_b(s['icon']) && !iconRight) ...[icon, const SizedBox(width: 6)],
        field,
        if (_b(s['icon']) && iconRight) ...[const SizedBox(width: 6), icon],
      ]),
    );
    return _Built(Padding(padding: EdgeInsets.all(_d(spacing['searchMargin'], 0)), child: box), flex: true);
  }

  Widget _nav(Map<String, dynamic> el) {
    final active = el['screen'] == screenId;
    final kids = _l(el['children']);
    final indicator = active ? _s(states['indicator'], 'underline') : 'none';
    final activeText = hexColor(states['activeText'], w.primary);
    final textColor = active ? activeText : hexColor(items['textColor'], _slate);
    final icColor = active ? activeText : iconColor;
    final label = _s(el['label']);
    final pos = _s(items['iconPosition'], 'left');
    final spacingPx = _d(items['spacing'], 6);
    final activeBg = indicator == 'background' || indicator == 'pill' ? hexColor(states['activeBg'], Colors.transparent) : null;

    return _TbTap(
      states: states,
      hover: _s(anim['hover'], 'none'),
      duration: dur,
      disabled: _b(el['disabled']),
      disabledOpacity: _d(states['disabledOpacity'], 40) / 100,
      selected: active,
      label: label.isEmpty ? null : label,
      foreground: textColor,
      background: activeBg,
      radius: indicator == 'pill' ? 999 : _d(items['radius'], 8),
      padding: EdgeInsets.all(_d(items['padding'], 8)),
      onTap: (rect) => kids.isNotEmpty
          ? _openMenu(rect, kids, mega: items['dropdownStyle'] == 'mega')
          : _go(el['screen'] as String?, tab: true),
      builder: (fg) {
        Widget? icon;
        final custom = el['customIcon'];
        if (custom is String && custom.isNotEmpty) {
          icon = uploadImage(custom, w.uploads, width: iconSize, height: iconSize);
        } else if (navIcons[el['icon']] != null) {
          icon = Icon(navIcons[el['icon']], size: iconSize, color: active ? icColor : fg);
        }
        final text = label.isEmpty
            ? null
            : Text(label,
                maxLines: 1,
                style: TextStyle(
                  color: fg,
                  fontFamily: family,
                  fontSize: _d(items['fontSize'], 14),
                  fontWeight: fontWeights[items['fontWeight']] ?? FontWeight.w500,
                ));
        final parts = <Widget>[
          if (icon != null) icon,
          if (icon != null && text != null) SizedBox(width: spacingPx, height: spacingPx),
          if (text != null) text,
          if (kids.isNotEmpty) Icon(Icons.keyboard_arrow_down, size: 16, color: fg),
        ];
        final ordered = pos == 'right' || pos == 'bottom' ? parts.reversed.toList() : parts;
        final vertical = pos == 'top' || pos == 'bottom';
        final align = {'left': MainAxisAlignment.start, 'right': MainAxisAlignment.end}[items['align']] ?? MainAxisAlignment.center;
        final content = vertical
            ? Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: align, children: ordered)
            : Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: align, children: ordered);
        if (indicator != 'underline' && indicator != 'dot') return content;
        return Stack(clipBehavior: Clip.none, children: [
          Padding(padding: const EdgeInsets.only(bottom: 4), child: content),
          Positioned(
            bottom: -2,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: indicator == 'dot' ? 5 : 20,
                height: indicator == 'dot' ? 5 : 3,
                decoration: BoxDecoration(color: activeText, borderRadius: BorderRadius.circular(3)),
              ),
            ),
          ),
        ]);
      },
    );
  }

  Widget _button(Map<String, dynamic> el) {
    final size = _s(el['size'], 'md');
    final h = {'sm': 32.0, 'lg': 48.0}[size] ?? 40.0;
    final iconOnly = mobile && responsive['buttonsMobile'] == 'icon' && navIcons[el['icon']] != null;
    final bg = hexColor(el['bg'], w.primary);
    final bw = _d(el['borderWidth'], 0);
    final text = _s(el['text'], 'Action');
    return _TbTap(
      states: states,
      hover: _s(anim['hover'], 'none'),
      duration: dur,
      keepBackground: true,
      label: text,
      foreground: hexColor(el['color'], Colors.white),
      background: bg,
      radius: _d(el['radius'], 8),
      size: Size(iconOnly ? h : 0, h),
      padding: EdgeInsets.symmetric(horizontal: iconOnly ? 0 : h / 2.4),
      border: bw > 0 ? Border.all(color: hexColor(el['borderColor'], bg), width: bw) : null,
      shadows: _b(el['shadow'])
          ? [BoxShadow(color: (bg == Colors.transparent ? const Color(0xFF0F172A) : bg).withValues(alpha: 0.35), blurRadius: 8, offset: const Offset(0, 2))]
          : null,
      onTap: (_) => _go(el['screen'] as String?),
      builder: (fg) => Row(mainAxisSize: MainAxisSize.min, children: [
        if (navIcons[el['icon']] != null) Icon(navIcons[el['icon']], size: size == 'lg' ? 20 : 16, color: fg),
        if (navIcons[el['icon']] != null && !iconOnly) const SizedBox(width: 6),
        if (!iconOnly)
          Text(text,
              style: TextStyle(
                color: fg,
                fontFamily: family,
                fontWeight: FontWeight.w600,
                fontSize: size == 'sm' ? 13 : (size == 'lg' ? 16 : 14),
              )),
      ]),
    );
  }

  Widget _notification() {
    final n = c.get('notification');
    final active = _b(n['active']);
    final color = active ? hexColor(n['activeColor'], w.primary) : hexColor(n['inactiveColor'], _slate);
    final icon = navIcons[active ? n['activeIcon'] : n['icon']] ?? Icons.notifications_none;
    final badge = _s(n['badge'], 'number');
    final count = _d(n['count'], 0).round();
    final label = active && badge == 'number' ? '$count notifications' : 'Notifications';
    return _iconButton(
      icon: icon,
      label: label,
      color: color,
      onTap: (_) => _go(n['screen'] as String?),
      builder: (fg) => Stack(clipBehavior: Clip.none, children: [
        Icon(icon, size: iconSize + 2, color: fg),
        if (active && badge != 'none') _badge(n, badge, count),
      ]),
    );
  }

  Widget _badge(Map<String, dynamic> n, String type, int count) {
    final pos = _s(n['badgePosition'], 'top-right').split('-');
    final color = hexColor(n['badgeColor'], Colors.red);
    final child = type == 'dot'
        ? Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)))
        : Container(
            constraints: const BoxConstraints(minWidth: 17),
            height: 17,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(9)),
            child: Text(count > 99 ? '99+' : '$count',
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700, height: 1)),
          );
    return Positioned(
      top: pos[0] == 'top' ? -4 : null,
      bottom: pos[0] == 'bottom' ? -4 : null,
      right: pos.length > 1 && pos[1] == 'right' ? -6 : null,
      left: pos.length > 1 && pos[1] == 'left' ? -6 : null,
      child: child,
    );
  }

  Widget _profile() {
    final p = c.get('profile');
    final size = _d(p['size'], 32);
    final shape = _s(p['shape'], 'circle');
    final radius = shape == 'circle' ? size / 2 : (shape == 'rounded' ? size / 4 : 2.0);
    final menu = _l(p['menu']);
    final img = p['imageUpload'];
    final avatar = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: img is String
          ? uploadImage(img, w.uploads, width: size, height: size, fit: BoxFit.cover)
          : Container(
              width: size,
              height: size,
              color: const Color(0xFFE2E8F0),
              child: Icon(navIcons[p['icon']] ?? Icons.person_outline, size: size * 0.6, color: const Color(0xFF475569)),
            ),
    );
    final dot = math.max(8.0, size / 4);
    final textColor = hexColor(items['textColor'], _slate);
    return _TbTap(
      states: states,
      hover: _s(anim['hover'], 'none'),
      duration: dur,
      label: 'Profile: ${_s(p['name'])}',
      foreground: textColor,
      radius: 10,
      padding: const EdgeInsets.all(2),
      onTap: (rect) => menu.isEmpty ? null : _openMenu(rect, menu, alignRight: true),
      builder: (fg) => Row(mainAxisSize: MainAxisSize.min, children: [
        Stack(clipBehavior: Clip.none, children: [
          avatar,
          if (_b(p['online']))
            Positioned(
              right: -1,
              bottom: -1,
              child: Container(
                width: dot,
                height: dot,
                decoration: BoxDecoration(
                  color: hexColor(p['onlineColor'], Colors.green),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
        ]),
        if (_b(p['showDetails'])) ...[
          const SizedBox(width: 8),
          Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_s(p['name']), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: fg, fontFamily: family, height: 1.2)),
            Text(_s(p['username']), style: TextStyle(fontSize: 11, color: fg.withValues(alpha: 0.75), fontFamily: family, height: 1.2)),
          ]),
        ],
      ]),
    );
  }

  // ---------- overlays ----------

  Widget _overlayTransition(String kind, Animation<double> a, Widget child, {Alignment origin = Alignment.topCenter}) {
    final curved = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
    switch (kind) {
      case 'scale':
        return FadeTransition(
            opacity: curved, child: ScaleTransition(scale: Tween(begin: 0.92, end: 1.0).animate(curved), alignment: origin, child: child));
      case 'slide':
        return FadeTransition(
            opacity: curved,
            child: SlideTransition(position: Tween(begin: const Offset(0, -0.06), end: Offset.zero).animate(curved), child: child));
      default:
        return FadeTransition(opacity: curved, child: child);
    }
  }

  void _openMenu(Rect rect, List<Map<String, dynamic>> links, {bool mega = false, bool alignRight = false}) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close menu',
      barrierColor: Colors.transparent,
      transitionDuration: dur,
      pageBuilder: (ctx, _, __) {
        final screen = MediaQuery.sizeOf(ctx);
        Widget tile(Map<String, dynamic> l) => InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                Navigator.of(ctx).pop();
                _go(l['screen'] as String?);
              },
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(_s(l['label']), style: TextStyle(fontSize: 14, fontFamily: family, color: const Color(0xFF0F172A))),
              ),
            );
        final body = mega
            ? GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                childAspectRatio: 3.4,
                physics: const NeverScrollableScrollPhysics(),
                children: links.map(tile).toList(),
              )
            : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: links.map(tile).toList());
        final panel = Material(
          color: Colors.white,
          elevation: 8,
          shadowColor: const Color(0x330F172A),
          borderRadius: BorderRadius.circular(12),
          child: Padding(padding: const EdgeInsets.all(6), child: body),
        );
        const menuWidth = 200.0;
        return Stack(children: [
          Positioned(
            top: rect.bottom + 6,
            left: mega ? 12 : (alignRight ? null : rect.left.clamp(8.0, math.max(8.0, screen.width - menuWidth - 8))),
            right: mega ? 12 : (alignRight ? (screen.width - rect.right).clamp(8.0, screen.width) : null),
            width: mega ? null : menuWidth,
            child: panel,
          ),
        ]);
      },
      transitionBuilder: (ctx, a, __, child) => _overlayTransition(_s(anim['dropdown'], 'fade'), a, child,
          origin: alignRight ? Alignment.topRight : Alignment.topLeft),
    );
  }

  void _openDrawer() {
    final navs = c.allElements.where((e) => e['type'] == 'nav').toList();
    final entries = navs.isNotEmpty
        ? navs
        : w.screens.map((s) => <String, dynamic>{'label': s['name'], 'screen': s['id'], 'icon': ''}).toList();
    final slide = anim['menu'] != 'fade';
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close menu',
      barrierColor: Colors.black45,
      transitionDuration: dur,
      pageBuilder: (ctx, _, __) {
        final size = MediaQuery.sizeOf(ctx);
        return Align(
          alignment: Alignment.centerLeft,
          child: Material(
            color: Colors.white,
            child: SizedBox(
              width: math.min(300, size.width * 0.72),
              height: double.infinity,
              child: SafeArea(
                child: ListView(padding: const EdgeInsets.all(12), children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 12, 8, 16),
                    child: Text(w.appName, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, fontFamily: family)),
                  ),
                  for (final e in entries)
                    ListTile(
                      enabled: !_b(e['disabled']),
                      selected: e['screen'] == screenId,
                      selectedColor: hexColor(states['activeText'], w.primary),
                      selectedTileColor: hexColor(states['activeText'], w.primary).withValues(alpha: 0.08),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      leading: navIcons[e['icon']] != null ? Icon(navIcons[e['icon']]) : null,
                      title: Text(_s(e['label']), style: TextStyle(fontFamily: family)),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _go(e['screen'] as String?, tab: true);
                      },
                    ),
                ]),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (ctx, a, __, child) {
        final curved = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return slide
            ? SlideTransition(position: Tween(begin: const Offset(-1, 0), end: Offset.zero).animate(curved), child: child)
            : FadeTransition(opacity: curved, child: child);
      },
    );
  }

  void _openSearch(String placeholder) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close search',
      barrierColor: Colors.black26,
      transitionDuration: dur,
      pageBuilder: (ctx, _, __) => Align(
        alignment: Alignment.topCenter,
        child: Material(
          color: Colors.white,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Row(children: [
                IconButton(icon: const Icon(Icons.arrow_back), tooltip: 'Close search', onPressed: () => Navigator.of(ctx).pop()),
                Expanded(
                  child: TextField(
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    style: TextStyle(fontFamily: family, fontSize: 16),
                    decoration: InputDecoration.collapsed(hintText: placeholder),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
      transitionBuilder: (ctx, a, __, child) => _overlayTransition('slide', a, child),
    );
  }

  // ---------- layout ----------

  Widget _section(String name, {required bool bounded, bool wrap = false, WrapAlignment wrapAlign = WrapAlignment.start}) {
    final els = _elements(name);
    if (wrap) {
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        alignment: wrapAlign,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: els.map((e) => e.widget).toList(),
      );
    }
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: gap,
      children: [for (final e in els) bounded && e.flex ? Flexible(child: e.widget) : e.widget],
    );
    return bounded ? ClipRect(child: row) : row;
  }

  Widget _content() {
    final l = c.get('layout');
    final sectionGap = _d(spacing['sectionGap'], 12);
    final overflow = _s(l['overflow'], 'scroll');
    final wrap = overflow == 'wrap';
    final justify = _s(l['justify'], 'split');

    if (l['direction'] == 'vertical') {
      return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, spacing: sectionGap, children: [
        Align(alignment: Alignment.centerLeft, child: _section('left', bounded: true, wrap: wrap)),
        Align(alignment: Alignment.center, child: _section('center', bounded: true, wrap: wrap, wrapAlign: WrapAlignment.center)),
        Align(alignment: Alignment.centerRight, child: _section('right', bounded: true, wrap: wrap, wrapAlign: WrapAlignment.end)),
      ]);
    }
    if (_b(l['multiRow'])) {
      return Column(mainAxisSize: MainAxisSize.min, spacing: sectionGap, children: [
        Row(spacing: sectionGap, children: [
          Expanded(child: Align(alignment: Alignment.centerLeft, child: _section('left', bounded: true, wrap: wrap))),
          Expanded(
              child: Align(
                  alignment: Alignment.centerRight,
                  child: _section('right', bounded: true, wrap: wrap, wrapAlign: WrapAlignment.end))),
        ]),
        Align(alignment: Alignment.center, child: _section('center', bounded: true, wrap: wrap, wrapAlign: WrapAlignment.center)),
      ]);
    }
    return LayoutBuilder(builder: (ctx, box) {
      final maxW = box.maxWidth;
      if (justify == 'split') {
        return Row(spacing: sectionGap, children: [
          Expanded(child: Align(alignment: Alignment.centerLeft, child: _section('left', bounded: true, wrap: wrap))),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxW * 0.6),
            child: _section('center', bounded: true, wrap: wrap, wrapAlign: WrapAlignment.center),
          ),
          Expanded(
              child: Align(
                  alignment: Alignment.centerRight,
                  child: _section('right', bounded: true, wrap: wrap, wrapAlign: WrapAlignment.end))),
        ]);
      }
      final names = ['left', 'center', 'right'].where((n) => c.section(n).any(_shown) || (n == 'left' && mobile)).toList();
      if (wrap) {
        final align = {
              'center': WrapAlignment.center,
              'end': WrapAlignment.end,
              'between': WrapAlignment.spaceBetween,
              'around': WrapAlignment.spaceAround,
              'evenly': WrapAlignment.spaceEvenly,
            }[justify] ??
            WrapAlignment.start;
        return SizedBox(
          width: maxW,
          child: Wrap(
            alignment: align,
            spacing: sectionGap,
            runSpacing: sectionGap,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [for (final n in names) _section(n, bounded: true, wrap: true)],
          ),
        );
      }
      final main = {
            'center': MainAxisAlignment.center,
            'end': MainAxisAlignment.end,
            'between': MainAxisAlignment.spaceBetween,
            'around': MainAxisAlignment.spaceAround,
            'evenly': MainAxisAlignment.spaceEvenly,
          }[justify] ??
          MainAxisAlignment.start;
      final spaced = ['between', 'around', 'evenly'].contains(justify);
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: overflow == 'scroll' ? null : const NeverScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: maxW),
          child: Row(
            mainAxisAlignment: main,
            spacing: spaced ? 0 : sectionGap,
            children: [for (final n in names) _section(n, bounded: false)],
          ),
        ),
      );
    });
  }

  Widget bar() {
    final bg = c.get('background');
    final border = c.get('border');
    final shadow = c.get('shadow');
    final radius = _d(border['radius'], 0);
    final opacity = _d(bg['opacity'], 100) / 100;
    final padX = c.paddingXFor(width);
    final single = c.singleRow;

    Decoration? background;
    switch (bg['type']) {
      case 'solid':
        background = BoxDecoration(color: hexColor(bg['color'], Colors.white).withValues(alpha: opacity));
        break;
      case 'gradient':
        final g = _m(bg['gradient']);
        background = BoxDecoration(
          gradient: LinearGradient(
            colors: [
              hexColor(g['from'], Colors.blue).withValues(alpha: opacity),
              hexColor(g['to'], Colors.purple).withValues(alpha: opacity),
            ],
            // CSS angles: 90deg = left to right, which is Flutter's default direction.
            transform: GradientRotation((_d(g['angle'], 90) - 90) * math.pi / 180),
          ),
        );
        break;
      case 'image':
        final id = bg['imageUpload'];
        if (id is String) {
          background = BoxDecoration(
            image: DecorationImage(image: uploadProvider(id), fit: BoxFit.cover, opacity: opacity),
          );
        }
        break;
    }

    Widget inner = Padding(
      padding: EdgeInsets.fromLTRB(
        padX ?? _d(spacing['left'], 12),
        _d(spacing['top'], 8),
        padX ?? _d(spacing['right'], 12),
        _d(spacing['bottom'], 8),
      ),
      child: _content(),
    );
    inner = single
        ? SizedBox(height: c.heightFor(width), child: inner)
        : ConstrainedBox(
            constraints: BoxConstraints(minHeight: _d(c.json['minHeight'], 48), maxHeight: _d(c.json['maxHeight'], 140)),
            child: SingleChildScrollView(child: inner),
          );

    final bw = _d(border['width'], 0);
    inner = CustomPaint(
      foregroundPainter: bw > 0
          ? SideBorderPainter(
              top: _b(border['top']),
              right: _b(border['right']),
              bottom: _b(border['bottom']),
              left: _b(border['left']),
              color: hexColor(border['color'], const Color(0xFFE2E8F0)),
              width: bw,
              style: _s(border['style'], 'solid'),
              radius: radius,
            )
          : null,
      child: background == null ? inner : DecoratedBox(decoration: background, child: inner),
    );

    final blur = _d(bg['blur'], 0);
    if (blur > 0) inner = BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: blur / 2, sigmaY: blur / 2), child: inner);
    inner = ClipRRect(borderRadius: BorderRadius.circular(radius), child: inner);

    if (_b(shadow['enabled'])) {
      final y = {'top': -4.0, 'around': 0.0}[shadow['position']] ?? 4.0;
      inner = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: hexColor(shadow['color'], Colors.black).withValues(alpha: 0.22),
              blurRadius: _d(shadow['blur'], 12),
              spreadRadius: _d(shadow['spread'], 0),
              offset: Offset(0, y),
            ),
          ],
        ),
        child: inner,
      );
    }

    final widthCfg = c.get('width');
    if (widthCfg['mode'] == 'custom') {
      inner = Align(
        alignment: Alignment.topCenter,
        child: FractionallySizedBox(widthFactor: _d(widthCfg['value'], 100) / 100, child: inner),
      );
    }

    return Material(
      type: MaterialType.transparency,
      child: DefaultTextStyle.merge(style: TextStyle(fontFamily: family), child: inner),
    );
  }
}

class _Built {
  _Built(this.widget, {this.flex = false});
  final Widget widget;
  final bool flex; // may shrink (title, search) when space is limited
}

/// A tappable top bar item with hover, focus, pressed and disabled states.
class _TbTap extends StatefulWidget {
  const _TbTap({
    required this.states,
    required this.hover,
    required this.duration,
    required this.foreground,
    required this.onTap,
    required this.builder,
    this.background,
    this.radius = 8,
    this.padding = EdgeInsets.zero,
    this.size,
    this.border,
    this.shadows,
    this.disabled = false,
    this.disabledOpacity = 0.4,
    this.selected = false,
    this.keepBackground = false,
    this.label,
  });

  final Map<String, dynamic> states;
  final String hover; // none | lift | grow
  final Duration duration;
  final Color foreground;
  final Color? background;
  final double radius;
  final EdgeInsets padding;
  final Size? size; // min size (0 = none)
  final BoxBorder? border;
  final List<BoxShadow>? shadows;
  final bool disabled;
  final double disabledOpacity;
  final bool selected;
  final bool keepBackground; // buttons keep their colour and only darken / lighten
  final String? label;
  final void Function(Rect globalRect)? onTap;
  final Widget Function(Color foreground) builder;

  @override
  State<_TbTap> createState() => _TbTapState();
}

class _TbTapState extends State<_TbTap> {
  bool hovered = false, pressed = false, focused = false;

  void _tap() {
    if (widget.disabled || widget.onTap == null) return;
    final box = context.findRenderObject() as RenderBox?;
    final rect = box == null ? Rect.zero : box.localToGlobal(Offset.zero) & box.size;
    widget.onTap!(rect);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.states;
    final live = !widget.disabled;
    var bg = widget.background ?? Colors.transparent;
    var fg = widget.foreground;
    if (live && widget.keepBackground) {
      if (pressed) {
        bg = Color.lerp(bg, Colors.black, 0.1)!;
      } else if (hovered) {
        bg = Color.lerp(bg, Colors.white, 0.08)!;
      }
    } else if (live) {
      if (pressed) {
        bg = hexColor(s['pressedBg'], bg);
      } else if (hovered) {
        bg = hexColor(s['hoverBg'], bg);
      }
      if (hovered) fg = hexColor(s['hoverText'], fg);
    }

    Widget box = AnimatedContainer(
      duration: widget.duration,
      curve: Curves.easeOut,
      constraints: BoxConstraints(minWidth: widget.size?.width ?? 0, minHeight: widget.size?.height ?? 0),
      padding: widget.padding,
      alignment: widget.size != null ? Alignment.center : null,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(widget.radius),
        border: focused ? Border.all(color: hexColor(s['focusRing'], Colors.blue), width: 2) : widget.border,
        boxShadow: widget.shadows,
      ),
      child: widget.builder(fg),
    );
    if (live && widget.hover == 'lift') {
      box = AnimatedSlide(offset: hovered ? const Offset(0, -0.06) : Offset.zero, duration: widget.duration, child: box);
    } else if (live && widget.hover == 'grow') {
      box = AnimatedScale(scale: hovered ? 1.06 : 1, duration: widget.duration, child: box);
    }
    if (widget.disabled) box = Opacity(opacity: widget.disabledOpacity, child: box);

    return Semantics(
      button: true,
      enabled: live,
      selected: widget.selected,
      label: widget.label,
      child: FocusableActionDetector(
        enabled: live,
        mouseCursor: live ? SystemMouseCursors.click : SystemMouseCursors.forbidden,
        onShowHoverHighlight: (v) => setState(() => hovered = v),
        onShowFocusHighlight: (v) => setState(() => focused = v),
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) { _tap(); return null; })},
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: live ? (_) => setState(() => pressed = true) : null,
          onTapUp: live ? (_) => setState(() => pressed = false) : null,
          onTapCancel: live ? () => setState(() => pressed = false) : null,
          onTap: live ? _tap : null,
          child: box,
        ),
      ),
    );
  }
}

/// Plays the bar's entrance animation once.
class _Entrance extends StatefulWidget {
  const _Entrance({required this.config, required this.child});
  final TopbarConfig config;
  final Widget child;

  @override
  State<_Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<_Entrance> with SingleTickerProviderStateMixin {
  late final AnimationController ctrl;
  late final String kind;

  @override
  void initState() {
    super.initState();
    final a = widget.config.get('animation');
    kind = _s(a['entrance'], 'none');
    ctrl = AnimationController(vsync: this, duration: widget.config.duration, value: kind == 'none' ? 1 : 0);
    if (kind != 'none') {
      Future.delayed(Duration(milliseconds: _d(a['delay'], 0).round()), () { if (mounted) ctrl.forward(); });
    }
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (kind == 'none' || MediaQuery.disableAnimationsOf(context)) return widget.child;
    final a = CurvedAnimation(parent: ctrl, curve: Curves.easeOutCubic);
    switch (kind) {
      case 'slide':
        return FadeTransition(
            opacity: a,
            child: SlideTransition(position: Tween(begin: const Offset(0, -1), end: Offset.zero).animate(a), child: widget.child));
      case 'scale':
        return FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: 0.95, end: 1.0).animate(a), child: widget.child));
      default:
        return FadeTransition(opacity: a, child: widget.child);
    }
  }
}

/// One-time logo animation: spin, pulse or bounce.
class _LogoAnim extends StatefulWidget {
  const _LogoAnim({required this.kind, required this.duration, required this.delay, required this.child});
  final String kind;
  final Duration duration, delay;
  final Widget child;

  @override
  State<_LogoAnim> createState() => _LogoAnimState();
}

class _LogoAnimState extends State<_LogoAnim> with SingleTickerProviderStateMixin {
  late final AnimationController ctrl =
      AnimationController(vsync: this, duration: widget.duration.inMilliseconds == 0 ? const Duration(milliseconds: 1) : widget.duration);

  @override
  void initState() {
    super.initState();
    if (widget.kind != 'none') Future.delayed(widget.delay, () { if (mounted) ctrl.forward(); });
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.kind == 'none' || MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: ctrl,
      child: widget.child,
      builder: (_, child) {
        final t = Curves.easeOut.transform(ctrl.value);
        switch (widget.kind) {
          case 'spin':
            return Transform.rotate(angle: (1 - t) * -2 * math.pi, child: child);
          case 'pulse':
            return Transform.scale(scale: 1 + 0.18 * math.sin(ctrl.value * math.pi), child: child);
          default: // bounce
            final y = -8 * math.sin(ctrl.value * math.pi * 2).abs() * (1 - ctrl.value);
            return Transform.translate(offset: Offset(0, y), child: child);
        }
      },
    );
  }
}

/// Draws chosen border sides, solid, dashed or dotted.
class SideBorderPainter extends CustomPainter {
  SideBorderPainter({
    required this.top,
    required this.right,
    required this.bottom,
    required this.left,
    required this.color,
    required this.width,
    required this.style,
    required this.radius,
  });

  final bool top, right, bottom, left;
  final Color color;
  final double width, radius;
  final String style;

  @override
  void paint(Canvas canvas, Size size) {
    if (!(top || right || bottom || left)) return;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = style == 'dotted' ? StrokeCap.round : StrokeCap.butt;
    final h = width / 2;
    final path = Path();
    if (top && right && bottom && left) {
      path.addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(h, h, size.width - width, size.height - width), Radius.circular(math.max(0, radius - h))));
    } else {
      if (top) path..moveTo(0, h)..lineTo(size.width, h);
      if (bottom) path..moveTo(0, size.height - h)..lineTo(size.width, size.height - h);
      if (left) path..moveTo(h, 0)..lineTo(h, size.height);
      if (right) path..moveTo(size.width - h, 0)..lineTo(size.width - h, size.height);
    }
    if (style == 'solid') {
      canvas.drawPath(path, paint);
      return;
    }
    final dash = style == 'dashed' ? width * 3 : 0.01;
    final gap = style == 'dashed' ? width * 2 : width * 2;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, math.min(d + dash, metric.length)), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(SideBorderPainter old) =>
      old.top != top || old.right != right || old.bottom != bottom || old.left != left ||
      old.color != color || old.width != width || old.style != style || old.radius != radius;
}
