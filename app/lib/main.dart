import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/services.dart' show rootBundle;

import 'actions.dart';
import 'app_state.dart';
import 'app_systems.dart';
import 'data.dart';
import 'features/deeplink.dart';
import 'features/notifications.dart';
import 'glass.dart';
import 'i18n.dart';
import 'navbar.dart';
import 'renderer.dart';

import 'sidebar.dart';
import 'topbar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final raw = await rootBundle.loadString('assets/app.json');
  final app = jsonDecode(raw) as Map<String, dynamic>;
  final lang = await startLanguage(app);
  await AppData.instance.configure(app['api']); // the saved login, before the first screen
  AppData.instance.configureLocal(app['localData']);
  runApp(BuiltApp(app: app, language: lang));
  final n = app['notifications'];
  setupNotifications(n is Map ? n.cast<String, dynamic>() : null);
}

class BuiltApp extends StatelessWidget {
  const BuiltApp({super.key, required this.app, this.language = ''});
  final Map<String, dynamic> app;
  final String language;

  @override
  Widget build(BuildContext context) {
    final theme = (app['theme'] as Map?) ?? {};
    final ds = (app['designSystem'] as Map?) ?? {};
    final dsLight = (((ds['tokens'] as Map?)?['colors'] as Map?)?['light'] as Map?) ?? {};
    final primary = hexColor(theme['primary'], Colors.blue);
    final accent = hexColor(theme['accent'] ?? dsLight['accent'], primary);
    final surface = hexColor(theme['surface'] ?? dsLight['surface'], const Color(0xFFF6F7F9));
    final cardCol = hexColor(theme['card'] ?? dsLight['card'], Colors.white);
    final textCol = hexColor(theme['text'] ?? dsLight['text'], const Color(0xFF0F172A));
    final mutedCol = hexColor(theme['muted'] ?? dsLight['textMuted'], const Color(0xFF64748B));
    final radiusVal = (theme['radius'] is num)
        ? (theme['radius'] as num).toDouble()
        : (theme['radiusScale'] == 'sharp' ? 8.0 : (theme['radiusScale'] == 'pill' ? 24.0 : 16.0));
    final cardStyle = theme['cardStyle']?.toString() ?? 'elevated';
    final btnStyle = theme['buttonStyle']?.toString() ?? 'filled';
    final btnRad = btnStyle == 'pill' ? 99.0 : (radiusVal * 0.72).clamp(6.0, 24.0);
    final fontKey = theme['bodyFont']?.toString() ?? 'sans';
    final fontFam = switch (fontKey) {
      'serif' => 'serif',
      'mono' => 'monospace',
      'condensed' => 'sans-serif-condensed',
      _ => null,
    };
    final design = sysMap(app, 'design');
    final isDark = design['mode'] == 'dark' || ds['activeMode'] == 'dark';
    final lightScheme = ColorScheme.fromSeed(seedColor: primary, primary: primary, secondary: accent, surface: surface, brightness: Brightness.light);
    return MaterialApp(
      title: (app['name'] as String?) ?? 'App',
      debugShowCheckedModeBanner: false,
      // An Arabic app (design.rtl) reads right to left, the navigation bar too.
      builder: design['rtl'] == true ? (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!) : null,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        colorScheme: lightScheme,
        scaffoldBackgroundColor: surface,
        fontFamily: fontFam,
        textTheme: Typography.material2021().black.apply(fontFamily: fontFam, bodyColor: textCol, displayColor: textCol).copyWith(
          bodySmall: TextStyle(color: mutedCol, fontFamily: fontFam),
        ),
        cardTheme: CardThemeData(
          color: cardCol,
          elevation: cardStyle == 'flat' || cardStyle == 'outlined' ? 0 : 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusVal),
            side: cardStyle == 'outlined' ? const BorderSide(color: Color(0xFFE2E8F0)) : BorderSide.none,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(btnRad))),
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: primary, primary: primary, secondary: accent, brightness: Brightness.dark),
        // A dark design's own background; a light colour left over from light mode is not used.
        scaffoldBackgroundColor: hexColor(design['surface'], Colors.white).computeLuminance() < 0.06 ? hexColor(design['surface'], Colors.black) : null,
        fontFamily: fontFam,
        useMaterial3: true,
      ),
      home: AppRoot(app: app, primary: primary, language: language),
    );
  }
}

/// Picks the app's language and rebuilds the app when it changes (staying on the same screen).
class AppRoot extends StatefulWidget {
  const AppRoot({super.key, required this.app, required this.primary, this.language = '', this.initialScreen, this.onScreen});
  final Map<String, dynamic> app;
  final Color primary;
  final String language;
  final String? initialScreen;
  final void Function(String screenId)? onScreen;
  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  late String lang = _valid(widget.language);
  String? screen;

  String _valid(String code) {
    final codes = appLanguages(widget.app).map((l) => l['code']).toList();
    if (codes.contains(code)) return code;
    final d = (widget.app['i18n'] as Map?)?['default'];
    return d is String ? d : '';
  }

  @override
  void didUpdateWidget(AppRoot old) {
    super.didUpdateWidget(old);
    lang = _valid(lang);
  }

  @override
  Widget build(BuildContext context) {
    final app = lang.isEmpty ? widget.app : localizeApp(widget.app, lang);
    return LanguageScope(
      language: lang,
      setLanguage: (code) {
        if (code == lang || !appLanguages(widget.app).any((l) => l['code'] == code)) return;
        saveLanguage(code);
        setState(() => lang = code);
      },
      child: AppShell(
        key: ValueKey(lang),
        app: app,
        primary: widget.primary,
        initialScreen: screen ?? widget.initialScreen,
        onScreen: (id) { screen = id; widget.onScreen?.call(id); },
      ),
    );
  }
}

/// Holds the screen history. Navbar taps switch tabs (history resets to that screen);
/// buttons push a screen; the system back button pops.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.app, required this.primary, this.initialScreen, this.onScreen});
  final Map<String, dynamic> app;
  final Color primary;
  final String? initialScreen; // Live Preview: stay on the same screen after an update
  final void Function(String screenId)? onScreen; // Live Preview: tells which screen is open

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final Map<String, Map<String, dynamic>> screens;
  late final List<String> history;
  late final List<Map<String, dynamic>> screenList;
  late final Map<String, dynamic> uploads;
  NavbarConfig? navbar;
  TopbarConfig? topbar;
  SidebarConfig? sidebar;
  final sidebarMemory = SidebarMemory();
  final Map<String, bool> sideCollapsed = {}; // per device, for this session
  final scaffoldKey = GlobalKey<ScaffoldState>();
  bool forward = true;
  bool topbarHidden = false; // sticky top bar, hidden while scrolling down
  double floatingTopInset = 0; // measured height of a floating top bar
  final floatingKey = GlobalKey();
  late bool showSplash;
  late bool showOnboarding;
  bool unlocked = false;
  late bool darkMode;
  StreamSubscription<Uri>? _deepLinkSub;

  @override
  void initState() {
    super.initState();
    AppData.instance.addListener(_onData);
    AppState.instance.addListener(_onData);
    AppState.instance.configure(widget.app['appvars']);
    AppData.instance.configure(widget.app['api']); // Live Preview: the app arrives over the network
    AppData.instance.configureLocal(widget.app['localData']);
    showSplash = sysMap(widget.app, 'splash')['enabled'] == true;
    showOnboarding = sysMap(widget.app, 'onboarding')['enabled'] == true;
    darkMode = sysMap(widget.app, 'design')['mode'] == 'dark';
    final list = ((widget.app['screens'] as List?) ?? []).cast<Map<String, dynamic>>();
    screens = {for (final s in list) s['id'] as String: s};
    AppData.instance.screenRoles = {for (final s in list) if (s['role'] is String) s['id'] as String: s['role'] as String};
    final start = widget.initialScreen;
    history = [start != null && screens.containsKey(start) ? start : (list.isNotEmpty ? list.first['id'] as String : '')];
    final nb = widget.app['navbar'];
    if (nb is Map) navbar = NavbarConfig(nb.cast<String, dynamic>());
    final tb = widget.app['topbar'];
    if (tb is Map) topbar = TopbarConfig(tb.cast<String, dynamic>());
    final sb = widget.app['sidebar'];
    if (sb is Map) sidebar = SidebarConfig(sb.cast<String, dynamic>());
    screenList = list;
    // "Open by default" for the mobile drawer.
    if (sidebar != null && sidebar!.enabled && sidebar!.json['defaultOpen'] == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final s = scaffoldKey.currentState;
        if (s == null || !mounted) return;
        final w = MediaQuery.sizeOf(context).width;
        if (!sidebar!.visibleOn(history.last, w) || sidebar!.modeFor(w) != 'drawer') return;
        sidebar!.drawerFromRight ? s.openEndDrawer() : s.openDrawer();
      });
    }
    final up = widget.app['uploads'];
    uploads = up is Map ? up.cast<String, dynamic>() : <String, dynamic>{};
    if (deepLinkAvailable) _deepLinkSub = listenDeepLinks(_onDeepLink);
  }

  void _onDeepLink(Uri uri) {
    if (!mounted) return;
    String? findTarget(List items) {
      for (final item in items) {
        if (item is! Map) continue;
        if (item['type'] == 'deeplink') {
          final props = item['props'] as Map?;
          final routes = props?['routes'] as List?;
          if (routes != null) {
            for (final r in routes) {
              if (r is Map && r['path'] == uri.path && r['screen'] is String) return r['screen'] as String;
            }
          }
        }
        if (item['children'] is List) {
          final nested = findTarget(item['children'] as List);
          if (nested != null) return nested;
        }
      }
      return null;
    }

    for (final s in screenList) {
      final target = findTarget((s['components'] as List?) ?? const []);
      if (target != null && screens.containsKey(target)) {
        switchTab(target);
        return;
      }
    }
  }

  @override
  void dispose() {
    _deepLinkSub?.cancel();
    AppData.instance.removeListener(_onData);
    AppState.instance.removeListener(_onData);
    super.dispose();
  }

  void _onData() {
    if (mounted) setState(() {});
  }

  Map get _auth => (widget.app['backend'] as Map?) ?? const {};

  /// Login is required and nobody is logged in: only the login and sign up screens open.
  bool get _locked => _auth['requireLogin'] == true && screens.containsKey(_auth['loginScreen']) && AppData.instance.hasBackend && !AppData.instance.loggedIn;

  Future<void> _dataAction(Map<String, dynamic> a) async {
    final res = await AppData.instance.run(a);
    if (res == null || !mounted) return;
    final type = a['type'];
    if (res.ok && !res.stay) {
      final here = ModalRoute.of(context);
      Navigator.of(context).popUntil((r) => r == here); // close a popup the button was in
      final fallback = type == 'logout' ? _auth['loginScreen'] : (type == 'save' ? null : _auth['homeScreen'] ?? screenList.first['id']);
      final next = a['screen'] ?? fallback;
      if (next is String) {
        type == 'save' ? push(next) : switchTab(next);
      } else if (res.back && history.length > 1) {
        pop(); // updated or deleted: back to the list
      }
    }
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(res.message)));
    if (res.open != null && mounted) await runExternalAction(context, {'type': 'url', 'url': res.open});
  }

  /// False (with a message) for a screen that belongs to another role.
  bool _allowed(String id) {
    if (AppData.instance.mayOpen(id)) return true;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text("You don't have access to that screen")));
    return false;
  }

  bool _onScroll(UserScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    final hide = n.direction == ScrollDirection.reverse && n.metrics.pixels > 40;
    final show = n.direction == ScrollDirection.forward || n.metrics.pixels <= 0;
    if (hide && !topbarHidden) setState(() => topbarHidden = true);
    if (show && topbarHidden) setState(() => topbarHidden = false);
    return false;
  }

  void _measureFloating() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final h = floatingKey.currentContext?.size?.height;
      if (h != null && mounted && (h - floatingTopInset).abs() > 0.5) setState(() => floatingTopInset = h);
    });
  }

  void push(String id) {
    if (!screens.containsKey(id) || !_allowed(id)) return;
    AppData.instance.clearForm();
    setState(() { forward = true; topbarHidden = false; history.add(id); });
    widget.onScreen?.call(id);
  }

  void switchTab(String id) {
    if (!screens.containsKey(id) || history.last == id || !_allowed(id)) return;
    AppData.instance.clearForm();
    setState(() { forward = true; topbarHidden = false; history..clear()..add(id); });
    widget.onScreen?.call(id);
  }

  /// Sidebar / footer actions: tab, screen, popup, sheet, url, back.
  Future<void> runAction(Map<String, dynamic> a) async {
    final type = a['type'];
    final id = a['screen'];
    if (type == 'menu') {
      // The ☰ drawn on a canvas screen.
      final scaffold = scaffoldKey.currentState;
      sidebar?.drawerFromRight == true ? scaffold?.openEndDrawer() : scaffold?.openDrawer();
      return;
    }
    if (AppState.instance.applyAction(a)) return; // shared state: cart count, flags, events
    if (dataActions.contains(type)) return _dataAction(a);
    switch (type) {
      case 'tab':
        if (id is String) switchTab(id);
        break;
      case 'screen':
        if (id is String) push(id);
        break;
      case 'popup':
      case 'sheet':
        final target = id is String ? screens[id] : null;
        if (target == null) return;
        final body = ScreenBody(
          screen: target,
          uploads: uploads,
          onNavigate: (s) { Navigator.of(context).maybePop(); push(s); },
          // Actions inside the popup: leaving for another screen closes it first; links keep it open.
          onAction: (a) async {
            if (externalActions.contains(a['type']) || dataActions.contains(a['type']) || stateActions.contains(a['type'])) return runAction(a);
            Navigator.of(context).maybePop();
            if (a['type'] != 'back') await runAction(a); // "Go back" inside a popup just closes it
          },
        );
        if (type == 'popup') {
          await showDialog<void>(
            context: context,
            builder: (ctx) => Dialog(
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.8, maxWidth: 480),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
                    child: Row(children: [
                      Expanded(child: Text((target['name'] as String?) ?? '', style: Theme.of(ctx).textTheme.titleMedium)),
                      IconButton(tooltip: 'Close', icon: const Icon(Icons.close), onPressed: () => Navigator.of(ctx).pop()),
                    ]),
                  ),
                  Flexible(child: body),
                ]),
              ),
            ),
          );
        } else {
          await showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            useSafeArea: true,
            builder: (ctx) => ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.75), child: body),
          );
        }
        break;
      case 'url':
      case 'call':
      case 'sms':
      case 'whatsapp':
      case 'email':
      case 'share':
        await runExternalAction(context, a);
        break;
      case 'language':
        final code = a['value'];
        if (code is String) LanguageScope.of(context)?.setLanguage(code);
        break;
      case 'back':
        if (history.length > 1) pop();
        break;
    }
  }

  void pop() {
    AppData.instance.clearForm();
    setState(() { forward = false; topbarHidden = false; history.removeLast(); });
    widget.onScreen?.call(history.last);
  }

  Map<String, dynamic>? get _appTransition => (widget.app['transitions'] as Map?)?.cast<String, dynamic>();

  Widget _transition(Widget child, Animation<double> a) {
    switch (_appTransition?['type'] as String? ?? navbar?.animation ?? 'slide') {
      case 'up':
        return FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, 0.06), end: Offset.zero).animate(a), child: child));
      case 'none':
        return child;
      case 'fade':
        return FadeTransition(opacity: a, child: child);
      case 'scale':
        return FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(a), child: child));
      default: // slide
        final from = Offset(forward ? 0.08 : -0.08, 0);
        return FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: from, end: Offset.zero).animate(a), child: child));
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked = _locked;
    final authScreen = [_auth['loginScreen'], _auth['signupScreen'], _auth['forgotScreen']].contains(history.last);
    var current = locked && !authScreen ? _auth['loginScreen'] as String : history.last;
    // Logged out (or the role changed) while on a screen of another role: show one that is allowed.
    if (!AppData.instance.mayOpen(current)) {
      current = ['${_auth['homeScreen']}', ...screens.keys].firstWhere((id) => screens.containsKey(id) && AppData.instance.mayOpen(id), orElse: () => current);
    }
    final screen = screens[current];
    AppData.instance.setScreen(current);
    AppState.instance.screenId = current;
    if (screen == null) return const Scaffold(body: Center(child: Text('No screens')));

    final width = MediaQuery.sizeOf(context).width;
    final device = NavbarConfig.deviceFor(width);
    final sb = sidebar;
    final showSide = !locked && sb != null && sb.visibleOn(current, width);
    final sideMode = showSide ? sb.modeFor(width) : 'hidden';
    final drawerMode = sideMode == 'drawer';
    final collapsible = showSide && sb.get('collapse')['enabled'] == true;
    final collapsed = showSide && !drawerMode &&
        (sideMode == 'collapsed' ? (sideCollapsed[device] ?? true) : collapsible && (sideCollapsed[device] ?? sb.get('collapse')['defaultCollapsed'] == true));
    final openDrawer = drawerMode
        ? () => sb!.drawerFromRight ? scaffoldKey.currentState?.openEndDrawer() : scaffoldKey.currentState?.openDrawer()
        : null;
    Widget sideWidget({bool shrink = false}) => AppSidebar(
          config: sb!,
          mode: drawerMode ? 'drawer' : sideMode,
          screenId: current,
          screens: screenList,
          appName: (widget.app['name'] as String?) ?? 'App',
          primary: widget.primary,
          uploads: uploads,
          memory: sidebarMemory,
          collapsed: collapsed,
          shrink: shrink,
          onToggleCollapse: (v) => setState(() => sideCollapsed[device] = v),
          onAction: runAction,
          onClose: () => scaffoldKey.currentState?.closeDrawer(),
        );
    // "Remember open menus" off: submenus reset when the screen changes.
    if (sb != null && sidebarMemory.lastScreen != current) {
      if (sidebarMemory.lastScreen != null && sb.get('interaction')['rememberExpanded'] != true) {
        sidebarMemory.expanded.clear();
      }
      sidebarMemory.lastScreen = current;
    }
    final nav = navbar;
    final showNav = !locked && nav != null && nav.visibleOn(current, width);
    final navWidget = showNav ? AppNavbar(config: nav, activeScreen: current, onTap: switchTab) : null;
    final tb = topbar;
    final showTop = !locked && tb != null && tb.visibleOn(current, width);
    // The top bar replaces the screen's app bar (its text becomes the Title element).
    final appbarText = showTop ? null : appBarTitle(screen);
    final noAnim = (_appTransition?['type'] ?? navbar?.animation) == 'none';
    final animMs = (_appTransition?['duration'] as num?)?.toInt() ?? 280;
    final floatingTop = showTop && tb.position == 'floating';
    final behavior = !showTop ? 'none' : (floatingTop ? 'floating' : tb.behavior);
    Widget topWidget() => AppTopbar(
          config: tb!,
          screen: screen,
          screens: screenList,
          appName: (widget.app['name'] as String?) ?? 'App',
          primary: widget.primary,
          uploads: uploads,
          canGoBack: history.length > 1,
          onBack: () { if (history.length > 1) pop(); },
          onTab: switchTab,
          onPush: push,
          onMenu: openDrawer,
        );
    if (floatingTop) _measureFloating();
    final canvasMenu = openDrawer != null && !showTop ? withCanvasMenu(screen) : null;
    final menuFab = openDrawer != null && appbarText == null && !showTop && canvasMenu == null;

    final content = AnimatedSwitcher(
      duration: noAnim ? Duration.zero : Duration(milliseconds: animMs),
      transitionBuilder: _transition,
      child: KeyedSubtree(
        key: ValueKey('$current-${history.length}'),
        child: ScreenBody(
          screen: canvasMenu ?? screen,
          onNavigate: push,
          onAction: runAction,
          uploads: uploads,
          bottomInset: showNav ? nav.floatingInset : 0,
          topInset: floatingTop ? floatingTopInset + tb.floatMargin * 2 : (menuFab ? 56 : 0),
          header: behavior == 'static' ? topWidget() : null,
          side: showSide && !drawerMode && sb.behavior == 'static' ? sideWidget(shrink: true) : null,
          sideRight: sb?.position == 'right',
        ),
      ),
    );

    final designCfg = sysMap(widget.app, 'design');
    final hasDesignCfg = widget.app['design'] is Map;
    final lwCfg = sysMap(widget.app, 'loginwall');
    final lwList = ((lwCfg['protectedScreens'] as List?) ?? []).whereType<String>().toList();
    final lockActive = lwCfg['enabled'] == true && !unlocked && (lwList.isEmpty || lwList.contains(current));

    Widget appScaffold = PopScope(
      canPop: history.length <= 1,
      onPopInvokedWithResult: (didPop, _) { if (!didPop && history.length > 1) pop(); },
      child: Scaffold(
        key: scaffoldKey,
        drawer: drawerMode && !sb!.drawerFromRight ? sideWidget() : null,
        endDrawer: drawerMode && sb!.drawerFromRight ? sideWidget() : null,
        drawerEnableOpenDragGesture: sb?.get('responsive')['swipe'] != false,
        endDrawerEnableOpenDragGesture: sb?.get('responsive')['swipe'] != false,
        drawerScrimColor: drawerMode
            ? hexColor(sb!.get('responsive')['overlayColor'], Colors.black)
                .withValues(alpha: ((sb.get('responsive')['overlayOpacity'] as num?) ?? 40) / 100)
            : null,
        appBar: appbarText == null
            ? null
            : appBarProps(screen)['style'] == 'glass'
            ? AppBar(
                title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(appbarText, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  if ('${appBarProps(screen)['subtitle'] ?? ''}'.isNotEmpty) Text('${appBarProps(screen)['subtitle']}', style: const TextStyle(fontSize: 12)),
                ]),
                // See-through: the lit background of the design shows behind it.
                backgroundColor: const Color(0x1F94A3B8),
                elevation: 0,
                scrolledUnderElevation: 0,
                shape: const Border(bottom: BorderSide(color: Color(0x4D94A3B8))),
                automaticallyImplyLeading: false,
                leading: history.length > 1
                    ? BackButton(onPressed: pop)
                    : (openDrawer != null ? IconButton(tooltip: 'Open menu', icon: const Icon(Icons.menu), onPressed: openDrawer) : null),
              )
            : appBarProps(screen)['style'] == 'premium'
            ? premiumAppBar(
                props: appBarProps(screen),
                title: appbarText,
                color: widget.primary,
                onBack: history.length > 1 ? pop : null,
                onMenu: openDrawer,
                onCart: appBarProps(screen)['cart'] == true ? () => push('cart') : null,
                onSearch: appBarProps(screen)['search'] == true ? () => push('search') : null,
              )
            : AppBar(
                title: Text(appbarText),
                backgroundColor: widget.primary,
                foregroundColor: Colors.white,
                automaticallyImplyLeading: false,
                leading: history.length > 1
                    ? BackButton(onPressed: pop)
                    : (openDrawer != null ? IconButton(tooltip: 'Open menu', icon: const Icon(Icons.menu), onPressed: openDrawer) : null),
              ),
        body: SafeArea(
          child: _withSide(
            showSide && !drawerMode && sb.behavior != 'static' ? sb : null,
            sideWidget,
            Column(
            children: [
              AnnouncementStrip(cfg: sysMap(widget.app, 'announcement'), onNavigate: push),
              TrustStrip(cfg: sysMap(widget.app, 'trustbar')),
              EcomHeaderBar(
                cfg: sysMap(widget.app, 'ecomheader'),
                onOpenSearch: () => showGlobalSearchModal(context, sysMap(widget.app, 'globalsearch'), screenList, push),
                onOpenCart: () => showCartDrawerSheet(context, sysMap(widget.app, 'cartdrawer'), push),
                onNavigate: push,
              ),
              CategoryStripBar(cfg: sysMap(widget.app, 'categorystrip'), onNavigate: push),
              AppVarsStrip(cfg: sysMap(widget.app, 'appvars')),
              if (behavior == 'fixed') topWidget(),
              if (behavior == 'sticky')
                ClipRect(
                  child: AnimatedAlign(
                    alignment: Alignment.bottomCenter,
                    heightFactor: topbarHidden ? 0 : 1,
                    duration: tb!.duration,
                    curve: Curves.easeOut,
                    child: topWidget(),
                  ),
                ),
              FilterSortBar(
                cfg: sysMap(widget.app, 'filterbar'),
                onOpenFilter: () => showFilterDrawerSheet(context, sysMap(widget.app, 'filterbar')),
              ),
              GlobalSearchTrigger(
                cfg: sysMap(widget.app, 'globalsearch'),
                onOpen: () => showGlobalSearchModal(context, sysMap(widget.app, 'globalsearch'), screenList, push),
              ),
              if (navWidget != null && nav!.position == 'top') navWidget,
              Expanded(
                child: Stack(
                  // Full width always: without this an empty layer below would size the stack, and the screen, to 0.
                  fit: StackFit.expand,
                  children: [
                    Positioned.fill(
                      child: behavior == 'sticky'
                          ? NotificationListener<UserScrollNotification>(onNotification: _onScroll, child: content)
                          : content,
                    ),
                    // No app bar and no top bar: a small button opens the sidebar drawer.
                    if (menuFab)
                      Positioned(
                        top: 8,
                        left: sb!.drawerFromRight ? null : 8,
                        right: sb.drawerFromRight ? 8 : null,
                        child: Material(
                          color: Colors.white,
                          elevation: 3,
                          borderRadius: BorderRadius.circular(12),
                          child: IconButton(tooltip: 'Open menu', icon: const Icon(Icons.menu), onPressed: openDrawer),
                        ),
                      ),
                    if (floatingTop)
                      Positioned(
                        top: tb.floatMargin,
                        left: tb.floatMargin,
                        right: tb.floatMargin,
                        child: KeyedSubtree(key: floatingKey, child: topWidget()),
                      ),
                    if (hasDesignCfg && designCfg['allowToggle'] == true)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Material(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.85),
                          shape: const CircleBorder(),
                          elevation: 2,
                          child: IconButton(
                            tooltip: darkMode ? 'Switch to light mode' : 'Switch to dark mode',
                            visualDensity: VisualDensity.compact,
                            icon: Icon(darkMode ? Icons.light_mode : Icons.dark_mode, size: 18),
                            onPressed: () => setState(() => darkMode = !darkMode),
                          ),
                        ),
                      ),
                    FloatingFabLayer(cfg: sysMap(widget.app, 'fab'), onNavigate: push),
                    if (navWidget != null && nav!.position == 'floating')
                      Positioned(left: nav.margin, right: nav.margin, bottom: nav.margin, child: navWidget),
                  ],
                ),
              ),
              MiniMusicDock(cfg: sysMap(widget.app, 'minibar'), onNavigate: push),
              BottomCartStrip(cfg: sysMap(widget.app, 'cartbar'), screenId: current, onNavigate: push),
              QuickContactStrip(cfg: sysMap(widget.app, 'quickcontact')),
              GlobalFooterBar(cfg: sysMap(widget.app, 'footer'), device: device, onNavigate: push),
              if (navWidget != null && nav!.position == 'bottom') navWidget,
            ],
          ),
          ),
        ),
      ),
    );

    if (hasDesignCfg) {
      appScaffold = Theme(
        data: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: widget.primary,
            primary: widget.primary,
            brightness: darkMode ? Brightness.dark : Brightness.light,
          ),
          useMaterial3: true,
        ),
        child: appScaffold,
      );
    }

    // A glass design: every screen is see-through over one lit background.
    final glass = glassDesignOf(designCfg['backdrop']);
    if (glass != null) {
      final theme = ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: widget.primary, primary: widget.primary, brightness: glass['dark'] == true ? Brightness.dark : Brightness.light),
        useMaterial3: true,
      );
      appScaffold = GlassBackdrop(
        design: glass,
        child: Theme(
          data: theme.copyWith(
            scaffoldBackgroundColor: Colors.transparent,
            appBarTheme: AppBarTheme(foregroundColor: glassHex(glass['ink'])),
          ),
          child: appScaffold,
        ),
      );
    }

    return Stack(
      children: [
        appScaffold,
        if (lockActive)
          Positioned.fill(
            child: LoginWallGateOverlay(cfg: lwCfg, onUnlock: () => setState(() => unlocked = true)),
          ),
        if (showOnboarding)
          Positioned.fill(
            child: OnboardingGateOverlay(cfg: sysMap(widget.app, 'onboarding'), onDone: () => setState(() => showOnboarding = false)),
          ),
        if (showSplash)
          Positioned.fill(
            child: SplashGateOverlay(cfg: sysMap(widget.app, 'splash'), onDone: () => setState(() => showSplash = false)),
          ),
      ],
    );
  }

  /// Puts a fixed / sticky / floating sidebar beside the app's main column.
  Widget _withSide(SidebarConfig? sb, Widget Function({bool shrink}) side, Widget main) {
    if (sb == null) return main;
    Widget panel;
    switch (sb.behavior) {
      case 'sticky':
        panel = Align(alignment: Alignment.topCenter, child: side(shrink: true));
        break;
      case 'floating':
        panel = Padding(padding: EdgeInsets.all(sb.floatMargin), child: side());
        break;
      default:
        panel = side();
    }
    final kids = [panel, Expanded(child: main)];
    return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: sb.position == 'right' ? kids.reversed.toList() : kids);
  }
}
