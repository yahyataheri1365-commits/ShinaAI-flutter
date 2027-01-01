// Text formats of the content components (Markdown, a safe HTML subset, code colouring), turned into simple
// blocks that the widgets draw. Mirrors web/src/richtext.js: keep the two in step.

class RtSpan {
  const RtSpan(this.text, {this.b = false, this.i = false, this.u = false, this.code = false, this.href});
  final String text;
  final bool b, i, u, code;
  final String? href;
  RtSpan copy({String? text, bool? b, bool? i, bool? code, String? href}) =>
      RtSpan(text ?? this.text, b: b ?? this.b, i: i ?? this.i, u: u, code: code ?? this.code, href: href ?? this.href);
}

/// t: h | p | ul | ol | quote | code | hr
class RtBlock {
  RtBlock(this.t, {this.level = 0, List<RtSpan>? spans, List<List<RtSpan>>? items, this.text = ''})
      : spans = spans ?? [],
        items = items ?? [];
  final String t;
  final int level;
  final List<RtSpan> spans;
  final List<List<RtSpan>> items;
  final String text;
}

String? safeHref(String? h) => h != null && RegExp(r'^(https?:|mailto:|tel:)', caseSensitive: false).hasMatch(h) ? h : null;

/* ---------- Markdown ---------- */

final _inline = RegExp(r'(\*\*|__)(.+?)\1|(\*|_)(.+?)\3|`([^`]+)`|\[([^\]]+)\]\(([^)\s]+)\)');

List<RtSpan> mdInline(String text, [RtSpan style = const RtSpan('')]) {
  final out = <RtSpan>[];
  var rest = text;
  while (rest.isNotEmpty) {
    final m = _inline.firstMatch(rest);
    if (m == null) {
      out.add(style.copy(text: rest));
      break;
    }
    if (m.start > 0) out.add(style.copy(text: rest.substring(0, m.start)));
    if (m.group(1) != null) {
      out.addAll(mdInline(m.group(2)!, style.copy(b: true)));
    } else if (m.group(3) != null) {
      out.addAll(mdInline(m.group(4)!, style.copy(i: true)));
    } else if (m.group(5) != null) {
      out.add(style.copy(text: m.group(5), code: true));
    } else {
      final href = safeHref(m.group(7));
      out.addAll(mdInline(m.group(6)!, href != null ? style.copy(href: href) : style));
    }
    rest = rest.substring(m.end);
  }
  return out;
}

List<RtBlock> parseMarkdown(String src) {
  final lines = src.replaceAll(RegExp(r'\r\n?'), '\n').split('\n');
  final blocks = <RtBlock>[];
  var para = <String>[];
  void flush() {
    if (para.isNotEmpty) {
      blocks.add(RtBlock('p', spans: mdInline(para.join('\n'))));
      para = [];
    }
  }

  final ul = RegExp(r'^[-*+]\s+(.*)$'), ol = RegExp(r'^\d+[.)]\s+(.*)$');
  for (var i = 0; i < lines.length; i++) {
    final tr = lines[i].trim();
    if (tr.startsWith('```')) {
      flush();
      final code = <String>[];
      for (i++; i < lines.length && !lines[i].trim().startsWith('```'); i++) {
        code.add(lines[i]);
      }
      blocks.add(RtBlock('code', text: code.join('\n')));
      continue;
    }
    if (tr.isEmpty) {
      flush();
      continue;
    }
    if (RegExp(r'^(-{3,}|\*{3,}|_{3,})$').hasMatch(tr)) {
      flush();
      blocks.add(RtBlock('hr'));
      continue;
    }
    final h = RegExp(r'^(#{1,6})\s+(.*)$').firstMatch(tr);
    if (h != null) {
      flush();
      blocks.add(RtBlock('h', level: h.group(1)!.length, spans: mdInline(h.group(2)!)));
      continue;
    }
    if (tr.startsWith('>')) {
      flush();
      final q = <String>[];
      for (; i < lines.length && lines[i].trim().startsWith('>'); i++) {
        q.add(lines[i].trim().replaceFirst(RegExp(r'^>\s?'), ''));
      }
      i--;
      blocks.add(RtBlock('quote', spans: mdInline(q.join('\n'))));
      continue;
    }
    if (ul.hasMatch(tr) || ol.hasMatch(tr)) {
      flush();
      final re = ul.hasMatch(tr) ? ul : ol;
      final items = <List<RtSpan>>[];
      for (; i < lines.length && re.hasMatch(lines[i].trim()); i++) {
        items.add(mdInline(re.firstMatch(lines[i].trim())!.group(1)!));
      }
      i--;
      blocks.add(RtBlock(re == ul ? 'ul' : 'ol', items: items));
      continue;
    }
    para.add(tr);
  }
  flush();
  return blocks;
}

/* ---------- HTML (a safe subset: nothing runs, unknown tags keep their text) ---------- */

const _ent = {'amp': '&', 'lt': '<', 'gt': '>', 'quot': '"', 'apos': "'", 'nbsp': ' '};

String decodeEntities(String s) => s.replaceAllMapped(RegExp(r'&(#x[0-9a-fA-F]+|#\d+|[a-zA-Z]+);'), (m) {
      final e = m.group(1)!;
      if (e.startsWith('#')) {
        final n = (e[1] == 'x' || e[1] == 'X') ? int.tryParse(e.substring(2), radix: 16) : int.tryParse(e.substring(1));
        return n != null && n > 0 && n < 0x110000 ? String.fromCharCode(n) : m.group(0)!;
      }
      return _ent[e.toLowerCase()] ?? m.group(0)!;
    });

const _blockTags = {'p', 'div', 'section', 'article', 'header', 'footer', 'main', 'aside', 'nav', 'tr', 'table', 'figure', 'figcaption'};

List<RtBlock> parseHtml(String src) {
  final blocks = <RtBlock>[];
  final style = {'b': 0, 'i': 0, 'u': 0, 'code': 0};
  final hrefs = <String?>[];
  final lists = <RtBlock>[];
  String? curT;
  int curLevel = 0;
  RtBlock? curList;
  var spans = <RtSpan>[];
  var skip = 0, pre = 0;

  void open(String t, {int level = 0, RtBlock? list}) {
    curT = t;
    curLevel = level;
    curList = list;
    spans = [];
  }

  void close() {
    if (curT == null) return;
    while (spans.isNotEmpty && !spans.first.code && spans.first.text.trim().isEmpty) {
      spans.removeAt(0);
    }
    if (spans.isNotEmpty && pre == 0) {
      spans[0] = spans[0].copy(text: spans[0].text.replaceFirst(RegExp(r'^\s+'), ''));
      final l = spans.length - 1;
      spans[l] = spans[l].copy(text: spans[l].text.replaceFirst(RegExp(r'\s+$'), ''));
    }
    if (curT == 'li') {
      if (spans.isNotEmpty) curList!.items.add(spans);
    } else if (curT == 'code') {
      blocks.add(RtBlock('code', text: spans.map((s) => s.text).join()));
    } else if (spans.isNotEmpty) {
      blocks.add(RtBlock(curT!, level: curLevel, spans: spans));
    }
    curT = null;
  }

  void text(String raw) {
    if (skip > 0) return;
    var t = decodeEntities(raw);
    if (pre == 0) t = t.replaceAll(RegExp(r'\s+'), ' ');
    if (t.isEmpty || (curT == null && t.trim().isEmpty)) return;
    if (curT == null) open('p');
    spans.add(RtSpan(t,
        b: style['b']! > 0,
        i: style['i']! > 0,
        u: style['u']! > 0,
        code: style['code']! > 0 && curT != 'code',
        href: hrefs.isNotEmpty ? hrefs.last : null));
  }

  void newList(String t) {
    final b = RtBlock(t);
    blocks.add(b);
    lists.add(b);
  }

  final re = RegExp(r'<!--[\s\S]*?-->|<(/?)([a-zA-Z][a-zA-Z0-9]*)([^>]*)>|([^<]+|<)');
  for (final m in re.allMatches(src)) {
    if (m.group(4) != null) {
      text(m.group(4)!);
      continue;
    }
    if (m.group(2) == null) continue; // comment
    final end = m.group(1) == '/';
    final tag = m.group(2)!.toLowerCase();
    final d = end ? -1 : 1;
    if (tag == 'script' || tag == 'style') {
      skip = (skip + d).clamp(0, 99);
      continue;
    }
    if (skip > 0) continue;
    if (tag == 'b' || tag == 'strong') {
      style['b'] = style['b']! + d;
    } else if (tag == 'i' || tag == 'em') {
      style['i'] = style['i']! + d;
    } else if (tag == 'u') {
      style['u'] = style['u']! + d;
    } else if (tag == 'code' && pre == 0) {
      style['code'] = style['code']! + d;
    } else if (tag == 'a') {
      if (end) {
        if (hrefs.isNotEmpty) hrefs.removeLast();
      } else {
        final h = RegExp(r'''href\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))''', caseSensitive: false).firstMatch(m.group(3) ?? '');
        hrefs.add(h == null ? null : safeHref(decodeEntities(h.group(1) ?? h.group(2) ?? h.group(3) ?? '')));
      }
    } else if (tag == 'br') {
      if (curT != null) spans.add(const RtSpan('\n'));
    } else if (tag == 'hr') {
      close();
      blocks.add(RtBlock('hr'));
    } else if (RegExp(r'^h[1-6]$').hasMatch(tag)) {
      close();
      if (!end) open('h', level: int.parse(tag[1]));
    } else if (tag == 'blockquote') {
      close();
      if (!end) open('quote');
    } else if (tag == 'pre') {
      close();
      pre = (pre + d).clamp(0, 99);
      if (!end) open('code');
    } else if (tag == 'ul' || tag == 'ol') {
      close();
      if (end) {
        if (lists.isNotEmpty) lists.removeLast();
      } else {
        newList(tag);
      }
    } else if (tag == 'li') {
      close();
      if (!end) {
        if (lists.isEmpty) newList('ul');
        open('li', list: lists.last);
      }
    } else if (tag == 'td' || tag == 'th') {
      if (curT != null && !end) spans.add(const RtSpan('  '));
    } else if (_blockTags.contains(tag)) {
      close();
    }
    style.updateAll((k, v) => v < 0 ? 0 : v);
  }
  close();
  return blocks.where((b) => !((b.t == 'ul' || b.t == 'ol') && b.items.isEmpty)).toList();
}

/* ---------- Code colouring ---------- */

const _kw = {
  'js': 'const let var function return if else for while do switch case break continue new class extends import from export default async await try catch finally throw typeof instanceof in of this null undefined true false',
  'dart': 'final const var void return if else for while do switch case break continue new class extends implements with import export async await try catch finally throw is as in this super null true false late required static dynamic int double String bool List Map',
  'python': 'def return if elif else for while in not and or is import from as class try except finally raise with lambda yield pass break continue None True False self async await global',
  'java': 'public private protected static final void class interface extends implements return if else for while do switch case break continue new try catch finally throw throws this super null true false int long double float boolean char String fun val var override package import',
  'sql': 'select from where and or not insert into values update set delete create table drop alter join left right inner outer on group by order having limit as null is in like primary key',
  'json': 'true false null',
};

/// One line → (text, kind) pairs; kind is '' | kw | str | num | com | tag.
List<(String, String)> highlightLine(String line, String lang) {
  if (lang == 'text') return [(line, '')];
  final kw = (_kw[lang] ?? '').split(' ').where((w) => w.isNotEmpty).toSet();
  final ci = lang == 'sql';
  final comment = switch (lang) {
    'python' => '#.*',
    'sql' => '--.*',
    'html' => r'<!--.*?(?:-->|$)',
    'css' => r'/\*.*?(?:\*/|$)',
    _ => r'//.*|/\*.*?(?:\*/|$)',
  };
  final tag = lang == 'html' ? r'|(</?[a-zA-Z][\w-]*|/?>)' : '';
  final re = RegExp('($comment)|("(?:[^"\\\\]|\\\\.)*"?|\'(?:[^\'\\\\]|\\\\.)*\'?|`[^`]*`?)|(\\b\\d+(?:\\.\\d+)?\\b)|([A-Za-z_\$][\\w\$]*)$tag');
  final out = <(String, String)>[];
  var last = 0;
  for (final m in re.allMatches(line)) {
    if (m.group(0)!.isEmpty) continue;
    if (m.start > last) out.add((line.substring(last, m.start), ''));
    final w = m.group(4);
    final k = m.group(1) != null
        ? 'com'
        : m.group(2) != null
            ? 'str'
            : m.group(3) != null
                ? 'num'
                : w != null
                    ? (kw.contains(ci ? w.toLowerCase() : w) ? 'kw' : '')
                    : (tag.isNotEmpty && m.group(5) != null ? 'tag' : '');
    out.add((m.group(0)!, k));
    last = m.end;
  }
  if (last < line.length) out.add((line.substring(last), ''));
  return out;
}

String fileKind(String name) {
  final m = RegExp(r'\.([a-zA-Z0-9]+)$').firstMatch(name);
  final ext = m?.group(1)?.toLowerCase() ?? '';
  if (ext == 'pdf') return 'pdf';
  if (const ['doc', 'docx', 'txt', 'rtf', 'odt', 'ppt', 'pptx'].contains(ext)) return 'doc';
  if (const ['xls', 'xlsx', 'csv', 'ods'].contains(ext)) return 'sheet';
  if (const ['png', 'jpg', 'jpeg', 'gif', 'webp', 'svg'].contains(ext)) return 'image';
  if (const ['zip', 'rar', '7z', 'tar', 'gz'].contains(ext)) return 'zip';
  if (const ['mp3', 'wav', 'm4a', 'ogg', 'aac'].contains(ext)) return 'audio';
  if (const ['mp4', 'mov', 'mkv', 'webm', 'avi'].contains(ext)) return 'video';
  return 'other';
}

String officeViewer(String url) => 'https://view.officeapps.live.com/op/embed.aspx?src=${Uri.encodeComponent(url)}';
