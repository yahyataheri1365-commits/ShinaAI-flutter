import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_state.dart';
import 'topbar.dart' show uploadProvider;

/// Navbar rendered from app.json "navbar". Mirrors web/src/NavbarPreview.jsx.

Color hexColor(dynamic v, Color fallback) {
  if (v == 'transparent') return Colors.transparent;
  if (v is! String || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(v)) return fallback;
  return Color(int.parse('FF${v.substring(1)}', radix: 16));
}

double _d(dynamic v, double fallback) => v is num ? v.toDouble() : fallback;
Map<String, dynamic> _m(dynamic v) => v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

const navIcons = <String, IconData>{
  'home': Icons.home_outlined,
  'search': Icons.search,
  'heart': Icons.favorite_border,
  'person': Icons.person_outline,
  'settings': Icons.settings_outlined,
  'cart': Icons.shopping_cart_outlined,
  'bell': Icons.notifications_none,
  'chat': Icons.chat_bubble_outline,
  'menu': Icons.menu,
  'star': Icons.star_border,
  'calendar': Icons.calendar_today_outlined,
  'location': Icons.location_on_outlined,
  'info': Icons.info_outline,
  'list': Icons.list,
  'camera': Icons.camera_alt_outlined,
  'mail': Icons.mail_outline,
  'dashboard': Icons.dashboard_outlined,
  'users': Icons.group_outlined,
  'chart': Icons.bar_chart,
  'wallet': Icons.account_balance_wallet_outlined,
  'file': Icons.description_outlined,
  'folder': Icons.folder_outlined,
  'box': Icons.inventory_2_outlined,
  'truck': Icons.local_shipping_outlined,
  'help': Icons.help_outline,
  'logout': Icons.logout,
  'lock': Icons.lock_outline,
  'globe': Icons.public,
  'tag': Icons.sell_outlined,
  'grid': Icons.grid_view,
  'book': Icons.menu_book_outlined,
  'briefcase': Icons.work_outline,
  // Food & Dining
  'utensils': Icons.restaurant_outlined,
  'pizza': Icons.local_pizza_outlined,
  'coffee': Icons.coffee_outlined,
  'burger': Icons.lunch_dining_outlined,
  'cake': Icons.cake_outlined,
  'apple': Icons.eco_outlined,
  'leaf': Icons.spa_outlined,
  'cup-soda': Icons.local_drink_outlined,
  'ice-cream': Icons.icecream_outlined,
  'wine': Icons.wine_bar_outlined,
  // Health & Clinic
  'stethoscope': Icons.medical_services_outlined,
  'pill': Icons.medication_outlined,
  'heart-pulse': Icons.monitor_heart_outlined,
  'syringe': Icons.vaccines_outlined,
  'thermometer': Icons.thermostat_outlined,
  'bandage': Icons.healing_outlined,
  'activity': Icons.show_chart,
  'cross-medical': Icons.local_hospital_outlined,
  // Fitness & Sports
  'dumbbell': Icons.fitness_center_outlined,
  'run': Icons.directions_run,
  'flame': Icons.local_fire_department_outlined,
  'timer': Icons.timer_outlined,
  'bicycle': Icons.pedal_bike_outlined,
  'shoe': Icons.directions_walk,
  'zap': Icons.bolt_outlined,
  'award': Icons.emoji_events_outlined,
  // Travel & Auto
  'plane': Icons.flight_outlined,
  'hotel': Icons.hotel_outlined,
  'map': Icons.map_outlined,
  'passport': Icons.badge_outlined,
  'suitcase': Icons.luggage_outlined,
  'compass': Icons.explore_outlined,
  'ticket': Icons.confirmation_number_outlined,
  'train': Icons.train_outlined,
  'car': Icons.directions_car_outlined,
  // Shop & Commerce
  'shopping-bag': Icons.shopping_bag_outlined,
  'percent': Icons.percent,
  'gift': Icons.card_giftcard_outlined,
  'credit-card': Icons.credit_card_outlined,
  'barcode': Icons.qr_code_scanner,
  'store': Icons.storefront_outlined,
  'sparkles': Icons.auto_awesome_outlined,
  'badge-check': Icons.verified_outlined,
  // Education
  'graduation': Icons.school_outlined,
  'pencil': Icons.edit_outlined,
  'clock': Icons.access_time_outlined,
  'trophy': Icons.emoji_events_outlined,
  'bookmark': Icons.bookmark_border,
  'lightbulb': Icons.lightbulb_outline,
  'microscope': Icons.science_outlined,
  'calculator': Icons.calculate_outlined,
  // Real Estate
  'building': Icons.apartment_outlined,
  'key': Icons.vpn_key_outlined,
  'bed': Icons.bed_outlined,
  'bath': Icons.bathtub_outlined,
  'ruler': Icons.straighten_outlined,
  'sofa': Icons.chair_outlined,
  'trees': Icons.park_outlined,
  'shield-check': Icons.verified_user_outlined,
  // Finance
  'bank': Icons.account_balance_outlined,
  'trending-up': Icons.trending_up,
  'piggy-bank': Icons.savings_outlined,
  'receipt': Icons.receipt_long_outlined,
  'coins': Icons.monetization_on_outlined,
  'pie-chart': Icons.pie_chart_outline,
  'dollar': Icons.attach_money,
  'qr-code': Icons.qr_code_2,
  // Social & Media
  'share': Icons.share_outlined,
  'thumbs-up': Icons.thumb_up_outlined,
  'video': Icons.videocam_outlined,
  'music': Icons.music_note_outlined,
  'mic': Icons.mic_none,
  'headphones': Icons.headphones_outlined,
  'radio': Icons.radio_outlined,
  'film': Icons.movie_outlined,
  'tv': Icons.tv_outlined,
  'message-plus': Icons.add_comment_outlined,
  'at-sign': Icons.alternate_email,
  'smile': Icons.sentiment_satisfied_alt,
  // General & Extended Domains
  'check': Icons.check,
  'close': Icons.close,
  'plus': Icons.add,
  'filter': Icons.filter_list,
  'download': Icons.download_outlined,
  'upload': Icons.upload_outlined,
  'eye': Icons.visibility_outlined,
  'phone': Icons.phone_outlined,
  'sun': Icons.wb_sunny_outlined,
  'moon': Icons.dark_mode_outlined,
  'wifi': Icons.wifi,
  'battery': Icons.battery_charging_full,
  'bluetooth': Icons.bluetooth,
  'paw': Icons.pets_outlined,
  'sprout': Icons.eco_outlined,
  'tractor': Icons.agriculture_outlined,
  'scale': Icons.gavel_outlined,
  'sparkles-star': Icons.stars_outlined,
  'send': Icons.send_outlined,
};

const fontWeights = <int, FontWeight>{
  400: FontWeight.w400, 500: FontWeight.w500, 600: FontWeight.w600, 700: FontWeight.w700, 800: FontWeight.w800,
};

class NavbarConfig {
  NavbarConfig(this.json);
  final Map<String, dynamic> json;

  Map<String, dynamic> get size => _m(json['size']);
  Map<String, dynamic> get background => _m(json['background']);
  Map<String, dynamic> get border => _m(json['border']);
  Map<String, dynamic> get shadow => _m(json['shadow']);
  Map<String, dynamic> get layout => _m(json['layout']);
  Map<String, dynamic> get item => _m(json['item']);
  Map<String, dynamic> get icon => _m(json['icon']);
  Map<String, dynamic> get badge => _m(json['badge']);
  Map<String, dynamic> get visibility => _m(json['visibility']);
  List<Map<String, dynamic>> get items => ((json['items'] as List?) ?? []).map(_m).toList();

  String get position => (json['position'] as String?) ?? 'bottom';
  String get animation => (json['animation'] as String?) ?? 'fade';
  String get indicator => (json['indicator'] as String?) ?? 'pill';
  bool get vertical => layout['direction'] == 'vertical';
  double get height => _d(size['height'], 64);
  double get margin => _d(size['margin'], 0);

  static String deviceFor(double width) => width < 600 ? 'mobile' : (width < 1024 ? 'tablet' : 'desktop');

  bool visibleOn(String screenId, double screenWidth) {
    if (json['enabled'] != true || items.isEmpty) return false;
    final devices = (visibility['devices'] as List?) ?? const ['mobile', 'tablet', 'desktop'];
    if (!devices.contains(deviceFor(screenWidth))) return false;
    final screens = visibility['screens'];
    return screens == 'all' || (screens is List && screens.contains(screenId));
  }

  /// Space the floating navbar covers, so content can scroll clear of it.
  double get floatingInset => position == 'floating' ? height + margin * 2 + 16 : 0;
}

class AppNavbar extends StatelessWidget {
  const AppNavbar({super.key, required this.config, required this.activeScreen, required this.onTap});
  final NavbarConfig config;
  final String activeScreen;
  final void Function(String screenId) onTap;

  @override
  Widget build(BuildContext context) {
    final c = config;
    final bg = c.background;
    final border = c.border;
    final shadow = c.shadow;
    final radius = _d(border['radius'], 0);
    final borderWidth = _d(border['width'], 0);

    Gradient? gradient;
    if (bg['type'] == 'gradient') {
      final g = _m(bg['gradient']);
      // CSS angle: 0deg points up, 90deg points right.
      final a = _d(g['angle'], 90) * math.pi / 180;
      gradient = LinearGradient(
        begin: Alignment(-math.sin(a), math.cos(a)),
        end: Alignment(math.sin(a), -math.cos(a)),
        colors: [hexColor(g['from'], Colors.blue), hexColor(g['to'], Colors.purple)],
      );
    }

    final decoration = BoxDecoration(
      color: bg['type'] == 'solid' ? hexColor(bg['color'], Colors.white) : null,
      gradient: gradient,
      border: borderWidth > 0 ? Border.all(color: hexColor(border['color'], Colors.grey), width: borderWidth) : null,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: shadow['enabled'] == true
          ? [
              BoxShadow(
                color: hexColor(shadow['color'], Colors.black).withValues(alpha: 0.25),
                blurRadius: _d(shadow['blur'], 12),
                spreadRadius: _d(shadow['spread'], 0),
                offset: Offset(0, c.position == 'bottom' ? -2 : 2),
              ),
            ]
          : null,
    );

    final layout = c.layout;
    final equal = layout['spacing'] != 'custom';
    final gap = _d(layout['gap'], 8);
    final align = switch (layout['alignment']) {
      'start' => MainAxisAlignment.start,
      'end' => MainAxisAlignment.end,
      _ => MainAxisAlignment.center,
    };
    final cross = switch (layout['alignment']) {
      'start' => CrossAxisAlignment.start,
      'end' => CrossAxisAlignment.end,
      _ => CrossAxisAlignment.center,
    };

    final children = <Widget>[];
    final items = c.items;
    for (var i = 0; i < items.length; i++) {
      Widget w = _NavItem(config: c, item: items[i], active: items[i]['screen'] == activeScreen, onTap: onTap);
      if (equal && !c.vertical) w = Expanded(child: w);
      if (!equal && i > 0) children.add(SizedBox(width: c.vertical ? 0 : gap, height: c.vertical ? gap : 0));
      children.add(w);
    }

    final content = c.vertical
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: equal ? CrossAxisAlignment.stretch : cross,
            mainAxisAlignment: equal ? MainAxisAlignment.spaceAround : align,
            children: children,
          )
        // IntrinsicHeight: items get equal height, and the bar grows to fit them.
        : IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: equal ? MainAxisAlignment.spaceAround : align,
              children: children,
            ),
          );

    // Height is a minimum: padding + icon + label never get squeezed below their real size.
    final bar = Container(
      constraints: BoxConstraints(minHeight: c.vertical ? 0 : c.height),
      padding: EdgeInsets.all(_d(c.size['padding'], 6)),
      decoration: decoration,
      clipBehavior: radius > 0 ? Clip.antiAlias : Clip.none,
      child: content,
    );

    return Padding(
      padding: EdgeInsets.all(c.position == 'floating' ? 0 : c.margin),
      child: Align(
        alignment: Alignment.center,
        heightFactor: 1,
        child: FractionallySizedBox(widthFactor: _d(c.size['width'], 100) / 100, child: bar),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.config, required this.item, required this.active, required this.onTap});
  final NavbarConfig config;
  final Map<String, dynamic> item;
  final bool active;
  final void Function(String screenId) onTap;

  @override
  Widget build(BuildContext context) {
    final it = config.item;
    final ic = config.icon;
    final anim = config.animation;
    final duration = anim == 'none' ? Duration.zero : const Duration(milliseconds: 250);
    final activeIcon = hexColor(ic['mode'] == 'single' ? ic['color'] : ic['active'], Colors.blue);
    final iconColor = ic['mode'] == 'single'
        ? hexColor(ic['color'], Colors.black87)
        : (active ? activeIcon : hexColor(ic['inactive'], Colors.grey));
    final iconSize = _d(it['iconSize'], 24);
    final label = (item['label'] as String?) ?? '';
    final indicator = config.indicator;

    Widget? iconWidget;
    final custom = item['customIcon'];
    if (custom is String && custom.isNotEmpty) {
      iconWidget = Image(image: uploadProvider(custom), width: iconSize, height: iconSize, fit: BoxFit.contain);
    } else if (navIcons[item['icon']] != null) {
      iconWidget = Icon(navIcons[item['icon']], size: iconSize, color: iconColor);
    }

    if (iconWidget != null) {
      final pill = indicator == 'pill' && active;
      iconWidget = AnimatedContainer(
        duration: duration,
        padding: pill ? const EdgeInsets.symmetric(horizontal: 16, vertical: 4) : EdgeInsets.zero,
        decoration: BoxDecoration(
          color: pill ? activeIcon.withValues(alpha: 0.16) : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Stack(clipBehavior: Clip.none, children: [iconWidget, _badge()]),
      );
    }

    final text = label.isEmpty
        ? null
        : Text(
            label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              height: 1.2,
              fontSize: _d(it['fontSize'], 12),
              fontWeight: fontWeights[it['fontWeight']] ?? FontWeight.w500,
              color: hexColor(active ? it['activeText'] : it['inactiveText'], Colors.black87),
            ),
          );

    final pos = it['iconPosition'] ?? 'top';
    // Icon beside the label in an equal-width item: let the label shrink to "…" instead of overflowing.
    final shrinkLabel = (pos == 'left' || pos == 'right') && config.layout['spacing'] != 'custom' && !config.vertical;
    final parts = <Widget>[
      if (iconWidget != null) iconWidget,
      if (text != null) shrinkLabel ? Flexible(child: text) : text,
    ];
    final ordered = (pos == 'bottom' || pos == 'right') ? parts.reversed.toList() : parts;
    final horizontal = pos == 'left' || pos == 'right';
    final spaced = <Widget>[];
    for (var i = 0; i < ordered.length; i++) {
      if (i > 0) spaced.add(const SizedBox(width: 4, height: 4));
      spaced.add(ordered[i]);
    }
    final inner = horizontal
        ? Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: spaced)
        : Column(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: spaced);

    Color bgColor = hexColor(active ? it['activeBg'] : it['inactiveBg'], Colors.transparent);
    if (indicator == 'background' && active) bgColor = activeIcon.withValues(alpha: 0.14);
    final radius = BorderRadius.circular(_d(it['radius'], 12));

    Widget body = AnimatedContainer(
      duration: duration,
      padding: EdgeInsets.all(_d(it['padding'], 6)),
      decoration: BoxDecoration(color: bgColor, borderRadius: radius),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Real size, never scaled down (a long label is cut with "…" instead).
          Center(child: inner),
          if (active && indicator == 'underline')
            Positioned(
              bottom: -_d(it['padding'], 6),
              left: 0,
              right: 0,
              child: FractionallySizedBox(
                widthFactor: 0.56,
                child: Container(height: 3, decoration: BoxDecoration(color: activeIcon, borderRadius: BorderRadius.circular(2))),
              ),
            ),
          if (active && indicator == 'dot')
            Positioned(
              bottom: -_d(it['padding'], 6) + 1,
              child: Container(width: 5, height: 5, decoration: BoxDecoration(color: activeIcon, shape: BoxShape.circle)),
            ),
        ],
      ),
    );

    if (anim == 'scale') body = AnimatedScale(scale: active ? 1.08 : 1, duration: duration, child: body);

    final screen = item['screen'];
    return Semantics(
      button: true,
      selected: active,
      label: label.isEmpty ? (item['icon'] as String? ?? 'Tab') : label,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: screen is String ? () => onTap(screen) : null,
          child: body,
        ),
      ),
    );
  }

  Widget _badge() {
    final b = _m(item['badge']);
    final type = b['type'] ?? 'none';
    if (type == 'none') return const SizedBox.shrink();
    final pos = (config.badge['position'] as String?) ?? 'top-right';
    final color = hexColor(config.badge['color'], Colors.red);
    final top = pos.startsWith('top');
    final right = pos.endsWith('right');
    final key = b['stateKey'];
    final count = key is String && key.isNotEmpty
        ? ((AppState.instance.resolveValue(key, b['count'] ?? 0) as num?)?.toInt() ?? 0)
        : ((b['count'] as num?)?.toInt() ?? 0);
    if (key is String && key.isNotEmpty && count <= 0 && type != 'dot') return const SizedBox.shrink();
    final child = type == 'dot'
        ? Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
          )
        : Container(
            constraints: const BoxConstraints(minWidth: 17),
            height: 17,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(9)),
            child: Text(count > 99 ? '99+' : '$count',
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
          );
    return Positioned(
      top: top ? -4 : null,
      bottom: top ? null : -4,
      right: right ? -6 : null,
      left: right ? null : -6,
      child: child,
    );
  }
}
