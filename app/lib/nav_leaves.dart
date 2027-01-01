// Navigation & interaction components: breadcrumb, bottom sheet, context menu, command palette, stepper,
// floating action menu, navigation rail, pagination, menu bar, contextual toolbar.
// Props and defaults match shared/components.js; the web look is in web/src/Leaves.jsx.
part of 'leaves.dart';

/// Runs a list item's tap action (nothing when it has none).
void _runItem(LeafEnv env, dynamic a) {
  if (a is Map && a['type'] is String && a['type'] != 'none') env.onAction(a.cast<String, dynamic>());
}

IconData? _iconOf(dynamic name) => name is String && name.isNotEmpty ? navIcons[name] : null;

Widget? _navLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  switch (type) {
    case 'breadcrumb':
      return _breadcrumb(p, env, primary);
    case 'bottomsheet':
      return _SheetButton(p: p, env: env);
    case 'contextmenu':
      return _ContextMenu(p: p, env: env);
    case 'commandpalette':
      return _CommandPalette(p: p, env: env);
    case 'stepper':
      return _Stepper(p: p);
    case 'fabmenu':
      return _FabMenu(p: p, env: env);
    case 'navrail':
      return _NavRail(p: p, env: env);
    case 'pagination':
      return _Pagination(p: p);
    case 'menubar':
      return _menuBar(p, env);
    case 'toolbar':
      return _toolbar(p, env, primary);
  }
  return null;
}

Widget _breadcrumb(Map<String, dynamic> p, LeafEnv env, Color primary) {
  const seps = {'chevron': '›', 'slash': '/', 'dot': '•', 'arrow': '→'};
  final sep = seps[_s(p, 'separator', 'chevron')] ?? '›';
  final color = _c(p, 'color') ?? primary;
  final items = _objs(p, 'items');
  return Semantics(
    label: 'Breadcrumb',
    child: Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 4,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i == items.length - 1)
            Text(_s(items[i], 'label'), style: const TextStyle(fontWeight: FontWeight.w600))
          else
            InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => _runItem(env, items[i]['action']),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                child: Text(_s(items[i], 'label'), style: TextStyle(color: color)),
              ),
            ),
          if (i < items.length - 1) Text(sep, style: const TextStyle(color: Color(0xFF94A3B8))),
        ],
      ],
    ),
  );
}

/// Rows of a sheet or menu; tapping one closes it, then runs its action.
List<Widget> _menuTiles(BuildContext context, List<Map<String, dynamic>> items, LeafEnv env) {
  final primary = Theme.of(context).colorScheme.primary;
  return [
    for (final it in items)
      ListTile(
        leading: _iconOf(it['icon']) == null
            ? const SizedBox(width: 24)
            : Icon(_iconOf(it['icon']), color: it['danger'] == true ? const Color(0xFFDC2626) : primary),
        title: Text(_s(it, 'label'), style: it['danger'] == true ? const TextStyle(color: Color(0xFFDC2626)) : null),
        onTap: () {
          Navigator.of(context).pop();
          _runItem(env, it['action']);
        },
      ),
  ];
}

Future<void> _openSheet(BuildContext context, {required String title, String body = '', required List<Map<String, dynamic>> items, required LeafEnv env}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (title.isNotEmpty)
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text(title, style: Theme.of(ctx).textTheme.titleMedium)),
          if (body.isNotEmpty)
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text(body, style: const TextStyle(color: Color(0xFF475569)))),
          ..._menuTiles(ctx, items, env),
        ]),
      ),
    ),
  );
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({required this.p, required this.env});
  final Map<String, dynamic> p;
  final LeafEnv env;

  @override
  Widget build(BuildContext context) {
    void open() => _openSheet(context, title: _s(p, 'title'), body: _s(p, 'body'), items: _objs(p, 'items'), env: env);
    final label = Text(_s(p, 'button', 'More options'));
    final icon = _iconOf(p['icon']);
    return SizedBox(
      height: 50,
      child: icon == null ? FilledButton.tonal(onPressed: open, child: label) : FilledButton.tonalIcon(onPressed: open, icon: Icon(icon), label: label),
    );
  }
}

class _ContextMenu extends StatelessWidget {
  const _ContextMenu({required this.p, required this.env});
  final Map<String, dynamic> p;
  final LeafEnv env;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    void open() => _openSheet(context, title: _s(p, 'text'), items: _objs(p, 'items'), env: env);
    final icon = _iconOf(p['icon']);
    final sub = _s(p, 'subtitle');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onLongPress: open,
        leading: icon == null
            ? null
            : Container(
                width: 40, height: 40,
                decoration: BoxDecoration(color: primary.withValues(alpha: .1), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: primary),
              ),
        title: Text(_s(p, 'text'), maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: sub.isEmpty ? null : Text(sub),
        trailing: IconButton(icon: const Icon(Icons.more_vert), tooltip: 'Options', onPressed: open),
      ),
    );
  }
}

class _CommandPalette extends StatelessWidget {
  const _CommandPalette({required this.p, required this.env});
  final Map<String, dynamic> p;
  final LeafEnv env;

  Future<void> _open(BuildContext context) async {
    final items = _objs(p, 'items');
    final picked = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) {
        var q = '';
        return StatefulBuilder(builder: (ctx, setState) {
          final found = items.where((it) => '${_s(it, 'label')} ${_s(it, 'hint')}'.toLowerCase().contains(q.trim().toLowerCase())).toList();
          final primary = Theme.of(ctx).colorScheme.primary;
          return Dialog(
            alignment: Alignment.topCenter,
            insetPadding: const EdgeInsets.fromLTRB(16, 60, 16, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 460),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    autofocus: true,
                    textInputAction: TextInputAction.go,
                    decoration: InputDecoration(
                      hintText: _s(p, 'placeholder', 'Search…'),
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onChanged: (v) => setState(() => q = v),
                    onSubmitted: (_) { if (found.isNotEmpty) Navigator.of(ctx).pop(found.first); },
                  ),
                ),
                Flexible(
                  child: found.isEmpty
                      ? const Padding(padding: EdgeInsets.all(20), child: Text('Nothing found', style: TextStyle(color: Color(0xFF64748B))))
                      : ListView(shrinkWrap: true, children: [
                          for (final it in found)
                            ListTile(
                              leading: _iconOf(it['icon']) == null ? const SizedBox(width: 24) : Icon(_iconOf(it['icon']), color: primary),
                              title: Text(_s(it, 'label')),
                              subtitle: _s(it, 'hint').isEmpty ? null : Text(_s(it, 'hint')),
                              onTap: () => Navigator.of(ctx).pop(it),
                            ),
                        ]),
                ),
              ]),
            ),
          );
        });
      },
    );
    if (picked != null) _runItem(env, picked['action']);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _open(context),
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(_s(p, 'placeholder', 'Search…'), style: const TextStyle(color: Colors.black45)),
      ),
    );
  }
}

class _Stepper extends StatefulWidget {
  const _Stepper({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_Stepper> createState() => _StepperState();
}

class _StepperState extends State<_Stepper> {
  late int cur = _start();
  int _start() => _d(widget.p, 'current', 2).round().clamp(1, _steps.isEmpty ? 1 : _steps.length);
  List<String> get _steps => _strs(widget.p, 'steps', const []);

  @override
  void didUpdateWidget(covariant _Stepper old) {
    super.didUpdateWidget(old);
    if (old.p['current'] != widget.p['current'] || cur > _steps.length) cur = _start();
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps;
    final n = steps.isEmpty ? 1 : steps.length;
    final color = _c(widget.p, 'color') ?? Theme.of(context).colorScheme.primary;
    final style = _s(widget.p, 'style', 'numbers');
    Widget track;
    if (style == 'bar') {
      track = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(steps.isEmpty ? '' : steps[cur - 1], style: const TextStyle(fontWeight: FontWeight.w700))),
          Text('Step $cur of $n', style: const TextStyle(color: Color(0xFF64748B), fontSize: 13)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: cur / n, minHeight: 8, color: color, backgroundColor: const Color(0xFFE2E8F0)),
        ),
      ]);
    } else {
      final dot = style == 'dots';
      track = Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < steps.length; i++)
          Expanded(
            child: Column(children: [
              SizedBox(
                height: 28,
                child: Stack(alignment: Alignment.center, children: [
                  Row(children: [
                    Expanded(child: Container(height: 2, color: i == 0 ? Colors.transparent : (i + 1 <= cur ? color : const Color(0xFFE2E8F0)))),
                    Expanded(child: Container(height: 2, color: i == steps.length - 1 ? Colors.transparent : (i + 2 <= cur ? color : const Color(0xFFE2E8F0)))),
                  ]),
                  Container(
                    width: dot ? 14 : 28, height: dot ? 14 : 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i + 1 <= cur ? color : Colors.white,
                      border: Border.all(color: i + 1 <= cur ? color : const Color(0xFFCBD5E1), width: 2),
                    ),
                    child: dot
                        ? null
                        : Text(i + 1 < cur ? '✓' : '${i + 1}',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: i + 1 <= cur ? Colors.white : const Color(0xFF64748B))),
                  ),
                ]),
              ),
              const SizedBox(height: 6),
              Text(steps[i],
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, fontWeight: i + 1 == cur ? FontWeight.w600 : FontWeight.w400, color: i + 1 == cur ? null : const Color(0xFF64748B))),
            ]),
          ),
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      track,
      if (_b(widget.p, 'buttons', true)) ...[
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          OutlinedButton(onPressed: cur > 1 ? () => setState(() => cur--) : null, child: const Text('Back')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: color), onPressed: cur < n ? () => setState(() => cur++) : null, child: const Text('Next')),
        ]),
      ],
    ]);
  }
}

class _FabMenu extends StatefulWidget {
  const _FabMenu({required this.p, required this.env});
  final Map<String, dynamic> p;
  final LeafEnv env;
  @override
  State<_FabMenu> createState() => _FabMenuState();
}

class _FabMenuState extends State<_FabMenu> {
  bool open = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final color = _c(p, 'color') ?? Theme.of(context).colorScheme.primary;
    final al = _s(p, 'align', 'end');
    final cross = al == 'start' ? CrossAxisAlignment.start : al == 'center' ? CrossAxisAlignment.center : CrossAxisAlignment.end;
    final items = _objs(p, 'items');
    return Column(crossAxisAlignment: cross, mainAxisSize: MainAxisSize.min, children: [
      AnimatedSize(
        duration: const Duration(milliseconds: 180),
        child: !open
            ? const SizedBox.shrink()
            : Column(crossAxisAlignment: cross, children: [
                for (final it in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(mainAxisSize: MainAxisSize.min, textDirection: al == 'start' ? TextDirection.rtl : TextDirection.ltr, children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(8)),
                        child: Text(_s(it, 'label'), style: const TextStyle(color: Colors.white, fontSize: 13)),
                      ),
                      const SizedBox(width: 10),
                      FloatingActionButton.small(
                        heroTag: null,
                        backgroundColor: Colors.white,
                        foregroundColor: color,
                        tooltip: _s(it, 'label'),
                        onPressed: () {
                          setState(() => open = false);
                          _runItem(widget.env, it['action']);
                        },
                        child: Icon(_iconOf(it['icon']) ?? Icons.star_border),
                      ),
                    ]),
                  ),
              ]),
      ),
      FloatingActionButton(
        heroTag: null,
        backgroundColor: color,
        foregroundColor: Colors.white,
        tooltip: open ? 'Close menu' : 'Open menu',
        onPressed: () => setState(() => open = !open),
        child: AnimatedRotation(
          turns: open ? .125 : 0,
          duration: const Duration(milliseconds: 200),
          child: Icon(open ? Icons.add : (_iconOf(p['icon']) ?? Icons.menu)),
        ),
      ),
    ]);
  }
}

class _NavRail extends StatefulWidget {
  const _NavRail({required this.p, required this.env});
  final Map<String, dynamic> p;
  final LeafEnv env;
  @override
  State<_NavRail> createState() => _NavRailState();
}

class _NavRailState extends State<_NavRail> {
  late int sel = _start();
  int _start() => (_d(widget.p, 'selected', 1).round() - 1).clamp(0, 7);

  @override
  void didUpdateWidget(covariant _NavRail old) {
    super.didUpdateWidget(old);
    if (old.p['selected'] != widget.p['selected']) sel = _start();
  }

  @override
  Widget build(BuildContext context) {
    final items = _objs(widget.p, 'items');
    final color = _c(widget.p, 'color') ?? Theme.of(context).colorScheme.primary;
    final height = _d(widget.p, 'height', 320);
    if (items.length < 2) return SizedBox(height: height); // a rail needs two items
    const types = {'all': NavigationRailLabelType.all, 'selected': NavigationRailLabelType.selected, 'none': NavigationRailLabelType.none};
    return Align(
      alignment: Alignment.centerLeft,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: height,
          child: NavigationRail(
            selectedIndex: sel.clamp(0, items.length - 1),
            backgroundColor: const Color(0xFFF8FAFC),
            indicatorColor: color.withValues(alpha: .15),
            selectedIconTheme: IconThemeData(color: color),
            selectedLabelTextStyle: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12),
            labelType: types[_s(widget.p, 'labels', 'all')] ?? NavigationRailLabelType.all,
            onDestinationSelected: (i) {
              setState(() => sel = i);
              _runItem(widget.env, items[i]['action']);
            },
            destinations: [
              for (final it in items)
                NavigationRailDestination(icon: Icon(_iconOf(it['icon']) ?? Icons.star_border), label: Text(_s(it, 'label'))),
            ],
          ),
        ),
      ),
    );
  }
}

/// Page numbers to show: first, last and the ones around the current page; null is a gap.
List<int?> _pageList(int cur, int total) {
  final out = <int?>[];
  for (var i = 1; i <= total; i++) {
    if (i == 1 || i == total || (i - cur).abs() <= 1) {
      out.add(i);
    } else if (out.isNotEmpty && out.last != null) {
      out.add(null);
    }
  }
  return out;
}

class _Pagination extends StatefulWidget {
  const _Pagination({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_Pagination> createState() => _PaginationState();
}

class _PaginationState extends State<_Pagination> {
  late int cur = _start();
  int get total => _d(widget.p, 'pages', 10).round().clamp(1, 999);
  int _start() => _d(widget.p, 'current', 1).round().clamp(1, total);

  @override
  void didUpdateWidget(covariant _Pagination old) {
    super.didUpdateWidget(old);
    if (old.p['current'] != widget.p['current'] || cur > total) cur = _start();
  }

  void go(int n) => setState(() => cur = n.clamp(1, total));

  @override
  Widget build(BuildContext context) {
    final color = _c(widget.p, 'color') ?? Theme.of(context).colorScheme.primary;
    final style = _s(widget.p, 'style', 'numbers');
    Widget page(String label, int n, {bool on = false, bool enabled = true, String? tip}) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Tooltip(
            message: tip ?? 'Page $n',
            child: SizedBox(
              height: 36,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(36, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  backgroundColor: on ? color : null,
                  foregroundColor: on ? Colors.white : const Color(0xFF0F172A),
                  side: BorderSide(color: on ? color : const Color(0xFFE2E8F0)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: enabled ? () => go(n) : null,
                child: Text(label),
              ),
            ),
          ),
        );
    Widget row;
    if (style == 'dots') {
      row = Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 1; i <= total.clamp(1, 12); i++)
          GestureDetector(
            onTap: () => go(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 12),
              width: i == cur ? 20 : 8, height: 8,
              decoration: BoxDecoration(color: i == cur ? color : const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(8)),
            ),
          ),
      ]);
    } else {
      row = Row(mainAxisSize: MainAxisSize.min, children: [
        page('‹', cur - 1, enabled: cur > 1, tip: 'Previous page'),
        if (style == 'simple')
          Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('Page $cur of $total', style: const TextStyle(color: Color(0xFF475569))))
        else
          for (final n in _pageList(cur, total))
            n == null ? const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: Text('…')) : page('$n', n, on: n == cur),
        page('›', cur + 1, enabled: cur < total, tip: 'Next page'),
      ]);
    }
    return Align(alignment: _align(_s(widget.p, 'align', 'center')), child: FittedBox(fit: BoxFit.scaleDown, child: row));
  }
}

Widget _menuBar(Map<String, dynamic> p, LeafEnv env) {
  final menus = _objs(p, 'menus');
  final bg = _c(p, 'background') ?? const Color(0xFFF8FAFC);
  return SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: MenuBar(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(bg),
        elevation: const WidgetStatePropertyAll(0),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        )),
      ),
      children: [
        for (final m in menus)
          SubmenuButton(
            menuChildren: [
              for (final it in _objs(m, 'items'))
                MenuItemButton(onPressed: () => _runItem(env, it['action']), child: Text(_s(it, 'label'))),
            ],
            child: Text(_s(m, 'label')),
          ),
      ],
    ),
  );
}

Widget _toolbar(Map<String, dynamic> p, LeafEnv env, Color primary) {
  final color = _c(p, 'color') ?? primary;
  final floating = _s(p, 'style', 'floating') == 'floating';
  final labels = _b(p, 'showLabels', false);
  final bar = Container(
    padding: EdgeInsets.symmetric(horizontal: floating ? 10 : 6, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(floating ? 999 : 12),
      border: floating ? null : Border.all(color: const Color(0xFFE2E8F0)),
      boxShadow: floating ? const [BoxShadow(color: Color(0x240F172A), blurRadius: 18, offset: Offset(0, 6))] : null,
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      for (final it in _objs(p, 'items'))
        labels
            ? InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => _runItem(env, it['action']),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(_iconOf(it['icon']) ?? Icons.star_border, color: color),
                    Text(_s(it, 'label'), style: const TextStyle(fontSize: 11, color: Color(0xFF475569))),
                  ]),
                ),
              )
            : IconButton(
                tooltip: _s(it, 'label'),
                color: color,
                icon: Icon(_iconOf(it['icon']) ?? Icons.star_border),
                onPressed: () => _runItem(env, it['action']),
              ),
    ]),
  );
  return Align(alignment: _align(_s(p, 'align', 'center')), child: FittedBox(fit: BoxFit.scaleDown, child: bar));
}
