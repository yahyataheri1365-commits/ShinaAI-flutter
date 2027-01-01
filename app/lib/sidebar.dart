import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;

import 'navbar.dart' show hexColor, navIcons, fontWeights, NavbarConfig;
import 'topbar.dart' show uploadImage, uploadProvider, SideBorderPainter;

/// Sidebar rendered from app.json "sidebar". Mirrors web/src/SidebarPreview.jsx.
/// It is a list of blocks (header, profile, search, menu groups, divider, spacer, text, footer);
/// menu groups hold a tree of items with unlimited (up to 8) nested levels.

double _d(dynamic v, double fallback) => v is num ? v.toDouble() : fallback;
Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};
List<Map<String, dynamic>> _l(dynamic v) =>
    v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : <Map<String, dynamic>>[];
String _s(dynamic v, [String fallback = '']) => v is String ? v : fallback;
bool _b(dynamic v) => v == true;

const _families = <String, String>{'sans': 'sans-serif', 'serif': 'serif', 'mono': 'monospace', 'condensed': 'sans-serif-condensed'};
const _density = <String, double>{'compact': 0.85, 'comfortable': 1, 'spacious': 1.2};
const _status = <String, Color>{
  'online': Color(0xFF16A34A), 'offline': Color(0xFF94A3B8), 'away': Color(0xFFF59E0B), 'busy': Color(0xFFDC2626),
};
const _socialText = <String, String>{
  'facebook': 'f', 'instagram': 'IG', 'x': 'X', 'youtube': 'YT', 'linkedin': 'in', 'github': 'GH', 'website': 'www',
};

Curve sidebarCurve(String easing) => switch (easing) {
      'linear' => Curves.linear,
      'easeIn' => Curves.easeIn,
      'easeInOut' => Curves.easeInOut,
      'spring' => Curves.easeOutBack,
      'ease' => Curves.ease,
      _ => Curves.easeOut,
    };

class SidebarConfig {
  SidebarConfig(this.json);
  final Map<String, dynamic> json;

  Map<String, dynamic> get(String key) => _m(json[key]);
  bool get enabled => _b(json['enabled']);
  String get position => _s(json['position'], 'left');
  String get behavior => _s(json['behavior'], 'fixed');
  double get floatMargin => _d(json['floatMargin'], 12);
  List<Map<String, dynamic>> get blocks => _l(json['blocks']);
  Duration get duration => Duration(milliseconds: _d(get('animation')['duration'], 220).round());
  Curve get curve => sidebarCurve(_s(get('animation')['easing'], 'easeOut'));

  /// fixed | collapsed | drawer | hidden for the device this width belongs to.
  String modeFor(double width) => _s(_m(get('responsive')[NavbarConfig.deviceFor(width)])['mode'], 'fixed');

  double widthFor(double width) {
    final r = _m(get('responsive')[NavbarConfig.deviceFor(width)]);
    final w = _d(r['width'], _d(json['width'], 260));
    return w.clamp(_d(json['minWidth'], 160), _d(json['maxWidth'], 480)).toDouble();
  }

  bool visibleOn(String screenId, double width) {
    if (!enabled) return false;
    final v = get('visibility');
    final devices = (v['devices'] as List?) ?? const ['mobile', 'tablet', 'desktop'];
    if (!devices.contains(NavbarConfig.deviceFor(width))) return false;
    if (modeFor(width) == 'hidden') return false;
    final list = (v['screens'] as List?) ?? const [];
    return switch (v['screensMode']) {
      'only' => list.contains(screenId),
      'except' => !list.contains(screenId),
      _ => true,
    };
  }

  /// Drawer opens from the right?
  bool get drawerFromRight {
    final side = _s(get('responsive')['drawerSide'], 'same');
    return side == 'same' ? position == 'right' : side == 'right';
  }
}

/// Open menus and groups, kept by the app shell so they survive screen changes.
class SidebarMemory {
  final Set<String> expanded = {};
  final Set<String> closedGroups = {};
  bool seeded = false;
  String? lastScreen;
}

class AppSidebar extends StatefulWidget {
  const AppSidebar({
    super.key,
    required this.config,
    required this.mode,
    required this.screenId,
    required this.screens,
    required this.appName,
    required this.primary,
    required this.uploads,
    required this.memory,
    required this.collapsed,
    required this.onToggleCollapse,
    required this.onAction,
    this.onClose,
    this.shrink = false,
  });

  final SidebarConfig config;
  final String mode; // fixed | collapsed | drawer
  final String screenId;
  final List<Map<String, dynamic>> screens;
  final String appName;
  final Color primary;
  final Map<String, dynamic> uploads;
  final SidebarMemory memory;
  final bool collapsed;
  final void Function(bool collapsed) onToggleCollapse;
  final void Function(Map<String, dynamic> action) onAction;
  final VoidCallback? onClose; // drawer
  final bool shrink; // as tall as its content (sticky / static)

  @override
  State<AppSidebar> createState() => _AppSidebarState();
}

class _AppSidebarState extends State<AppSidebar> {
  final search = TextEditingController();
  final scrollCtrl = ScrollController();
  String query = '';
  bool profileOpen = false;
  double? liveWidth;

  SidebarConfig get c => widget.config;
  Map<String, dynamic> get it => c.get('items');
  Map<String, dynamic> get st => c.get('states');
  Map<String, dynamic> get anim => c.get('animation');
  String? get family => _families[c.get('typography')['family']];
  bool get collapsed => widget.collapsed;
  bool get drawer => widget.mode == 'drawer';
  String get device => NavbarConfig.deviceFor(MediaQuery.sizeOf(context).width);

  @override
  void initState() {
    super.initState();
    final mem = widget.memory;
    if (!mem.seeded) {
      mem.seeded = true;
      for (final b in c.blocks) {
        if (b['type'] != 'group') continue;
        if (_b(b['collapsed'])) mem.closedGroups.add(_s(b['id']));
        void seed(List<Map<String, dynamic>> list) {
          for (final n in list) {
            if (_b(n['expanded'])) mem.expanded.add(_s(n['id']));
            seed(_l(n['children']));
          }
        }
        seed(_l(b['items']));
      }
    }
    search.addListener(() => setState(() => query = search.text.trim().toLowerCase()));
  }

  @override
  void dispose() {
    search.dispose();
    scrollCtrl.dispose();
    super.dispose();
  }

  bool _showOn(Map<String, dynamic> x) => ((x['devices'] as List?) ?? const ['mobile', 'tablet', 'desktop']).contains(device);

  void _run(Map<String, dynamic> action) {
    final type = _s(action['type'], 'none');
    if (type == 'none') return;
    if (drawer && _b(c.get('interaction')['closeAfterNavigation'])) widget.onClose?.call();
    if (!drawer && _b(c.get('collapse')['collapseOnNavigate']) && !collapsed) widget.onToggleCollapse(true);
    if (!_b(c.get('interaction')['keepParentOpen'])) widget.memory.expanded.clear();
    widget.onAction(action);
  }

  // ---------- tree helpers ----------

  bool _isActive(Map<String, dynamic> n) {
    if (_l(n['children']).isNotEmpty) return false; // parents only open their submenu
    final a = _m(n['action']);
    return (a['type'] == 'tab' || a['type'] == 'screen') && a['screen'] == widget.screenId;
  }

  Set<String> _activePath(List<Map<String, dynamic>> nodes) {
    final path = <String>{};
    bool f(List<Map<String, dynamic>> list) {
      for (final n in list) {
        if (_isActive(n)) return true;
        if (f(_l(n['children']))) {
          path.add(_s(n['id']));
          return true;
        }
      }
      return false;
    }

    f(nodes);
    return path;
  }

  /// Search: matching items and their parents; parents of matches are opened.
  List<Map<String, dynamic>> _filter(List<Map<String, dynamic>> nodes, Set<String> open) {
    if (query.isEmpty) return nodes;
    final out = <Map<String, dynamic>>[];
    for (final n in nodes) {
      final kids = _filter(_l(n['children']), open);
      final hit = _s(n['label']).toLowerCase().contains(query);
      if (!hit && kids.isEmpty) continue;
      if (kids.isNotEmpty) open.add(_s(n['id']));
      out.add({...n, 'children': hit && kids.isEmpty ? n['children'] : kids});
    }
    return out;
  }

  void _toggle(Map<String, dynamic> n, List<Map<String, dynamic>> siblings, Set<String> activePath) {
    final id = _s(n['id']);
    final mem = widget.memory.expanded;
    setState(() {
      if (mem.contains(id) || activePath.contains(id)) {
        mem.remove(id);
        activePath.remove(id);
      } else {
        if (c.get('submenu')['accordion'] == 'single') {
          for (final s in siblings) {
            if (s['id'] != id) mem.remove(s['id']);
          }
        }
        mem.add(id);
      }
    });
  }

  // ---------- menu items ----------

  Widget _icon(Map<String, dynamic> n, Color color) {
    final size = _d(it['iconSize'], 20);
    final custom = n['customIcon'];
    if (custom is String && custom.isNotEmpty) return uploadImage(custom, widget.uploads, width: size, height: size);
    final icon = navIcons[n['icon']];
    return icon == null ? const SizedBox.shrink() : Icon(icon, size: size, color: color);
  }

  Widget? _badge(Map<String, dynamic> b) {
    final type = _s(b['type'], 'none');
    if (type == 'none') return null;
    final size = {'sm': 15.0, 'lg': 22.0}[c.get('badges')['size']] ?? 18.0;
    final bg = hexColor(b['bg'], Colors.red);
    final radius = _d(c.get('badges')['radius'], 9);
    if (type == 'dot') return Container(width: 8, height: 8, decoration: BoxDecoration(color: bg, shape: BoxShape.circle));
    final count = _d(b['count'], 0).round();
    return Container(
      constraints: BoxConstraints(minWidth: size),
      height: size,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(radius)),
      child: Text(type == 'number' ? (count > 99 ? '99+' : '$count') : _s(b['text']),
          style: TextStyle(color: hexColor(b['color'], Colors.white), fontSize: size * 0.58, fontWeight: FontWeight.w700, height: 1)),
    );
  }

  Widget _label(String text, TextStyle style) {
    if (query.isEmpty) return Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    final i = text.toLowerCase().indexOf(query);
    if (i < 0) return Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    final hl = hexColor(c.get('search')['highlight'], Colors.yellow);
    return Text.rich(
      TextSpan(style: style, children: [
        TextSpan(text: text.substring(0, i)),
        TextSpan(text: text.substring(i, i + query.length), style: TextStyle(backgroundColor: hl)),
        TextSpan(text: text.substring(i + query.length)),
      ]),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _nodes(List<Map<String, dynamic>> nodes, int depth, Set<String> searchOpen, Set<String> activePath) {
    final visible = nodes.where(_showOn).toList();
    final layout = c.get('layout');
    final dens = _density[layout['density']] ?? 1;
    final gap = layout['spacing'] == 'custom' ? _d(layout['gap'], 4) : 2 * dens;
    final cols = depth == 0 && !collapsed ? _d(layout['columns'], 1).round().clamp(1, 3) : 1;
    final rows = <Widget>[for (final n in visible) _node(n, visible, depth, searchOpen, activePath)];
    if (cols == 1) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: gap, children: rows);
    }
    final chunks = <Widget>[];
    for (var i = 0; i < rows.length; i += cols) {
      chunks.add(Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: gap, children: [
        for (var j = i; j < i + cols; j++) Expanded(child: j < rows.length ? rows[j] : const SizedBox.shrink()),
      ]));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: gap, children: chunks);
  }

  Widget _node(Map<String, dynamic> n, List<Map<String, dynamic>> siblings, int depth, Set<String> searchOpen, Set<String> activePath) {
    final id = _s(n['id']);
    final kids = _l(n['children']);
    final hasKids = kids.isNotEmpty;
    final autoOpen = _b(c.get('submenu')['autoExpandActive']) && activePath.contains(id);
    final open = hasKids && !collapsed && (searchOpen.contains(id) || widget.memory.expanded.contains(id) || autoOpen);
    final active = _isActive(n);
    final style = _m(n['style']);
    final textColor = active ? hexColor(st['activeText'], widget.primary) : hexColor(style['textColor'], hexColor(it['textColor'], Colors.black87));
    final iconColor = active ? hexColor(st['activeIcon'], widget.primary) : hexColor(style['iconColor'], hexColor(it['iconColor'], Colors.black54));
    final indicator = _s(st['indicator'], 'left');
    final bg = active && indicator != 'none' ? hexColor(st['activeBg'], Colors.transparent) : hexColor(style['bg'], Colors.transparent);
    final showLabel = !collapsed && _b(n['showLabel']) && _b(it['showLabels']);
    final showIcon = collapsed || (_b(n['showIcon']) && _b(it['showIcons']));
    final dens = _density[c.get('layout')['density']] ?? 1;
    final label = _s(n['label']);
    final tooltip = _s(n['tooltip']);
    final badge = _badge(_m(n['badge']));
    final badgeAfter = c.get('badges')['position'] == 'after';
    final sub = c.get('submenu');
    final itemAlign = _s(c.get('layout')['itemAlign'], 'left');
    final mainAlign = collapsed
        ? MainAxisAlignment.center
        : (itemAlign == 'center' ? MainAxisAlignment.center : (itemAlign == 'right' ? MainAxisAlignment.end : MainAxisAlignment.start));

    final row = _SbTap(
      states: st,
      hover: _s(anim['hover'], 'none'),
      duration: c.duration,
      curve: c.curve,
      foreground: textColor,
      iconColor: iconColor,
      background: bg,
      radius: _d(it['radius'], 8),
      disabled: _b(n['disabled']),
      disabledOpacity: _d(st['disabledOpacity'], 40) / 100,
      selected: active,
      expanded: hasKids ? open : null,
      label: label,
      minHeight: _d(it['height'], 40) * dens,
      padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : _d(it['padding'], 10), vertical: 4 * dens),
      margin: EdgeInsets.all(_d(it['margin'], 0)),
      border: active && st['activeBorder'] != 'transparent' ? Border.all(color: hexColor(st['activeBorder'], Colors.transparent)) : null,
      shadow: active && _b(st['activeShadow'])
          ? [BoxShadow(color: hexColor(st['indicatorColor'], widget.primary).withValues(alpha: 0.25), blurRadius: 12, offset: const Offset(0, 4))]
          : null,
      onHoverOpen: c.get('interaction')['expandOn'] == 'hover' && hasKids && !open && !collapsed && device != 'mobile'
          ? () => _toggle(n, siblings, activePath)
          : null,
      onTap: () {
        if (collapsed && hasKids) {
          widget.memory.expanded.add(id);
          widget.onToggleCollapse(false);
          return;
        }
        // An item with sub-items only opens / closes its submenu.
        if (hasKids) {
          _toggle(n, siblings, activePath);
        } else {
          _run(_m(n['action']));
        }
      },
      builder: (fg, ic) {
        final pos = _s(it['iconPosition'], 'left');
        final vertical = pos == 'top' || pos == 'bottom';
        final textStyle = TextStyle(
          color: fg,
          fontFamily: family,
          fontSize: _d(style['fontSize'], _d(it['fontSize'], 14)),
          fontWeight: fontWeights[style['fontWeight']] ?? fontWeights[it['fontWeight']] ?? FontWeight.w500,
        );
        // Collapsed: just the icon (or the first letter), centred.
        if (collapsed) {
          final icon = n['customIcon'] is String || navIcons[n['icon']] != null
              ? _icon(n, ic)
              : Text(label.isEmpty ? '•' : label.substring(0, 1).toUpperCase(), style: textStyle.copyWith(fontWeight: FontWeight.w700));
          return Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
            Center(child: icon),
            if (badge != null) Positioned(top: -2, right: 6, child: badge),
          ]);
        }
        final parts = <Widget>[
          if (showIcon) _icon(n, ic),
          if (showLabel) vertical ? _label(label, textStyle) : Flexible(child: _label(label, textStyle)),
          if (showLabel && badgeAfter && badge != null) badge,
        ];
        final ordered = pos == 'right' || pos == 'bottom' ? parts.reversed.toList() : parts;
        final main = vertical
            ? Column(mainAxisSize: MainAxisSize.min, spacing: 4, children: ordered)
            : Row(mainAxisSize: MainAxisSize.min, spacing: _d(it['gap'], 10), children: ordered);
        Widget? arrow;
        if (hasKids && !collapsed && sub['arrow'] != 'none') {
          final rotate = anim['arrow'] == 'rotate';
          final glyph = switch (sub['arrow']) {
            'plus' => Icon(open ? Icons.remove : Icons.add, size: 16, color: fg.withValues(alpha: 0.7)),
            'caret' => Icon(Icons.arrow_right, size: 18, color: fg.withValues(alpha: 0.7)),
            _ => Icon(Icons.chevron_right, size: 18, color: fg.withValues(alpha: 0.7)),
          };
          arrow = sub['arrow'] == 'plus' || !rotate
              ? glyph
              : AnimatedRotation(turns: open ? 0.25 : 0, duration: c.duration, curve: c.curve, child: glyph);
        }
        final rowKids = <Widget>[
          Expanded(child: Row(mainAxisAlignment: mainAlign, children: [Flexible(child: main)])),
          if (badge != null && !collapsed && (!showLabel || !badgeAfter)) badge,
          if (arrow != null) arrow,
        ];
        Widget content = Row(
          spacing: 8,
          children: sub['arrowPosition'] == 'left' ? rowKids.reversed.toList() : rowKids,
        );
        if (collapsed && badge != null) {
          content = Stack(clipBehavior: Clip.none, children: [content, Positioned(top: -2, right: 6, child: badge)]);
        }
        final indColor = hexColor(st['indicatorColor'], widget.primary);
        final indW = _d(st['indicatorWidth'], 3);
        if (!active || !['left', 'right', 'bottom'].contains(indicator)) return content;
        return Stack(clipBehavior: Clip.none, children: [
          content,
          Positioned(
            left: indicator == 'right' ? null : (indicator == 'left' ? -(collapsed ? 0.0 : _d(it['padding'], 10)) : 12.0),
            right: indicator == 'right' ? -(collapsed ? 0.0 : _d(it['padding'], 10)) : (indicator == 'bottom' ? 12.0 : null),
            top: indicator == 'bottom' ? null : 6,
            bottom: indicator == 'bottom' ? -4 * dens : 6,
            child: Container(
              width: indicator == 'bottom' ? null : indW,
              height: indicator == 'bottom' ? indW : null,
              decoration: BoxDecoration(color: indColor, borderRadius: BorderRadius.circular(3)),
            ),
          ),
        ]);
      },
    );

    final withTip = collapsed && _b(c.get('collapse')['tooltips']) || tooltip.isNotEmpty
        ? Tooltip(message: tooltip.isNotEmpty ? tooltip : label, child: row)
        : row;

    Widget? children;
    if (hasKids && !collapsed) {
      final bw = _d(sub['borderWidth'], 0);
      final connectors = _b(sub['connectors']);
      final panel = Container(
        margin: EdgeInsets.only(left: _d(sub['indent'], 16), top: 2),
        padding: EdgeInsets.all(_d(sub['padding'], 0)),
        decoration: BoxDecoration(
          color: hexColor(sub['bg'], Colors.transparent),
          borderRadius: bw > 0 ? BorderRadius.circular(_d(it['radius'], 8)) : null,
          border: bw > 0
              ? Border.all(color: hexColor(sub['borderColor'], Colors.grey), width: bw)
              : (connectors ? Border(left: BorderSide(color: hexColor(sub['connectorColor'], Colors.grey))) : null),
        ),
        child: _nodes(kids, 0 + 1, searchOpen, activePath),
      );
      final kind = _s(anim['submenu'], 'expand');
      if (kind == 'none') {
        children = open ? panel : const SizedBox.shrink();
      } else {
        children = AnimatedSize(
          duration: c.duration,
          curve: c.curve,
          alignment: Alignment.topCenter,
          child: AnimatedOpacity(
            opacity: open ? 1 : 0,
            duration: c.duration,
            child: open ? panel : const SizedBox(width: double.infinity),
          ),
        );
      }
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      withTip,
      if (_b(n['divider'])) Divider(height: 12, thickness: 1, color: hexColor(it['dividerColor'], Colors.black12)),
      if (children != null) children,
    ]);
  }

  // ---------- blocks ----------

  bool get _dark {
    final bg = c.get('background');
    if (bg['theme'] == 'dark') return true;
    double lum(dynamic hex) {
      final col = hexColor(hex, Colors.white);
      return 0.299 * col.r + 0.587 * col.g + 0.114 * col.b;
    }

    if (bg['type'] == 'gradient') return lum(_m(bg['gradient'])['from']) < 0.5;
    if (bg['type'] == 'solid') return lum(bg['color']) < 0.5 && _d(bg['opacity'], 100) > 40;
    return false;
  }

  Widget _logo() {
    final lg = c.get('logo');
    final w = _d(lg['width'], 32), h = _d(lg['height'], 32);
    final variant = _s(lg['variant'], 'auto');
    final useDark = variant == 'dark' || (variant == 'auto' && _dark);
    String? id;
    if (collapsed && lg['collapsedUpload'] is String) id = lg['collapsedUpload'] as String;
    id ??= (useDark ? (lg['darkUpload'] ?? lg['lightUpload']) : (lg['lightUpload'] ?? lg['darkUpload'])) as String?;
    final radius = _d(lg['radius'], 8);
    final img = id != null
        ? uploadImage(id, widget.uploads, width: w, height: h)
        : Container(
            width: h,
            height: h,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: widget.primary, borderRadius: BorderRadius.circular(radius)),
            child: Text(widget.appName.isEmpty ? 'A' : widget.appName.substring(0, 1).toUpperCase(),
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: h * 0.45)),
          );
    final action = _s(lg['action'], 'home');
    Widget logo = Container(
      margin: EdgeInsets.all(_d(lg['margin'], 0)),
      padding: EdgeInsets.all(_d(lg['padding'], 0)),
      decoration: BoxDecoration(color: hexColor(lg['bg'], Colors.transparent), borderRadius: BorderRadius.circular(radius)),
      child: img,
    );
    logo = Semantics(
      button: action != 'none',
      label: '${widget.appName} home',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: action == 'none'
            ? null
            : () => _run({
                  'type': 'tab',
                  'screen': action == 'home' ? (widget.screens.isNotEmpty ? widget.screens.first['id'] : null) : lg['screen'],
                }),
        child: logo,
      ),
    );
    final tip = _s(lg['tooltip']);
    return tip.isEmpty ? logo : Tooltip(message: tip, child: logo);
  }

  Widget _toggleButton() {
    final ic = hexColor(it['iconColor'], Colors.black54);
    final pointLeft = collapsed ? c.position == 'right' : c.position == 'left';
    return IconButton(
      tooltip: collapsed ? 'Expand sidebar' : 'Collapse sidebar',
      icon: Icon(pointLeft ? Icons.chevron_left : Icons.chevron_right, color: ic),
      onPressed: () => widget.onToggleCollapse(!collapsed),
    );
  }

  bool get _canToggle {
    final col = c.get('collapse');
    return _b(col['enabled']) && _b(col['toggle']) && !drawer;
  }

  Widget? _block(Map<String, dynamic> b) {
    if (!_showOn(b)) return null;
    final textColor = hexColor(it['textColor'], Colors.black87);
    final iconColor = hexColor(it['iconColor'], Colors.black54);
    switch (b['type']) {
      case 'header':
        final h = c.get('header');
        final align = _s(h['align'], 'left');
        final title = _s(h['title']).isEmpty ? widget.appName : _s(h['title']);
        final subtitle = _s(h['subtitle']);
        final text = Column(
          crossAxisAlignment: align == 'center' ? CrossAxisAlignment.center : (align == 'right' ? CrossAxisAlignment.end : CrossAxisAlignment.start),
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: textColor, fontFamily: family)),
            if (subtitle.isNotEmpty) Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: iconColor, fontFamily: family)),
          ],
        );
        final kids = collapsed
            ? <Widget>[_logo(), if (_canToggle && c.get('collapse')['togglePosition'] == 'header') _toggleButton()]
            : <Widget>[
                _logo(),
                align == 'left' ? Expanded(child: text) : Flexible(child: text),
                if (_canToggle && c.get('collapse')['togglePosition'] == 'header') _toggleButton(),
                if (drawer && _b(c.get('responsive')['closeButton']))
                  IconButton(tooltip: 'Close menu', icon: Icon(Icons.close, color: iconColor), onPressed: widget.onClose),
              ];
        return Container(
          constraints: BoxConstraints(minHeight: _d(h['height'], 64)),
          margin: EdgeInsets.all(_d(h['margin'], 0)),
          padding: EdgeInsets.all(collapsed ? 6 : _d(h['padding'], 12)),
          decoration: BoxDecoration(
            color: hexColor(h['bg'], Colors.transparent),
            border: _b(h['borderBottom']) ? Border(bottom: BorderSide(color: hexColor(h['borderColor'], Colors.black12))) : null,
            boxShadow: _b(h['shadow']) ? [const BoxShadow(color: Color(0x140F172A), blurRadius: 10, offset: Offset(0, 4))] : null,
          ),
          child: collapsed
              ? Column(mainAxisSize: MainAxisSize.min, spacing: 4, children: kids)
              : Row(
                  spacing: 10,
                  mainAxisAlignment: align == 'center' ? MainAxisAlignment.center : (align == 'right' ? MainAxisAlignment.end : MainAxisAlignment.start),
                  children: kids,
                ),
        );

      case 'profile':
        final p = c.get('profile');
        if (collapsed && _b(c.get('collapse')['hideProfile'])) return null;
        final size = _d(p['size'], 40);
        final shape = _s(p['shape'], 'circle');
        final radius = shape == 'circle' ? size / 2 : (shape == 'rounded' ? size / 4 : 4.0);
        final img = p['imageUpload'];
        final avatar = ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: img is String
              ? uploadImage(img, widget.uploads, width: size, height: size, fit: BoxFit.cover)
              : Container(
                  width: size,
                  height: size,
                  color: _dark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                  child: Icon(Icons.person_outline, size: size * 0.55, color: _dark ? const Color(0xFFCBD5E1) : const Color(0xFF475569)),
                ),
        );
        final dot = math.max(9.0, size / 4);
        final status = _s(p['status'], 'online');
        final showDetails = !collapsed && _b(p['showDetails']);
        final details = showDetails && (!_b(p['collapsible']) || profileOpen);
        final lines = <String>[
          _s(p['username']),
          _s(p['email']),
          [_s(p['designation']), _s(p['role'])].where((x) => x.isNotEmpty).join(' · '),
        ].where((x) => x.isNotEmpty).toList();
        final menu = _l(p['menu']);
        final edit = p['editScreen'], logout = p['logoutScreen'];
        final hasMenu = menu.isNotEmpty || edit is String || logout is String;
        Widget menuTile(String text, Color color, Map<String, dynamic> action) => InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => _run(action),
              child: Container(
                constraints: const BoxConstraints(minHeight: 40),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(text, style: TextStyle(fontSize: 13, color: color, fontFamily: family)),
              ),
            );
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: EdgeInsets.all(collapsed ? 4 : 8),
          decoration: BoxDecoration(
            color: hexColor(p['bg'], Colors.transparent),
            borderRadius: BorderRadius.circular(_d(p['radius'], 12)),
            border: _d(p['borderWidth'], 0) > 0 ? Border.all(color: hexColor(p['borderColor'], Colors.black12), width: _d(p['borderWidth'], 0)) : null,
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Semantics(
              button: true,
              expanded: hasMenu || _b(p['collapsible']) ? profileOpen : null,
              label: 'Profile: ${_s(p['name'])}',
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() => profileOpen = !profileOpen),
                child: Row(
                  mainAxisAlignment: collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
                  spacing: 10,
                  children: [
                    Stack(clipBehavior: Clip.none, children: [
                      avatar,
                      if (_b(p['showStatus']))
                        Positioned(
                          right: -1,
                          bottom: -1,
                          child: Container(
                            width: dot,
                            height: dot,
                            decoration: BoxDecoration(
                              color: _status[status] ?? Colors.green,
                              shape: BoxShape.circle,
                              border: Border.all(color: _dark ? const Color(0xFF0F172A) : Colors.white, width: 2),
                            ),
                          ),
                        ),
                    ]),
                    if (showDetails)
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                          Text(_s(p['name']), maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textColor, fontFamily: family)),
                          if (details)
                            for (final l in lines)
                              Text(l, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: iconColor, fontFamily: family)),
                        ]),
                      ),
                  ],
                ),
              ),
            ),
            if (!collapsed && profileOpen && hasMenu) ...[
              const SizedBox(height: 6),
              for (final m in menu) menuTile(_s(m['label']), textColor, {'type': 'screen', 'screen': m['screen']}),
              if (edit is String) menuTile('Edit profile', textColor, {'type': 'screen', 'screen': edit}),
              if (logout is String) menuTile('Logout', const Color(0xFFDC2626), {'type': 'tab', 'screen': logout}),
            ],
          ]),
        );

      case 'search':
        final s = c.get('search');
        if (collapsed) {
          return Tooltip(
            message: _s(s['placeholder'], 'Search'),
            child: IconButton(icon: Icon(Icons.search, color: iconColor), onPressed: () => widget.onToggleCollapse(false)),
          );
        }
        final bw = _d(s['borderWidth'], 0);
        return Container(
          height: _d(s['height'], 38),
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: hexColor(s['bg'], Colors.transparent),
            borderRadius: BorderRadius.circular(_d(s['radius'], 8)),
            border: bw > 0 ? Border.all(color: hexColor(s['borderColor'], Colors.black12), width: bw) : null,
          ),
          child: Row(spacing: 8, children: [
            if (_b(s['icon'])) Icon(Icons.search, size: 18, color: iconColor),
            Expanded(
              child: TextField(
                controller: search,
                textInputAction: TextInputAction.search,
                style: TextStyle(fontSize: 14, color: textColor, fontFamily: family),
                decoration: InputDecoration.collapsed(hintText: _s(s['placeholder'], 'Search'), hintStyle: TextStyle(color: iconColor)),
              ),
            ),
            if (_b(s['clear']) && query.isNotEmpty)
              GestureDetector(
                onTap: search.clear,
                child: Semantics(button: true, label: 'Clear search', child: Icon(Icons.close, size: 18, color: iconColor)),
              ),
          ]),
        );

      case 'group':
        final g = c.get('groups');
        final id = _s(b['id']);
        final searchOpen = <String>{};
        final items = _l(b['items']);
        final nodes = _filter(items, searchOpen);
        if (query.isNotEmpty && nodes.isEmpty) return null;
        final closed = _b(b['collapsible']) && widget.memory.closedGroups.contains(id) && query.isEmpty;
        final activePath = _activePath(items);
        final title = _s(b['title']);
        final transform = _s(g['titleTransform'], 'uppercase');
        final shown = switch (transform) {
          'uppercase' => title.toUpperCase(),
          'lowercase' => title.toLowerCase(),
          'capitalize' => title.replaceAllMapped(RegExp(r'\b\w'), (m) => m[0]!.toUpperCase()),
          _ => title,
        };
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            if (_b(b['showTitle']) && !collapsed)
              Semantics(
                header: true,
                button: _b(b['collapsible']),
                expanded: _b(b['collapsible']) ? !closed : null,
                child: InkWell(
                  onTap: _b(b['collapsible'])
                      ? () => setState(() {
                            final set = widget.memory.closedGroups;
                            set.contains(id) ? set.remove(id) : set.add(id);
                          })
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 8, 6, 4),
                    child: Row(children: [
                      Expanded(
                        child: Text(shown,
                            style: TextStyle(
                              color: hexColor(g['titleColor'], Colors.grey),
                              fontSize: _d(g['titleSize'], 11),
                              fontWeight: fontWeights[g['titleWeight']] ?? FontWeight.w700,
                              letterSpacing: _d(g['titleSpacing'], 1),
                              fontFamily: family,
                            )),
                      ),
                      if (_b(b['collapsible'])) Icon(closed ? Icons.add : Icons.remove, size: 14, color: hexColor(g['titleColor'], Colors.grey)),
                    ]),
                  ),
                ),
              ),
            if (collapsed && _b(b['showTitle'])) Divider(height: 12, color: hexColor(it['dividerColor'], Colors.black12)),
            if (!closed) _nodes(nodes, 0, searchOpen, activePath),
          ]),
        );

      case 'divider':
        return Padding(
          padding: EdgeInsets.symmetric(vertical: _d(b['margin'], 8)),
          child: Divider(height: 1, thickness: 1, color: hexColor(b['color'], Colors.black12)),
        );

      case 'spacer':
        return SizedBox(height: _d(b['height'], 16));

      case 'text':
        if (collapsed) return null;
        final align = {'center': TextAlign.center, 'right': TextAlign.right}[b['align']] ?? TextAlign.left;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(_s(b['text']), textAlign: align, style: TextStyle(fontSize: _d(b['size'], 12), color: hexColor(b['color'], Colors.grey), fontFamily: family)),
        );

      case 'footer':
        final toggle = _canToggle && c.get('collapse')['togglePosition'] == 'footer';
        if (collapsed) return toggle ? Center(child: _toggleButton()) : null;
        final align = _s(b['align'], 'left');
        final cross = align == 'center' ? CrossAxisAlignment.center : (align == 'right' ? CrossAxisAlignment.end : CrossAxisAlignment.start);
        final textAlign = {'center': TextAlign.center, 'right': TextAlign.right}[align] ?? TextAlign.left;
        final buttons = _l(b['buttons']);
        final social = _l(b['social']);
        final small = [_s(b['copyright']), _s(b['version'])].where((x) => x.isNotEmpty).join(' · ');
        return Container(
          padding: EdgeInsets.all(_d(b['padding'], 12)),
          decoration: BoxDecoration(
            color: hexColor(b['bg'], Colors.transparent),
            border: _b(b['borderTop']) ? Border(top: BorderSide(color: hexColor(it['dividerColor'], Colors.black12))) : null,
          ),
          child: Column(crossAxisAlignment: cross, mainAxisSize: MainAxisSize.min, spacing: 8, children: [
            if (buttons.isNotEmpty)
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final btn in buttons)
                  _SbTap(
                    states: st,
                    hover: 'none',
                    duration: c.duration,
                    curve: c.curve,
                    foreground: textColor,
                    iconColor: iconColor,
                    radius: _d(it['radius'], 8),
                    minHeight: 40,
                    label: _s(btn['label']),
                    padding: EdgeInsets.symmetric(horizontal: _d(it['padding'], 10)),
                    onTap: () => _run(_m(btn['action'])),
                    builder: (fg, ic) => Row(spacing: 8, children: [
                      if (navIcons[btn['icon']] != null) Icon(navIcons[btn['icon']], size: 18, color: ic),
                      Flexible(child: Text(_s(btn['label']), overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: fg, fontFamily: family))),
                    ]),
                  ),
              ]),
            if (b['logoUpload'] is String) uploadImage(b['logoUpload'] as String, widget.uploads, height: 24),
            if (_s(b['text']).isNotEmpty) Text(_s(b['text']), textAlign: textAlign, style: TextStyle(fontSize: 12, color: textColor, fontFamily: family)),
            if (social.isNotEmpty)
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final so in social)
                  Semantics(
                    link: true,
                    label: _s(so['platform']),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(99),
                      onTap: () => _run({'type': 'url', 'url': so['url']}),
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: hexColor(it['dividerColor'], Colors.black12)),
                        ),
                        child: Text(_socialText[so['platform']] ?? '•',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: textColor)),
                      ),
                    ),
                  ),
              ]),
            if (small.isNotEmpty) Text(small, textAlign: textAlign, style: TextStyle(fontSize: 11, color: iconColor, fontFamily: family)),
            if (toggle) _toggleButton(),
          ]),
        );
    }
    return null;
  }

  // ---------- container ----------

  Widget _scrollArea(List<Widget> kids, double padX) {
    final layout = c.get('layout');
    final align = switch (layout['contentAlign']) {
      'center' => MainAxisAlignment.center,
      'bottom' => MainAxisAlignment.end,
      _ => MainAxisAlignment.start,
    };
    final noResults = query.isNotEmpty &&
        !c.blocks.any((b) => b['type'] == 'group' && _filter(_l(b['items']), <String>{}).isNotEmpty);
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: align,
      children: [
        ...kids,
        if (noResults)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(_s(c.get('search')['noResults'], 'No results'),
                textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: hexColor(it['iconColor'], Colors.grey))),
          ),
      ],
    );
    if (widget.shrink) return Padding(padding: EdgeInsets.symmetric(horizontal: padX, vertical: 4), child: body);

    final controller = scrollCtrl;
    Widget scroll = LayoutBuilder(
      builder: (ctx, box) => SingleChildScrollView(
        controller: controller,
        padding: EdgeInsets.symmetric(horizontal: padX, vertical: 4),
        child: ConstrainedBox(constraints: BoxConstraints(minHeight: math.max(0, box.maxHeight - 8)), child: body),
      ),
    );
    switch (layout['scrollbar']) {
      case 'hidden':
        scroll = ScrollConfiguration(behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false), child: scroll);
        break;
      case 'custom':
        scroll = RawScrollbar(
          controller: controller,
          thumbColor: hexColor(layout['scrollbarColor'], Colors.grey),
          thickness: _d(layout['scrollbarWidth'], 6),
          radius: const Radius.circular(99),
          child: ScrollConfiguration(behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false), child: scroll),
        );
        break;
      default:
        scroll = Scrollbar(controller: controller, child: ScrollConfiguration(behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false), child: scroll));
    }
    return Expanded(child: scroll);
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final full = drawer && _b(c.get('responsive')['fullScreen']);
    final width = full
        ? screenW
        : collapsed
            ? _d(c.get('collapse')['collapsedWidth'], 72)
            : drawer
                ? math.min(c.widthFor(screenW), screenW * 0.86)
                : (liveWidth ?? c.widthFor(screenW));
    final padX = collapsed ? 6.0 : _d(c.get('layout')['padding'], 12);

    final top = <Widget>[], middle = <Widget>[], bottom = <Widget>[];
    for (final b in c.blocks) {
      final w = _block(b);
      if (w == null) continue;
      switch (b['pin']) {
        case 'top':
          top.add(w);
          break;
        case 'bottom':
          bottom.add(w);
          break;
        default:
          middle.add(w);
      }
    }

    Widget column = Column(
      mainAxisSize: widget.shrink ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (top.isNotEmpty) Padding(padding: EdgeInsets.symmetric(horizontal: padX), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: top)),
        _scrollArea(middle, padX),
        if (bottom.isNotEmpty) Padding(padding: EdgeInsets.symmetric(horizontal: padX), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: bottom)),
      ],
    );
    if (drawer) column = SafeArea(right: false, left: false, child: column);

    // Background, pattern, border, shadow.
    final bg = c.get('background');
    final opacity = _d(bg['opacity'], 100) / 100;
    final border = c.get('border');
    final shadow = c.get('shadow');
    final radius = drawer ? 0.0 : _d(border['radius'], 0);
    Decoration? decoration;
    switch (bg['type']) {
      case 'solid':
        decoration = BoxDecoration(color: hexColor(bg['color'], Colors.white).withValues(alpha: opacity));
        break;
      case 'gradient':
        final g = _m(bg['gradient']);
        decoration = BoxDecoration(
          gradient: LinearGradient(
            colors: [hexColor(g['from'], Colors.blueGrey).withValues(alpha: opacity), hexColor(g['to'], Colors.black).withValues(alpha: opacity)],
            transform: GradientRotation((_d(g['angle'], 180) - 90) * math.pi / 180),
          ),
        );
        break;
      case 'image':
        if (bg['imageUpload'] is String) {
          decoration = BoxDecoration(
            image: DecorationImage(image: uploadProvider(bg['imageUpload'] as String), fit: BoxFit.cover, opacity: opacity),
          );
        }
        break;
    }
    // A drawer always needs a surface to sit on.
    if (drawer && (bg['type'] == 'transparent' || decoration == null)) decoration = const BoxDecoration(color: Colors.white);

    Widget panel = column;
    if (bg['pattern'] != 'none' && bg['pattern'] != null) {
      panel = CustomPaint(painter: _PatternPainter(_s(bg['pattern']), hexColor(bg['patternColor'], Colors.black12)), child: panel);
    }
    final bw = _d(border['width'], 0);
    final inner = _b(shadow['enabled']) && shadow['position'] == 'inner';
    panel = CustomPaint(
      foregroundPainter: inner
          ? _InnerShadowPainter(hexColor(shadow['color'], Colors.black).withValues(alpha: 0.22), _d(shadow['blur'], 16), radius)
          : (bw > 0 && !drawer
              ? SideBorderPainter(
                  top: _b(border['top']),
                  right: _b(border['right']),
                  bottom: _b(border['bottom']),
                  left: _b(border['left']),
                  color: hexColor(border['color'], Colors.black12),
                  width: bw,
                  style: _s(border['style'], 'solid'),
                  radius: radius,
                )
              : null),
      child: decoration == null ? panel : DecoratedBox(decoration: decoration, child: panel),
    );
    final blur = _d(bg['blur'], 0);
    if (blur > 0) panel = BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: blur / 2, sigmaY: blur / 2), child: panel);
    panel = ClipRRect(borderRadius: BorderRadius.circular(radius), child: panel);

    final h = c.get('height');
    panel = AnimatedContainer(
      duration: c.duration,
      curve: c.curve,
      width: width,
      height: !drawer && !widget.shrink && h['mode'] == 'custom' ? _d(h['value'], 520) : null,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: _b(shadow['enabled']) && !inner
            ? [BoxShadow(color: hexColor(shadow['color'], Colors.black).withValues(alpha: 0.22), blurRadius: _d(shadow['blur'], 16), spreadRadius: _d(shadow['spread'], 0))]
            : (drawer ? const [BoxShadow(color: Color(0x400F172A), blurRadius: 30)] : null),
      ),
      // Content is laid out at the final width while the box animates, so nothing overflows mid-way.
      child: ClipRect(
        child: OverflowBox(
          alignment: c.position == 'right' ? Alignment.centerRight : Alignment.centerLeft,
          minWidth: width,
          maxWidth: width,
          fit: OverflowBoxFit.deferToChild,
          child: panel,
        ),
      ),
    );

    // App users can drag the edge to resize (tablet / desktop).
    if (_b(c.json['resizable']) && !drawer && !collapsed && device != 'mobile') {
      final right = c.position == 'right';
      panel = Stack(clipBehavior: Clip.none, children: [
        panel,
        Positioned(
          top: 0,
          bottom: 0,
          right: right ? null : -6,
          left: right ? -6 : null,
          width: 12,
          child: MouseRegion(
            cursor: SystemMouseCursors.resizeLeftRight,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragUpdate: (d) => setState(() {
                final cur = liveWidth ?? c.widthFor(screenW);
                liveWidth = (cur + (right ? -d.delta.dx : d.delta.dx)).clamp(_d(c.json['minWidth'], 160), _d(c.json['maxWidth'], 480)).toDouble();
              }),
            ),
          ),
        ),
      ]);
    }

    return Semantics(
      container: true,
      label: _s(c.json['name'], 'Sidebar'),
      child: Material(type: MaterialType.transparency, child: DefaultTextStyle.merge(style: TextStyle(fontFamily: family), child: panel)),
    );
  }
}

/// Tappable sidebar row with hover / focus / pressed / disabled states.
class _SbTap extends StatefulWidget {
  const _SbTap({
    required this.states,
    required this.hover,
    required this.duration,
    required this.curve,
    required this.foreground,
    required this.iconColor,
    required this.onTap,
    required this.builder,
    this.background = Colors.transparent,
    this.radius = 8,
    this.minHeight = 40,
    this.padding = EdgeInsets.zero,
    this.margin = EdgeInsets.zero,
    this.border,
    this.shadow,
    this.disabled = false,
    this.disabledOpacity = 0.4,
    this.selected = false,
    this.expanded,
    this.label,
    this.onHoverOpen,
  });

  final Map<String, dynamic> states;
  final String hover;
  final Duration duration;
  final Curve curve;
  final Color foreground, iconColor, background;
  final double radius, minHeight, disabledOpacity;
  final EdgeInsets padding, margin;
  final BoxBorder? border;
  final List<BoxShadow>? shadow;
  final bool disabled, selected;
  final bool? expanded;
  final String? label;
  final VoidCallback onTap;
  final VoidCallback? onHoverOpen;
  final Widget Function(Color fg, Color icon) builder;

  @override
  State<_SbTap> createState() => _SbTapState();
}

class _SbTapState extends State<_SbTap> {
  bool hovered = false, pressed = false, focused = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.states;
    final live = !widget.disabled;
    var bg = widget.background;
    var fg = widget.foreground;
    var ic = widget.iconColor;
    if (live && !widget.selected) {
      if (pressed) {
        bg = hexColor(s['pressedBg'], bg);
      } else if (hovered) {
        bg = hexColor(s['hoverBg'], bg);
      }
      if (hovered) {
        fg = hexColor(s['hoverText'], fg);
        ic = hexColor(s['hoverIcon'], ic);
      }
    } else if (live && pressed) {
      bg = Color.lerp(bg, hexColor(s['pressedBg'], bg), 0.5)!;
    }

    Widget box = AnimatedContainer(
      duration: widget.duration,
      curve: widget.curve,
      margin: widget.margin,
      constraints: BoxConstraints(minHeight: widget.minHeight),
      padding: widget.padding,
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(widget.radius),
        border: focused ? Border.all(color: hexColor(s['focusRing'], Colors.blue), width: 2) : widget.border,
        boxShadow: widget.shadow,
      ),
      child: widget.builder(fg, ic),
    );
    if (live && hovered) {
      box = switch (widget.hover) {
        'lift' => Transform.translate(offset: const Offset(0, -1), child: box),
        'grow' => Transform.scale(scale: 1.02, child: box),
        'nudge' => Transform.translate(offset: const Offset(3, 0), child: box),
        _ => box,
      };
    }
    if (widget.disabled) box = Opacity(opacity: widget.disabledOpacity, child: box);

    return Semantics(
      button: true,
      enabled: live,
      selected: widget.selected,
      expanded: widget.expanded,
      label: widget.label,
      excludeSemantics: widget.label != null && widget.label!.isNotEmpty,
      child: FocusableActionDetector(
        enabled: live,
        mouseCursor: live ? SystemMouseCursors.click : SystemMouseCursors.forbidden,
        onShowHoverHighlight: (v) {
          setState(() => hovered = v);
          if (v) widget.onHoverOpen?.call();
        },
        onShowFocusHighlight: (v) => setState(() => focused = v),
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) { widget.onTap(); return null; })},
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: live ? (_) => setState(() => pressed = true) : null,
          onTapUp: live ? (_) => setState(() => pressed = false) : null,
          onTapCancel: live ? () => setState(() => pressed = false) : null,
          onTap: live ? widget.onTap : null,
          child: box,
        ),
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  _PatternPainter(this.kind, this.color);
  final String kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color.withValues(alpha: color.a * 0.6)
      ..strokeWidth = 1;
    switch (kind) {
      case 'dots':
        for (double y = 7; y < size.height; y += 14) {
          for (double x = 7; x < size.width; x += 14) {
            canvas.drawCircle(Offset(x, y), 1.2, p);
          }
        }
        break;
      case 'grid':
        for (double x = 0; x < size.width; x += 18) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
        }
        for (double y = 0; y < size.height; y += 18) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
        }
        break;
      case 'lines':
        for (double d = -size.height; d < size.width; d += 10) {
          canvas.drawLine(Offset(d, size.height), Offset(d + size.height, 0), p);
        }
        break;
    }
  }

  @override
  bool shouldRepaint(_PatternPainter old) => old.kind != kind || old.color != color;
}

class _InnerShadowPainter extends CustomPainter {
  _InnerShadowPainter(this.color, this.blur, this.radius);
  final Color color;
  final double blur, radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    canvas.save();
    canvas.clipRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = blur
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur / 2);
    canvas.drawRRect(rrect.inflate(blur / 2), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_InnerShadowPainter old) => old.color != color || old.blur != blur || old.radius != radius;
}
