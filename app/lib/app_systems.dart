// Runtime Flutter widgets & helpers for all 12 Global App Systems:
// Splash, Onboarding, FAB, Cart Bar, Mini Music Bar, Login Wall,
// Dark Mode & Theme, Footer, Announcement Bar, Global Search, Popups, App Memory.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'app_state.dart';
import 'navbar.dart' show hexColor, navIcons;

Map<String, dynamic> sysMap(Map<String, dynamic> app, String key) {
  final v = app[key];
  return v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};
}

String _str(Map m, String k, String fallback) {
  final v = m[k];
  return v == null ? fallback : v.toString();
}

bool _bool(Map m, String k, bool fallback) {
  final v = m[k];
  return v is bool ? v : fallback;
}

class AnnouncementStrip extends StatefulWidget {
  const AnnouncementStrip({super.key, required this.cfg, required this.onNavigate});
  final Map<String, dynamic> cfg;
  final void Function(String screenId) onNavigate;

  @override
  State<AnnouncementStrip> createState() => _AnnouncementStripState();
}

class _AnnouncementStripState extends State<AnnouncementStrip> {
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.cfg;
    if (!_bool(c, 'enabled', false) || _dismissed) return const SizedBox.shrink();
    final bg = hexColor(c['bg'], const Color(0xFF4F46E5));
    final fg = hexColor(c['textColor'], Colors.white);
    final text = _str(c, 'text', '');
    final cta = _str(c, 'ctaText', '');
    final target = c['screen'] as String?;

    return Material(
      color: bg,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
            if (cta.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: InkWell(
                  onTap: () {
                    if (target != null && target.isNotEmpty) widget.onNavigate(target);
                  },
                  borderRadius: BorderRadius.circular(99),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: fg.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(cta, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            if (_bool(c, 'dismissible', true))
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                icon: Icon(Icons.close, size: 16, color: fg),
                onPressed: () => setState(() => _dismissed = true),
              ),
          ],
        ),
      ),
    );
  }
}

class AppVarsStrip extends StatefulWidget {
  const AppVarsStrip({super.key, required this.cfg});
  final Map<String, dynamic> cfg;

  @override
  State<AppVarsStrip> createState() => _AppVarsStripState();
}

class _AppVarsStripState extends State<AppVarsStrip> {
  late List<Map<String, dynamic>> _vars;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(AppVarsStrip old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final raw = widget.cfg['vars'];
    _vars = raw is List ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : [];
  }

  @override
  Widget build(BuildContext context) {
    if (!_bool(widget.cfg, 'enabled', false) || !_bool(widget.cfg, 'showDebugBar', true) || _vars.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
        border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _vars.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final vr = _vars[i];
          final lbl = _str(vr, 'label', _str(vr, 'key', 'var'));
          final live = AppState.instance.app[_str(vr, 'key', '')];
          final val = live != null ? stateText(live) : _str(vr, 'value', '');
          return Center(
            child: ActionChip(
              visualDensity: VisualDensity.compact,
              labelPadding: const EdgeInsets.symmetric(horizontal: 6),
              label: Text('$lbl: $val', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
              onPressed: () {
                final n = num.tryParse(val.trim());
                if (n != null) AppState.instance.increment('app', _str(vr, 'key', ''), 1);
              },
            ),
          );
        },
      ),
    );
  }
}

class GlobalSearchTrigger extends StatelessWidget {
  const GlobalSearchTrigger({super.key, required this.cfg, required this.onOpen});
  final Map<String, dynamic> cfg;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    if (!_bool(cfg, 'enabled', false) || !_bool(cfg, 'showButton', true)) {
      return const SizedBox.shrink();
    }
    final ph = _str(cfg, 'placeholder', 'Search screens, tools & actions…');
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Row(
            children: [
              Icon(Icons.search, size: 16, color: Theme.of(context).hintColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(ph, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showGlobalSearchModal(
  BuildContext context,
  Map<String, dynamic> cfg,
  List<Map<String, dynamic>> screens,
  void Function(String screenId) onNavigate,
) async {
  final ph = _str(cfg, 'placeholder', 'Search screens, tools & actions…');
  await showDialog<void>(
    context: context,
    builder: (ctx) {
      String query = '';
      return StatefulBuilder(
        builder: (ctx, setLocal) {
          final ql = query.trim().toLowerCase();
          final matched = screens.where((s) {
            final name = ((s['name'] as String?) ?? (s['id'] as String?) ?? '').toLowerCase();
            return ql.isEmpty || name.contains(ql);
          }).toList();
          return AlertDialog(
            titlePadding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            contentPadding: const EdgeInsets.all(16),
            title: TextField(
              autofocus: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: ph,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (v) => setLocal(() => query = v),
            ),
            content: SizedBox(
              width: 340,
              height: 260,
              child: ListView.builder(
                itemCount: matched.length,
                itemBuilder: (_, i) {
                  final s = matched[i];
                  final sid = s['id'] as String? ?? '';
                  return ListTile(
                    dense: true,
                    title: Text((s['name'] as String?) ?? sid),
                    trailing: const Icon(Icons.arrow_forward, size: 16),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      if (sid.isNotEmpty) onNavigate(sid);
                    },
                  );
                },
              ),
            ),
          );
        },
      );
    },
  );
}

class BottomCartStrip extends StatelessWidget {
  const BottomCartStrip({super.key, required this.cfg, required this.screenId, required this.onNavigate});
  final Map<String, dynamic> cfg;
  final String screenId;
  final void Function(String screenId) onNavigate;

  @override
  Widget build(BuildContext context) {
    if (!_bool(cfg, 'enabled', false)) return const SizedBox.shrink();
    final mode = _str(cfg, 'screensMode', 'all');
    final list = ((cfg['screens'] as List?) ?? []).whereType<String>().toList();
    if (mode == 'only' && !list.contains(screenId)) return const SizedBox.shrink();
    if (mode == 'except' && list.contains(screenId)) return const SizedBox.shrink();

    final bg = hexColor(cfg['bg'], const Color(0xFF16A34A));
    final fg = hexColor(cfg['textColor'], Colors.white);
    final items = AppState.instance.resolveText(_str(cfg, 'itemText', '2 items'));
    final total = AppState.instance.resolveText(_str(cfg, 'totalText', ''));
    final btn = _str(cfg, 'buttonText', 'View Cart');
    final target = cfg['screen'] as String?;

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        elevation: 4,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            if (target != null && target.isNotEmpty) onNavigate(target);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    total.isEmpty ? items : '$items · $total',
                    style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: fg.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(99)),
                  child: Text('$btn →', style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MiniMusicDock extends StatefulWidget {
  const MiniMusicDock({super.key, required this.cfg, required this.onNavigate});
  final Map<String, dynamic> cfg;
  final void Function(String screenId) onNavigate;

  @override
  State<MiniMusicDock> createState() => _MiniMusicDockState();
}

class _MiniMusicDockState extends State<MiniMusicDock> {
  bool _playing = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.cfg;
    if (!_bool(c, 'enabled', false)) return const SizedBox.shrink();
    final bg = hexColor(c['bg'], const Color(0xFF0F172A));
    final accent = hexColor(c['accent'], const Color(0xFF10B981));
    final title = _str(c, 'title', 'Now Playing');
    final artist = _str(c, 'artist', '');
    final pct = ((c['progress'] as num?)?.toDouble() ?? 42).clamp(0, 100) / 100.0;
    final target = c['screen'] as String?;

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        elevation: 4,
        child: InkWell(
          onTap: () {
            if (target != null && target.isNotEmpty) widget.onNavigate(target);
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(8)),
                      alignment: Alignment.center,
                      child: const Icon(Icons.music_note, size: 16, color: Colors.white),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                          if (artist.isNotEmpty)
                            Text(artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10)),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(_playing ? Icons.pause_circle_filled : Icons.play_circle_filled, color: Colors.white, size: 26),
                      onPressed: () => setState(() => _playing = !_playing),
                    ),
                  ],
                ),
              ),
              LinearProgressIndicator(value: pct, minHeight: 3, backgroundColor: Colors.white12, valueColor: AlwaysStoppedAnimation(accent)),
            ],
          ),
        ),
      ),
    );
  }
}

class GlobalFooterBar extends StatelessWidget {
  const GlobalFooterBar({super.key, required this.cfg, required this.device, required this.onNavigate});
  final Map<String, dynamic> cfg;
  final String device;
  final void Function(String screenId) onNavigate;

  @override
  Widget build(BuildContext context) {
    if (!_bool(cfg, 'enabled', false)) return const SizedBox.shrink();
    final devs = ((cfg['devices'] as List?) ?? []).whereType<String>().toList();
    if (!devs.contains(device)) return const SizedBox.shrink();
    final bg = hexColor(cfg['bg'], const Color(0xFF0F172A));
    final fg = hexColor(cfg['textColor'], const Color(0xFFE2E8F0));
    final brand = _str(cfg, 'brandText', 'App');
    final copy = _str(cfg, 'copyright', '');
    final links = ((cfg['links'] as List?) ?? []).whereType<Map>().toList();

    return Container(
      width: double.infinity,
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(brand, style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w700)),
              Wrap(
                spacing: 12,
                children: [
                  for (final l in links)
                    InkWell(
                      onTap: () {
                        final sc = l['screen'] as String?;
                        if (sc != null && sc.isNotEmpty) onNavigate(sc);
                      },
                      child: Text(_str(l, 'label', 'Link'), style: TextStyle(color: fg.withValues(alpha: 0.85), fontSize: 12)),
                    ),
                ],
              ),
            ],
          ),
          if (copy.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(copy, style: TextStyle(color: fg.withValues(alpha: 0.65), fontSize: 11)),
          ],
        ],
      ),
    );
  }
}

class FloatingFabLayer extends StatefulWidget {
  const FloatingFabLayer({super.key, required this.cfg, required this.onNavigate});
  final Map<String, dynamic> cfg;
  final void Function(String screenId) onNavigate;

  @override
  State<FloatingFabLayer> createState() => _FloatingFabLayerState();
}

class _FloatingFabLayerState extends State<FloatingFabLayer> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.cfg;
    if (!_bool(c, 'enabled', false)) return const SizedBox.shrink();
    final pos = _str(c, 'position', 'bottom-right');
    final bg = hexColor(c['bg'], const Color(0xFF4F46E5));
    final fg = hexColor(c['color'], Colors.white);
    final label = _str(c, 'label', '');
    final iconName = _str(c, 'icon', 'star');
    final expand = _bool(c, 'expandMenu', true);
    final items = ((c['items'] as List?) ?? []).whereType<Map>().toList();

    final align = pos == 'bottom-left'
        ? Alignment.bottomLeft
        : (pos == 'center-dock' ? Alignment.bottomCenter : Alignment.bottomRight);

    return Align(
      alignment: align,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: pos == 'bottom-left' ? CrossAxisAlignment.start : CrossAxisAlignment.end,
          children: [
            if (_open && expand && items.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: pos == 'bottom-left' ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                  children: [
                    for (final it in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: ActionChip(
                          avatar: Icon(navIcons[it['icon']] ?? Icons.bolt, size: 15, color: bg),
                          label: Text(_str(it, 'label', 'Action'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          onPressed: () {
                            setState(() => _open = false);
                            final sc = it['screen'] as String?;
                            if (sc != null && sc.isNotEmpty) widget.onNavigate(sc);
                          },
                        ),
                      ),
                  ],
                ),
              ),
            if (label.isNotEmpty)
              FloatingActionButton.extended(
                heroTag: 'global_fab',
                backgroundColor: bg,
                foregroundColor: fg,
                onPressed: () {
                  if (expand && items.isNotEmpty) setState(() => _open = !_open);
                },
                icon: Icon(navIcons[iconName] ?? Icons.add),
                label: Text(label),
              )
            else
              FloatingActionButton(
                heroTag: 'global_fab',
                backgroundColor: bg,
                foregroundColor: fg,
                onPressed: () {
                  if (expand && items.isNotEmpty) setState(() => _open = !_open);
                },
                child: Icon(navIcons[iconName] ?? Icons.add),
              ),
          ],
        ),
      ),
    );
  }
}

class SplashGateOverlay extends StatefulWidget {
  const SplashGateOverlay({super.key, required this.cfg, required this.onDone});
  final Map<String, dynamic> cfg;
  final VoidCallback onDone;

  @override
  State<SplashGateOverlay> createState() => _SplashGateOverlayState();
}

class _SplashGateOverlayState extends State<SplashGateOverlay> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    final ms = ((widget.cfg['durationMs'] as num?)?.toInt() ?? 1800).clamp(400, 6000);
    _t = Timer(Duration(milliseconds: ms), () {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.cfg;
    final bg = hexColor(c['bg'], const Color(0xFF0F172A));
    final fg = hexColor(c['textColor'], Colors.white);
    final accent = hexColor(c['accent'], const Color(0xFF4F46E5));
    final title = _str(c, 'title', 'App');
    final sub = _str(c, 'subtitle', '');

    return GestureDetector(
      onTap: widget.onDone,
      child: Container(
        color: bg,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(20)),
              alignment: Alignment.center,
              child: Text(title.isEmpty ? 'A' : title[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 14),
            Text(title, style: TextStyle(color: fg, fontSize: 24, fontWeight: FontWeight.w700)),
            if (sub.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(sub, style: TextStyle(color: fg.withValues(alpha: 0.75), fontSize: 13)),
            ],
            if (_bool(c, 'spinner', true)) ...[
              const SizedBox(height: 20),
              SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3, color: accent)),
            ],
          ],
        ),
      ),
    );
  }
}

class OnboardingGateOverlay extends StatefulWidget {
  const OnboardingGateOverlay({super.key, required this.cfg, required this.onDone});
  final Map<String, dynamic> cfg;
  final VoidCallback onDone;

  @override
  State<OnboardingGateOverlay> createState() => _OnboardingGateOverlayState();
}

class _OnboardingGateOverlayState extends State<OnboardingGateOverlay> {
  int _idx = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.cfg;
    final accent = hexColor(c['accent'], const Color(0xFF4F46E5));
    final slides = ((c['slides'] as List?) ?? []).whereType<Map>().toList();
    if (slides.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onDone());
      return const SizedBox.shrink();
    }
    final i = _idx.clamp(0, slides.length - 1);
    final cur = slides[i];
    final last = i >= slides.length - 1;
    final badge = _str(cur, 'badge', '');
    final nextText = _str(c, 'nextText', 'Next');
    final doneText = _str(c, 'doneText', 'Get Started');

    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: _bool(c, 'skipButton', true)
                    ? TextButton(onPressed: widget.onDone, child: const Text('Skip'))
                    : const SizedBox(height: 36),
              ),
              const Spacer(),
              if (badge.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(color: accent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(99)),
                  child: Text(badge, style: TextStyle(color: accent, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              const SizedBox(height: 16),
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(color: accent.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(24)),
                child: Icon(Icons.auto_awesome, color: accent, size: 38),
              ),
              const SizedBox(height: 20),
              Text(_str(cur, 'title', 'Welcome'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Text(_str(cur, 'body', ''), textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: Theme.of(context).hintColor, height: 1.45)),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var s = 0; s < slides.length; s++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: s == i ? 22 : 7,
                      height: 7,
                      decoration: BoxDecoration(color: s == i ? accent : Colors.grey.shade400, borderRadius: BorderRadius.circular(99)),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: accent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  onPressed: () => last ? widget.onDone() : setState(() => _idx = i + 1),
                  child: Text(last ? doneText : nextText),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LoginWallGateOverlay extends StatelessWidget {
  const LoginWallGateOverlay({super.key, required this.cfg, required this.onUnlock});
  final Map<String, dynamic> cfg;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final accent = hexColor(cfg['accent'], const Color(0xFF4F46E5));
    final bg = hexColor(cfg['bg'], Theme.of(context).scaffoldBackgroundColor);
    final mode = _str(cfg, 'mode', 'login');
    final title = _str(cfg, 'title', 'Sign in to continue');
    final sub = _str(cfg, 'subtitle', '');

    return Material(
      color: bg,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(color: accent.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
                    child: Icon(Icons.lock_outline, color: accent),
                  ),
                ),
                const SizedBox(height: 14),
                Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                if (sub.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(sub, style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor)),
                ],
                const SizedBox(height: 18),
                if (mode == 'login') ...[
                  const TextField(decoration: InputDecoration(labelText: 'Email address', border: OutlineInputBorder(), isDense: true)),
                  const SizedBox(height: 10),
                  const TextField(obscureText: true, decoration: InputDecoration(labelText: 'Password', border: OutlineInputBorder(), isDense: true)),
                ] else if (mode == 'otp')
                  const TextField(
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(hintText: 'Enter 6-digit OTP', border: OutlineInputBorder()),
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      4,
                      (i) => Container(
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < 2 ? accent : Colors.transparent,
                          border: Border.all(color: accent, width: 2),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 44,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: accent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: onUnlock,
                    child: const Text('Unlock & Continue'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showSystemPopup(
  BuildContext context,
  Map<String, dynamic> popupsCfg,
  int index,
  void Function(String screenId) onNavigate,
) async {
  final items = ((popupsCfg['items'] as List?) ?? []).whereType<Map>().toList();
  if (index < 0 || index >= items.length) return;
  final it = items[index];
  final isSheet = _str(it, 'kind', 'popup') == 'sheet';
  final title = _str(it, 'title', 'Details');
  final body = _str(it, 'body', '');
  final btn = _str(it, 'buttonText', 'Continue');
  final actionScreen = it['actionScreen'] as String?;

  if (isSheet) {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(body, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                if (actionScreen != null && actionScreen.isNotEmpty) onNavigate(actionScreen);
              },
              child: Text(btn),
            ),
          ],
        ),
      ),
    );
  } else {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              if (actionScreen != null && actionScreen.isNotEmpty) onNavigate(actionScreen);
            },
            child: Text(btn),
          ),
        ],
      ),
    );
  }
}

class EcomHeaderBar extends StatelessWidget {
  const EcomHeaderBar({super.key, required this.cfg, required this.onOpenSearch, required this.onOpenCart, required this.onNavigate});
  final Map<String, dynamic> cfg;
  final VoidCallback onOpenSearch;
  final VoidCallback onOpenCart;
  final void Function(String screenId) onNavigate;

  @override
  Widget build(BuildContext context) {
    if (!_bool(cfg, 'enabled', false)) return const SizedBox.shrink();
    final bg = hexColor(cfg['bg'], Colors.white);
    final fg = hexColor(cfg['textColor'], const Color(0xFF0F172A));
    final accent = hexColor(cfg['accent'], const Color(0xFF2563EB));
    final brand = _str(cfg, 'brandText', 'Oryqen Store');
    final loc = _str(cfg, 'locationText', 'Mumbai 400001');
    final wishCount = (AppState.instance.resolveValue('persistent.wishlistCount', cfg['wishlistCount'] ?? 0) as num?)?.toInt() ?? 0;
    final cartCount = (AppState.instance.resolveValue('cartCount', cfg['cartCount'] ?? 0) as num?)?.toInt() ?? 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(color: bg, border: const Border(bottom: BorderSide(color: Color(0xFFE2E8F0)))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(brand, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: fg)),
                    if (_bool(cfg, 'showLocation', true))
                      Row(
                        children: [
                          Icon(Icons.location_on, size: 12, color: accent),
                          const SizedBox(width: 3),
                          Text('Deliver to $loc', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                        ],
                      ),
                  ],
                ),
              ),
              if (_bool(cfg, 'showWishlistBadge', true))
                Badge(
                  isLabelVisible: wishCount > 0,
                  label: Text('$wishCount'),
                  child: IconButton(visualDensity: VisualDensity.compact, icon: Icon(Icons.favorite_border, color: fg, size: 20), onPressed: () {}),
                ),
              if (_bool(cfg, 'showCartBadge', true))
                Badge(
                  isLabelVisible: cartCount > 0,
                  backgroundColor: accent,
                  label: Text('$cartCount'),
                  child: IconButton(visualDensity: VisualDensity.compact, icon: Icon(Icons.shopping_bag_outlined, color: accent, size: 20), onPressed: onOpenCart),
                ),
            ],
          ),
          if (_bool(cfg, 'showSearch', true)) ...[
            const SizedBox(height: 6),
            InkWell(
              onTap: onOpenSearch,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFCBD5E1))),
                child: Row(
                  children: [
                    const Icon(Icons.search, size: 16, color: Color(0xFF64748B)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_str(cfg, 'searchPlaceholder', 'Search products…'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)))),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class CategoryStripBar extends StatefulWidget {
  const CategoryStripBar({super.key, required this.cfg, required this.onNavigate});
  final Map<String, dynamic> cfg;
  final void Function(String screenId) onNavigate;

  @override
  State<CategoryStripBar> createState() => _CategoryStripBarState();
}

class _CategoryStripBarState extends State<CategoryStripBar> {
  int _active = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.cfg;
    if (!_bool(c, 'enabled', false)) return const SizedBox.shrink();
    final items = ((c['items'] as List?) ?? []).whereType<Map>().toList();
    if (items.isEmpty) return const SizedBox.shrink();
    final bg = hexColor(c['bg'], Colors.white);
    final accent = hexColor(c['activeColor'], const Color(0xFF2563EB));
    final showIcons = _bool(c, 'showIcons', true);

    return Container(
      height: 44,
      decoration: BoxDecoration(color: bg, border: const Border(bottom: BorderSide(color: Color(0xFFE2E8F0)))),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (_, i) {
          final on = i == _active;
          final it = items[i];
          return Center(
            child: ChoiceChip(
              avatar: showIcons ? Icon(navIcons[it['icon']] ?? Icons.tag, size: 14, color: on ? accent : const Color(0xFF64748B)) : null,
              label: Text(_str(it, 'label', ''), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: on ? accent : const Color(0xFF334155))),
              selected: on,
              onSelected: (_) {
                setState(() => _active = i);
                final sc = it['screen'] as String?;
                if (sc != null && sc.isNotEmpty) widget.onNavigate(sc);
              },
            ),
          );
        },
      ),
    );
  }
}

class FilterSortBar extends StatefulWidget {
  const FilterSortBar({super.key, required this.cfg, required this.onOpenFilter});
  final Map<String, dynamic> cfg;
  final VoidCallback onOpenFilter;

  @override
  State<FilterSortBar> createState() => _FilterSortBarState();
}

class _FilterSortBarState extends State<FilterSortBar> {
  int _sortIdx = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.cfg;
    if (!_bool(c, 'enabled', false) || !_bool(c, 'showBar', true)) return const SizedBox.shrink();
    final opts = ((c['sortOptions'] as List?) ?? []).whereType<String>().toList();
    final sortLabel = opts.isEmpty ? 'Popular' : opts[_sortIdx % opts.length];
    final accent = hexColor(c['accent'], const Color(0xFF2563EB));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: const BoxDecoration(color: Color(0xFFF8FAFC), border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0)))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(side: BorderSide(color: accent), foregroundColor: accent, padding: const EdgeInsets.symmetric(horizontal: 10), minimumSize: const Size(0, 30)),
            onPressed: widget.onOpenFilter,
            icon: const Icon(Icons.tune, size: 14),
            label: const Text('Filters', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10), minimumSize: const Size(0, 30)),
            onPressed: () => setState(() => _sortIdx++),
            child: Text('Sort: $sortLabel', style: const TextStyle(fontSize: 11)),
          ),
        ],
      ),
    );
  }
}

Future<void> showFilterDrawerSheet(BuildContext context, Map<String, dynamic> cfg) async {
  final accent = hexColor(cfg['accent'], const Color(0xFF2563EB));
  final brands = ((cfg['brands'] as List?) ?? []).whereType<String>().toList();
  final sizes = ((cfg['sizes'] as List?) ?? []).whereType<String>().toList();
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Sort & Filter', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Text('Price: ₹${cfg['priceMin'] ?? 0} – ₹${cfg['priceMax'] ?? 9999}', style: const TextStyle(fontWeight: FontWeight.w600)),
          if (brands.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final b in brands) Chip(label: Text(b))]),
          ],
          if (sizes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final s in sizes) Chip(label: Text(s))]),
          ],
          const SizedBox(height: 14),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: accent), onPressed: () => Navigator.of(ctx).pop(), child: const Text('Apply Filters')),
        ],
      ),
    ),
  );
}

Future<void> showCartDrawerSheet(BuildContext context, Map<String, dynamic> cfg, void Function(String screenId) onNavigate) async {
  final accent = hexColor(cfg['accent'], const Color(0xFF16A34A));
  final currency = _str(cfg, 'currency', '₹');
  final items = ((cfg['items'] as List?) ?? []).whereType<Map>().toList();
  final checkoutScreen = cfg['checkoutScreen'] as String?;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${_str(cfg, 'title', 'Your Shopping Bag')} (${items.length})', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final it in items)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(_str(it, 'title', ''), style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${_str(it, 'variant', '')} · Qty ${it['qty'] ?? 1}'),
              trailing: Text('$currency${it['price'] ?? 0}', style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: accent),
            onPressed: () {
              Navigator.of(ctx).pop();
              if (checkoutScreen != null && checkoutScreen.isNotEmpty) onNavigate(checkoutScreen);
            },
            child: Text('${_str(cfg, 'checkoutText', 'Proceed to Checkout')} →'),
          ),
        ],
      ),
    ),
  );
}

/* Trust badges strip (under the top of the screen) */
class TrustStrip extends StatelessWidget {
  const TrustStrip({super.key, required this.cfg});
  final Map<String, dynamic> cfg;

  @override
  Widget build(BuildContext context) {
    if (!_bool(cfg, 'enabled', false)) return const SizedBox.shrink();
    final bg = hexColor(cfg['bg'], const Color(0xFFF1F5F9));
    final fg = hexColor(cfg['textColor'], const Color(0xFF0F172A));
    final accent = hexColor(cfg['accent'], const Color(0xFF2563EB));
    final items = (cfg['items'] is List ? cfg['items'] as List : const []).whereType<Map>().toList();
    if (items.isEmpty) return const SizedBox.shrink();
    return Container(
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final it in items)
            Flexible(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(navIcons['${it['icon']}'] ?? Icons.check_circle_outline, size: 14, color: accent),
                const SizedBox(width: 4),
                Flexible(child: Text('${it['text'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600))),
              ]),
            ),
        ],
      ),
    );
  }
}

/* Quick contact strip: WhatsApp / call / email (above the footer) */
class QuickContactStrip extends StatelessWidget {
  const QuickContactStrip({super.key, required this.cfg});
  final Map<String, dynamic> cfg;

  @override
  Widget build(BuildContext context) {
    if (!_bool(cfg, 'enabled', false)) return const SizedBox.shrink();
    final bg = hexColor(cfg['bg'], const Color(0xFFECFDF5));
    final fg = hexColor(cfg['textColor'], const Color(0xFF0F172A));
    final accent = hexColor(cfg['accent'], const Color(0xFF16A34A));
    final wa = _str(cfg, 'whatsapp', '').replaceAll(RegExp(r'\D'), '');
    final phone = _str(cfg, 'phone', '').replaceAll(RegExp(r'[^+\d]'), '');
    final email = _str(cfg, 'email', '');
    final links = <(String, Uri)>[
      if (wa.isNotEmpty) ('WhatsApp', Uri.parse('https://wa.me/$wa?text=${Uri.encodeComponent(_str(cfg, 'message', ''))}')),
      if (phone.isNotEmpty) ('Call', Uri(scheme: 'tel', path: phone)),
      if (email.isNotEmpty) ('Email', Uri(scheme: 'mailto', path: email)),
    ];
    if (links.isEmpty) return const SizedBox.shrink();
    return Container(
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(children: [
        Expanded(child: Text(_str(cfg, 'title', 'Need help?'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w600))),
        for (final l in links)
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: InkWell(
              borderRadius: BorderRadius.circular(99),
              onTap: () => launchUrl(l.$2, mode: LaunchMode.externalApplication),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(99)),
                child: Text(l.$1, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
      ]),
    );
  }
}
