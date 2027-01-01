import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import 'box.dart';
import 'leaves.dart';

/// Title of the screen's app bar component, or null when it has none.
String? appBarTitle(Map<String, dynamic> screen) {
  final comps = ((screen['components'] as List?) ?? []).cast<Map<String, dynamic>>();
  for (final c in comps) {
    if (c['type'] == 'appbar') return _s(c['props'], 'text', '');
  }
  return null;
}

/// The props of the screen's app bar component, or an empty map.
Map<String, dynamic> appBarProps(Map<String, dynamic> screen) {
  for (final c in ((screen['components'] as List?) ?? []).whereType<Map>()) {
    if (c['type'] == 'appbar') return ((c['props'] as Map?) ?? {}).cast<String, dynamic>();
  }
  return {};
}

/// The Premium look of the app bar (web: Leaves.jsx): a colour blend with round corners, and
/// optionally a small line under the title, a cart button and a search box.
PreferredSizeWidget premiumAppBar({
  required Map<String, dynamic> props,
  required String title,
  required Color color,
  VoidCallback? onBack,
  VoidCallback? onMenu,
  VoidCallback? onCart,
  VoidCallback? onSearch,
}) {
  final subtitle = _s(props, 'subtitle', '');
  Widget round(IconData icon, String tip, VoidCallback tap) => Material(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(14),
        child: IconButton(tooltip: tip, icon: Icon(icon, color: Colors.white, size: 20), onPressed: tap),
      );
  return PreferredSize(
    preferredSize: Size.fromHeight(onSearch == null ? 76 : 136),
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, Color.lerp(color, const Color(0xFF0B1020), 0.45)!]),
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
          boxShadow: const [BoxShadow(color: Color(0x2E0F172A), blurRadius: 24, offset: Offset(0, 10))],
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                if (onBack != null) ...[round(Icons.arrow_back, 'Back', onBack), const SizedBox(width: 10)]
                else if (onMenu != null) ...[round(Icons.menu, 'Open menu', onMenu), const SizedBox(width: 10)],
                Expanded(
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                    if (subtitle.isNotEmpty)
                      Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xD9FFFFFF), fontSize: 12)),
                  ]),
                ),
                if (onCart != null) round(Icons.shopping_cart_outlined, 'Cart', onCart),
              ]),
              if (onSearch != null) ...[
                const SizedBox(height: 14),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: onSearch,
                    child: const SizedBox(
                      height: 44,
                      child: Row(children: [
                        SizedBox(width: 14),
                        Icon(Icons.search, size: 18, color: Color(0xFF64748B)),
                        SizedBox(width: 8),
                        Text('Search products', style: TextStyle(color: Color(0xFF64748B), fontSize: 14)),
                      ]),
                    ),
                  ),
                ),
              ],
            ]),
          ),
        ),
      ),
    ),
  );
}

/// A ☰ drawn on a canvas (and given no action of its own) opens the sidebar, so no second button is
/// added. Returns the screen with that icon wired up, or null when its canvas has none (web: PhonePreview).
Map<String, dynamic>? withCanvasMenu(Map<String, dynamic> screen) {
  var found = false;
  bool noAction(Map c) {
    final a = (c['props'] as Map?)?['action'];
    return a is! Map || a['type'] == null || a['type'] == 'none';
  }

  Map<String, dynamic> wire(Map<String, dynamic> c) {
    final props = (c['props'] as Map?)?.cast<String, dynamic>() ?? {};
    if (found || !isBoxComponent(c) || props['hidden'] == true) return c;
    final kids = ((c['children'] as List?) ?? []).cast<Map<String, dynamic>>();
    final icon = kids.isEmpty ? null : kids.first;
    if (_s(props, 'containerType', '').startsWith('cv-icon') && noAction(c) && icon != null && icon['type'] == 'icon' && (icon['props'] as Map?)?['icon'] == 'menu' && noAction(icon)) {
      found = true;
      return {...c, 'props': {...props, 'action': {'type': 'menu'}}};
    }
    final next = [for (final k in kids) wire(k)];
    for (var i = 0; i < kids.length; i++) {
      if (!identical(next[i], kids[i])) return {...c, 'children': next};
    }
    return c;
  }

  final comps = ((screen['components'] as List?) ?? []).cast<Map<String, dynamic>>();
  final next = [for (final c in comps) isCanvasBox(c) ? wire(c) : c];
  return found ? {...screen, 'components': next} : null;
}

String _s(dynamic props, String key, String fallback) {
  if (props is Map && props[key] != null) return props[key].toString();
  return fallback;
}

/// Renders a screen's components (except the app bar, which the shell shows). Boxes nest.
class ScreenBody extends StatelessWidget {
  const ScreenBody({
    super.key,
    required this.screen,
    required this.onNavigate,
    this.onAction,
    this.uploads = const {},
    this.bottomInset = 0,
    this.topInset = 0,
    this.header,
    this.side,
    this.sideRight = false,
  });
  final Map<String, dynamic> screen;
  final void Function(String screenId) onNavigate;
  final Future<void> Function(Map<String, dynamic> action)? onAction; // box actions: tab, screen, popup, sheet, url, back
  final Map<String, dynamic> uploads;
  final double bottomInset;
  final double topInset; // room for a floating top bar
  final Widget? header; // a "static" top bar that scrolls away with the content
  final Widget? side; // a "static" sidebar that scrolls with the content
  final bool sideRight;

  Future<void> _boxAction(Map<String, dynamic> a) async {
    final run = onAction;
    if (run != null) return run(a);
    final id = a['screen'];
    if ((a['type'] == 'tab' || a['type'] == 'screen') && id is String) onNavigate(id);
  }

  @override
  Widget build(BuildContext context) {
    final env = BoxEnv.of(context, uploads: uploads, onAction: _boxAction, leaf: buildComponent);
    final all = ((screen['components'] as List?) ?? [])
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .where((c) => c['type'] != 'appbar' && boxShownOn(c, env.device))
        .toList();
    String posOf(Map<String, dynamic> c) =>
        isBoxComponent(c) ? (((c['props'] as Map?)?['position'] as Map?)?['type'] as String? ?? 'static') : 'static';
    // "Fixed on screen" boxes float over the scrolling content.
    final fixed = all.where((c) => posOf(c) == 'fixed').toList();
    final comps = all.where((c) => posOf(c) != 'fixed').toList();
    Widget item(Map<String, dynamic> c) {
      if (!isBoxComponent(c)) return buildComponent(context, c);
      final box = BoxWidget(key: ValueKey(c['id']), c: c, env: env, topLevel: true);
      return isCanvasBox(c) ? fitCanvas(c, box) : box;
    }
    // Boxes span the full width (their own margin / padding place them); other components get the usual 16 px sides.
    EdgeInsets padFor(int index, Map<String, dynamic> c) =>
        EdgeInsets.fromLTRB(isBoxComponent(c) ? 0 : 16, isCanvasBox(c) ? 0 : (index == 0 ? 16 : 12), isBoxComponent(c) ? 0 : 16, 0);

    final head = header;
    final sidebar = side;
    Widget body;
    if (sidebar != null) {
      final column = Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [for (final c in comps) item(c)],
        ),
      );
      body = ListView(
        padding: EdgeInsets.only(top: topInset, bottom: 16 + bottomInset),
        children: [
          if (head != null) head,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            textDirection: sideRight ? TextDirection.rtl : TextDirection.ltr,
            children: [sidebar, Expanded(child: Directionality(textDirection: TextDirection.ltr, child: column))],
          ),
        ],
      );
    } else if (comps.any((c) => posOf(c) == 'sticky')) {
      // Sticky boxes stay pinned at the top once scrolled to.
      body = CustomScrollView(slivers: [
        SliverToBoxAdapter(child: SizedBox(height: topInset)),
        if (head != null) SliverToBoxAdapter(child: head),
        for (var i = 0; i < comps.length; i++)
          posOf(comps[i]) == 'sticky'
              ? PinnedHeaderSliver(child: Padding(padding: padFor(i, comps[i]), child: item(comps[i])))
              : SliverToBoxAdapter(child: Padding(padding: padFor(i, comps[i]), child: item(comps[i]))),
        SliverToBoxAdapter(child: SizedBox(height: 16 + bottomInset)),
      ]);
    } else {
      final offset = head == null ? 0 : 1;
      body = ListView.builder(
        padding: EdgeInsets.only(top: topInset, bottom: 16 + bottomInset),
        itemCount: comps.length + offset,
        itemBuilder: (context, i) {
          if (head != null && i == 0) return head;
          final index = i - offset;
          return Padding(padding: padFor(index, comps[index]), child: item(comps[index]));
        },
      );
    }
    if (fixed.isEmpty) return body;
    return Stack(children: [
      Positioned.fill(child: body),
      for (final c in fixed) _fixed(c, item(c)),
    ]);
  }

  Widget _fixed(Map<String, dynamic> c, Widget w) {
    final p = (c['props'] as Map?) ?? const {};
    final pos = (p['position'] as Map?) ?? const {};
    if (pos['center'] == true) return Positioned.fill(child: Align(child: w));
    double? n(String k) => (pos[k] as num?)?.toDouble();
    var left = n('left'), right = n('right'), top = n('top');
    final bottom = n('bottom');
    final fill = ((p['size'] as Map?)?['width'] as Map?)?['mode'] == 'fill';
    if (fill && left == null && right == null) { left = 0; right = 0; }
    if (left == null && right == null) left = 0;
    if (top == null && bottom == null) top = 0;
    return Positioned(left: left, right: right, top: top, bottom: bottom, child: w);
  }

  Widget buildComponent(BuildContext context, Map<String, dynamic> c) {
    final leafEnv = LeafEnv(onAction: _boxAction, onNavigate: onNavigate, uploads: uploads);
    // A component with its own "style" is drawn inside an invisible box that holds the style (same as the editor).
    // The component is built inside that box, so it picks up the box's text settings (font, size, colour).
    if (c['style'] is! Map) return buildLeaf(context, c, leafEnv);
    final env = BoxEnv.of(context, uploads: uploads, onAction: _boxAction, leaf: (ctx, k) => buildLeaf(ctx, k, leafEnv));
    return BoxWidget(key: ValueKey('${c['id']}~style'), c: styledBoxOf(c), env: env);
  }
}
