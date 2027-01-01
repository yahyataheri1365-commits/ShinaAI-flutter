// Modern UI & interaction components matching shared/components.js and web/src/UiLeaves.jsx.
part of 'leaves.dart';

Widget? _uiLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  final color = _c(p, 'color') ?? primary;
  switch (type) {
    case 'bottomnavitem':
      return _BottomNavItem(p: p, env: env, color: color);
    case 'navdrawer':
      return _NavDrawer(p: p, env: env, color: color);
    case 'headeractions':
      return _HeaderActions(p: p, env: env, color: color);
    case 'segmented':
      return _SegmentedControl(p: p, color: color);
    case 'togglegroup':
      return _ToggleButtonGroup(p: p, color: color);
    case 'tooltip':
      return _TooltipWidget(p: p, color: color);
    case 'popover':
      return _PopoverWidget(p: p, env: env, color: color);
    case 'alertdialog':
      return _AlertDialogWidget(p: p, env: env, color: color);
    case 'navsheet':
      return _BottomNavSheet(p: p, env: env, color: color);
    case 'floatinginput':
      return _FloatingLabelInput(p: p, color: color);
    case 'otpverify':
      return _OtpVerificationScreen(p: p, env: env, color: color);
    case 'searchbar':
      return _SearchBarWidget(p: p, env: env, color: color);
    case 'filterchips':
      return _FilterChipsWidget(p: p, color: color);
    case 'emptyillustration':
      return _EmptyStateIllustration(p: p, env: env, color: color);
    case 'skeleton':
      return _SkeletonLoader(p: p);
    case 'errorstate':
      return _ErrorStateWidget(p: p, env: env, color: color);
    case 'pullrefresh':
      return _PullToRefreshWidget(p: p, color: color);
    case 'infinitescroll':
      return _InfiniteScrollWidget(p: p, color: color);
    case 'swipeitem':
      return _SwipeableListItem(p: p, env: env, color: color);
    default:
      return null;
  }
}

/* 1. Bottom Navigation Item */
class _BottomNavItem extends StatefulWidget {
  const _BottomNavItem({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_BottomNavItem> createState() => _BottomNavItemState();
}

class _BottomNavItemState extends State<_BottomNavItem> {
  late bool active = _b(widget.p, 'active', true);

  @override
  void didUpdateWidget(covariant _BottomNavItem old) {
    super.didUpdateWidget(old);
    if (old.p['active'] != widget.p['active']) active = _b(widget.p, 'active', true);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final badge = _s(p, 'badge').trim();
    final ind = _s(p, 'indicator', 'pill');
    final fg = active ? widget.color : const Color(0xFF64748B);
    return Center(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          setState(() => active = !active);
          _fireAction(widget.env, p['action']);
        },
        child: Container(
          constraints: const BoxConstraints(minWidth: 76),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: active && ind == 'pill' ? widget.color.withValues(alpha: .1) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: ind == 'underline'
                ? Border(top: BorderSide(width: 2.5, color: active ? widget.color : Colors.transparent))
                : null,
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Stack(clipBehavior: Clip.none, children: [
              Icon(_iconOf(_s(p, 'icon', 'home')) ?? Icons.home_outlined, size: 22, color: fg),
              if (badge.isNotEmpty)
                Positioned(
                  top: badge == 'dot' ? -2 : -6,
                  right: badge == 'dot' ? -4 : -10,
                  child: badge == 'dot'
                      ? Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFFDC2626), shape: BoxShape.circle))
                      : Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(color: const Color(0xFFDC2626), borderRadius: BorderRadius.circular(99)),
                          child: Text(badge, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                        ),
                ),
            ]),
            if (_b(p, 'showLabel', true))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(_s(p, 'label', 'Home'), style: TextStyle(fontSize: 11.5, fontWeight: active ? FontWeight.w700 : FontWeight.w500, color: fg)),
              ),
            if (ind == 'dot' && active)
              Container(margin: const EdgeInsets.only(top: 3), width: 5, height: 5, decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle)),
          ]),
        ),
      ),
    );
  }
}

/* 2. Drawer / Navigation Menu */
class _NavDrawer extends StatefulWidget {
  const _NavDrawer({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_NavDrawer> createState() => _NavDrawerState();
}

class _NavDrawerState extends State<_NavDrawer> {
  late int activeIdx = _initial();
  bool drawerOpen = false;
  int _initial() {
    final i = _objs(widget.p, 'items').indexWhere((e) => e['active'] == true);
    return i < 0 ? 0 : i;
  }

  Widget _panel() {
    final p = widget.p;
    final dark = _b(p, 'dark', false);
    final surface = dark ? const Color(0xFF0F172A) : Colors.white;
    final fg = dark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final sub = dark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final border = dark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
    final items = _objs(p, 'items');
    final subtitle = _s(p, 'subtitle');
    final footer = _s(p, 'footerText');

    return Container(
      decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: border))),
          child: Row(children: [
            Container(
              width: 38, height: 38,
              decoration: BoxDecoration(color: widget.color, borderRadius: BorderRadius.circular(11)),
              child: Icon(_iconOf(_s(p, 'headerIcon', 'dashboard')) ?? Icons.dashboard_outlined, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_s(p, 'title', 'Workspace'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: fg)),
                if (subtitle.isNotEmpty) Text(subtitle, style: TextStyle(fontSize: 11.5, color: sub)),
              ]),
            ),
            if (_s(p, 'mode', 'inline') == 'drawer')
              IconButton(onPressed: () => setState(() => drawerOpen = false), icon: Icon(Icons.close, size: 18, color: sub)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Column(children: [
            for (var i = 0; i < items.length; i++) ...[
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  setState(() => activeIdx = i);
                  _fireAction(widget.env, items[i]['action']);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                  decoration: BoxDecoration(
                    color: activeIdx == i ? widget.color.withValues(alpha: .12) : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(children: [
                    if (_iconOf(items[i]['icon']) != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Icon(_iconOf(items[i]['icon']), size: 17, color: activeIdx == i ? (dark ? Colors.white : widget.color) : sub),
                      ),
                    Expanded(
                      child: Text(
                        _s(items[i], 'label'),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: activeIdx == i ? FontWeight.w600 : FontWeight.w500,
                          color: activeIdx == i ? (dark ? Colors.white : widget.color) : fg,
                        ),
                      ),
                    ),
                    if (_s(items[i], 'badge').isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: activeIdx == i ? widget.color : widget.color.withValues(alpha: .1),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(_s(items[i], 'badge'), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: activeIdx == i ? Colors.white : widget.color)),
                      ),
                  ]),
                ),
              ),
            ],
          ]),
        ),
        if (footer.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: border))),
            child: Text(footer, style: TextStyle(fontSize: 11.5, color: sub)),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_s(widget.p, 'mode', 'inline') == 'drawer') {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => setState(() => drawerOpen = !drawerOpen),
            icon: Icon(Icons.menu, color: widget.color),
            label: Text(_s(widget.p, 'button', 'Open menu')),
          ),
        ),
        if (drawerOpen) Padding(padding: const EdgeInsets.only(top: 8), child: _panel()),
      ]);
    }
    return _panel();
  }
}

/* 3. App Header Actions */
class _HeaderActions extends StatelessWidget {
  const _HeaderActions({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = _s(p, 'style', 'light');
    final dark = style == 'dark';
    final tinted = style == 'tinted';
    final bg = dark ? const Color(0xFF0F172A) : (tinted ? color : Colors.white);
    final fg = (dark || tinted) ? Colors.white : const Color(0xFF0F172A);
    final subColor = (dark || tinted) ? Colors.white70 : const Color(0xFF64748B);
    final btnBg = (dark || tinted) ? Colors.white.withValues(alpha: .14) : const Color(0xFFF1F5F9);
    final subtitle = _s(p, 'subtitle');
    final actions = _objs(p, 'actions');

    Widget iconBtn(IconData icon, VoidCallback onTap, [String badge = '']) {
      return Stack(clipBehavior: Clip.none, children: [
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            width: 34, height: 34,
            decoration: BoxDecoration(color: btnBg, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 17, color: fg),
          ),
        ),
        if (badge.isNotEmpty)
          Positioned(
            top: -4, right: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(color: const Color(0xFFDC2626), borderRadius: BorderRadius.circular(99)),
              child: Text(badge, style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w700)),
            ),
          ),
      ]);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: (dark || tinted) ? null : Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(children: [
        if (_b(p, 'showBack', true)) ...[
          iconBtn(Icons.arrow_back, () => _fireAction(env, p['backAction'])),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_s(p, 'title', 'Discover'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: fg)),
            if (subtitle.isNotEmpty) Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: subColor)),
          ]),
        ),
        if (_b(p, 'showSearch', true)) ...[
          const SizedBox(width: 6),
          iconBtn(Icons.search, () => _fireAction(env, p['searchAction'])),
        ],
        for (final a in actions) ...[
          const SizedBox(width: 6),
          iconBtn(_iconOf(a['icon']) ?? Icons.notifications_outlined, () => _fireAction(env, a['action']), _s(a, 'badge')),
        ],
        if (_b(p, 'showAvatar', true)) ...[
          const SizedBox(width: 8),
          CircleAvatar(
            radius: 16,
            backgroundColor: (dark || tinted) ? Colors.white : color,
            child: Text(_s(p, 'avatarInitials', 'AK'), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: (dark || tinted) ? color : Colors.white)),
          ),
        ],
      ]),
    );
  }
}

/* 4. Segmented Control */
class _SegmentedControl extends StatefulWidget {
  const _SegmentedControl({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_SegmentedControl> createState() => _SegmentedControlState();
}

class _SegmentedControlState extends State<_SegmentedControl> {
  late int sel = _d(widget.p, 'selected', 1).round();
  @override
  void didUpdateWidget(covariant _SegmentedControl old) {
    super.didUpdateWidget(old);
    if (old.p['selected'] != widget.p['selected']) sel = _d(widget.p, 'selected', 1).round();
  }

  @override
  Widget build(BuildContext context) {
    final opts = _strs(widget.p, 'options', const ['Daily', 'Weekly', 'Monthly']);
    final label = _s(widget.p, 'label');
    final sm = _s(widget.p, 'size', 'md') == 'sm';
    final safeSel = opts.isEmpty ? 0 : sel.clamp(0, opts.length - 1);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (label.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
      Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          for (var i = 0; i < opts.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => sel = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: EdgeInsets.symmetric(vertical: sm ? 6 : 9, horizontal: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == safeSel ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: i == safeSel ? const [BoxShadow(color: Color(0x180F172A), blurRadius: 4, offset: Offset(0, 1))] : null,
                  ),
                  child: Text(opts[i], style: TextStyle(fontSize: sm ? 12.5 : 13.5, fontWeight: i == safeSel ? FontWeight.w700 : FontWeight.w500, color: i == safeSel ? widget.color : const Color(0xFF64748B))),
                ),
              ),
            ),
        ]),
      ),
    ]);
  }
}

/* 5. Toggle Button Group */
class _ToggleButtonGroup extends StatefulWidget {
  const _ToggleButtonGroup({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_ToggleButtonGroup> createState() => _ToggleButtonGroupState();
}

class _ToggleButtonGroupState extends State<_ToggleButtonGroup> {
  late Set<int> selected = _init();
  Set<int> _init() {
    final items = _objs(widget.p, 'items');
    return {for (var i = 0; i < items.length; i++) if (items[i]['active'] == true) i};
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final items = _objs(p, 'items');
    final label = _s(p, 'label');
    final multi = _b(p, 'multiple', true);
    final variant = _s(p, 'variant', 'outline');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (label.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (var i = 0; i < items.length; i++) ...[
          Builder(builder: (_) {
            final on = selected.contains(i);
            final bg = on ? (variant == 'solid' ? widget.color : widget.color.withValues(alpha: .1)) : Colors.white;
            final fg = on ? (variant == 'solid' ? Colors.white : widget.color) : const Color(0xFF334155);
            final icon = _iconOf(items[i]['icon']);
            return InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() {
                if (selected.contains(i)) {
                  selected.remove(i);
                } else {
                  if (!multi) selected.clear();
                  selected.add(i);
                }
              }),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10), border: Border.all(width: 1.5, color: on ? widget.color : const Color(0xFFCBD5E1))),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (icon != null) Padding(padding: const EdgeInsets.only(right: 6), child: Icon(icon, size: 15, color: fg)),
                  Text(_s(items[i], 'label'), style: TextStyle(fontSize: 13, fontWeight: on ? FontWeight.w600 : FontWeight.w500, color: fg)),
                ]),
              ),
            );
          }),
        ],
      ]),
    ]);
  }
}

/* 6. Tooltip */
class _TooltipWidget extends StatefulWidget {
  const _TooltipWidget({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_TooltipWidget> createState() => _TooltipWidgetState();
}

class _TooltipWidgetState extends State<_TooltipWidget> {
  late bool open = _b(widget.p, 'defaultOpen', true);
  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final variant = _s(p, 'variant', 'dark');
    final bg = variant == 'light' ? Colors.white : (variant == 'accent' ? widget.color : const Color(0xFF0F172A));
    final fg = variant == 'light' ? const Color(0xFF0F172A) : Colors.white;
    final icon = _iconOf(p['icon']);
    return Align(
      alignment: _align(_s(p, 'align', 'center')),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (open)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            constraints: const BoxConstraints(maxWidth: 240),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
              border: variant == 'light' ? Border.all(color: const Color(0xFFE2E8F0)) : null,
              boxShadow: const [BoxShadow(color: Color(0x280F172A), blurRadius: 12, offset: Offset(0, 4))],
            ),
            child: Text(_s(p, 'message'), style: TextStyle(fontSize: 12.5, color: fg, height: 1.4)),
          ),
        ActionChip(
          avatar: icon != null ? Icon(icon, size: 16, color: widget.color) : null,
          label: Text(_s(p, 'triggerText', 'More info')),
          onPressed: () => setState(() => open = !open),
        ),
      ]),
    );
  }
}

/* 7. Popover */
class _PopoverWidget extends StatefulWidget {
  const _PopoverWidget({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_PopoverWidget> createState() => _PopoverWidgetState();
}

class _PopoverWidgetState extends State<_PopoverWidget> {
  late bool open = _b(widget.p, 'defaultOpen', false);
  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final items = _objs(p, 'items');
    final body = _s(p, 'body');
    final icon = _iconOf(p['icon']);
    return Align(
      alignment: _align(_s(p, 'align', 'start')),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        OutlinedButton.icon(
          onPressed: () => setState(() => open = !open),
          style: OutlinedButton.styleFrom(side: BorderSide(color: widget.color), backgroundColor: open ? widget.color : Colors.white, foregroundColor: open ? Colors.white : widget.color),
          icon: Icon(icon ?? Icons.settings_outlined, size: 16),
          label: Text(_s(p, 'button', 'Quick actions')),
        ),
        if (open)
          Container(
            width: 250,
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(12),
            decoration: _appCardDec(),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text(_s(p, 'title', 'Options'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700))),
                GestureDetector(onTap: () => setState(() => open = false), child: const Icon(Icons.close, size: 16, color: Color(0xFF94A3B8))),
              ]),
              if (body.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4, bottom: 8), child: Text(body, style: const TextStyle(fontSize: 12.5, color: Color(0xFF475569)))),
              for (final it in items)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    setState(() => open = false);
                    _fireAction(widget.env, it['action']);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                    child: Row(children: [
                      if (_iconOf(it['icon']) != null) Padding(padding: const EdgeInsets.only(right: 8), child: Icon(_iconOf(it['icon']), size: 15, color: widget.color)),
                      Text(_s(it, 'label'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                    ]),
                  ),
                ),
            ]),
          ),
      ]),
    );
  }
}

/* 8. Dialog / Alert Dialog */
class _AlertDialogWidget extends StatelessWidget {
  const _AlertDialogWidget({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final kind = _s(p, 'kind', 'destructive');
    final accent = kind == 'destructive' ? const Color(0xFFDC2626) : (kind == 'warning' ? const Color(0xFFD97706) : color);
    final variant = _s(p, 'variant', 'outlined');
    void openDialog() {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(_s(p, 'title', 'Confirm')),
          content: Text(_s(p, 'message')),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(_s(p, 'cancelText', 'Cancel'))),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: accent),
              onPressed: () {
                Navigator.of(ctx).pop();
                _fireAction(env, p['confirmAction']);
              },
              child: Text(_s(p, 'confirmText', 'Confirm')),
            ),
          ],
        ),
      );
    }

    if (variant == 'danger' || variant == 'filled') {
      return SizedBox(
        height: 46,
        child: FilledButton(
          style: FilledButton.styleFrom(backgroundColor: variant == 'danger' ? const Color(0xFFDC2626) : color),
          onPressed: openDialog,
          child: Text(_s(p, 'button', 'Confirm action')),
        ),
      );
    }
    return SizedBox(
      height: 46,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(foregroundColor: accent, side: BorderSide(color: accent)),
        onPressed: openDialog,
        child: Text(_s(p, 'button', 'Confirm action')),
      ),
    );
  }
}

/* 9. Bottom Navigation Sheet */
class _BottomNavSheet extends StatefulWidget {
  const _BottomNavSheet({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_BottomNavSheet> createState() => _BottomNavSheetState();
}

class _BottomNavSheetState extends State<_BottomNavSheet> {
  late bool expanded = _b(widget.p, 'expanded', true);

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final items = _objs(p, 'items');
    final badge = _s(p, 'badge');
    final cta = _s(p, 'ctaText');
    final subtitle = _s(p, 'subtitle');
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _appCardDec(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(
          onTap: () => setState(() => expanded = !expanded),
          child: Column(children: [
            Container(width: 38, height: 4, margin: const EdgeInsets.only(bottom: 10), decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(99))),
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_s(p, 'title', 'Quick Navigation'), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                  if (subtitle.isNotEmpty) Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ]),
              ),
              if (badge.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: widget.color.withValues(alpha: .1), borderRadius: BorderRadius.circular(99)),
                  child: Text(badge, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: widget.color)),
                ),
              const SizedBox(width: 4),
              Icon(expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: const Color(0xFF64748B)),
            ]),
          ]),
        ),
        if (expanded) ...[
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.6,
            children: [
              for (final it in items)
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _fireAction(widget.env, it['action']),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
                    child: Row(children: [
                      Container(
                        width: 28, height: 28,
                        decoration: BoxDecoration(color: widget.color.withValues(alpha: .1), borderRadius: BorderRadius.circular(8)),
                        child: Icon(_iconOf(it['icon']) ?? Icons.star_outline, size: 15, color: widget.color),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(_s(it, 'label'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                          if (_s(it, 'badge').isNotEmpty) Text(_s(it, 'badge'), style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: widget.color)),
                        ]),
                      ),
                    ]),
                  ),
                ),
            ],
          ),
          if (cta.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: widget.color),
                onPressed: () => _fireAction(widget.env, p['ctaAction']),
                child: Text(cta),
              ),
            ),
        ],
      ]),
    );
  }
}

/* 10. Floating Label Input */
class _FloatingLabelInput extends StatefulWidget {
  const _FloatingLabelInput({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_FloatingLabelInput> createState() => _FloatingLabelInputState();
}

class _FloatingLabelInputState extends State<_FloatingLabelInput> {
  final ctrl = TextEditingController();
  @override
  void initState() {
    super.initState();
    ctrl.text = '${AppData.instance.startValue(fieldName(widget.p)) ?? ''}';
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final filled = _s(p, 'variant', 'outlined') == 'filled';
    final kb = _s(p, 'keyboard', 'text');
    const types = {'number': TextInputType.number, 'email': TextInputType.emailAddress, 'phone': TextInputType.phone};
    final icon = _iconOf(p['icon']);
    final label = _s(p, 'label', 'Label');
    final helper = _s(p, 'helper');
    return TextField(
      controller: ctrl,
      keyboardType: types[kb] ?? TextInputType.text,
      obscureText: kb == 'password',
      onChanged: (v) {
        AppData.instance.put(fieldName(p), v, () => _b(p, 'required', false) && v.trim().isEmpty ? '$label is required' : null);
        setState(() {});
      },
      decoration: InputDecoration(
        labelText: _b(p, 'required', false) ? '$label *' : label,
        hintText: _s(p, 'placeholder'),
        helperText: helper.isEmpty ? null : helper,
        filled: filled,
        fillColor: filled ? const Color(0xFFF1F5F9) : null,
        prefixIcon: icon != null ? Icon(icon, color: widget.color) : null,
        suffixIcon: _b(p, 'clearable', true) && ctrl.text.isNotEmpty
            ? IconButton(onPressed: () { ctrl.clear(); setState(() {}); }, icon: const Icon(Icons.close, size: 18))
            : null,
        border: filled ? UnderlineInputBorder(borderRadius: BorderRadius.circular(10)) : OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: filled
            ? UnderlineInputBorder(borderSide: BorderSide(color: widget.color, width: 2))
            : OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: widget.color, width: 1.8)),
      ),
    );
  }
}

/* 11. OTP Verification Screen */
class _OtpVerificationScreen extends StatefulWidget {
  const _OtpVerificationScreen({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<_OtpVerificationScreen> {
  final ctrl = TextEditingController();
  bool verified = false;
  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final len = _d(p, 'length', 6).round().clamp(4, 8);
    final icon = _iconOf(p['icon']) ?? Icons.lock_outline;
    final changeText = _s(p, 'changeText');
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _appCardDec(),
      child: Column(children: [
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(color: widget.color.withValues(alpha: .1), borderRadius: BorderRadius.circular(16)),
          child: Icon(icon, size: 24, color: widget.color),
        ),
        const SizedBox(height: 10),
        Text(_s(p, 'title', 'Verify your number'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(_s(p, 'subtitle'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        const SizedBox(height: 14),
        TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          obscureText: _b(p, 'masked', false),
          maxLength: len,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: 6),
          decoration: InputDecoration(counterText: '', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), hintText: '•' * len),
        ),
        if (changeText.isNotEmpty)
          TextButton(onPressed: () => _fireAction(widget.env, p['changeAction']), child: Text(changeText)),
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: verified ? const Color(0xFF16A34A) : widget.color),
            onPressed: () {
              setState(() => verified = true);
              _fireAction(widget.env, p['verifyAction']);
            },
            child: Text(verified ? '✓ Verified' : _s(p, 'buttonText', 'Verify & Continue')),
          ),
        ),
      ]),
    );
  }
}

/* 12. Search Bar */
class _SearchBarWidget extends StatefulWidget {
  const _SearchBarWidget({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_SearchBarWidget> createState() => _SearchBarWidgetState();
}

class _SearchBarWidgetState extends State<_SearchBarWidget> {
  final ctrl = TextEditingController();
  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final tags = _strs(p, 'suggestions', const []);
    final variant = _s(p, 'variant', 'pill');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
        controller: ctrl,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: _s(p, 'placeholder', 'Search…'),
          filled: variant != 'underlined',
          fillColor: const Color(0xFFF1F5F9),
          prefixIcon: const Icon(Icons.search),
          suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
            if (_b(p, 'showClear', true) && ctrl.text.isNotEmpty) IconButton(onPressed: () { ctrl.clear(); setState(() {}); }, icon: const Icon(Icons.close, size: 18)),
            if (_b(p, 'showMic', false)) const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.mic_none, size: 19)),
            if (_b(p, 'showFilter', true))
              IconButton(onPressed: () => _fireAction(widget.env, p['filterAction']), icon: Icon(Icons.tune, color: widget.color, size: 19)),
          ]),
          border: variant == 'underlined' ? const UnderlineInputBorder() : OutlineInputBorder(borderRadius: BorderRadius.circular(variant == 'pill' ? 99 : 12), borderSide: BorderSide.none),
        ),
      ),
      if (tags.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(spacing: 6, runSpacing: 6, children: [
            for (final t in tags) ActionChip(label: Text(t, style: const TextStyle(fontSize: 12)), onPressed: () => setState(() => ctrl.text = t)),
          ]),
        ),
    ]);
  }
}

/* 13. Filter Chips */
class _FilterChipsWidget extends StatefulWidget {
  const _FilterChipsWidget({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_FilterChipsWidget> createState() => _FilterChipsWidgetState();
}

class _FilterChipsWidgetState extends State<_FilterChipsWidget> {
  late Set<int> active = _init();
  Set<int> _init() {
    final items = _objs(widget.p, 'items');
    return {for (var i = 0; i < items.length; i++) if (items[i]['active'] == true) i};
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final items = _objs(p, 'items');
    final label = _s(p, 'label');
    final multi = _b(p, 'multiSelect', true);
    final chips = <Widget>[
      if (_b(p, 'showAll', true))
        ChoiceChip(
          label: Text(_s(p, 'allLabel', 'All')),
          selected: active.isEmpty,
          onSelected: (_) => setState(() => active.clear()),
        ),
      for (var i = 0; i < items.length; i++)
        FilterChip(
          selected: active.contains(i),
          showCheckmark: _b(p, 'showCheck', true),
          selectedColor: widget.color.withValues(alpha: .14),
          label: Text(_s(items[i], 'count').isEmpty ? _s(items[i], 'label') : '${_s(items[i], 'label')} (${_s(items[i], 'count')})'),
          onSelected: (_) => setState(() {
            if (active.contains(i)) {
              active.remove(i);
            } else {
              if (!multi) active.clear();
              active.add(i);
            }
          }),
        ),
    ];

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (label.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
            if (active.isNotEmpty) Text('${active.length} active', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: widget.color)),
          ]),
        ),
      _b(p, 'scroll', true)
          ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [for (final c in chips) Padding(padding: const EdgeInsets.only(right: 8), child: c)]))
          : Wrap(spacing: 8, runSpacing: 8, children: chips),
    ]);
  }
}

/* 14. Empty State Illustration */
class _EmptyStateIllustration extends StatelessWidget {
  const _EmptyStateIllustration({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scene = _s(p, 'scene', 'search');
    final icons = {'cart': Icons.shopping_bag_outlined, 'inbox': Icons.inbox_outlined, 'offline': Icons.wifi_off, 'folder': Icons.folder_open_outlined, 'rocket': Icons.rocket_launch_outlined};
    final badge = _s(p, 'badge');
    final btn = _s(p, 'button');
    final sec = _s(p, 'secondaryButton');
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _appCardDec(),
      child: Column(children: [
        Container(
          width: 72, height: 72,
          decoration: BoxDecoration(color: color.withValues(alpha: .1), shape: BoxShape.circle),
          child: Icon(icons[scene] ?? Icons.search_off_rounded, size: 34, color: color),
        ),
        if (badge.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(color: color.withValues(alpha: .1), borderRadius: BorderRadius.circular(99)),
            child: Text(badge, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color)),
          ),
        const SizedBox(height: 8),
        Text(_s(p, 'title', 'Nothing found'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(_s(p, 'subtitle'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        if (btn.isNotEmpty || sec.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
              if (btn.isNotEmpty) FilledButton(style: FilledButton.styleFrom(backgroundColor: color), onPressed: () => _fireAction(env, p['action']), child: Text(btn)),
              if (sec.isNotEmpty) OutlinedButton(onPressed: () => _fireAction(env, p['secondaryAction']), child: Text(sec)),
            ]),
          ),
      ]),
    );
  }
}

/* 15. Skeleton Loader */
class _SkeletonLoader extends StatelessWidget {
  const _SkeletonLoader({required this.p});
  final Map<String, dynamic> p;
  @override
  Widget build(BuildContext context) {
    final rows = _d(p, 'rows', 3).round().clamp(1, 6);
    final tint = _c(p, 'color') ?? const Color(0xFFE2E8F0);
    final r = _d(p, 'radius', 12);
    final av = _b(p, 'showAvatar', true);
    Widget box(double? w, double h) => Container(width: w, height: h, decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(8)));
    return Column(children: [
      for (var i = 0; i < rows; i++)
        Container(
          margin: EdgeInsets.only(bottom: i < rows - 1 ? 10 : 0),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(r), border: Border.all(color: const Color(0xFFE2E8F0))),
          child: Row(children: [
            if (av) Padding(padding: const EdgeInsets.only(right: 12), child: box(40, 40)),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [box(150, 12), const SizedBox(height: 8), box(100, 10)])),
          ]),
        ),
    ]);
  }
}

/* 16. Error State */
class _ErrorStateWidget extends StatelessWidget {
  const _ErrorStateWidget({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final code = _s(p, 'code');
    final retry = _s(p, 'retryText', 'Retry');
    final sec = _s(p, 'secondaryText');
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _appCardDec(const Color(0xFFFFFBFB), color.withValues(alpha: .25)),
      child: Column(children: [
        CircleAvatar(radius: 24, backgroundColor: color.withValues(alpha: .1), child: Icon(Icons.error_outline, color: color, size: 26)),
        if (code.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: color.withValues(alpha: .1), borderRadius: BorderRadius.circular(6)),
            child: Text(code, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
          ),
        const SizedBox(height: 8),
        Text(_s(p, 'title', 'Connection lost'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(_s(p, 'message'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
          if (retry.isNotEmpty) FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: color), onPressed: () => _fireAction(env, p['retryAction']), icon: const Icon(Icons.refresh, size: 17), label: Text(retry)),
          if (sec.isNotEmpty) OutlinedButton(onPressed: () => _fireAction(env, p['secondaryAction']), child: Text(sec)),
        ]),
      ]),
    );
  }
}

/* 17. Pull to Refresh */
class _PullToRefreshWidget extends StatefulWidget {
  const _PullToRefreshWidget({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_PullToRefreshWidget> createState() => _PullToRefreshWidgetState();
}

class _PullToRefreshWidgetState extends State<_PullToRefreshWidget> {
  bool refreshing = false;
  int count = 0;

  Future<void> _refresh() async {
    setState(() => refreshing = true);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (mounted) setState(() { refreshing = false; count += 1; });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final items = _objs(p, 'items');
    return Container(
      decoration: _appCardDec(),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        InkWell(
          onTap: _refresh,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            color: const Color(0xFFF8FAFC),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (refreshing) SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: widget.color)) else Icon(Icons.refresh, size: 16, color: widget.color),
              const SizedBox(width: 8),
              Text(refreshing ? _s(p, 'refreshingText') : (count > 0 ? '${_s(p, 'updatedText')} (#$count)' : _s(p, 'idleText')), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: widget.color)),
            ]),
          ),
        ),
        for (final it in items)
          ListTile(
            dense: true,
            title: Text(_s(it, 'title'), style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: _s(it, 'subtitle').isEmpty ? null : Text(_s(it, 'subtitle')),
            trailing: _s(it, 'badge').isEmpty ? null : Text(_s(it, 'badge'), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: widget.color)),
          ),
      ]),
    );
  }
}

/* 18. Infinite Scroll */
class _InfiniteScrollWidget extends StatefulWidget {
  const _InfiniteScrollWidget({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_InfiniteScrollWidget> createState() => _InfiniteScrollWidgetState();
}

class _InfiniteScrollWidgetState extends State<_InfiniteScrollWidget> {
  late int shown = _d(widget.p, 'pageSize', 3).round().clamp(2, 10);
  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final pool = _objs(p, 'items');
    final pageSize = _d(p, 'pageSize', 3).round().clamp(2, 10);
    final visible = pool.take(shown).toList();
    final hasMore = shown < pool.length;
    return Container(
      decoration: _appCardDec(),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (_s(p, 'title').isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(_s(p, 'title'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              Text('${visible.length} of ${pool.length}', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
            ]),
          ),
        for (final it in visible) ...[
          const Divider(height: 1),
          ListTile(
            dense: true,
            title: Text(_s(it, 'title'), style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: _s(it, 'subtitle').isEmpty ? null : Text(_s(it, 'subtitle')),
            trailing: _s(it, 'badge').isEmpty ? null : Text(_s(it, 'badge'), style: TextStyle(fontWeight: FontWeight.w700, color: widget.color)),
          ),
        ],
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(10),
          child: Center(
            child: hasMore
                ? OutlinedButton(onPressed: () => setState(() => shown = (shown + pageSize).clamp(0, pool.length)), child: Text(_s(p, 'buttonText', 'Load more')))
                : Text('✓ ${_s(p, 'endText')}', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          ),
        ),
      ]),
    );
  }
}

/* 19. Swipeable List Item */
class _SwipeableListItem extends StatelessWidget {
  const _SwipeableListItem({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final leftColor = _c(p, 'leftColor') ?? const Color(0xFF2563EB);
    final rightColor = _c(p, 'rightColor') ?? const Color(0xFFDC2626);
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Dismissible(
        key: ValueKey('swipe_${_s(p, 'title')}'),
        confirmDismiss: (dir) async {
          _fireAction(env, dir == DismissDirection.startToEnd ? p['leftAction'] : p['rightAction']);
          return false;
        },
        background: Container(
          color: leftColor,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(_s(p, 'leftLabel', 'Archive'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        ),
        secondaryBackground: Container(
          color: rightColor,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(_s(p, 'rightLabel', 'Delete'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        ),
        child: Container(
          decoration: _appCardDec(),
          child: ListTile(
            leading: _iconOf(p['icon']) == null ? null : CircleAvatar(backgroundColor: color.withValues(alpha: .1), child: Icon(_iconOf(p['icon']), color: color, size: 18)),
            title: Text(_s(p, 'title'), style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: _s(p, 'subtitle').isEmpty ? null : Text(_s(p, 'subtitle'), maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: _s(p, 'meta').isEmpty ? null : Text(_s(p, 'meta'), style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
          ),
        ),
      ),
    );
  }
}
