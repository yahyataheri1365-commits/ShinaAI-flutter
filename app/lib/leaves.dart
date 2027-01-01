// Every non-box component: text, image, button… plus media, form, layout widgets, maps, web, phone features.
// Props and defaults match shared/components.js.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'box.dart' show BoxText, applyCase;
import 'charts.dart';
import 'countries.dart';
import 'data.dart';
import 'features/files.dart';
import 'features/videoedit.dart' as videoedit;
import 'features/loopaudio.dart';
import 'features/location.dart';
import 'features/map.dart';
import 'features/notifications.dart';
import 'features/pdf.dart';
import 'features/photo.dart';
import 'features/scanner.dart';
import 'features/share.dart';
import 'features/video.dart';
import 'features/webview.dart';
import 'features/audiorecord.dart';
import 'features/docscan.dart';
import 'features/biometric.dart';
import 'features/bluetooth.dart';
import 'features/nfc.dart';
import 'features/deviceinfo.dart';
import 'features/permissions.dart';
import 'features/contacts.dart';
import 'features/qrgen.dart';
import 'features/deeplink.dart';
import 'forms.dart';
import 'glass.dart';
import 'navbar.dart' show hexColor, navIcons;
import 'richtext.dart';
import 'topbar.dart' show uploadImage;

part 'content_leaves.dart';
part 'video_leaves.dart';
part 'rent_leaves.dart';
part 'piano_leaves.dart';
part 'club_leaves.dart';
part 'ads_leaves.dart';
part 'form_leaves.dart';
part 'chart_leaves.dart';
part 'nav_leaves.dart';
part 'app_leaves.dart';
part 'ecom_leaves.dart';
part 'shop_leaves.dart';
part 'social_leaves.dart';
part 'food_leaves.dart';
part 'money_leaves.dart';
part 'loop_leaves.dart';
part 'coaching_views.dart';
part 'coaching_leaves.dart';
part 'salon_views.dart';
part 'salon_leaves.dart';
part 'glyph.dart';
part 'service_data.dart';
part 'service_leaves.dart';
part 'service_homes.dart';
part 'biz_data.dart';
part 'biz_leaves.dart';
part 'biz_homes.dart';
part 'topup_data.dart';
part 'topup_leaves.dart';
part 'tool_data.dart';
part 'tool_leaves.dart';
part 'tool_homes.dart';
part 'edu_data.dart';
part 'edu_leaves.dart';
part 'edu_homes.dart';
part 'clinic_views.dart';
part 'clinic_leaves.dart';
part 'kinds_data.dart';
part 'kind_top.dart';
part 'gym_views.dart';
part 'gym_leaves.dart';
part 'resto_views.dart';
part 'resto_leaves.dart';
part 'hotel_views.dart';
part 'hotel_leaves.dart';
part 'prop_views.dart';
part 'prop_leaves.dart';
part 'shop_extras.dart';
part 'shop_text.dart';
part 'section_leaves.dart';
part 'pro_leaves.dart';
part 'ui_leaves.dart';
part 'mobile_leaves.dart';
part 'storage_leaves.dart';

/// What leaves need from the screen around them.
class LeafEnv {
  const LeafEnv({required this.onAction, required this.onNavigate, required this.uploads});
  final Future<void> Function(Map<String, dynamic> action) onAction;
  final void Function(String screenId) onNavigate;
  final Map<String, dynamic> uploads;
}

String _s(Map<String, dynamic> p, String k, [String d = '']) => p[k] is String ? p[k] as String : d;
double _d(Map<String, dynamic> p, String k, double d) => (p[k] as num?)?.toDouble() ?? d;
bool _b(Map<String, dynamic> p, String k, bool d) => p[k] is bool ? p[k] as bool : d;
Color? _c(Map<String, dynamic> p, String k) => p[k] is String ? hexColor(p[k], Colors.transparent) : null;
List<String> _strs(Map<String, dynamic> p, String k, List<String> d) => p[k] is List ? (p[k] as List).map((e) => '$e').toList() : d;
List<Map<String, dynamic>> _objs(Map<String, dynamic> p, String k) =>
    p[k] is List ? (p[k] as List).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : const [];
Alignment _align(String a) => a == 'center' ? Alignment.center : a == 'end' ? Alignment.centerRight : Alignment.centerLeft;

/// An image from a link or an upload; a grey placeholder when there's neither.
Widget pictureOf(Map<String, dynamic> item, LeafEnv env, {String urlKey = 'src', String uploadKey = 'srcUpload', BoxFit fit = BoxFit.cover, double? height, double? width}) {
  final up = item[uploadKey];
  if (up is String && up.isNotEmpty) return uploadImage(up, env.uploads, width: width, height: height, fit: fit);
  final url = item[urlKey];
  if (url is String && url.startsWith('http')) {
    return CachedNetworkImage(
      imageUrl: url, fit: fit, height: height, width: width,
      placeholder: (_, __) => Container(color: const Color(0xFFE2E8F0), height: height, width: width),
      errorWidget: (_, __, ___) => _placeholder(height, width),
    );
  }
  return _placeholder(height, width);
}

Widget _placeholder(double? h, double? w) => Container(
      height: h, width: w,
      color: const Color(0xFFE2E8F0),
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined, size: 40, color: Color(0xFF64748B)),
    );

Widget buildLeaf(BuildContext context, Map<String, dynamic> c, LeafEnv env) {
  final p = (c['props'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
  final primary = Theme.of(context).colorScheme.primary;
  switch (c['type']) {
    case 'text':
      return _text(context, {...p, 'text': AppData.instance.fill(_s(p, 'text'))});
    case 'image':
      if (_s(p, 'src').contains('{{') && AppData.instance.fill(_s(p, 'src')).isEmpty) return const SizedBox.shrink(); // this row has no such photo
      return ClipRRect(
        borderRadius: BorderRadius.circular(_d(p, 'radius', 14)),
        child: pictureOf({...p, 'src': AppData.instance.fill(_s(p, 'src'))}, env, height: _d(p, 'height', 180), width: double.infinity, fit: _fit(_s(p, 'fit', 'cover'))),
      );
    case 'button':
      return _button(context, p, env);
    case 'input':
      return _Input(p: p);
    case 'card':
      return Card(
        child: ListTile(
          title: Text(_s(p, 'text')),
          subtitle: _s(p, 'subtitle').isEmpty ? null : Text(_s(p, 'subtitle')),
        ),
      );
    case 'list':
      final items = _strs(p, 'items', const []);
      return Card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ListTile(title: Text(_s(p, 'text'), style: const TextStyle(fontWeight: FontWeight.w600))),
          for (final it in items) ...[const Divider(height: 1), ListTile(title: Text(it))],
        ]),
      );
    case 'spacer':
      return SizedBox(height: _d(p, 'height', 24));
    case 'video':
      return ClipRRect(
        borderRadius: BorderRadius.circular(_d(p, 'radius', 14)),
        child: AppVideo(
          url: _s(p, 'url'), aspect: _aspect(_s(p, 'aspect', '16:9')),
          autoplay: _b(p, 'autoplay', false), loop: _b(p, 'loop', false), muted: _b(p, 'muted', false), controls: _b(p, 'controls', true),
        ),
      );
    case 'carousel':
      return _Carousel(p: p, env: env);
    case 'gallery':
      return _Gallery(p: p, env: env);
    case 'dropdown':
      return _Dropdown(p: p);
    case 'checkbox':
      return _Check(p: p);
    case 'switch':
      return _SwitchRow(p: p);
    case 'datepicker':
      return _DatePicker(p: p);
    case 'rating':
      return _Rating(p: p);
    case 'tabs':
      return _Tabs(p: p);
    case 'accordion':
      return _Accordion(p: p);
    case 'chips':
      return _Chips(p: p);
    case 'progress':
      return _progress(p, primary);
    case 'badge':
      return Align(
        alignment: _align(_s(p, 'align', 'start')),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: _c(p, 'color') ?? const Color(0xFFDC2626), borderRadius: BorderRadius.circular(999)),
          child: Text(_s(p, 'text'), style: TextStyle(color: _c(p, 'textColor') ?? Colors.white, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .4)),
        ),
      );
    case 'map':
      return _map(context, p, primary);
    case 'webview':
      return ClipRRect(
        borderRadius: BorderRadius.circular(_d(p, 'radius', 12)),
        child: SizedBox(height: _d(p, 'height', 420), child: AppWebView(url: _s(p, 'url'))),
      );
    case 'qrscanner':
      return _Scanner(p: p, env: env);
    case 'photo':
      return _Photo(p: p);
    case 'location':
      return _Location(p: p);
    case 'contact':
      return _contact(p, env);
    case 'divider':
      return Padding(
        padding: EdgeInsets.symmetric(vertical: _d(p, 'space', 8)),
        child: Divider(height: _d(p, 'thickness', 1), thickness: _d(p, 'thickness', 1), color: _c(p, 'color') ?? const Color(0xFFE2E8F0),
            indent: _d(p, 'indent', 0), endIndent: _d(p, 'indent', 0)),
      );
    case 'icon':
      final size = _d(p, 'size', 40);
      final color = _c(p, 'color') ?? primary;
      final bg = _c(p, 'background');
      Widget icon = Icon(navIcons[_s(p, 'icon', 'star')] ?? Icons.star_border, size: size, color: color);
      if (bg != null) icon = Container(padding: EdgeInsets.all(size * .35), decoration: BoxDecoration(color: bg, shape: BoxShape.circle), child: icon);
      return Align(alignment: _align(_s(p, 'align', 'center')), child: icon);
    case 'avatar':
      return _avatar(p, env, primary);
    default:
      final type = '${c['type']}';
      return _navLeaf(context, type, p, env, primary) ?? _contentLeaf(context, type, p, env, primary) ?? _formLeaf(context, type, p, env, primary) ?? _chartLeaf(context, type, p, env, primary) ?? _appLeaf(context, type, p, env, primary) ?? _sectionLeaf(context, type, p, env, primary) ?? _proLeaf(context, type, p, env, primary) ?? _ecomLeaf(context, type, p, env, primary) ?? _shopLeaf(context, type, p, env, primary) ?? _socialLeaf(context, type, p, env, primary) ?? _foodLeaf(context, type, p, env, primary) ?? _moneyLeaf(context, type, p, env, primary) ?? _loopLeaf(context, type, p, env, primary) ?? _hotelLeaf(context, type, p, env, primary) ?? _propLeaf(context, type, p, env, primary) ?? _restoLeaf(context, type, p, env, primary) ?? _gymLeaf(context, type, p, env, primary) ?? _clinicLeaf(context, type, p, env, primary) ?? _salonLeaf(context, type, p, env, primary) ?? _serviceLeaf(context, type, p, env, primary) ?? _adsLeaf(context, type, p, env) ?? _bizLeaf(context, type, p, env, primary) ?? _topupLeaf(context, type, p, env, primary) ?? _toolLeaf(context, type, p, env, primary) ?? _eduLeaf(context, type, p, env, primary) ?? _coachingLeaf(context, type, p, env, primary) ?? _uiLeaf(context, type, p, env, primary) ?? _mobileLeaf(context, type, p, env, primary) ?? _storageLeaf(context, type, p, env, primary) ?? const SizedBox.shrink();
  }
}

BoxFit _fit(String f) => f == 'contain' ? BoxFit.contain : f == 'fill' ? BoxFit.fill : BoxFit.cover;

double _aspect(String a) {
  final parts = a.split(':');
  if (parts.length != 2) return 16 / 9;
  final w = double.tryParse(parts[0]) ?? 16, h = double.tryParse(parts[1]) ?? 9;
  return h == 0 ? 16 / 9 : w / h;
}

Widget _text(BuildContext context, Map<String, dynamic> p) {
  // Inside a box, text takes the box's typography (font, size, colour, align…); its own settings win.
  final bt = BoxText.of(context);
  const styles = {
    'title': TextStyle(fontSize: 22, height: 1.3, fontWeight: FontWeight.w700),
    'subtitle': TextStyle(fontSize: 18, height: 1.4, fontWeight: FontWeight.w600),
    'caption': TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF64748B)),
    'body': TextStyle(fontSize: 16, height: 1.5),
  };
  var style = (styles[_s(p, 'style', 'body')] ?? styles['body']!).merge(bt?.style);
  final size = p['size'];
  if (size is num) style = style.copyWith(fontSize: size.toDouble());
  if (p['bold'] == true) style = style.copyWith(fontWeight: FontWeight.w700);
  final color = _c(p, 'color');
  if (color != null) style = style.copyWith(color: color);
  final a = _s(p, 'align', 'left');
  final align = a == 'center' ? TextAlign.center : a == 'right' ? TextAlign.right : a == 'justify' ? TextAlign.justify : (bt?.align);
  return Text(
    applyCase(_s(p, 'text'), bt?.transform),
    style: style,
    textAlign: align,
    maxLines: bt?.ellipsis == true ? 1 : null,
    overflow: bt?.ellipsis == true ? TextOverflow.ellipsis : null,
  );
}

Widget _button(BuildContext context, Map<String, dynamic> p, LeafEnv env) {
  final action = p['action'];
  final target = action is Map ? action['screen'] : null;
  if (target is String && !AppData.instance.mayOpen(target)) return const SizedBox.shrink(); // for another role
  VoidCallback? onTap;
  if (action is Map) {
    final a = action.cast<String, dynamic>();
    if (a['type'] == 'navigate' && a['screen'] is String) {
      onTap = () => env.onNavigate(a['screen'] as String); // older projects
    } else if (a['type'] != 'none') {
      onTap = () => env.onAction(a);
    }
  }
  onTap ??= () {};
  final label = Text(_s(p, 'text', 'Button'));
  final iconData = navIcons[_s(p, 'icon')];
  final icon = iconData == null ? null : Icon(iconData);
  final Widget btn;
  switch (_s(p, 'variant', 'filled')) {
    case 'outlined':
      btn = icon == null ? OutlinedButton(onPressed: onTap, child: label) : OutlinedButton.icon(onPressed: onTap, icon: icon, label: label);
      break;
    case 'tonal':
      btn = icon == null ? FilledButton.tonal(onPressed: onTap, child: label) : FilledButton.tonalIcon(onPressed: onTap, icon: icon, label: label);
      break;
    case 'text':
      btn = icon == null ? TextButton(onPressed: onTap, child: label) : TextButton.icon(onPressed: onTap, icon: icon, label: label);
      break;
    default:
      btn = icon == null ? FilledButton(onPressed: onTap, child: label) : FilledButton.icon(onPressed: onTap, icon: icon, label: label);
  }
  return SizedBox(height: 50, child: btn);
}

/// A text field that save / login buttons can read (see data.dart).
class _Input extends StatefulWidget {
  const _Input({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_Input> createState() => _InputState();
}

class _InputState extends State<_Input> {
  final controller = TextEditingController();
  late int form = AppData.instance.formVersion;

  @override
  void initState() {
    super.initState();
    // Scrolled out of view and back, or editing a row: start with that value.
    controller.text = '${AppData.instance.startValue(fieldName(widget.p)) ?? ''}';
    AppData.instance.addListener(_onData);
    _register();
  }

  @override
  void didUpdateWidget(_Input old) {
    super.didUpdateWidget(old);
    _register();
  }

  @override
  void dispose() {
    AppData.instance.removeListener(_onData);
    controller.dispose();
    super.dispose();
  }

  void _onData() {
    if (form == AppData.instance.formVersion) return;
    setState(() => form = AppData.instance.formVersion);
    controller.clear();
    _register();
  }

  String? _check(String? v) {
    final p = widget.p;
    return validateValue(v,
        required: _b(p, 'required', false), validate: _s(p, 'validate', 'none'), minLength: _d(p, 'minLength', 0).round(), maxLength: _d(p, 'maxLength', 0).round(), errorText: _s(p, 'errorText'));
  }

  void _register() => AppData.instance.put(fieldName(widget.p), controller.text, () => _check(controller.text));

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final kb = _s(p, 'keyboard', 'text');
    const types = {'number': TextInputType.number, 'email': TextInputType.emailAddress, 'phone': TextInputType.phone, 'multiline': TextInputType.multiline};
    final label = _s(p, 'label');
    final required = _b(p, 'required', false);
    final maxLength = _d(p, 'maxLength', 0).round();
    // Checks itself once the user has typed (required, email, phone, length…).
    return TextFormField(
      key: ValueKey(form),
      controller: controller,
      onChanged: (_) => _register(),
      keyboardType: types[kb] ?? TextInputType.text,
      obscureText: kb == 'password',
      minLines: kb == 'multiline' ? 3 : 1,
      maxLines: kb == 'multiline' ? 6 : 1,
      inputFormatters: maxLength > 0 ? [LengthLimitingTextInputFormatter(maxLength)] : null,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: _check,
      decoration: InputDecoration(
        labelText: label.isEmpty ? null : (required ? '$label *' : label),
        hintText: _s(p, 'placeholder'),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

Widget _progress(Map<String, dynamic> p, Color primary) {
  final v = (_d(p, 'value', 60) / 100).clamp(0.0, 1.0);
  final color = _c(p, 'color') ?? primary;
  final label = _s(p, 'label');
  final show = _b(p, 'showValue', true);
  if (_s(p, 'style', 'bar') == 'circle') {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: 84, height: 84,
        child: Stack(fit: StackFit.expand, children: [
          CircularProgressIndicator(value: v, strokeWidth: 8, color: color, backgroundColor: color.withValues(alpha: .15), strokeCap: StrokeCap.round),
          if (show) Center(child: Text('${(v * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18))),
        ]),
      ),
      if (label.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(label)),
    ]);
  }
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
    if (label.isNotEmpty || show)
      Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500))),
          if (show) Text('${(v * 100).round()}%', style: TextStyle(color: color, fontWeight: FontWeight.w700)),
        ]),
      ),
    ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: v, minHeight: 10, color: color, backgroundColor: color.withValues(alpha: .15))),
  ]);
}

Widget _map(BuildContext context, Map<String, dynamic> p, Color primary) {
  final lat = _d(p, 'lat', 28.6139), lng = _d(p, 'lng', 77.209);
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
    ClipRRect(
      borderRadius: BorderRadius.circular(_d(p, 'radius', 14)),
      child: SizedBox(
        height: _d(p, 'height', 240),
        child: AppMap(lat: lat, lng: lng, zoom: _d(p, 'zoom', 14), marker: _b(p, 'marker', true), label: _s(p, 'markerLabel'), color: primary),
      ),
    ),
    if (_b(p, 'directions', true))
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: OutlinedButton.icon(
          onPressed: () => launchUrl(Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng'), mode: LaunchMode.externalApplication),
          icon: const Icon(Icons.directions_outlined),
          label: const Text('Get directions'),
        ),
      ),
  ]);
}

Widget _contact(Map<String, dynamic> p, LeafEnv env) {
  final phone = _s(p, 'phone'), email = _s(p, 'email'), msg = _s(p, 'message');
  final buttons = <Widget>[];
  void add(bool on, IconData icon, String label, Map<String, dynamic> a, Color color) {
    if (!on) return;
    buttons.add(FilledButton.icon(
      style: FilledButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white),
      onPressed: () => env.onAction(a),
      icon: Icon(icon, size: 18),
      label: Text(label),
    ));
  }
  add(_b(p, 'whatsapp', true) && phone.isNotEmpty, Icons.chat_outlined, 'WhatsApp', {'type': 'whatsapp', 'value': phone, 'message': msg}, const Color(0xFF16A34A));
  add(_b(p, 'call', true) && phone.isNotEmpty, Icons.call_outlined, 'Call', {'type': 'call', 'value': phone}, const Color(0xFF2563EB));
  add(_b(p, 'sms', false) && phone.isNotEmpty, Icons.sms_outlined, 'SMS', {'type': 'sms', 'value': phone, 'message': msg}, const Color(0xFF7C3AED));
  add(_b(p, 'mail', true) && email.isNotEmpty, Icons.mail_outline, 'Email', {'type': 'email', 'value': email, 'message': msg}, const Color(0xFFEA580C));
  add(_b(p, 'share', true), Icons.share_outlined, 'Share', {'type': 'share', 'message': msg}, const Color(0xFF475569));
  if (buttons.isEmpty) return const SizedBox.shrink();
  return Wrap(spacing: 8, runSpacing: 8, children: buttons);
}

Widget _avatar(Map<String, dynamic> p, LeafEnv env, Color primary) {
  final size = _d(p, 'size', 64);
  final name = _s(p, 'name');
  final initials = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(2).map((w) => w[0].toUpperCase()).join();
  final color = _c(p, 'color') ?? primary;
  final hasPic = (p['imageUpload'] is String && (p['imageUpload'] as String).isNotEmpty) || _s(p, 'imageUrl').startsWith('http');
  final radius = _s(p, 'shape', 'circle') == 'circle' ? size / 2 : size * .22;
  Widget pic = ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: SizedBox(
      width: size, height: size,
      child: hasPic
          ? pictureOf(p, env, urlKey: 'imageUrl', uploadKey: 'imageUpload', width: size, height: size)
          : ColoredBox(color: color, child: Center(child: Text(initials, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: size * .38)))),
    ),
  );
  if (_b(p, 'showName', false) && name.isNotEmpty) {
    pic = Row(mainAxisSize: MainAxisSize.min, children: [pic, const SizedBox(width: 12), Flexible(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)))]);
  }
  return Align(alignment: _align(_s(p, 'align', 'center')), child: pic);
}

/* ---------------- stateful widgets ---------------- */

class _Carousel extends StatefulWidget {
  const _Carousel({required this.p, required this.env});
  final Map<String, dynamic> p;
  final LeafEnv env;
  @override
  State<_Carousel> createState() => _CarouselState();
}

class _CarouselState extends State<_Carousel> {
  final pc = PageController();
  Timer? timer;
  int page = 0;

  @override
  void initState() { super.initState(); _schedule(); }

  @override
  void didUpdateWidget(_Carousel old) { super.didUpdateWidget(old); _schedule(); }

  void _schedule() {
    timer?.cancel();
    final n = _objs(widget.p, 'images').length;
    if (!_b(widget.p, 'autoplay', true) || n < 2) return;
    timer = Timer.periodic(Duration(milliseconds: (_d(widget.p, 'interval', 4) * 1000).round()), (_) {
      if (!pc.hasClients) return;
      pc.animateToPage((page + 1) % n, duration: const Duration(milliseconds: 450), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() { timer?.cancel(); pc.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final imgs = _objs(widget.p, 'images');
    if (imgs.isEmpty) return const SizedBox.shrink();
    final h = _d(widget.p, 'height', 200);
    return ClipRRect(
      borderRadius: BorderRadius.circular(_d(widget.p, 'radius', 14)),
      child: SizedBox(
        height: h,
        child: Stack(children: [
          PageView.builder(
            controller: pc,
            itemCount: imgs.length,
            onPageChanged: (i) => setState(() => page = i),
            itemBuilder: (_, i) {
              final cap = _s(imgs[i], 'caption');
              return Stack(fit: StackFit.expand, children: [
                pictureOf(imgs[i], widget.env, height: h, width: double.infinity),
                if (cap.isNotEmpty)
                  Positioned(
                    left: 0, right: 0, bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 28, 14, 26),
                      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black54])),
                      child: Text(cap, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16)),
                    ),
                  ),
              ]);
            },
          ),
          if (_b(widget.p, 'dots', true) && imgs.length > 1)
            Positioned(
              left: 0, right: 0, bottom: 8,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 0; i < imgs.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == page ? 18 : 7, height: 7,
                    decoration: BoxDecoration(color: i == page ? Colors.white : Colors.white54, borderRadius: BorderRadius.circular(9)),
                  ),
              ]),
            ),
        ]),
      ),
    );
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery({required this.p, required this.env});
  final Map<String, dynamic> p;
  final LeafEnv env;

  @override
  Widget build(BuildContext context) {
    final imgs = _objs(p, 'images');
    final cols = _d(p, 'columns', 3).round().clamp(2, 4);
    final gap = _d(p, 'gap', 6);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: imgs.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, mainAxisSpacing: gap, crossAxisSpacing: gap),
      itemBuilder: (context, i) => GestureDetector(
        onTap: _b(p, 'fullscreen', true) ? () => _open(context, imgs, i) : null,
        child: ClipRRect(borderRadius: BorderRadius.circular(_d(p, 'radius', 8)), child: pictureOf(imgs[i], env)),
      ),
    );
  }

  void _open(BuildContext context, List<Map<String, dynamic>> imgs, int start) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
        body: PageView.builder(
          controller: PageController(initialPage: start),
          itemCount: imgs.length,
          itemBuilder: (_, i) => Column(children: [
            Expanded(child: InteractiveViewer(child: Center(child: pictureOf(imgs[i], env, fit: BoxFit.contain)))),
            if (_s(imgs[i], 'caption').isNotEmpty)
              Padding(padding: const EdgeInsets.all(16), child: Text(_s(imgs[i], 'caption'), style: const TextStyle(color: Colors.white))),
          ]),
        ),
      ),
    ));
  }
}

class _Dropdown extends StatefulWidget {
  const _Dropdown({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_Dropdown> createState() => _DropdownState();
}

/// A form widget whose value a save action can read, when it has a "Database field".
mixin _Bound<T extends StatefulWidget> on State<T> {
  Map<String, dynamic> get props;
  Object get fieldValue;
  void restore(Object? v); // null = the starting value
  late int _form = AppData.instance.formVersion;

  String get bound => boundName(props['field']);
  void commit() => AppData.instance.put(bound, fieldValue);

  @override
  void initState() {
    super.initState();
    _form = AppData.instance.formVersion;
    restore(AppData.instance.startValue(bound));
    AppData.instance.addListener(_sync);
    commit();
  }

  @override
  void didUpdateWidget(T old) {
    super.didUpdateWidget(old);
    commit();
  }

  @override
  void dispose() {
    AppData.instance.removeListener(_sync);
    super.dispose();
  }

  void _sync() {
    if (_form == AppData.instance.formVersion || bound.isEmpty) return;
    _form = AppData.instance.formVersion;
    setState(() => restore(null));
    commit();
  }

  void change(VoidCallback update) {
    setState(update);
    commit();
  }
}

class _DropdownState extends State<_Dropdown> with _Bound<_Dropdown> {
  String? chosen;
  List<Map<String, String>> rows = const []; // choices from a list API
  int seen = -1;
  @override
  Map<String, dynamic> get props => widget.p;
  @override
  Object get fieldValue => chosen ?? '';
  @override
  void restore(Object? v) => chosen = v == null ? null : '$v';

  String get from => _s(widget.p, 'optionsFrom');

  @override
  void initState() {
    super.initState();
    if (from.isEmpty) return;
    AppData.instance.addListener(_loadRows);
    _loadRows();
  }

  @override
  void dispose() {
    AppData.instance.removeListener(_loadRows);
    super.dispose();
  }

  Future<void> _loadRows() async {
    final data = AppData.instance;
    final api = data.apiFor(from, 'list');
    if (api == null || !data.hasBackend || seen == data.version) return;
    seen = data.version;
    final links = (api['links'] as List? ?? const []).map((l) => '${l}_').toList();
    try {
      final list = await data.list('${api['name']}', {'limit': '100'});
      if (!mounted) return;
      setState(() {
        rows = [
          for (final r in list)
            {
              'id': '${r['id']}',
              'label': '${r[r.keys.firstWhere((k) => k != 'id' && k != 'createdAt' && k != 'updatedAt' && k != 'mine' && !links.any(k.startsWith), orElse: () => 'id')]}',
            },
        ];
      });
    } on DataError catch (_) {
      // the list on the screen shows connection errors
    }
  }

  @override
  Widget build(BuildContext context) {
    final values = from.isEmpty ? _strs(widget.p, 'options', const []) : [for (final r in rows) r['id']!];
    final labels = from.isEmpty ? values : [for (final r in rows) r['label']!];
    final index = chosen == null ? -1 : values.indexOf(chosen!);
    final label = _s(widget.p, 'label');
    return DropdownButtonFormField<int>(
      key: ValueKey('$_form-${values.length}'),
      initialValue: index < 0 ? null : index,
      isExpanded: true,
      hint: Text(_s(widget.p, 'placeholder', 'Select…')),
      decoration: InputDecoration(labelText: label.isEmpty ? null : label, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
      items: [for (var i = 0; i < labels.length; i++) DropdownMenuItem(value: i, child: Text(labels[i], overflow: TextOverflow.ellipsis))],
      onChanged: (i) => change(() => chosen = i == null ? null : values[i]),
    );
  }
}

class _Check extends StatefulWidget {
  const _Check({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_Check> createState() => _CheckState();
}

class _CheckState extends State<_Check> with _Bound<_Check> {
  bool on = false;
  @override
  Map<String, dynamic> get props => widget.p;
  @override
  Object get fieldValue => on;
  @override
  void restore(Object? v) => on = v == null ? _b(widget.p, 'checked', false) : v == true || v == 'true';
  @override
  Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: CheckboxListTile(
          value: on,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(_s(widget.p, 'label')),
          onChanged: (v) => change(() => on = v ?? false),
        ),
      );
}

class _SwitchRow extends StatefulWidget {
  const _SwitchRow({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_SwitchRow> createState() => _SwitchRowState();
}

class _SwitchRowState extends State<_SwitchRow> with _Bound<_SwitchRow> {
  bool on = true;
  @override
  Map<String, dynamic> get props => widget.p;
  @override
  Object get fieldValue => on;
  @override
  void restore(Object? v) => on = v == null ? _b(widget.p, 'on', true) : v == true || v == 'true';
  @override
  Widget build(BuildContext context) {
    final d = _s(widget.p, 'description');
    return Material(
      type: MaterialType.transparency,
      child: SwitchListTile(
        value: on,
        contentPadding: EdgeInsets.zero,
        title: Text(_s(widget.p, 'label')),
        subtitle: d.isEmpty ? null : Text(d),
        onChanged: (v) => change(() => on = v),
      ),
    );
  }
}

class _DatePicker extends StatefulWidget {
  const _DatePicker({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_DatePicker> createState() => _DatePickerState();
}

class _DatePickerState extends State<_DatePicker> with _Bound<_DatePicker> {
  DateTime? date;
  TimeOfDay? time;

  @override
  Map<String, dynamic> get props => widget.p;
  @override
  String get bound => _s(widget.p, 'mode', 'date') == 'date' ? super.bound : '';
  @override
  Object get fieldValue => date == null ? '' : '${date!.year.toString().padLeft(4, '0')}-${date!.month.toString().padLeft(2, '0')}-${date!.day.toString().padLeft(2, '0')}';
  @override
  void restore(Object? v) {
    date = v == null ? null : DateTime.tryParse('$v');
    time = null;
  }

  Future<void> _pick() async {
    final mode = _s(widget.p, 'mode', 'date');
    if (mode != 'time') {
      final d = await showDatePicker(context: context, initialDate: date ?? DateTime.now(), firstDate: DateTime(1900), lastDate: DateTime(2100));
      if (d == null) return;
      change(() => date = d);
    }
    if (mode != 'date' && mounted) {
      final t = await showTimePicker(context: context, initialTime: time ?? TimeOfDay.now());
      if (t != null) change(() => time = t);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = _s(widget.p, 'mode', 'date');
    final parts = <String>[
      if (date != null) MaterialLocalizations.of(context).formatMediumDate(date!),
      if (time != null) time!.format(context),
    ];
    final label = _s(widget.p, 'label');
    return InkWell(
      onTap: _pick,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label.isEmpty ? null : label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          suffixIcon: Icon(mode == 'time' ? Icons.schedule : Icons.calendar_today_outlined),
        ),
        child: Text(parts.isEmpty ? _s(widget.p, 'placeholder', 'Tap to choose') : parts.join('  ·  '),
            style: parts.isEmpty ? const TextStyle(color: Colors.black45) : null),
      ),
    );
  }
}

class _Rating extends StatefulWidget {
  const _Rating({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_Rating> createState() => _RatingState();
}

class _RatingState extends State<_Rating> {
  double? value;
  @override
  Widget build(BuildContext context) {
    final max = _d(widget.p, 'max', 5).round();
    final v = value ?? _d(widget.p, 'value', 4);
    final size = _d(widget.p, 'size', 28);
    final color = _c(widget.p, 'color') ?? const Color(0xFFF59E0B);
    final editable = _b(widget.p, 'editable', true);
    final label = _s(widget.p, 'label');
    final stars = Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 1; i <= max; i++)
        GestureDetector(
          onTap: editable ? () => setState(() => value = i.toDouble()) : null,
          child: Icon(v >= i ? Icons.star_rounded : v >= i - .5 ? Icons.star_half_rounded : Icons.star_outline_rounded, size: size, color: color),
        ),
    ]);
    return Align(
      alignment: _align(_s(widget.p, 'align', 'start')),
      child: label.isEmpty ? stars : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label), const SizedBox(height: 4), stars]),
    );
  }
}

class _Tabs extends StatefulWidget {
  const _Tabs({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_Tabs> createState() => _TabsState();
}

class _TabsState extends State<_Tabs> {
  int index = 0;
  @override
  Widget build(BuildContext context) {
    final tabs = _objs(widget.p, 'tabs');
    if (tabs.isEmpty) return const SizedBox.shrink();
    if (index >= tabs.length) index = 0;
    final primary = Theme.of(context).colorScheme.primary;
    final pills = _s(widget.p, 'style', 'underline') == 'pills';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (var i = 0; i < tabs.length; i++)
            Padding(
              padding: EdgeInsets.only(right: pills ? 6 : 0),
              child: pills
                  ? ChoiceChip(label: Text(_s(tabs[i], 'label', 'Tab')), selected: i == index, onSelected: (_) => setState(() => index = i))
                  : InkWell(
                      onTap: () => setState(() => index = i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: i == index ? primary : Colors.transparent, width: 2.5))),
                        child: Text(_s(tabs[i], 'label', 'Tab'), style: TextStyle(fontWeight: FontWeight.w600, color: i == index ? primary : Colors.black54)),
                      ),
                    ),
            ),
        ]),
      ),
      if (!pills) const Divider(height: 1),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: Padding(
          key: ValueKey(index),
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(_s(tabs[index], 'body'), style: const TextStyle(fontSize: 15, height: 1.5)),
        ),
      ),
    ]);
  }
}

class _Accordion extends StatefulWidget {
  const _Accordion({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_Accordion> createState() => _AccordionState();
}

class _AccordionState extends State<_Accordion> {
  late final Set<int> open = {if (_b(widget.p, 'firstOpen', true)) 0};
  @override
  Widget build(BuildContext context) {
    final items = _objs(widget.p, 'items');
    final multi = _b(widget.p, 'multiple', false);
    return Container(
      decoration: BoxDecoration(border: Border.all(color: const Color(0xFFE2E8F0)), borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const Divider(height: 1),
          InkWell(
            onTap: () => setState(() {
              if (open.contains(i)) { open.remove(i); } else { if (!multi) open.clear(); open.add(i); }
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(children: [
                Expanded(child: Text(_s(items[i], 'title'), style: const TextStyle(fontWeight: FontWeight.w600))),
                AnimatedRotation(turns: open.contains(i) ? .5 : 0, duration: const Duration(milliseconds: 200), child: const Icon(Icons.expand_more)),
              ]),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.topCenter,
            child: open.contains(i)
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: SizedBox(width: double.infinity, child: Text(_s(items[i], 'body'), style: const TextStyle(color: Color(0xFF475569), height: 1.5))),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ]),
    );
  }
}

class _Chips extends StatefulWidget {
  const _Chips({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_Chips> createState() => _ChipsState();
}

class _ChipsState extends State<_Chips> {
  final Set<int> picked = {0};
  @override
  Widget build(BuildContext context) {
    final items = _strs(widget.p, 'items', const []);
    final mode = _s(widget.p, 'select', 'single');
    final color = _c(widget.p, 'color');
    final chips = [
      for (var i = 0; i < items.length; i++)
        mode == 'none'
            ? Chip(label: Text(items[i]), backgroundColor: color?.withValues(alpha: .12), side: BorderSide.none)
            : FilterChip(
                label: Text(items[i]),
                selected: picked.contains(i),
                showCheckmark: mode == 'multi',
                selectedColor: color?.withValues(alpha: .2),
                onSelected: (v) => setState(() {
                  if (mode == 'single') { picked..clear()..add(i); } else if (v) { picked.add(i); } else { picked.remove(i); }
                }),
              ),
    ];
    if (_b(widget.p, 'scroll', false)) {
      return SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(spacing: 8, children: chips));
    }
    return Wrap(spacing: 8, runSpacing: 8, children: chips);
  }
}

class _Scanner extends StatefulWidget {
  const _Scanner({required this.p, required this.env});
  final Map<String, dynamic> p;
  final LeafEnv env;
  @override
  State<_Scanner> createState() => _ScannerState();
}

class _ScannerState extends State<_Scanner> {
  String? last;

  Future<void> _scan() async {
    final v = await scanCode(context);
    if (v == null || !mounted) return;
    setState(() => last = v);
    final uri = Uri.tryParse(v);
    if (_s(widget.p, 'onResult', 'open') == 'open' && uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
      await widget.env.onAction({'type': 'url', 'url': v});
      return;
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Scanned'),
        content: SelectableText(v),
        actions: [
          TextButton(onPressed: () { Clipboard.setData(ClipboardData(text: v)); Navigator.of(ctx).pop(); }, child: const Text('Copy')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        SizedBox(height: 50, child: FilledButton.icon(onPressed: _scan, icon: const Icon(Icons.qr_code_scanner), label: Text(_s(widget.p, 'text', 'Scan QR code')))),
        if (last != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Last scan: $last', style: const TextStyle(color: Colors.black54), maxLines: 2, overflow: TextOverflow.ellipsis)),
      ]);
}

class _Photo extends StatefulWidget {
  const _Photo({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_Photo> createState() => _PhotoState();
}

class _PhotoState extends State<_Photo> with _Bound<_Photo> {
  Uint8List? bytes;
  String? error;
  String url = ''; // the uploaded photo, when it fills a database field
  bool uploading = false;

  @override
  Map<String, dynamic> get props => widget.p;
  @override
  Object get fieldValue => url;
  @override
  void restore(Object? v) {
    url = v == null ? '' : '$v';
    bytes = null;
  }

  @override
  void commit() => AppData.instance.put(bound, url, () => uploading ? 'The photo is still uploading' : null);

  Future<void> _upload(Uint8List picked) async {
    if (bound.isEmpty) return;
    change(() => uploading = true);
    try {
      final next = await AppData.instance.upload(picked);
      if (mounted) change(() => url = next);
    } on DataError catch (e) {
      if (mounted) setState(() { error = e.message; bytes = null; });
    }
    if (mounted) change(() => uploading = false);
  }

  Future<void> _pick() async {
    var source = _s(widget.p, 'source', 'both');
    if (source == 'both') {
      final s = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(leading: const Icon(Icons.photo_camera_outlined), title: const Text('Take a photo'), onTap: () => Navigator.of(ctx).pop('camera')),
            ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('Choose from gallery'), onTap: () => Navigator.of(ctx).pop('gallery')),
          ]),
        ),
      );
      if (s == null) return;
      source = s;
    }
    try {
      final b = await pickPhoto(source);
      if (b != null && mounted) {
        setState(() { bytes = b; error = null; });
        await _upload(b);
      }
    } catch (_) {
      if (mounted) setState(() => error = "Couldn't open the ${source == 'camera' ? 'camera' : 'gallery'}. Allow access in the phone settings.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = bytes;
    final height = _d(widget.p, 'height', 200);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      if (b == null && url.startsWith('http'))
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: ClipRRect(borderRadius: BorderRadius.circular(14), child: CachedNetworkImage(imageUrl: url, height: height, width: double.infinity, fit: BoxFit.cover)),
        ),
      if (uploading) const Padding(padding: EdgeInsets.only(bottom: 8), child: LinearProgressIndicator()),
      if (b != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Stack(children: [
            ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.memory(b, height: _d(widget.p, 'height', 200), width: double.infinity, fit: BoxFit.cover)),
            Positioned(
              top: 6, right: 6,
              child: IconButton.filledTonal(tooltip: 'Remove photo', onPressed: () => change(() { bytes = null; url = ''; }), icon: const Icon(Icons.close)),
            ),
          ]),
        ),
      SizedBox(
        height: 50,
        child: OutlinedButton.icon(onPressed: _pick, icon: const Icon(Icons.add_a_photo_outlined), label: Text(b == null && url.isEmpty ? _s(widget.p, 'text', 'Add a photo') : 'Change photo')),
      ),
      if (error != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(error!, style: const TextStyle(color: Colors.red))),
    ]);
  }
}

class _Location extends StatefulWidget {
  const _Location({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_Location> createState() => _LocationState();
}

class _LocationState extends State<_Location> {
  (double, double)? pos;
  String? error;
  bool busy = false;

  Future<void> _find() async {
    setState(() { busy = true; error = null; });
    try {
      final p = await currentLocation();
      if (mounted) setState(() => pos = p);
    } catch (e) {
      if (mounted) setState(() => error = e is String ? e : "Couldn't get the location.");
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final at = pos;
    final primary = Theme.of(context).colorScheme.primary;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        height: 50,
        child: FilledButton.tonalIcon(
          onPressed: busy ? null : _find,
          icon: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.my_location),
          label: Text(_s(widget.p, 'text', 'Show my location')),
        ),
      ),
      if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: Colors.red))),
      if (at != null) ...[
        if (_b(widget.p, 'showMap', true) && mapAvailable)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(height: 200, child: AppMap(lat: at.$1, lng: at.$2, zoom: 16, label: 'You are here', color: primary))),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(children: [
            Expanded(child: Text('${at.$1.toStringAsFixed(5)}, ${at.$2.toStringAsFixed(5)}', style: const TextStyle(color: Colors.black54))),
            TextButton.icon(
              onPressed: () => launchUrl(Uri.parse('https://www.google.com/maps/search/?api=1&query=${at.$1},${at.$2}'), mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('Open in Maps'),
            ),
          ]),
        ),
      ],
    ]);
  }
}
