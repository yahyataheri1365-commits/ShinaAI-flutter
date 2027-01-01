// Shared app state: one store that the navbar badge, cart bar, header, texts and buttons all read.
// Mirrors shared/stateEngine.js (the editor preview), so what you see in the editor is what the phone does.
// Scopes: app, screen, local, user, persistent (kept on the phone), session (until the app closes), url, computed, events.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const stateActions = {'setState', 'incrementState', 'toggleState', 'emitEvent'};
const _scopes = {'app', 'screen', 'local', 'user', 'persistent', 'session', 'url', 'computed', 'events', 'vars'};
const _banned = {'__proto__', 'constructor', 'prototype'};
const _persistKey = 'oryqen.state.persist';

Object? _scalar(Object? v) {
  if (v is! String) return v;
  final s = v.trim();
  if (s == 'true') return true;
  if (s == 'false') return false;
  if (RegExp(r'^-?\d+(\.\d+)?$').hasMatch(s)) return num.parse(s);
  if ((s.startsWith('[') && s.endsWith(']')) || (s.startsWith('{') && s.endsWith('}'))) {
    try {
      return jsonDecode(s);
    } catch (_) {
      return v;
    }
  }
  return v;
}

/// How a value shows in text: 3.0 shows as 3, null as nothing.
String stateText(Object? v) {
  if (v == null) return '';
  if (v is double && v.isFinite && v == v.truncateToDouble()) return v.toInt().toString();
  if (v is List || v is Map) return jsonEncode(v);
  return '$v';
}

num _n(Object? v) {
  if (v is num) return v.isNaN ? 0 : v;
  if (v is bool) return v ? 1 : 0;
  if (v is String) return num.tryParse(v.trim()) ?? 0;
  return 0;
}

bool _truthy(Object? v) => v != null && v != false && v != 0 && v != '';

class _Tok {
  _Tok(this.t, this.v);
  final String t; // num, str, op, id
  final Object v;
}

class AppState extends ChangeNotifier {
  AppState._();
  static final instance = AppState._();

  final Map<String, Object?> app = {};
  final Map<String, Object?> persistent = {};
  final Map<String, Object?> session = {};
  Map<String, Object?> computed = {};
  final Map<String, Map<String, Object?>> screenState = {};
  final Map<String, Map<String, Object?>> localState = {};
  Map<String, Object?> user = _guest();
  Map<String, Object?> urlQuery = {};
  Map<String, Object?> urlParams = {};
  String screenId = '';

  List<Map<String, dynamic>> _computedDefs = [];
  List<Map<String, dynamic>> _eventDefs = [];
  final List<Map<String, Object?>> recentEvents = [];
  final Map<String, Set<void Function(Object?)>> _handlers = {};
  String _sig = '';
  SharedPreferences? _prefs;

  static Map<String, Object?> _guest() => {'id': '', 'email': '', 'name': '', 'role': 'guest', 'loggedIn': false, 'tenantId': ''};

  static List<Map<String, dynamic>> _maps(Object? x) =>
      x is List ? x.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : <Map<String, dynamic>>[];

  /// Reads the app's "App memory / variables" settings. Safe to call again: values already changed by the user stay.
  Future<void> configure(Object? cfg) async {
    if (cfg is! Map) return;
    final sig = jsonEncode(cfg);
    if (sig == _sig) return;
    _sig = sig;
    final c = cfg.cast<String, dynamic>();
    for (final v in _maps(c['vars'])) {
      final k = v['key'];
      if (k is String && k.isNotEmpty && !_banned.contains(k) && !app.containsKey(k)) app[k] = _scalar(v['value'] ?? '');
    }
    final sv = c['screenVars'];
    if (sv is Map) {
      sv.forEach((sid, list) {
        if (sid is! String || _banned.contains(sid)) return;
        final bucket = screenState.putIfAbsent(sid, () => {});
        for (final v in _maps(list)) {
          final k = v['key'];
          if (k is String && k.isNotEmpty && !_banned.contains(k) && !bucket.containsKey(k)) bucket[k] = _scalar(v['value'] ?? '');
        }
      });
    }
    final sessDefaults = <String, Object?>{};
    for (final v in _maps(c['sessionVars'])) {
      final k = v['key'];
      if (k is String && k.isNotEmpty && !_banned.contains(k)) sessDefaults[k] = _scalar(v['value'] ?? '');
    }
    sessDefaults.forEach((k, v) => session.putIfAbsent(k, () => v));
    final persistDefaults = <String, Object?>{};
    for (final v in _maps(c['persistentVars'])) {
      final k = v['key'];
      if (k is String && k.isNotEmpty && !_banned.contains(k)) persistDefaults[k] = _scalar(v['value'] ?? '');
    }
    _computedDefs = _maps(c['computedVars']);
    _eventDefs = _maps(c['events']);
    persistDefaults.forEach((k, v) => persistent.putIfAbsent(k, () => v));
    _recompute();
    notifyListeners();
    // What was saved on the phone last time wins over the defaults.
    try {
      _prefs ??= await SharedPreferences.getInstance();
      final raw = _prefs!.getString(_persistKey);
      if (raw != null) {
        final saved = jsonDecode(raw);
        if (saved is Map) {
          saved.forEach((k, v) {
            if (k is String && !_banned.contains(k)) persistent[k] = v;
          });
        }
      }
      _recompute();
      notifyListeners();
    } catch (_) {/* no storage: the defaults stay */}
  }

  void _savePersistent() {
    final p = _prefs;
    if (p == null) return;
    try {
      p.setString(_persistKey, jsonEncode(persistent));
    } catch (_) {}
  }

  // ---- reading ------------------------------------------------------------

  Map<String, Object?> _scopeMap(String name) {
    switch (name) {
      case 'app':
      case 'vars':
        return app;
      case 'user':
        return user;
      case 'persistent':
        return persistent;
      case 'session':
        return session;
      case 'computed':
        return computed;
      case 'screen':
        return screenState[screenId] ?? const {};
      case 'local':
        return localState['_default'] ?? const {};
      case 'url':
        return {'query': urlQuery, 'params': urlParams};
      case 'events':
        return {'last': recentEvents.isEmpty ? null : recentEvents.first, 'recent': recentEvents};
    }
    return const {};
  }

  /// Looks up "cartCount", "app.cartCount", "user.name", "computed.total" ... Returns null when nothing is there.
  Object? lookup(String path, [Map<String, Object?>? computedOverride]) {
    final parts = path.split('.').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return null;
    Object? cur;
    var rest = parts;
    if (_scopes.contains(parts.first) && parts.length > 1) {
      cur = parts.first == 'computed' && computedOverride != null ? computedOverride : _scopeMap(parts.first);
      rest = parts.sublist(1);
    } else {
      cur = app;
    }
    for (final k in rest) {
      if (_banned.contains(k)) return null;
      if (cur is Map) {
        cur = cur[k];
      } else if (cur is List && int.tryParse(k) != null) {
        final i = int.parse(k);
        cur = i >= 0 && i < cur.length ? cur[i] : null;
      } else {
        return null;
      }
    }
    return cur;
  }

  /// Puts live values where a text says {{app.cartCount}} or {{computed.total}}.
  String resolveText(String text) {
    if (!text.contains('{{')) return text;
    return text.replaceAllMapped(RegExp(r'\{\{\s*([\w.]+)\s*\}\}'), (m) => stateText(lookup(m[1]!)));
  }

  Object? resolveValue(String keyOrPath, [Object? fallback = 0]) {
    if (keyOrPath.isEmpty) return fallback;
    final v = lookup(keyOrPath);
    return v != null && v != '' ? v : fallback;
  }

  /// True when {{path}} names something this store owns (so row columns like {{title}} are left alone).
  bool owns(String path) {
    final first = path.split('.').first;
    if (path.contains('.') && _scopes.contains(first)) return true;
    return app.containsKey(path);
  }

  // ---- writing ------------------------------------------------------------

  Object? setState(String scope, String key, Object? value, {String? compId}) {
    if (key.isEmpty || _banned.contains(key)) return null;
    final val = _scalar(value);
    switch (scope) {
      case 'local':
        localState.putIfAbsent(compId ?? '_default', () => {})[key] = val;
        break;
      case 'screen':
        screenState.putIfAbsent(screenId.isEmpty ? '_default' : screenId, () => {})[key] = val;
        break;
      case 'persistent':
        persistent[key] = val;
        _savePersistent();
        break;
      case 'session':
        session[key] = val;
        break;
      case 'user':
        user = {...user, key: val};
        break;
      case 'url':
        urlQuery = {...urlQuery, key: val};
        break;
      default:
        app[key] = val;
    }
    _recompute();
    notifyListeners();
    return val;
  }

  Object? getState(String scope, String key) {
    switch (scope) {
      case 'screen':
        return screenState[screenId.isEmpty ? '_default' : screenId]?[key];
      case 'local':
        return localState['_default']?[key];
      case 'url':
        return urlQuery[key] ?? urlParams[key];
      default:
        return _scopeMap(scope)[key];
    }
  }

  Object? increment(String scope, String key, Object? delta) {
    final cur = _n(getState(scope, key));
    final step = delta == null || delta == '' || (delta is String && num.tryParse(delta.trim()) == null) ? 1 : _n(delta);
    return setState(scope, key, cur + step);
  }

  Object? toggle(String scope, String key) => setState(scope, key, !_truthy(getState(scope, key)));

  void setUser(Map<String, dynamic>? u) {
    final email = u?['email'];
    user = (u != null && email is String && email.isNotEmpty)
        ? {'id': '${u['id'] ?? ''}', 'email': email, 'name': '${u['name'] ?? ''}', 'role': '${u['role'] ?? 'user'}', 'loggedIn': true, 'tenantId': '${u['tenantId'] ?? ''}'}
        : _guest();
    _recompute();
    notifyListeners();
  }

  void setUrl({Map<String, Object?>? query, Map<String, Object?>? params}) {
    if (query != null) urlQuery = query.map((k, v) => MapEntry(k, _scalar(v)));
    if (params != null) urlParams = {...params};
    _recompute();
    notifyListeners();
  }

  void emit(String name, [Object? payload]) {
    recentEvents.insert(0, {'name': name, 'payload': payload, 'at': DateTime.now().millisecondsSinceEpoch});
    if (recentEvents.length > 50) recentEvents.removeRange(50, recentEvents.length);
    for (final r in _eventDefs.where((r) => r['name'] == name && r['targetKey'] is String && (r['targetKey'] as String).isNotEmpty)) {
      final sc = (r['targetScope'] as String?) ?? 'app';
      final key = r['targetKey'] as String;
      final op = r['op'];
      if (op == 'increment') {
        increment(sc, key, r['value']);
      } else if (op == 'toggle') {
        toggle(sc, key);
      } else {
        final v = r['value'];
        setState(sc, key, v != null && v != '' ? v : (payload is Map ? payload['value'] : payload));
      }
    }
    _handlers[name]?.toList().forEach((h) => h(payload));
    _recompute();
    notifyListeners();
  }

  void Function() on(String name, void Function(Object?) fn) {
    _handlers.putIfAbsent(name, () => {}).add(fn);
    return () => _handlers[name]?.remove(fn);
  }

  /// Runs a button action that changes shared state. Returns false when the action is not a state action.
  bool applyAction(Map<String, dynamic> a) {
    final type = a['type'];
    final scope = (a['scope'] as String?) ?? 'app';
    switch (type) {
      case 'setState':
        setState(scope, (a['key'] as String?) ?? 'value', a['value'] ?? '');
        return true;
      case 'incrementState':
        increment(scope, (a['key'] as String?) ?? 'cartCount', a['delta'] ?? a['value']);
        return true;
      case 'toggleState':
        toggle(scope, (a['key'] as String?) ?? 'flag');
        return true;
      case 'emitEvent':
        emit((a['event'] as String?) ?? (a['value'] is String ? a['value'] as String : 'app:event'), {'value': a['value']});
        return true;
    }
    return false;
  }

  void _recompute() {
    final out = <String, Object?>{};
    for (var pass = 0; pass < 2; pass++) {
      for (final c in _computedDefs) {
        final k = c['key'];
        if (k is! String || k.isEmpty || _banned.contains(k)) continue;
        out[k] = evaluate('${c['expr'] ?? ''}', out);
      }
    }
    computed = out;
  }

  // ---- formulas (no eval: a small parser) -----------------------------------

  Object? evaluate(String expr, [Map<String, Object?>? computedNow]) {
    final raw = expr.trim();
    if (raw.isEmpty) return '';
    if (raw.contains('{{')) {
      final single = RegExp(r'^\{\{\s*([\w.]+)\s*\}\}$').firstMatch(raw);
      if (single != null) return lookup(single[1]!, computedNow) ?? '';
      return raw.replaceAllMapped(RegExp(r'\{\{\s*([\w.]+)\s*\}\}'), (m) => stateText(lookup(m[1]!, computedNow)));
    }
    final toks = <_Tok>[];
    final re = RegExp(r'''\s*(?:(\d+(?:\.\d+)?)|("(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*')|(>=|<=|==|!=|&&|\|\|)|([+\-*/%()!><,])|([A-Za-z_][A-Za-z0-9_.]*))''');
    var idx = 0;
    while (idx < raw.length) {
      final m = re.matchAsPrefix(raw, idx);
      if (m == null || m.end == idx) break;
      idx = m.end;
      if (m[1] != null) {
        toks.add(_Tok('num', num.parse(m[1]!)));
      } else if (m[2] != null) {
        toks.add(_Tok('str', m[2]!.substring(1, m[2]!.length - 1)));
      } else if (m[3] != null || m[4] != null) {
        toks.add(_Tok('op', m[3] ?? m[4]!));
      } else if (m[5] != null) {
        toks.add(_Tok('id', m[5]!));
      }
    }
    if (toks.isEmpty) return '';
    var pos = 0;
    var depth = 0;
    _Tok? peek() => pos < toks.length ? toks[pos] : null;
    _Tok next() => toks[pos++];
    bool isOp(_Tok? t, List<String> ops) => t != null && t.t == 'op' && ops.contains(t.v);

    late Object? Function() parseOr;

    Object? primary() {
      final tk = peek();
      if (tk == null) return 0;
      if (++depth > 60) throw const FormatException('too deep');
      try {
        if (tk.t == 'num' || tk.t == 'str') {
          next();
          return tk.v;
        }
        if (isOp(tk, ['('])) {
          next();
          final v = parseOr();
          if (isOp(peek(), [')'])) next();
          return v;
        }
        if (isOp(tk, ['!'])) {
          next();
          return !_truthy(primary());
        }
        if (isOp(tk, ['-'])) {
          next();
          return -_n(primary());
        }
        if (tk.t == 'id') {
          next();
          final name = tk.v as String;
          if (name == 'true') return true;
          if (name == 'false') return false;
          if (name == 'null') return null;
          if (isOp(peek(), ['('])) {
            next();
            final args = <Object?>[];
            while (peek() != null && !isOp(peek(), [')'])) {
              args.add(parseOr());
              if (isOp(peek(), [','])) next();
            }
            if (isOp(peek(), [')'])) next();
            switch (name) {
              case 'len':
                final a = args.isEmpty ? null : args[0];
                return a is List ? a.length : (a is String ? a.length : 0);
              case 'round':
                return args.isEmpty ? 0 : _n(args[0]).round();
              case 'min':
                return args.isEmpty ? 0 : args.map(_n).reduce((a, b) => a < b ? a : b);
              case 'max':
                return args.isEmpty ? 0 : args.map(_n).reduce((a, b) => a > b ? a : b);
              case 'sum':
                if (args.isNotEmpty && args[0] is List) {
                  final fld = args.length > 1 ? args[1] : null;
                  return (args[0] as List).fold<num>(0, (s, it) => s + (fld != null && it is Map ? _n(it['$fld']) : _n(it)));
                }
                return 0;
            }
            return 0;
          }
          final v = lookup(name, computedNow);
          return v == null ? 0 : _scalar(v);
        }
        return 0;
      } finally {
        depth--;
      }
    }

    Object? mul() {
      var left = primary();
      while (isOp(peek(), ['*', '/', '%'])) {
        final op = next().v;
        final r = _n(primary());
        if (op == '*') {
          left = _n(left) * r;
        } else if (op == '/') {
          left = r == 0 ? 0 : _n(left) / r;
        } else {
          left = r == 0 ? 0 : _n(left) % r;
        }
      }
      return left;
    }

    Object? add() {
      var left = mul();
      while (isOp(peek(), ['+', '-'])) {
        final op = next().v;
        final r = mul();
        if (op == '+') {
          left = (left is String || r is String) ? '${stateText(left)}${stateText(r)}' : _n(left) + _n(r);
        } else {
          left = _n(left) - _n(r);
        }
      }
      return left;
    }

    Object? cmp() {
      var left = add();
      while (isOp(peek(), ['==', '!=', '>', '<', '>=', '<='])) {
        final op = next().v;
        final r = add();
        switch (op) {
          case '==':
            left = stateText(left) == stateText(r);
            break;
          case '!=':
            left = stateText(left) != stateText(r);
            break;
          case '>':
            left = _n(left) > _n(r);
            break;
          case '<':
            left = _n(left) < _n(r);
            break;
          case '>=':
            left = _n(left) >= _n(r);
            break;
          default:
            left = _n(left) <= _n(r);
        }
      }
      return left;
    }

    Object? and() {
      var left = cmp();
      while (isOp(peek(), ['&&'])) {
        next();
        final r = cmp();
        left = _truthy(left) && _truthy(r);
      }
      return left;
    }

    parseOr = () {
      var left = and();
      while (isOp(peek(), ['||'])) {
        next();
        final r = and();
        left = _truthy(left) || _truthy(r);
      }
      return left;
    };

    try {
      return parseOr();
    } catch (_) {
      return raw;
    }
  }
}
