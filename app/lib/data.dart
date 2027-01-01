// The connected database: login token, the form fields on screen, the custom APIs, and run / login / signup / logout.
// The app only talks to the builder's server (app.json "api"); database keys are never in the app.
// Mirrors web/src/appdata.js.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_state.dart';

const dataActions = {'save', 'login', 'signup', 'logout', 'forgot', 'reset'};

class FormFieldHandle {
  FormFieldHandle(this.name);
  final String name;
  Object value = '';
  String? Function() check = () => null;
}

/// The row tapped in a list, being edited on [screen].
class PickedRow {
  const PickedRow(this.screen, this.table, this.row);
  final String screen;
  final String table;
  final Map<String, dynamic> row;
}

String _slug(Object? v) {
  var s = '${v ?? ''}'.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');
  if (s.length > 30) s = s.substring(0, 30);
  return s;
}

/// The name a text input is saved under.
String fieldName(Map<String, dynamic> p) {
  final field = _slug(p['field']);
  if (field.isNotEmpty) return field;
  final kb = p['keyboard'];
  if (kb == 'email' || kb == 'password') return kb as String;
  final label = _slug(p['label']);
  return label.isNotEmpty ? label : (kb == 'phone' ? 'phone' : '');
}

/// Dropdowns, switches, checkboxes and dates are saved only when a field is chosen.
String boundName(Object? field) => _slug(field);

class DataResult {
  const DataResult(this.ok, this.message, {this.back = false, this.stay = false, this.open});
  final String? open; // a web page the logic asked to open, like a payment page
  final bool ok;
  final String message;
  final bool back; // the edited row is done: return to the list
  final bool stay; // nothing to navigate: stay on this screen
}

class AppData extends ChangeNotifier {
  AppData._();
  static final instance = AppData._();

  String appId = '';
  String baseUrl = '';
  List<Map<String, dynamic>> apis = const [];
  String _apiKey = '';
  String _token = '';
  bool _busy = false;
  int version = 0; // bumps on login, logout and changes so lists refresh
  int formVersion = 0; // bumps when the fields should empty themselves
  final Map<String, FormFieldHandle> fields = {};
  final typed = ValueNotifier<int>(0); // a field changed: filtered lists reload
  PickedRow? picked;
  String _armed = ''; // row waiting for the second "delete" tap
  DateTime _armedAt = DateTime(0);

  bool get hasServer => appId.isNotEmpty && baseUrl.isNotEmpty;
  bool get hasBackend => hasServer || localApis.isNotEmpty;

  // ---- Records kept on the phone (apps whose forms save without a database) ----
  List<Map<String, dynamic>> localApis = const [];
  String _localId = '';

  void configureLocal(Object? data) {
    final map = data is Map ? data : const {};
    _localId = '${map['id'] ?? ''}';
    localApis = (map['apis'] as List? ?? const []).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
  }

  Future<dynamic> _localCall(Map<String, dynamic> api, Uri uri, String method, Map<String, dynamic>? body) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'local.$_localId.${api['table']}';
    var rows = <Map<String, dynamic>>[];
    try {
      rows = (jsonDecode(prefs.getString(key) ?? '[]') as List).map((e) => (e as Map).cast<String, dynamic>()).toList();
    } catch (_) {/* unreadable: start again */}
    final id = uri.pathSegments.length > 2 ? uri.pathSegments[2] : '';
    if (method == 'GET') {
      final find = (uri.queryParameters['q'] ?? '').toLowerCase();
      final found = find.isEmpty ? rows : rows.where((r) => r.entries.any((e) => e.key != 'id' && '${e.value}'.toLowerCase().contains(find))).toList();
      final limit = int.tryParse(uri.queryParameters['limit'] ?? '') ?? 50;
      final from = ((int.tryParse(uri.queryParameters['page'] ?? '') ?? 1) - 1) * limit;
      return {'items': found.skip(from).take(limit).toList(), 'more': found.length > from + limit, 'total': found.length};
    }
    if (method == 'DELETE') {
      rows.removeWhere((r) => r['id'] == id);
    } else {
      if (!(body ?? const {}).values.any((v) => v != null && v != '' && v != false)) throw const DataError('Fill in something first');
      if (method == 'PUT') {
        rows = [for (final r in rows) r['id'] == id ? <String, dynamic>{...r, ...body!, 'id': id} : r];
      } else {
        rows.insert(0, <String, dynamic>{'id': 'r${DateTime.now().microsecondsSinceEpoch}', ...body!});
        if (rows.length > 500) rows = rows.sublist(0, 500);
      }
    }
    await prefs.setString(key, jsonEncode(rows));
    return <String, dynamic>{};
  }
  bool get loggedIn => _token.isNotEmpty;
  String get _tokenKey => 'appdata.token.$appId';
  String get _roleKey => 'appdata.role.$appId';

  String _role = '';
  Map<String, String> screenRoles = const {}; // screen id -> the role that may open it

  /// Screens with a role open only for that role (and admin). The server still checks every API itself.
  bool mayOpen(String screenId) {
    final need = screenRoles[screenId];
    if (need == null || !hasBackend) return true;
    final role = loggedIn ? (_role.isEmpty ? 'user' : _role) : '';
    return role == need || role == 'admin';
  }

  Future<void> _setRole(Object? role) async {
    _role = '${role ?? 'user'}';
    await (await SharedPreferences.getInstance()).setString(_roleKey, _role);
  }

  /// The role may have been changed in the editor since this login.
  Future<void> _refreshUser() async {
    if (!hasBackend || !loggedIn) return;
    try {
      final res = await _call('/auth/me');
      final role = ((res as Map)['user'] as Map)['role'];
      AppState.instance.setUser((res['user'] as Map).cast<String, dynamic>());
      if ('$role' != _role) {
        await _setRole(role);
        _changed();
      }
    } on DataError {
      // offline: keep the role from the last login
    }
  }

  Future<void> configure(Object? api) async {
    final map = api is Map ? api : const {};
    final id = '${map['appId'] ?? ''}', url = '${map['url'] ?? ''}';
    final key = '$id|$url|${jsonEncode(map['apis'] ?? const [])}';
    if (key == _apiKey) return;
    _apiKey = key;
    appId = id;
    baseUrl = url;
    apis = (map['apis'] as List? ?? const []).whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
    final prefs = id.isEmpty ? null : await SharedPreferences.getInstance();
    _token = prefs?.getString(_tokenKey) ?? '';
    _role = prefs?.getString(_roleKey) ?? '';
    _changed();
    _refreshUser(); // not awaited: the first screen does not wait for the network
  }

  /// An API by name; a table name means that table's first API of the wanted kind.
  Map<String, dynamic>? apiFor(String name, String op) {
    final all = [...apis, ...localApis];
    for (final a in all) {
      if (a['name'] == name) return a;
    }
    for (final a in all) {
      if (a['table'] == name && a['op'] == op) return a;
    }
    return null;
  }

  /// Puts the tapped row's values where a text or image says {{column}}.
  String fill(String s) => s.replaceAllMapped(RegExp(r'\{\{\s*([A-Za-z0-9_.]+)\s*\}\}'), (m) {
        final name = m[1]!;
        if (picked != null && picked!.row.containsKey(name)) return '${picked!.row[name] ?? ''}';
        if (AppState.instance.owns(name)) return stateText(AppState.instance.lookup(name));
        return '';
      });

  /// A picked row belongs to one screen only.
  void setScreen(String id) {
    if (picked != null && picked!.screen != id) picked = null;
  }

  /// What a form widget starts with: what was typed, else the picked row's value.
  Object? startValue(String name) => name.isEmpty ? null : (fields[name]?.value ?? picked?.row[name]);

  void put(String name, Object value, [String? Function()? check]) {
    if (name.isEmpty) return;
    final handle = fields.putIfAbsent(name, () => FormFieldHandle(name));
    final changed = handle.value != value;
    handle.value = value;
    if (check != null) handle.check = check;
    if (changed) typed.value++;
  }

  void _changed() {
    version++;
    notifyListeners();
  }

  /// Forgets what was typed (new screen, or after saving).
  void clearForm() {
    fields.clear();
    formVersion++;
  }

  Future<void> _setToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    token.isEmpty ? await prefs.remove(_tokenKey) : await prefs.setString(_tokenKey, token);
    if (token.isEmpty) AppState.instance.setUser(null);
  }

  // ---- Direct connection to Shina Next (separate from the Oryqen app API) ----
  static const String defaultShinaUrl = 'https://shina.tail968d27.ts.net';
  String _shinaBaseUrl = defaultShinaUrl;
  String _shinaToken = '';
  String get shinaBaseUrl => _shinaBaseUrl;
  bool get shinaLoggedIn => _shinaToken.isNotEmpty;

  Future<void> _loadShinaSession() async {
    final prefs = await SharedPreferences.getInstance();
    _shinaBaseUrl = (prefs.getString('shina.baseUrl') ?? defaultShinaUrl).replaceAll(RegExp(r'/+
    if (path.startsWith('/call/')) {
      final uri = Uri.parse(path);
      final name = uri.pathSegments[1];
      for (final a in localApis) {
        if (a['name'] == name) return _localCall(a, uri, method, body);
      }
    }
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    int status;
    String text;
    try {
      final req = await client.openUrl(method, Uri.parse('$baseUrl/app-api/${Uri.encodeComponent(appId)}$path'));
      if (_token.isNotEmpty) req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.add(utf8.encode(jsonEncode(body)));
      }
      final res = await req.close().timeout(const Duration(seconds: 20));
      status = res.statusCode;
      text = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 20));
    } catch (_) {
      throw const DataError("Can't reach the server. Check your internet.");
    } finally {
      client.close();
    }
    dynamic data;
    try {
      data = text.isEmpty ? null : jsonDecode(text);
    } catch (_) {
      data = null;
    }
    if (status >= 300) {
      if (status == 401 && !path.startsWith('/auth/') && _token.isNotEmpty) {
        await _setToken(''); // the login expired
        _changed();
      }
      throw DataError((data is Map ? data['error'] as String? : null) ?? 'Request failed ($status)');
    }
    return data;
  }

  /// Uploaded photos come as server paths; give them this app's server address.
  String absolute(String url) => url.startsWith('/app-api/') ? '$baseUrl$url' : url;

  /// Sends a photo to the server and returns its address.
  Future<String> upload(Uint8List bytes) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    int status;
    dynamic data;
    try {
      final req = await client.postUrl(Uri.parse('$baseUrl/app-api/${Uri.encodeComponent(appId)}/upload'));
      if (_token.isNotEmpty) req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
      req.headers.contentType = ContentType.binary;
      req.contentLength = bytes.length;
      req.add(bytes);
      final res = await req.close().timeout(const Duration(seconds: 60));
      status = res.statusCode;
      data = jsonDecode(await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 20)));
    } catch (_) {
      throw const DataError("Couldn't upload the photo. Check your internet.");
    } finally {
      client.close();
    }
    if (status >= 300) throw DataError((data is Map ? data['error'] as String? : null) ?? 'Upload failed ($status)');
    return absolute('${(data as Map)['url']}');
  }

  // ---- Cloud files (cloud vault / cloud uploader) --------------------------
  final storageChanged = ValueNotifier<int>(0); // a file was added or removed: vaults reload

  String get _storageBase => '$baseUrl/app-api/${Uri.encodeComponent(appId)}/storage';

  Future<Map<String, dynamic>> _storageJson(String method, String url, {Object? body}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    int status;
    dynamic data;
    try {
      final req = await client.openUrl(method, Uri.parse(url));
      if (_token.isNotEmpty) req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.add(utf8.encode(jsonEncode(body)));
      }
      final res = await req.close().timeout(const Duration(seconds: 20));
      status = res.statusCode;
      final text = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 20));
      try {
        data = jsonDecode(text);
      } catch (_) {
        data = null;
      }
    } catch (_) {
      throw const DataError("Can't reach the server. Check your internet.");
    } finally {
      client.close();
    }
    if (status == 401) throw const DataError('Please log in to use your files.');
    if (status >= 300) throw DataError((data is Map ? data['error'] as String? : null) ?? 'Something went wrong ($status)');
    return data is Map ? data.cast<String, dynamic>() : <String, dynamic>{};
  }

  /// Files this person may see. [folder] "/" or empty means every folder; [mine] limits it to their own files.
  Future<Map<String, dynamic>> storageList({String folder = '/', bool mine = true}) {
    final q = <String, String>{if (folder.isNotEmpty && folder != '/') 'folder': folder, if (mine) 'mine': '1'};
    return _storageJson('GET', '$_storageBase${q.isEmpty ? '' : '?${Uri(queryParameters: q).query}'}');
  }

  /// Sends one file with a progress callback (0..1). Returns the stored file's details.
  Future<Map<String, dynamic>> storageUpload(Uint8List bytes, {required String name, required String mime, required String visibility, required String folder, void Function(double)? onProgress}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    int status;
    dynamic data;
    try {
      final req = await client.postUrl(Uri.parse('$_storageBase/upload'));
      if (_token.isNotEmpty) req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
      req.headers.set('x-storage-meta', base64Encode(utf8.encode(jsonEncode({'name': name, 'mime': mime, 'visibility': visibility, 'folder': folder}))));
      req.headers.contentType = ContentType.binary;
      req.contentLength = bytes.length;
      const chunk = 32 * 1024;
      var sent = 0;
      while (sent < bytes.length) {
        final end = (sent + chunk).clamp(0, bytes.length);
        req.add(bytes.sublist(sent, end));
        sent = end;
        await req.flush();
        onProgress?.call(sent / bytes.length);
      }
      final res = await req.close().timeout(const Duration(seconds: 120));
      status = res.statusCode;
      final text = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 20));
      try {
        data = jsonDecode(text);
      } catch (_) {
        data = null;
      }
    } catch (_) {
      throw const DataError("Couldn't upload the file. Check your internet.");
    } finally {
      client.close();
    }
    if (status == 401 || (status == 403 && _token.isEmpty)) throw const DataError('Please log in to upload files.');
    if (status == 403) throw DataError((data is Map ? data['error'] as String? : null) ?? 'You are not allowed to upload.');
    if (status >= 300) throw DataError((data is Map ? data['error'] as String? : null) ?? 'Upload failed ($status)');
    storageChanged.value++;
    return ((data as Map)['file'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
  }

  /// A link that opens the file: public files open directly, private ones get a short-lived signed link.
  Future<String> storageLink(Map<String, dynamic> file) async {
    final id = Uri.encodeComponent('${file['id']}');
    if (file['visibility'] == 'public') return '$_storageBase/$id/download';
    final res = await _storageJson('POST', '$_storageBase/$id/sign', body: <String, dynamic>{});
    return absolute('${res['url'] ?? res['path'] ?? ''}');
  }

  Future<void> storageDelete(String id) async {
    await _storageJson('DELETE', '$_storageBase/${Uri.encodeComponent(id)}');
    storageChanged.value++;
  }

  String _path(String name, [String? id]) => '/call/${Uri.encodeComponent(name)}${id == null ? '' : '/${Uri.encodeComponent(id)}'}';

  Future<List<Map<String, dynamic>>> list(String name, Map<String, String> params) async => (await page(name, params)).items;

  final Map<String, Future<dynamic>> _asking = {};

  Future<({List<Map<String, dynamic>> items, bool more, int? total})> page(String name, Map<String, String> params) async {
    // A screen with many shelves asks for the same list at once: ask the server only once.
    final path = '${_path(name)}?${Uri(queryParameters: params).query}';
    final key = '$version $_token $path';
    final data = await (_asking[key] ??= _call(path).whenComplete(() {
      _asking.remove(key);
    })) as Map?;
    final items = (data?['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => <String, dynamic>{for (final x in e.entries) '${x.key}': x.value is String ? absolute(x.value as String) : x.value})
        .toList();
    return (items: items, more: data?['more'] == true, total: (data?['total'] as num?)?.toInt());
  }

  /// True on the second tap on the same delete within a few seconds.
  bool confirmed(String key) {
    final now = DateTime.now();
    final again = _armed == key && now.difference(_armedAt).inSeconds < 4;
    _armed = again ? '' : key;
    _armedAt = now;
    return again;
  }

  /// For components that work with fixed API names (the shop). Anything that changes data refreshes the lists.
  /// [quiet]: a question sent with POST that changes nothing, so lists need not reload.
  Future<dynamic> api(String name, {String method = 'GET', String? id, Map<String, dynamic>? body, bool quiet = false}) async {
    final out = await _call(_path(name, id), method: method, body: body);
    if (method != 'GET' && !quiet) _changed();
    return out;
  }

  /// Draws the shop components again, like after the language changed.
  void refresh() => _changed();

  Future<void> deleteAccount() async {
    await _call('/auth/me', method: 'DELETE');
    await _setToken('');
    picked = null;
    clearForm();
    _changed();
  }

  Future<void> remove(String name, String id) async {
    await _call(_path(name, id), method: 'DELETE');
    if (picked?.row['id'] == id) picked = null;
    _changed();
  }

  /// Runs an API / login / signup / logout tap. Null while an earlier one is still running.
  Future<DataResult?> run(Map<String, dynamic> a) async {
    if (_busy) return null;
    final type = a['type'] as String;
    if (!hasBackend || (type != 'save' && !hasServer)) return const DataResult(false, 'This app has no database connected');
    if (type == 'logout') {
      _busy = true;
      await _setToken('');
      picked = null;
      clearForm();
      _changed();
      _busy = false;
      return const DataResult(true, 'Logged out');
    }
    final api = type == 'save' ? apiFor('${a['value']}', 'create') : null;
    if (type == 'save' && api == null) return DataResult(false, 'API "${a['value']}" was not found');
    final op = api?['op'];
    final changing = op == 'update' || op == 'delete';
    final row = picked;
    if (changing && (row == null || row.table != api!['table'])) return const DataResult(false, 'Open this screen by tapping an item in a list');
    if (op == 'delete' && !confirmed('${row!.row['id']}')) return const DataResult(false, 'Tap again to delete');
    final form = <String, dynamic>{};
    if (type == 'forgot') {
      final email = fields['email']?.value ?? '';
      if ('$email'.isEmpty) return const DataResult(false, 'Type your email first');
      form['email'] = email;
    } else if (op != 'delete') {
      for (final f in fields.values) {
        final error = f.check();
        if (error != null) return DataResult(false, '${f.name}: $error');
        form[f.name] = f.value;
      }
    }
    // "Add to cart" on a product's screen: the link to that product fills itself.
    if (op == 'create' && row != null) {
      (api!['linkTo'] as Map? ?? const {}).forEach((field, table) {
        if (table == row.table && '${form[field] ?? ''}'.isEmpty) form['$field'] = row.row['id'];
      });
    }
    // Custom logic opened from a list: an input called id (or <table>_id) gets the tapped row.
    if (op == 'flow' && row != null) {
      for (final name in (api!['inputs'] as List? ?? const [])) {
        if ((name == 'id' || name == '${row.table}_id') && '${form[name] ?? ''}'.isEmpty) form['$name'] = row.row['id'];
      }
    }
    _busy = true;
    var answer = '';
    String? open;
    try {
      if (type == 'forgot') {
        await _call('/auth/forgot', method: 'POST', body: form);
        return const DataResult(true, 'If that email has an account, a code is on its way', stay: true);
      }
      if (api == null) {
        final res = await _call('/auth/$type', method: 'POST', body: form);
        await _setToken('${(res as Map)['token']}');
        await _setRole((res['user'] as Map?)?['role']);
        if (res['user'] is Map) AppState.instance.setUser((res['user'] as Map).cast<String, dynamic>());
      } else {
        final name = '${api['name']}';
        switch (op) {
          case 'flow':
            final res = await _call(_path(name), method: 'POST', body: form);
            answer = '${(res as Map?)?['message'] ?? ''}';
            if (answer.isEmpty) answer = 'Done';
            if (res?['pay_status'] != null && picked != null) picked!.row['pay_status'] = res!['pay_status'];
            final link = '${res?['open'] ?? ''}';
            if (link.startsWith('https://')) open = link;
          case 'create':
            await _call(_path(name), method: 'POST', body: form);
          case 'update':
            await _call(_path(name, '${row!.row['id']}'), method: 'PUT', body: form);
          case 'delete':
            await _call(_path(name, '${row!.row['id']}'), method: 'DELETE');
          default:
            return const DataResult(false, 'Buttons can run add, update, delete and logic APIs');
        }
      }
      if (changing) {
        picked = null;
      } else {
        clearForm();
      }
      _changed();
      final message = answer.isNotEmpty ? answer : switch (op) { 'create' => 'Saved', 'update' => 'Updated', 'delete' => 'Deleted', _ => type == 'signup' ? 'Account created' : (type == 'reset' ? 'Password changed' : 'Logged in') };
      return DataResult(true, message, back: changing, open: open);
    } on DataError catch (e) {
      return DataResult(false, e.message);
    } finally {
      _busy = false;
    }
  }
}

class DataError implements Exception {
  const DataError(this.message);
  final String message;
}
), '');
    _shinaToken = prefs.getString('shina.accessToken') ?? '';
  }

  Future<bool> shinaHasSession() async {
    if (_shinaToken.isEmpty) await _loadShinaSession();
    return _shinaToken.isNotEmpty;
  }

  Future<void> shinaLogin({required String username, required String password, String? baseUrl}) async {
    final url = (baseUrl ?? _shinaBaseUrl).trim().replaceAll(RegExp(r'/+
    if (path.startsWith('/call/')) {
      final uri = Uri.parse(path);
      final name = uri.pathSegments[1];
      for (final a in localApis) {
        if (a['name'] == name) return _localCall(a, uri, method, body);
      }
    }
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    int status;
    String text;
    try {
      final req = await client.openUrl(method, Uri.parse('$baseUrl/app-api/${Uri.encodeComponent(appId)}$path'));
      if (_token.isNotEmpty) req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.add(utf8.encode(jsonEncode(body)));
      }
      final res = await req.close().timeout(const Duration(seconds: 20));
      status = res.statusCode;
      text = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 20));
    } catch (_) {
      throw const DataError("Can't reach the server. Check your internet.");
    } finally {
      client.close();
    }
    dynamic data;
    try {
      data = text.isEmpty ? null : jsonDecode(text);
    } catch (_) {
      data = null;
    }
    if (status >= 300) {
      if (status == 401 && !path.startsWith('/auth/') && _token.isNotEmpty) {
        await _setToken(''); // the login expired
        _changed();
      }
      throw DataError((data is Map ? data['error'] as String? : null) ?? 'Request failed ($status)');
    }
    return data;
  }

  /// Uploaded photos come as server paths; give them this app's server address.
  String absolute(String url) => url.startsWith('/app-api/') ? '$baseUrl$url' : url;

  /// Sends a photo to the server and returns its address.
  Future<String> upload(Uint8List bytes) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    int status;
    dynamic data;
    try {
      final req = await client.postUrl(Uri.parse('$baseUrl/app-api/${Uri.encodeComponent(appId)}/upload'));
      if (_token.isNotEmpty) req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
      req.headers.contentType = ContentType.binary;
      req.contentLength = bytes.length;
      req.add(bytes);
      final res = await req.close().timeout(const Duration(seconds: 60));
      status = res.statusCode;
      data = jsonDecode(await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 20)));
    } catch (_) {
      throw const DataError("Couldn't upload the photo. Check your internet.");
    } finally {
      client.close();
    }
    if (status >= 300) throw DataError((data is Map ? data['error'] as String? : null) ?? 'Upload failed ($status)');
    return absolute('${(data as Map)['url']}');
  }

  // ---- Cloud files (cloud vault / cloud uploader) --------------------------
  final storageChanged = ValueNotifier<int>(0); // a file was added or removed: vaults reload

  String get _storageBase => '$baseUrl/app-api/${Uri.encodeComponent(appId)}/storage';

  Future<Map<String, dynamic>> _storageJson(String method, String url, {Object? body}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    int status;
    dynamic data;
    try {
      final req = await client.openUrl(method, Uri.parse(url));
      if (_token.isNotEmpty) req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.add(utf8.encode(jsonEncode(body)));
      }
      final res = await req.close().timeout(const Duration(seconds: 20));
      status = res.statusCode;
      final text = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 20));
      try {
        data = jsonDecode(text);
      } catch (_) {
        data = null;
      }
    } catch (_) {
      throw const DataError("Can't reach the server. Check your internet.");
    } finally {
      client.close();
    }
    if (status == 401) throw const DataError('Please log in to use your files.');
    if (status >= 300) throw DataError((data is Map ? data['error'] as String? : null) ?? 'Something went wrong ($status)');
    return data is Map ? data.cast<String, dynamic>() : <String, dynamic>{};
  }

  /// Files this person may see. [folder] "/" or empty means every folder; [mine] limits it to their own files.
  Future<Map<String, dynamic>> storageList({String folder = '/', bool mine = true}) {
    final q = <String, String>{if (folder.isNotEmpty && folder != '/') 'folder': folder, if (mine) 'mine': '1'};
    return _storageJson('GET', '$_storageBase${q.isEmpty ? '' : '?${Uri(queryParameters: q).query}'}');
  }

  /// Sends one file with a progress callback (0..1). Returns the stored file's details.
  Future<Map<String, dynamic>> storageUpload(Uint8List bytes, {required String name, required String mime, required String visibility, required String folder, void Function(double)? onProgress}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    int status;
    dynamic data;
    try {
      final req = await client.postUrl(Uri.parse('$_storageBase/upload'));
      if (_token.isNotEmpty) req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
      req.headers.set('x-storage-meta', base64Encode(utf8.encode(jsonEncode({'name': name, 'mime': mime, 'visibility': visibility, 'folder': folder}))));
      req.headers.contentType = ContentType.binary;
      req.contentLength = bytes.length;
      const chunk = 32 * 1024;
      var sent = 0;
      while (sent < bytes.length) {
        final end = (sent + chunk).clamp(0, bytes.length);
        req.add(bytes.sublist(sent, end));
        sent = end;
        await req.flush();
        onProgress?.call(sent / bytes.length);
      }
      final res = await req.close().timeout(const Duration(seconds: 120));
      status = res.statusCode;
      final text = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 20));
      try {
        data = jsonDecode(text);
      } catch (_) {
        data = null;
      }
    } catch (_) {
      throw const DataError("Couldn't upload the file. Check your internet.");
    } finally {
      client.close();
    }
    if (status == 401 || (status == 403 && _token.isEmpty)) throw const DataError('Please log in to upload files.');
    if (status == 403) throw DataError((data is Map ? data['error'] as String? : null) ?? 'You are not allowed to upload.');
    if (status >= 300) throw DataError((data is Map ? data['error'] as String? : null) ?? 'Upload failed ($status)');
    storageChanged.value++;
    return ((data as Map)['file'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
  }

  /// A link that opens the file: public files open directly, private ones get a short-lived signed link.
  Future<String> storageLink(Map<String, dynamic> file) async {
    final id = Uri.encodeComponent('${file['id']}');
    if (file['visibility'] == 'public') return '$_storageBase/$id/download';
    final res = await _storageJson('POST', '$_storageBase/$id/sign', body: <String, dynamic>{});
    return absolute('${res['url'] ?? res['path'] ?? ''}');
  }

  Future<void> storageDelete(String id) async {
    await _storageJson('DELETE', '$_storageBase/${Uri.encodeComponent(id)}');
    storageChanged.value++;
  }

  String _path(String name, [String? id]) => '/call/${Uri.encodeComponent(name)}${id == null ? '' : '/${Uri.encodeComponent(id)}'}';

  Future<List<Map<String, dynamic>>> list(String name, Map<String, String> params) async => (await page(name, params)).items;

  final Map<String, Future<dynamic>> _asking = {};

  Future<({List<Map<String, dynamic>> items, bool more, int? total})> page(String name, Map<String, String> params) async {
    // A screen with many shelves asks for the same list at once: ask the server only once.
    final path = '${_path(name)}?${Uri(queryParameters: params).query}';
    final key = '$version $_token $path';
    final data = await (_asking[key] ??= _call(path).whenComplete(() {
      _asking.remove(key);
    })) as Map?;
    final items = (data?['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => <String, dynamic>{for (final x in e.entries) '${x.key}': x.value is String ? absolute(x.value as String) : x.value})
        .toList();
    return (items: items, more: data?['more'] == true, total: (data?['total'] as num?)?.toInt());
  }

  /// True on the second tap on the same delete within a few seconds.
  bool confirmed(String key) {
    final now = DateTime.now();
    final again = _armed == key && now.difference(_armedAt).inSeconds < 4;
    _armed = again ? '' : key;
    _armedAt = now;
    return again;
  }

  /// For components that work with fixed API names (the shop). Anything that changes data refreshes the lists.
  /// [quiet]: a question sent with POST that changes nothing, so lists need not reload.
  Future<dynamic> api(String name, {String method = 'GET', String? id, Map<String, dynamic>? body, bool quiet = false}) async {
    final out = await _call(_path(name, id), method: method, body: body);
    if (method != 'GET' && !quiet) _changed();
    return out;
  }

  /// Draws the shop components again, like after the language changed.
  void refresh() => _changed();

  Future<void> deleteAccount() async {
    await _call('/auth/me', method: 'DELETE');
    await _setToken('');
    picked = null;
    clearForm();
    _changed();
  }

  Future<void> remove(String name, String id) async {
    await _call(_path(name, id), method: 'DELETE');
    if (picked?.row['id'] == id) picked = null;
    _changed();
  }

  /// Runs an API / login / signup / logout tap. Null while an earlier one is still running.
  Future<DataResult?> run(Map<String, dynamic> a) async {
    if (_busy) return null;
    final type = a['type'] as String;
    if (!hasBackend || (type != 'save' && !hasServer)) return const DataResult(false, 'This app has no database connected');
    if (type == 'logout') {
      _busy = true;
      await _setToken('');
      picked = null;
      clearForm();
      _changed();
      _busy = false;
      return const DataResult(true, 'Logged out');
    }
    final api = type == 'save' ? apiFor('${a['value']}', 'create') : null;
    if (type == 'save' && api == null) return DataResult(false, 'API "${a['value']}" was not found');
    final op = api?['op'];
    final changing = op == 'update' || op == 'delete';
    final row = picked;
    if (changing && (row == null || row.table != api!['table'])) return const DataResult(false, 'Open this screen by tapping an item in a list');
    if (op == 'delete' && !confirmed('${row!.row['id']}')) return const DataResult(false, 'Tap again to delete');
    final form = <String, dynamic>{};
    if (type == 'forgot') {
      final email = fields['email']?.value ?? '';
      if ('$email'.isEmpty) return const DataResult(false, 'Type your email first');
      form['email'] = email;
    } else if (op != 'delete') {
      for (final f in fields.values) {
        final error = f.check();
        if (error != null) return DataResult(false, '${f.name}: $error');
        form[f.name] = f.value;
      }
    }
    // "Add to cart" on a product's screen: the link to that product fills itself.
    if (op == 'create' && row != null) {
      (api!['linkTo'] as Map? ?? const {}).forEach((field, table) {
        if (table == row.table && '${form[field] ?? ''}'.isEmpty) form['$field'] = row.row['id'];
      });
    }
    // Custom logic opened from a list: an input called id (or <table>_id) gets the tapped row.
    if (op == 'flow' && row != null) {
      for (final name in (api!['inputs'] as List? ?? const [])) {
        if ((name == 'id' || name == '${row.table}_id') && '${form[name] ?? ''}'.isEmpty) form['$name'] = row.row['id'];
      }
    }
    _busy = true;
    var answer = '';
    String? open;
    try {
      if (type == 'forgot') {
        await _call('/auth/forgot', method: 'POST', body: form);
        return const DataResult(true, 'If that email has an account, a code is on its way', stay: true);
      }
      if (api == null) {
        final res = await _call('/auth/$type', method: 'POST', body: form);
        await _setToken('${(res as Map)['token']}');
        await _setRole((res['user'] as Map?)?['role']);
        if (res['user'] is Map) AppState.instance.setUser((res['user'] as Map).cast<String, dynamic>());
      } else {
        final name = '${api['name']}';
        switch (op) {
          case 'flow':
            final res = await _call(_path(name), method: 'POST', body: form);
            answer = '${(res as Map?)?['message'] ?? ''}';
            if (answer.isEmpty) answer = 'Done';
            if (res?['pay_status'] != null && picked != null) picked!.row['pay_status'] = res!['pay_status'];
            final link = '${res?['open'] ?? ''}';
            if (link.startsWith('https://')) open = link;
          case 'create':
            await _call(_path(name), method: 'POST', body: form);
          case 'update':
            await _call(_path(name, '${row!.row['id']}'), method: 'PUT', body: form);
          case 'delete':
            await _call(_path(name, '${row!.row['id']}'), method: 'DELETE');
          default:
            return const DataResult(false, 'Buttons can run add, update, delete and logic APIs');
        }
      }
      if (changing) {
        picked = null;
      } else {
        clearForm();
      }
      _changed();
      final message = answer.isNotEmpty ? answer : switch (op) { 'create' => 'Saved', 'update' => 'Updated', 'delete' => 'Deleted', _ => type == 'signup' ? 'Account created' : (type == 'reset' ? 'Password changed' : 'Logged in') };
      return DataResult(true, message, back: changing, open: open);
    } on DataError catch (e) {
      return DataResult(false, e.message);
    } finally {
      _busy = false;
    }
  }
}

class DataError implements Exception {
  const DataError(this.message);
  final String message;
}
), '');
    if (!url.startsWith('https://') && !url.startsWith('http://')) {
      throw const DataError('آدرس سرور باید با https:// یا http:// شروع شود.');
    }
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
    try {
      final req = await client.postUrl(Uri.parse('$url/api/auth/login'));
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode({'username': username.trim(), 'password': password})));
      final res = await req.close().timeout(const Duration(seconds: 25));
      final raw = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 15));
      dynamic data;
      try { data = jsonDecode(raw); } catch (_) { data = null; }
      if (res.statusCode < 200 || res.statusCode >= 300) {
        final msg = data is Map ? (data['detail'] ?? data['error']) : null;
        throw DataError(msg?.toString() ?? 'ورود ناموفق بود (${res.statusCode}).');
      }
      final token = data is Map ? '${data['access_token'] ?? ''}' : '';
      if (token.isEmpty) throw const DataError('سرور شینا توکن ورود معتبر برنگرداند.');
      _shinaBaseUrl = url;
      _shinaToken = token;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('shina.baseUrl', url);
      await prefs.setString('shina.accessToken', token);
      notifyListeners();
    } on DataError {
      rethrow;
    } catch (_) {
      throw const DataError('اتصال به سرور شینا برقرار نشد؛ آدرس و اینترنت را بررسی کن.');
    } finally {
      client.close(force: true);
    }
  }

  Future<Map<String, dynamic>> shinaSendMessage(String message, {int? chatId}) async {
    if (_shinaToken.isEmpty) await _loadShinaSession();
    if (_shinaToken.isEmpty) throw const DataError('ابتدا وارد حساب شینا شو.');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
    try {
      final req = await client.postUrl(Uri.parse('$_shinaBaseUrl/api/chat'));
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_shinaToken');
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode({'message': message, 'chat_id': chatId, 'provider_id': 'auto'})));
      final res = await req.close().timeout(const Duration(seconds: 130));
      final raw = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 25));
      dynamic data;
      try { data = jsonDecode(raw); } catch (_) { data = null; }
      if (res.statusCode < 200 || res.statusCode >= 300) {
        if (res.statusCode == 401) {
          _shinaToken = '';
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove('shina.accessToken');
        }
        final msg = data is Map ? (data['detail'] ?? data['error']) : null;
        throw DataError(msg?.toString() ?? 'خطای سرور شینا (${res.statusCode}).');
      }
      if (data is! Map || '${data['reply'] ?? ''}'.trim().isEmpty) {
        throw const DataError('پاسخ معتبری از هوش مصنوعی شینا دریافت نشد.');
      }
      return data.cast<String, dynamic>();
    } on DataError {
      rethrow;
    } catch (_) {
      throw const DataError('ارتباط با سرور شینا قطع شد. دوباره تلاش کن.');
    } finally {
      client.close(force: true);
    }
  }

  Future<void> shinaLogout() async {
    _shinaToken = '';
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('shina.accessToken');
    notifyListeners();
  }

  Future<dynamic> _call(String path, {String method = 'GET', Map<String, dynamic>? body}) async {
    if (path.startsWith('/call/')) {
      final uri = Uri.parse(path);
      final name = uri.pathSegments[1];
      for (final a in localApis) {
        if (a['name'] == name) return _localCall(a, uri, method, body);
      }
    }
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    int status;
    String text;
    try {
      final req = await client.openUrl(method, Uri.parse('$baseUrl/app-api/${Uri.encodeComponent(appId)}$path'));
      if (_token.isNotEmpty) req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.add(utf8.encode(jsonEncode(body)));
      }
      final res = await req.close().timeout(const Duration(seconds: 20));
      status = res.statusCode;
      text = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 20));
    } catch (_) {
      throw const DataError("Can't reach the server. Check your internet.");
    } finally {
      client.close();
    }
    dynamic data;
    try {
      data = text.isEmpty ? null : jsonDecode(text);
    } catch (_) {
      data = null;
    }
    if (status >= 300) {
      if (status == 401 && !path.startsWith('/auth/') && _token.isNotEmpty) {
        await _setToken(''); // the login expired
        _changed();
      }
      throw DataError((data is Map ? data['error'] as String? : null) ?? 'Request failed ($status)');
    }
    return data;
  }

  /// Uploaded photos come as server paths; give them this app's server address.
  String absolute(String url) => url.startsWith('/app-api/') ? '$baseUrl$url' : url;

  /// Sends a photo to the server and returns its address.
  Future<String> upload(Uint8List bytes) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    int status;
    dynamic data;
    try {
      final req = await client.postUrl(Uri.parse('$baseUrl/app-api/${Uri.encodeComponent(appId)}/upload'));
      if (_token.isNotEmpty) req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
      req.headers.contentType = ContentType.binary;
      req.contentLength = bytes.length;
      req.add(bytes);
      final res = await req.close().timeout(const Duration(seconds: 60));
      status = res.statusCode;
      data = jsonDecode(await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 20)));
    } catch (_) {
      throw const DataError("Couldn't upload the photo. Check your internet.");
    } finally {
      client.close();
    }
    if (status >= 300) throw DataError((data is Map ? data['error'] as String? : null) ?? 'Upload failed ($status)');
    return absolute('${(data as Map)['url']}');
  }

  // ---- Cloud files (cloud vault / cloud uploader) --------------------------
  final storageChanged = ValueNotifier<int>(0); // a file was added or removed: vaults reload

  String get _storageBase => '$baseUrl/app-api/${Uri.encodeComponent(appId)}/storage';

  Future<Map<String, dynamic>> _storageJson(String method, String url, {Object? body}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    int status;
    dynamic data;
    try {
      final req = await client.openUrl(method, Uri.parse(url));
      if (_token.isNotEmpty) req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.add(utf8.encode(jsonEncode(body)));
      }
      final res = await req.close().timeout(const Duration(seconds: 20));
      status = res.statusCode;
      final text = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 20));
      try {
        data = jsonDecode(text);
      } catch (_) {
        data = null;
      }
    } catch (_) {
      throw const DataError("Can't reach the server. Check your internet.");
    } finally {
      client.close();
    }
    if (status == 401) throw const DataError('Please log in to use your files.');
    if (status >= 300) throw DataError((data is Map ? data['error'] as String? : null) ?? 'Something went wrong ($status)');
    return data is Map ? data.cast<String, dynamic>() : <String, dynamic>{};
  }

  /// Files this person may see. [folder] "/" or empty means every folder; [mine] limits it to their own files.
  Future<Map<String, dynamic>> storageList({String folder = '/', bool mine = true}) {
    final q = <String, String>{if (folder.isNotEmpty && folder != '/') 'folder': folder, if (mine) 'mine': '1'};
    return _storageJson('GET', '$_storageBase${q.isEmpty ? '' : '?${Uri(queryParameters: q).query}'}');
  }

  /// Sends one file with a progress callback (0..1). Returns the stored file's details.
  Future<Map<String, dynamic>> storageUpload(Uint8List bytes, {required String name, required String mime, required String visibility, required String folder, void Function(double)? onProgress}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    int status;
    dynamic data;
    try {
      final req = await client.postUrl(Uri.parse('$_storageBase/upload'));
      if (_token.isNotEmpty) req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_token');
      req.headers.set('x-storage-meta', base64Encode(utf8.encode(jsonEncode({'name': name, 'mime': mime, 'visibility': visibility, 'folder': folder}))));
      req.headers.contentType = ContentType.binary;
      req.contentLength = bytes.length;
      const chunk = 32 * 1024;
      var sent = 0;
      while (sent < bytes.length) {
        final end = (sent + chunk).clamp(0, bytes.length);
        req.add(bytes.sublist(sent, end));
        sent = end;
        await req.flush();
        onProgress?.call(sent / bytes.length);
      }
      final res = await req.close().timeout(const Duration(seconds: 120));
      status = res.statusCode;
      final text = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 20));
      try {
        data = jsonDecode(text);
      } catch (_) {
        data = null;
      }
    } catch (_) {
      throw const DataError("Couldn't upload the file. Check your internet.");
    } finally {
      client.close();
    }
    if (status == 401 || (status == 403 && _token.isEmpty)) throw const DataError('Please log in to upload files.');
    if (status == 403) throw DataError((data is Map ? data['error'] as String? : null) ?? 'You are not allowed to upload.');
    if (status >= 300) throw DataError((data is Map ? data['error'] as String? : null) ?? 'Upload failed ($status)');
    storageChanged.value++;
    return ((data as Map)['file'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
  }

  /// A link that opens the file: public files open directly, private ones get a short-lived signed link.
  Future<String> storageLink(Map<String, dynamic> file) async {
    final id = Uri.encodeComponent('${file['id']}');
    if (file['visibility'] == 'public') return '$_storageBase/$id/download';
    final res = await _storageJson('POST', '$_storageBase/$id/sign', body: <String, dynamic>{});
    return absolute('${res['url'] ?? res['path'] ?? ''}');
  }

  Future<void> storageDelete(String id) async {
    await _storageJson('DELETE', '$_storageBase/${Uri.encodeComponent(id)}');
    storageChanged.value++;
  }

  String _path(String name, [String? id]) => '/call/${Uri.encodeComponent(name)}${id == null ? '' : '/${Uri.encodeComponent(id)}'}';

  Future<List<Map<String, dynamic>>> list(String name, Map<String, String> params) async => (await page(name, params)).items;

  final Map<String, Future<dynamic>> _asking = {};

  Future<({List<Map<String, dynamic>> items, bool more, int? total})> page(String name, Map<String, String> params) async {
    // A screen with many shelves asks for the same list at once: ask the server only once.
    final path = '${_path(name)}?${Uri(queryParameters: params).query}';
    final key = '$version $_token $path';
    final data = await (_asking[key] ??= _call(path).whenComplete(() {
      _asking.remove(key);
    })) as Map?;
    final items = (data?['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => <String, dynamic>{for (final x in e.entries) '${x.key}': x.value is String ? absolute(x.value as String) : x.value})
        .toList();
    return (items: items, more: data?['more'] == true, total: (data?['total'] as num?)?.toInt());
  }

  /// True on the second tap on the same delete within a few seconds.
  bool confirmed(String key) {
    final now = DateTime.now();
    final again = _armed == key && now.difference(_armedAt).inSeconds < 4;
    _armed = again ? '' : key;
    _armedAt = now;
    return again;
  }

  /// For components that work with fixed API names (the shop). Anything that changes data refreshes the lists.
  /// [quiet]: a question sent with POST that changes nothing, so lists need not reload.
  Future<dynamic> api(String name, {String method = 'GET', String? id, Map<String, dynamic>? body, bool quiet = false}) async {
    final out = await _call(_path(name, id), method: method, body: body);
    if (method != 'GET' && !quiet) _changed();
    return out;
  }

  /// Draws the shop components again, like after the language changed.
  void refresh() => _changed();

  Future<void> deleteAccount() async {
    await _call('/auth/me', method: 'DELETE');
    await _setToken('');
    picked = null;
    clearForm();
    _changed();
  }

  Future<void> remove(String name, String id) async {
    await _call(_path(name, id), method: 'DELETE');
    if (picked?.row['id'] == id) picked = null;
    _changed();
  }

  /// Runs an API / login / signup / logout tap. Null while an earlier one is still running.
  Future<DataResult?> run(Map<String, dynamic> a) async {
    if (_busy) return null;
    final type = a['type'] as String;
    if (!hasBackend || (type != 'save' && !hasServer)) return const DataResult(false, 'This app has no database connected');
    if (type == 'logout') {
      _busy = true;
      await _setToken('');
      picked = null;
      clearForm();
      _changed();
      _busy = false;
      return const DataResult(true, 'Logged out');
    }
    final api = type == 'save' ? apiFor('${a['value']}', 'create') : null;
    if (type == 'save' && api == null) return DataResult(false, 'API "${a['value']}" was not found');
    final op = api?['op'];
    final changing = op == 'update' || op == 'delete';
    final row = picked;
    if (changing && (row == null || row.table != api!['table'])) return const DataResult(false, 'Open this screen by tapping an item in a list');
    if (op == 'delete' && !confirmed('${row!.row['id']}')) return const DataResult(false, 'Tap again to delete');
    final form = <String, dynamic>{};
    if (type == 'forgot') {
      final email = fields['email']?.value ?? '';
      if ('$email'.isEmpty) return const DataResult(false, 'Type your email first');
      form['email'] = email;
    } else if (op != 'delete') {
      for (final f in fields.values) {
        final error = f.check();
        if (error != null) return DataResult(false, '${f.name}: $error');
        form[f.name] = f.value;
      }
    }
    // "Add to cart" on a product's screen: the link to that product fills itself.
    if (op == 'create' && row != null) {
      (api!['linkTo'] as Map? ?? const {}).forEach((field, table) {
        if (table == row.table && '${form[field] ?? ''}'.isEmpty) form['$field'] = row.row['id'];
      });
    }
    // Custom logic opened from a list: an input called id (or <table>_id) gets the tapped row.
    if (op == 'flow' && row != null) {
      for (final name in (api!['inputs'] as List? ?? const [])) {
        if ((name == 'id' || name == '${row.table}_id') && '${form[name] ?? ''}'.isEmpty) form['$name'] = row.row['id'];
      }
    }
    _busy = true;
    var answer = '';
    String? open;
    try {
      if (type == 'forgot') {
        await _call('/auth/forgot', method: 'POST', body: form);
        return const DataResult(true, 'If that email has an account, a code is on its way', stay: true);
      }
      if (api == null) {
        final res = await _call('/auth/$type', method: 'POST', body: form);
        await _setToken('${(res as Map)['token']}');
        await _setRole((res['user'] as Map?)?['role']);
        if (res['user'] is Map) AppState.instance.setUser((res['user'] as Map).cast<String, dynamic>());
      } else {
        final name = '${api['name']}';
        switch (op) {
          case 'flow':
            final res = await _call(_path(name), method: 'POST', body: form);
            answer = '${(res as Map?)?['message'] ?? ''}';
            if (answer.isEmpty) answer = 'Done';
            if (res?['pay_status'] != null && picked != null) picked!.row['pay_status'] = res!['pay_status'];
            final link = '${res?['open'] ?? ''}';
            if (link.startsWith('https://')) open = link;
          case 'create':
            await _call(_path(name), method: 'POST', body: form);
          case 'update':
            await _call(_path(name, '${row!.row['id']}'), method: 'PUT', body: form);
          case 'delete':
            await _call(_path(name, '${row!.row['id']}'), method: 'DELETE');
          default:
            return const DataResult(false, 'Buttons can run add, update, delete and logic APIs');
        }
      }
      if (changing) {
        picked = null;
      } else {
        clearForm();
      }
      _changed();
      final message = answer.isNotEmpty ? answer : switch (op) { 'create' => 'Saved', 'update' => 'Updated', 'delete' => 'Deleted', _ => type == 'signup' ? 'Account created' : (type == 'reset' ? 'Password changed' : 'Logged in') };
      return DataResult(true, message, back: changing, open: open);
    } on DataError catch (e) {
      return DataResult(false, e.message);
    } finally {
      _busy = false;
    }
  }
}

class DataError implements Exception {
  const DataError(this.message);
  final String message;
}
