// Multi-language apps. The default language's text is in the components; schema.i18n.strings holds the
// other languages, keyed "<screenId>.<componentId>.<prop>[.<index>[.<sub>]]", "nav.<itemId>", "screen.<screenId>".
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _savedKey = 'app.language';

List<Map<String, dynamic>> appLanguages(Map<String, dynamic> app) {
  final t = app['i18n'];
  if (t is! Map) return const [];
  return ((t['languages'] as List?) ?? []).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
}

/// Copy of the app with every translated text of `lang` put in place.
Map<String, dynamic> localizeApp(Map<String, dynamic> app, String lang) {
  final t = app['i18n'];
  if (t is! Map || lang == t['default']) return app;
  final strings = ((t['strings'] as Map?)?[lang] as Map?)?.cast<String, dynamic>() ?? const {};
  if (strings.isEmpty) return app;
  String? tr(String key) => strings[key] is String && (strings[key] as String).isNotEmpty ? strings[key] as String : null;

  // Lists can hold lists (a menu bar's menus hold items): keys go "<prop>.<index>.<sub>.<index>.<sub>…".
  dynamic deep(dynamic v, String key) {
    if (v is String) return tr(key) ?? v;
    if (v is List) return [for (var i = 0; i < v.length; i++) deep(v[i], '$key.$i')];
    if (v is Map) return {for (final e in v.entries) e.key as String: deep(e.value, '$key.${e.key}')};
    return v;
  }

  dynamic comp(dynamic c, String sid) {
    if (c is! Map) return c;
    final out = Map<String, dynamic>.from(c);
    final id = c['id'];
    final props = (c['props'] as Map?)?.cast<String, dynamic>();
    if (props != null && c['type'] != 'box') {
      final p = Map<String, dynamic>.from(props);
      props.forEach((k, v) {
        final base = '$sid.$id.$k';
        if (v is String) {
          p[k] = tr(base) ?? v;
        } else if (v is List) {
          p[k] = deep(v, base);
        }
      });
      out['props'] = p;
    }
    if (c['children'] is List) out['children'] = [for (final k in c['children'] as List) comp(k, sid)];
    return out;
  }

  final copy = Map<String, dynamic>.from(app);
  copy['screens'] = [
    for (final s in (app['screens'] as List? ?? []))
      if (s is Map)
        {
          ...s.cast<String, dynamic>(),
          'name': tr('screen.${s['id']}') ?? s['name'],
          'components': [for (final c in (s['components'] as List? ?? [])) comp(c, '${s['id']}')],
        },
  ];
  final nav = app['navbar'];
  if (nav is Map && nav['items'] is List) {
    copy['navbar'] = {
      ...nav.cast<String, dynamic>(),
      'items': [for (final it in nav['items'] as List) if (it is Map) {...it.cast<String, dynamic>(), 'label': tr('nav.${it['id']}') ?? it['label']}],
    };
  }
  return copy;
}

/// The language to start with: the one the user picked before, else the phone's (if offered), else the default.
Future<String> startLanguage(Map<String, dynamic> app) async {
  final t = app['i18n'];
  if (t is! Map) return '';
  final codes = appLanguages(app).map((l) => l['code'] as String).toList();
  final saved = (await SharedPreferences.getInstance()).getString(_savedKey);
  if (saved != null && codes.contains(saved)) return saved;
  if (t['autoDetect'] == true) {
    for (final loc in WidgetsBinding.instance.platformDispatcher.locales) {
      final full = loc.countryCode == null ? loc.languageCode : '${loc.languageCode}-${loc.countryCode}';
      if (codes.contains(full)) return full;
      if (codes.contains(loc.languageCode)) return loc.languageCode;
    }
  }
  return (t['default'] as String?) ?? '';
}

Future<void> saveLanguage(String code) async => (await SharedPreferences.getInstance()).setString(_savedKey, code);

/// Lets anything below change the app's language ("Change app language" action).
class LanguageScope extends InheritedWidget {
  const LanguageScope({super.key, required this.language, required this.setLanguage, required super.child});
  final String language;
  final void Function(String code) setLanguage;
  static LanguageScope? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<LanguageScope>();
  @override
  bool updateShouldNotify(LanguageScope old) => old.language != language;
}
