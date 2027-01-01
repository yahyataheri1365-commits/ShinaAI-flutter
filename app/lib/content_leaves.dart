// Content components: rich text editor, Markdown / HTML / code viewers, PDF and document viewers, file card,
// timeline, news and social feeds, comments, reviews, testimonials, FAQ, comparisons, team, counters, logos.
// Props and defaults match shared/components.js; the web look is in web/src/ContentLeaves.jsx.
part of 'leaves.dart';

Widget? _contentLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  switch (type) {
    case 'richtext':
      return _RichTextEditor(p: p);
    case 'markdown':
      return RtBlocks(blocks: parseMarkdown(_s(p, 'text')), size: _d(p, 'size', 15));
    case 'htmlview':
      return RtBlocks(blocks: parseHtml(_s(p, 'html')), size: _d(p, 'size', 15));
    case 'codeview':
      return _CodeView(p: p);
    case 'pdfview':
      return _embed(context, p, pdf: true);
    case 'docview':
      return _embed(context, p, pdf: false);
    case 'filecard':
      return _fileCard(context, p, primary);
    case 'timeline':
      return _timeline(p, _c(p, 'color') ?? primary);
    case 'newsfeed':
      return _newsFeed(context, p, env, primary);
    case 'socialfeed':
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final post in _objs(p, 'posts'))
          Padding(padding: const EdgeInsets.only(bottom: 12), child: _SocialPost(post: post, env: env, showImage: _b(p, 'showImages', true))),
      ]);
    case 'comments':
      return _Comments(p: p);
    case 'reviews':
      return _reviews(p);
    case 'testimonials':
      return _Testimonials(p: p, env: env);
    case 'faq':
      return _Faq(p: p);
    case 'productcompare':
      return _productCompare(p, env, _c(p, 'color') ?? primary);
    case 'pricingcompare':
      return _PricingCompare(p: p, env: env);
    case 'team':
      return _team(p, env, primary);
    case 'statscounter':
      return _stats(p, _c(p, 'color') ?? primary);
    case 'logocloud':
      return _logos(p, env);
  }
  return null;
}

/* ---------- Markdown / HTML blocks ---------- */

Future<void> _openLink(String href) async {
  final uri = Uri.tryParse(href);
  if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// Draws parsed Markdown / HTML blocks. Link taps open the browser, mail or dialler.
class RtBlocks extends StatefulWidget {
  const RtBlocks({super.key, required this.blocks, this.size = 15});
  final List<RtBlock> blocks;
  final double size;
  @override
  State<RtBlocks> createState() => _RtBlocksState();
}

class _RtBlocksState extends State<RtBlocks> {
  final _taps = <TapGestureRecognizer>[];

  void _clear() {
    for (final t in _taps) {
      t.dispose();
    }
    _taps.clear();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  InlineSpan _spans(List<RtSpan> spans, TextStyle base, Color link) => TextSpan(style: base, children: [
        for (final s in spans)
          TextSpan(
            text: s.text,
            style: TextStyle(
              fontWeight: s.b ? FontWeight.w700 : null,
              fontStyle: s.i ? FontStyle.italic : null,
              decoration: s.u || s.href != null ? TextDecoration.underline : null,
              color: s.href != null ? link : null,
              fontFamily: s.code ? 'monospace' : null,
              backgroundColor: s.code ? const Color(0xFFF1F5F9) : null,
            ),
            recognizer: s.href == null ? null : (TapGestureRecognizer()..onTap = () => _openLink(s.href!)).also(_taps.add),
          ),
      ]);

  @override
  Widget build(BuildContext context) {
    _clear();
    final link = Theme.of(context).colorScheme.primary;
    final size = widget.size;
    final base = TextStyle(fontSize: size, height: 1.55, color: const Color(0xFF334155));
    const hSizes = [0, 1.6, 1.35, 1.18, 1.05, 1.0, 0.9];
    final out = <Widget>[];
    for (final b in widget.blocks) {
      switch (b.t) {
        case 'h':
          out.add(Semantics(
            header: true,
            child: Text.rich(_spans(b.spans, base.copyWith(fontSize: size * hSizes[b.level.clamp(1, 6)], fontWeight: FontWeight.w700, height: 1.3, color: const Color(0xFF0F172A)), link)),
          ));
        case 'quote':
          out.add(Container(
            padding: const EdgeInsets.fromLTRB(12, 4, 0, 4),
            decoration: const BoxDecoration(border: Border(left: BorderSide(color: Color(0xFFCBD5E1), width: 3))),
            child: Text.rich(_spans(b.spans, base.copyWith(fontStyle: FontStyle.italic, color: const Color(0xFF475569)), link)),
          ));
        case 'code':
          out.add(Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(10)),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Text(b.text, style: const TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.5, color: Color(0xFFE2E8F0))),
            ),
          ));
        case 'hr':
          out.add(const Divider(height: 4, color: Color(0xFFE2E8F0)));
        case 'ul':
        case 'ol':
          out.add(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < b.items.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: 22, child: Text(b.t == 'ol' ? '${i + 1}.' : '•', style: base)),
                  Expanded(child: Text.rich(_spans(b.items[i], base, link))),
                ]),
              ),
          ]));
        default:
          out.add(Text.rich(_spans(b.spans, base, link)));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < out.length; i++) ...[if (i > 0) const SizedBox(height: 10), out[i]],
    ]);
  }
}

extension _Also<T> on T {
  T also(void Function(T) f) {
    f(this);
    return this;
  }
}

class _RichTextEditor extends StatefulWidget {
  const _RichTextEditor({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_RichTextEditor> createState() => _RichTextEditorState();
}

class _RichTextEditorState extends State<_RichTextEditor> {
  late final ctrl = TextEditingController(text: _s(widget.p, 'initial'));
  bool preview = false;

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  // Wraps the selection (or inserts at the start of the line) with Markdown marks.
  void _wrap(String before, {String? after, bool line = false}) {
    final t = ctrl.text;
    var sel = ctrl.selection;
    if (!sel.isValid) sel = TextSelection.collapsed(offset: t.length);
    final a = sel.start, b = sel.end;
    if (line) {
      final ls = a == 0 ? 0 : t.lastIndexOf('\n', a - 1) + 1;
      ctrl.value = TextEditingValue(
        text: t.substring(0, ls) + before + t.substring(ls),
        selection: TextSelection(baseOffset: a + before.length, extentOffset: b + before.length),
      );
    } else {
      final inner = a == b ? 'text' : t.substring(a, b);
      final close = after ?? before;
      ctrl.value = TextEditingValue(
        text: t.substring(0, a) + before + inner + close + t.substring(b),
        selection: TextSelection(baseOffset: a + before.length, extentOffset: a + before.length + inner.length),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final label = _s(p, 'label');
    final height = _d(p, 'height', 160);
    final primary = Theme.of(context).colorScheme.primary;
    Widget tool(String text, String tip, VoidCallback f, {TextStyle? style}) => Tooltip(
          message: tip,
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: preview ? null : f,
            child: SizedBox(width: 36, height: 34, child: Center(child: Text(text, style: style))),
          ),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (label.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
      Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(border: Border.all(color: const Color(0xFFCBD5E1)), borderRadius: BorderRadius.circular(12), color: Colors.white),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            color: const Color(0xFFF8FAFC),
            padding: const EdgeInsets.all(2),
            child: Row(children: [
              tool('B', 'Bold', () => _wrap('**'), style: const TextStyle(fontWeight: FontWeight.w800)),
              tool('I', 'Italic', () => _wrap('*'), style: const TextStyle(fontStyle: FontStyle.italic)),
              tool('H', 'Heading', () => _wrap('## ', line: true)),
              tool('•', 'Bullet list', () => _wrap('- ', line: true)),
              tool('1.', 'Numbered list', () => _wrap('1. ', line: true)),
              tool('❝', 'Quote', () => _wrap('> ', line: true)),
              const Spacer(),
              TextButton(onPressed: () => setState(() => preview = !preview), child: Text(preview ? 'Edit' : 'Preview', style: TextStyle(color: preview ? primary : null))),
            ]),
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          SizedBox(
            height: height,
            child: preview
                ? SingleChildScrollView(padding: const EdgeInsets.all(12), child: RtBlocks(blocks: parseMarkdown(ctrl.text)))
                : TextField(
                    controller: ctrl,
                    expands: true,
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    textAlignVertical: TextAlignVertical.top,
                    decoration: InputDecoration(border: InputBorder.none, contentPadding: const EdgeInsets.all(12), hintText: _s(p, 'placeholder')),
                  ),
          ),
        ]),
      ),
    ]);
  }
}

/* ---------- code ---------- */

const _codeColors = {
  'dark': {'bg': 0xFF0F172A, 'fg': 0xFFE2E8F0, 'num': 0xFF64748B, 'kw': 0xFFC084FC, 'str': 0xFF86EFAC, 'nm': 0xFFFDBA74, 'com': 0xFF64748B, 'tag': 0xFF7DD3FC, 'bar': 0xFF1E293B},
  'light': {'bg': 0xFFF8FAFC, 'fg': 0xFF0F172A, 'num': 0xFF94A3B8, 'kw': 0xFF7C3AED, 'str': 0xFF15803D, 'nm': 0xFFC2410C, 'com': 0xFF94A3B8, 'tag': 0xFF0369A1, 'bar': 0xFFE2E8F0},
};

TextSpan _highlighted(String code, String lang, Map<String, int> col, TextStyle base) {
  const kinds = {'kw': 'kw', 'str': 'str', 'num': 'nm', 'com': 'com', 'tag': 'tag'};
  final lines = code.split('\n');
  return TextSpan(style: base, children: [
    for (var i = 0; i < lines.length; i++) ...[
      for (final (t, k) in highlightLine(lines[i], lang)) TextSpan(text: t, style: k.isEmpty ? null : TextStyle(color: Color(col[kinds[k]]!))),
      if (i < lines.length - 1) const TextSpan(text: '\n'),
    ],
  ]);
}

/// Text field that colours its own code.
class _CodeController extends TextEditingController {
  _CodeController(String text, this.lang, this.col) : super(text: text);
  String lang;
  Map<String, int> col;
  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) =>
      _highlighted(text, lang, col, style ?? const TextStyle());
}

class _CodeView extends StatefulWidget {
  const _CodeView({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_CodeView> createState() => _CodeViewState();
}

class _CodeViewState extends State<_CodeView> {
  late final _CodeController ctrl = _CodeController(_s(widget.p, 'code'), _lang, _col)..addListener(_changed);
  bool copied = false;
  String get _lang => _s(widget.p, 'language', 'js');
  Map<String, int> get _col => _codeColors[_s(widget.p, 'theme', 'dark')] ?? _codeColors['dark']!;
  void _changed() => setState(() {});

  @override
  void didUpdateWidget(covariant _CodeView old) {
    super.didUpdateWidget(old);
    ctrl
      ..lang = _lang
      ..col = _col;
    if (old.p['code'] != widget.p['code']) ctrl.text = _s(widget.p, 'code');
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final col = _col;
    final lines = ctrl.text.split('\n').length;
    const style = TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.6);
    final strut = StrutStyle.fromTextStyle(style, forceStrutHeight: true);
    final body = _b(p, 'editable', false)
        ? IntrinsicWidth(
            child: TextField(
              controller: ctrl,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              style: style.copyWith(color: Color(col['fg']!)),
              strutStyle: strut,
              cursorColor: Color(col['fg']!),
              decoration: const InputDecoration(isCollapsed: true, border: InputBorder.none),
            ),
          )
        : Text.rich(_highlighted(ctrl.text, _lang, col, style.copyWith(color: Color(col['fg']!))), strutStyle: strut, softWrap: false);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ColoredBox(
        color: Color(col['bg']!),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            color: Color(col['bar']!),
            padding: const EdgeInsets.fromLTRB(12, 2, 4, 2),
            child: Row(children: [
              Expanded(child: Text(_lang == 'text' ? 'Text' : _lang.toUpperCase(), style: TextStyle(fontSize: 11, letterSpacing: .5, color: Color(col['fg']!)))),
              if (_b(p, 'copy', true))
                TextButton(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: ctrl.text));
                    if (!mounted) return;
                    setState(() => copied = true);
                    Future.delayed(const Duration(milliseconds: 1200), () { if (mounted) setState(() => copied = false); });
                  },
                  child: Text(copied ? 'Copied ✓' : 'Copy', style: TextStyle(fontSize: 12, color: Color(col['fg']!))),
                ),
            ]),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: _d(p, 'maxHeight', 320)),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (_b(p, 'lineNumbers', true))
                  Padding(
                    padding: const EdgeInsets.only(left: 10, right: 12),
                    child: Text([for (var i = 1; i <= lines; i++) '$i'].join('\n'),
                        textAlign: TextAlign.right, strutStyle: strut, style: style.copyWith(color: Color(col['num']!))),
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.only(left: _b(p, 'lineNumbers', true) ? 0 : 12, right: 12),
                    child: body,
                  ),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/* ---------- files and documents ---------- */

const _kindStyle = {
  'pdf': ('PDF', Color(0xFFDC2626)), 'doc': ('DOC', Color(0xFF2563EB)), 'sheet': ('XLS', Color(0xFF16A34A)), 'image': ('IMG', Color(0xFF7C3AED)),
  'zip': ('ZIP', Color(0xFFB45309)), 'audio': ('MP3', Color(0xFFDB2777)), 'video': ('MP4', Color(0xFF0891B2)), 'other': ('FILE', Color(0xFF475569)),
};

Widget _fileBadge(String kind, {double size = 44}) {
  final (t, c) = _kindStyle[kind] ?? _kindStyle['other']!;
  return Container(
    width: size, height: size * 1.1,
    decoration: BoxDecoration(color: c.withValues(alpha: .1), borderRadius: BorderRadius.circular(10)),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.insert_drive_file_outlined, size: size * .4, color: c),
      Text(t, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: c, letterSpacing: .5)),
    ]),
  );
}

Widget _fileCard(BuildContext context, Map<String, dynamic> p, Color primary) {
  final name = _s(p, 'name');
  final kind = _s(p, 'kind', 'auto') == 'auto' ? fileKind(name) : _s(p, 'kind');
  final url = _s(p, 'url');
  final size = _s(p, 'size');
  return Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        _fileBadge(kind),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
            if (size.isNotEmpty) Text(size, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
          ]),
        ),
        FilledButton(onPressed: url.startsWith('http') ? () => _openLink(url) : null, child: Text(_s(p, 'button', 'Download'))),
      ]),
    ),
  );
}

Widget _embed(BuildContext context, Map<String, dynamic> p, {required bool pdf}) {
  final url = _s(p, 'url');
  final ok = url.startsWith('http');
  final height = _d(p, 'height', 480);
  final primary = Theme.of(context).colorScheme.primary;
  return Container(
    height: height,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(border: Border.all(color: const Color(0xFFE2E8F0)), borderRadius: BorderRadius.circular(14), color: const Color(0xFFF1F5F9)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
        child: Row(children: [
          _fileBadge(pdf ? 'pdf' : fileKind(url), size: 32),
          const SizedBox(width: 10),
          Expanded(child: Text(_s(p, 'title'), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600))),
          if (pdf && ok && _b(p, 'download', true)) TextButton(onPressed: () => _openLink(url), child: Text('Open', style: TextStyle(color: primary))),
        ]),
      ),
      const Divider(height: 1, color: Color(0xFFE2E8F0)),
      Expanded(
        child: !ok
            ? Center(child: Text(pdf ? 'No PDF link yet.' : 'No document link yet.', style: const TextStyle(color: Color(0xFF64748B))))
            : pdf
                ? AppPdf(url: url)
                : AppWebView(url: officeViewer(url)),
      ),
    ]),
  );
}

/* ---------- lists of content ---------- */

Widget _timeline(Map<String, dynamic> p, Color color) {
  final items = _objs(p, 'items');
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    for (var i = 0; i < items.length; i++)
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: 16,
            child: Column(children: [
              const SizedBox(height: 3),
              Container(
                width: 14, height: 14,
                decoration: BoxDecoration(shape: BoxShape.circle, color: _b(items[i], 'done', true) ? color : Colors.white, border: Border.all(color: color, width: 2)),
              ),
              if (i < items.length - 1)
                Expanded(child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 2), color: _b(items[i + 1], 'done', true) ? color : const Color(0xFFE2E8F0))),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(_s(items[i], 'title'), style: const TextStyle(fontWeight: FontWeight.w600))),
                  if (_s(items[i], 'time').isNotEmpty) Text(_s(items[i], 'time'), style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                ]),
                if (_s(items[i], 'body').isNotEmpty)
                  Padding(padding: const EdgeInsets.only(top: 2), child: Text(_s(items[i], 'body'), style: const TextStyle(fontSize: 14, color: Color(0xFF475569)))),
              ]),
            ),
          ),
        ]),
      ),
  ]);
}

bool _hasPic(Map<String, dynamic> it) => (it['srcUpload'] is String && (it['srcUpload'] as String).isNotEmpty) || _s(it, 'src').startsWith('http');

Widget _newsFeed(BuildContext context, Map<String, dynamic> p, LeafEnv env, Color primary) {
  final cards = _s(p, 'layout', 'list') == 'cards';
  final items = _objs(p, 'items');
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    for (final it in items)
      () {
        final meta = [_s(it, 'source'), _s(it, 'time')].where((s) => s.isNotEmpty).join(' · ');
        void tap() => _runItem(env, it['action']);
        if (cards) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Card(
              clipBehavior: Clip.antiAlias,
              margin: EdgeInsets.zero,
              child: InkWell(
                onTap: tap,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  pictureOf(it, env, height: 160, width: double.infinity),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if (meta.isNotEmpty) Text(meta, style: TextStyle(fontSize: 12, color: primary, fontWeight: FontWeight.w600)),
                      Text(_s(it, 'title'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.35)),
                      if (_s(it, 'summary').isNotEmpty) Text(_s(it, 'summary'), style: const TextStyle(fontSize: 14, color: Color(0xFF64748B))),
                    ]),
                  ),
                ]),
              ),
            ),
          );
        }
        return InkWell(
          onTap: tap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9)))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (meta.isNotEmpty) Text(meta, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                  Text(_s(it, 'title'), style: const TextStyle(fontWeight: FontWeight.w600, height: 1.35)),
                  if (_s(it, 'summary').isNotEmpty)
                    Text(_s(it, 'summary'), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                ]),
              ),
              const SizedBox(width: 12),
              ClipRRect(borderRadius: BorderRadius.circular(10), child: pictureOf(it, env, height: 84, width: 84)),
            ]),
          ),
        );
      }(),
  ]);
}

String _compact(num n) => n >= 1e6
    ? '${(n / 1e6).toStringAsFixed(n >= 1e7 ? 0 : 1)}M'
    : n >= 1e3
        ? '${(n / 1e3).toStringAsFixed(n >= 1e4 ? 0 : 1)}k'
        : '${n.round()}';

String _initials(String name) => name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(2).map((w) => w[0].toUpperCase()).join();

Widget _personPic(Map<String, dynamic> it, LeafEnv env, String name, double size, Color color, {String urlKey = 'src', String uploadKey = 'srcUpload', bool round = true}) {
  final has = (it[uploadKey] is String && (it[uploadKey] as String).isNotEmpty) || _s(it, urlKey).startsWith('http');
  final radius = BorderRadius.circular(round ? size : size * .22);
  return ClipRRect(
    borderRadius: radius,
    child: has
        ? pictureOf(it, env, urlKey: urlKey, uploadKey: uploadKey, height: size, width: size)
        : Container(
            width: size, height: size,
            color: color,
            alignment: Alignment.center,
            child: Text(_initials(name), style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: size * .38)),
          ),
  );
}

class _SocialPost extends StatefulWidget {
  const _SocialPost({required this.post, required this.env, required this.showImage});
  final Map<String, dynamic> post;
  final LeafEnv env;
  final bool showImage;
  @override
  State<_SocialPost> createState() => _SocialPostState();
}

class _SocialPostState extends State<_SocialPost> {
  bool liked = false;
  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final primary = Theme.of(context).colorScheme.primary;
    final likes = _d(post, 'likes', 0) + (liked ? 1 : 0);
    Widget action(IconData icon, String label, {Color? color, VoidCallback? onTap}) => Expanded(
          child: TextButton.icon(
            onPressed: onTap ?? () {},
            style: TextButton.styleFrom(foregroundColor: color ?? const Color(0xFF475569)),
            icon: Icon(icon, size: 18),
            label: Text(label, style: const TextStyle(fontSize: 13)),
          ),
        );
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            _personPic(post, widget.env, _s(post, 'author'), 40, primary, urlKey: 'avatarUrl', uploadKey: 'avatarUpload'),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_s(post, 'author'), style: const TextStyle(fontWeight: FontWeight.w600)),
                if (_s(post, 'time').isNotEmpty) Text(_s(post, 'time'), style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
              ]),
            ),
          ]),
        ),
        if (_s(post, 'text').isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 10), child: Text(_s(post, 'text'))),
        if (widget.showImage && _hasPic(post)) pictureOf(post, widget.env, height: 220, width: double.infinity),
        const Divider(height: 1, color: Color(0xFFF1F5F9)),
        Row(children: [
          action(liked ? Icons.favorite : Icons.favorite_border, _compact(likes), color: liked ? const Color(0xFFE11D48) : null, onTap: () => setState(() => liked = !liked)),
          action(Icons.chat_bubble_outline, _compact(_d(post, 'comments', 0))),
          action(Icons.share_outlined, 'Share'),
        ]),
      ]),
    );
  }
}

class _Comments extends StatefulWidget {
  const _Comments({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_Comments> createState() => _CommentsState();
}

class _CommentsState extends State<_Comments> {
  final added = <Map<String, dynamic>>[];
  final liked = <int>{};
  final ctrl = TextEditingController();

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  void _send() {
    final t = ctrl.text.trim();
    if (t.isEmpty) return;
    setState(() {
      added.add({'name': 'You', 'time': 'now', 'text': t, 'likes': 0});
      ctrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final primary = Theme.of(context).colorScheme.primary;
    final all = [..._objs(p, 'items'), ...added];
    final title = _s(p, 'title');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (title.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text.rich(TextSpan(text: title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700), children: [
            TextSpan(text: '  (${all.length})', style: const TextStyle(color: Color(0xFF94A3B8), fontWeight: FontWeight.w500)),
          ])),
        ),
      for (var i = 0; i < all.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _personPic(const {}, const LeafEnv(onAction: _noAction, onNavigate: _noNav, uploads: {}), _s(all[i], 'name'), 34, primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(14)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_s(all[i], 'name'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    Text(_s(all[i], 'text')),
                  ]),
                ),
                Row(children: [
                  if (_s(all[i], 'time').isNotEmpty)
                    Padding(padding: const EdgeInsets.only(left: 10, right: 6), child: Text(_s(all[i], 'time'), style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)))),
                  TextButton(
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact, foregroundColor: liked.contains(i) ? primary : const Color(0xFF64748B)),
                    onPressed: () => setState(() => liked.contains(i) ? liked.remove(i) : liked.add(i)),
                    child: Text(() {
                      final n = _d(all[i], 'likes', 0).round() + (liked.contains(i) ? 1 : 0);
                      return n > 0 ? 'Like · $n' : 'Like';
                    }(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                ]),
              ]),
            ),
          ]),
        ),
      if (_b(p, 'allowNew', true))
        Row(children: [
          Expanded(
            child: TextField(
              controller: ctrl,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                hintText: _s(p, 'placeholder', 'Write a comment…'),
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(999)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: _send, tooltip: 'Send', icon: const Icon(Icons.send)),
        ]),
    ]);
  }
}

Future<void> _noAction(Map<String, dynamic> _) async {}
void _noNav(String _) {}

Widget _stars(double value, Color color, {double size = 14}) => Semantics(
      label: '${value.toStringAsFixed(1)} out of 5 stars',
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < 5; i++) Icon(i < value.round() ? Icons.star_rounded : Icons.star_outline_rounded, size: size + 2, color: i < value.round() ? color : const Color(0xFFCBD5E1)),
      ]),
    );

Widget _reviews(Map<String, dynamic> p) {
  final items = _objs(p, 'items');
  final color = _c(p, 'color') ?? const Color(0xFFF59E0B);
  final avg = items.isEmpty ? 0.0 : items.map((r) => _d(r, 'rating', 5)).reduce((a, b) => a + b) / items.length;
  int count(int n) => items.where((r) => _d(r, 'rating', 5).round() == n).length;
  final title = _s(p, 'title');
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    if (title.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
    if (_b(p, 'summary', true) && items.isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Column(children: [
            Text(avg.toStringAsFixed(1), style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800, height: 1)),
            const SizedBox(height: 4),
            _stars(avg, color),
            Text('${items.length} review${items.length == 1 ? '' : 's'}', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          ]),
          const SizedBox(width: 16),
          Expanded(
            child: Column(children: [
              for (final n in [5, 4, 3, 2, 1])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(children: [
                    SizedBox(width: 12, child: Text('$n', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)))),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(value: count(n) / items.length, minHeight: 6, color: color, backgroundColor: const Color(0xFFE2E8F0)),
                      ),
                    ),
                  ]),
                ),
            ]),
          ),
        ]),
      ),
    for (final r in items)
      Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFF1F5F9)))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(_s(r, 'name'), style: const TextStyle(fontWeight: FontWeight.w600))),
            if (_s(r, 'date').isNotEmpty) Text(_s(r, 'date'), style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
          ]),
          const SizedBox(height: 4),
          _stars(_d(r, 'rating', 5), color),
          if (_s(r, 'text').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(_s(r, 'text'), style: const TextStyle(color: Color(0xFF334155)))),
        ]),
      ),
  ]);
}

class _Testimonials extends StatefulWidget {
  const _Testimonials({required this.p, required this.env});
  final Map<String, dynamic> p;
  final LeafEnv env;
  @override
  State<_Testimonials> createState() => _TestimonialsState();
}

class _TestimonialsState extends State<_Testimonials> {
  int i = 0;
  Timer? timer;

  void _start() {
    timer?.cancel();
    final n = _objs(widget.p, 'items').length;
    if (!_b(widget.p, 'autoplay', true) || n < 2) return;
    timer = Timer.periodic(Duration(milliseconds: (_d(widget.p, 'interval', 5) * 1000).round()), (_) {
      if (mounted) setState(() => i = (i + 1) % n);
    });
  }

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(covariant _Testimonials old) {
    super.didUpdateWidget(old);
    _start();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = _objs(widget.p, 'items');
    if (items.isEmpty) return const SizedBox.shrink();
    final color = _c(widget.p, 'color') ?? Theme.of(context).colorScheme.primary;
    final it = items[i.clamp(0, items.length - 1)];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          Text('“', style: TextStyle(fontSize: 48, height: .8, color: color, fontFamily: 'serif')),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Column(key: ValueKey(i), children: [
              Text(_s(it, 'quote'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, height: 1.55)),
              const SizedBox(height: 12),
              Row(mainAxisSize: MainAxisSize.min, children: [
                _personPic(it, widget.env, _s(it, 'name'), 40, color),
                const SizedBox(width: 10),
                Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_s(it, 'name'), style: const TextStyle(fontWeight: FontWeight.w600)),
                  if (_s(it, 'role').isNotEmpty) Text(_s(it, 'role'), style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                ])),
              ]),
            ]),
          ),
          if (items.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (var j = 0; j < items.length; j++)
                  GestureDetector(
                    onTap: () => setState(() => i = j),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
                      width: j == i ? 18 : 8, height: 8,
                      decoration: BoxDecoration(color: j == i ? color : const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
              ]),
            ),
        ]),
      ),
    );
  }
}

class _Faq extends StatefulWidget {
  const _Faq({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_Faq> createState() => _FaqState();
}

class _FaqState extends State<_Faq> {
  String q = '';
  int open = 0;

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final color = _c(p, 'color') ?? Theme.of(context).colorScheme.primary;
    final items = _objs(p, 'items');
    final query = q.trim().toLowerCase();
    final title = _s(p, 'title');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (title.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
      if (_b(p, 'search', true))
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(
            onChanged: (v) => setState(() => q = v),
            decoration: InputDecoration(hintText: 'Search questions', prefixIcon: const Icon(Icons.search), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
          ),
        ),
      for (var i = 0; i < items.length; i++)
        if (query.isEmpty || '${_s(items[i], 'title')} ${_s(items[i], 'body')}'.toLowerCase().contains(query))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: open == i ? color.withValues(alpha: .4) : const Color(0xFFE2E8F0)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => open = open == i ? -1 : i),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      Expanded(child: Text(_s(items[i], 'title'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
                      AnimatedRotation(turns: open == i ? .125 : 0, duration: const Duration(milliseconds: 200), child: Icon(Icons.add, color: color)),
                    ]),
                  ),
                ),
                if (open == i && _s(items[i], 'body').isNotEmpty)
                  Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 14), child: Text(_s(items[i], 'body'), style: const TextStyle(color: Color(0xFF475569)))),
              ]),
            ),
          ),
    ]);
  }
}

bool? _yesNo(String s) {
  final t = s.trim().toLowerCase();
  if (const ['yes', 'y', 'true', '✓', 'haan', 'ha'].contains(t)) return true;
  if (const ['no', 'n', 'false', '✗', 'x', 'nahi'].contains(t)) return false;
  return null;
}

Widget _productCompare(Map<String, dynamic> p, LeafEnv env, Color color) {
  final prods = _objs(p, 'products');
  final rows = _objs(p, 'rows');
  final hl = color.withValues(alpha: .07);
  Widget cell(String v, bool best) {
    final yn = _yesNo(v);
    if (yn == true) return const Text('✓', style: TextStyle(color: Color(0xFF16A34A), fontWeight: FontWeight.w800));
    if (yn == false) return const Text('✗', style: TextStyle(color: Color(0xFFCBD5E1), fontWeight: FontWeight.w800));
    return Text(v.isEmpty ? '–' : v, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, fontWeight: best ? FontWeight.w600 : null));
  }

  return SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Container(
      decoration: BoxDecoration(border: Border.all(color: const Color(0xFFE2E8F0)), borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: Table(
        defaultColumnWidth: const FixedColumnWidth(100),
        columnWidths: const {0: FixedColumnWidth(110)},
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        border: const TableBorder(horizontalInside: BorderSide(color: Color(0xFFF1F5F9))),
        children: [
          TableRow(children: [
            const SizedBox.shrink(),
            for (final pr in prods)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                decoration: _b(pr, 'best', false) ? BoxDecoration(color: hl, border: Border(top: BorderSide(color: color, width: 3))) : null,
                child: Column(children: [
                  if (_hasPic(pr)) ClipRRect(borderRadius: BorderRadius.circular(10), child: pictureOf(pr, env, height: 56, width: 56)),
                  const SizedBox(height: 4),
                  Text(_s(pr, 'name'), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (_s(pr, 'price').isNotEmpty) Text(_s(pr, 'price'), style: TextStyle(color: color, fontWeight: FontWeight.w700)),
                ]),
              ),
          ]),
          for (final r in rows)
            TableRow(children: [
              Padding(padding: const EdgeInsets.all(10), child: Text(_s(r, 'label'), style: const TextStyle(fontSize: 13, color: Color(0xFF475569)))),
              for (var j = 0; j < prods.length; j++)
                Container(
                  color: _b(prods[j], 'best', false) ? hl : null,
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                  alignment: Alignment.center,
                  child: cell(() {
                    final vals = _strs(r, 'values', const []);
                    return j < vals.length ? vals[j] : '';
                  }(), _b(prods[j], 'best', false)),
                ),
            ]),
        ],
      ),
    ),
  );
}

class _PricingCompare extends StatefulWidget {
  const _PricingCompare({required this.p, required this.env});
  final Map<String, dynamic> p;
  final LeafEnv env;
  @override
  State<_PricingCompare> createState() => _PricingCompareState();
}

class _PricingCompareState extends State<_PricingCompare> {
  bool yearly = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final color = _c(p, 'color') ?? Theme.of(context).colorScheme.primary;
    final plans = _objs(p, 'plans');
    final canYear = _b(p, 'toggle', true) && plans.any((pl) => _s(pl, 'yearly').isNotEmpty);
    final scroll = _s(p, 'layout', 'stack') == 'scroll';
    Widget plan(Map<String, dynamic> pl) {
      final best = _b(pl, 'best', false);
      final useYear = yearly && _s(pl, 'yearly').isNotEmpty;
      return Card(
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: best ? color : const Color(0xFFE2E8F0), width: best ? 2 : 1)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text(_s(pl, 'name'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
              if (best)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999)),
                  child: const Text('Most popular', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
            ]),
            const SizedBox(height: 4),
            Text.rich(TextSpan(text: useYear ? _s(pl, 'yearly') : _s(pl, 'price'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800), children: [
              TextSpan(text: ' / ${useYear ? 'year' : 'month'}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF64748B))),
            ])),
            if (_s(pl, 'note').isNotEmpty) Text(_s(pl, 'note'), style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            const SizedBox(height: 8),
            for (final f in _strs(pl, 'features', const []))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.check, size: 18, color: color),
                  const SizedBox(width: 8),
                  Expanded(child: Text(f, style: const TextStyle(fontSize: 14, color: Color(0xFF334155)))),
                ]),
              ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: best
                  ? FilledButton(style: FilledButton.styleFrom(backgroundColor: color), onPressed: () => _runItem(widget.env, pl['action']), child: Text(_s(pl, 'button')))
                  : FilledButton.tonal(onPressed: () => _runItem(widget.env, pl['action']), child: Text(_s(pl, 'button'))),
            ),
          ]),
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (canYear)
        Center(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SegmentedButton<bool>(
              segments: const [ButtonSegment(value: false, label: Text('Monthly')), ButtonSegment(value: true, label: Text('Yearly'))],
              selected: {yearly},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => yearly = s.first),
            ),
          ),
        ),
      if (scroll)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final pl in plans) Padding(padding: const EdgeInsets.only(right: 12), child: SizedBox(width: 240, child: plan(pl))),
          ]),
        )
      else
        for (final pl in plans) Padding(padding: const EdgeInsets.only(bottom: 12), child: plan(pl)),
    ]);
  }
}

/// Equal-width grid that wraps (used by team, counters and logos).
Widget _grid(int columns, double gap, List<Widget> children) => LayoutBuilder(builder: (context, c) {
      final cols = columns.clamp(1, 6);
      final w = (c.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(spacing: gap, runSpacing: gap, children: [for (final ch in children) SizedBox(width: w.isFinite && w > 0 ? w : null, child: ch)]);
    });

Widget _flexWhen(bool flex, Widget child) => flex ? Flexible(child: child) : child;

Widget _team(Map<String, dynamic> p, LeafEnv env, Color primary) {
  final cols = _d(p, 'columns', 2).round();
  final round = _s(p, 'shape', 'circle') == 'circle';
  final size = cols >= 4 ? 56.0 : cols == 3 ? 68.0 : cols == 2 ? 84.0 : 96.0;
  final title = _s(p, 'title');
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    if (title.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
    _grid(cols, 14, [
      for (final m in _objs(p, 'members'))
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: m['action'] is Map ? () => _runItem(env, m['action']) : null,
          child: Flex(
            direction: cols == 1 ? Axis.horizontal : Axis.vertical,
            children: [
              _personPic(m, env, _s(m, 'name'), size, primary, round: round),
              SizedBox(width: cols == 1 ? 14 : 0, height: cols == 1 ? 0 : 8),
              _flexWhen(
                cols == 1,
                Column(
                  crossAxisAlignment: cols == 1 ? CrossAxisAlignment.start : CrossAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_s(m, 'name'), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
                    if (_s(m, 'role').isNotEmpty) Text(_s(m, 'role'), style: TextStyle(fontSize: 12, color: primary, fontWeight: FontWeight.w600)),
                    if (_s(m, 'bio').isNotEmpty)
                      Text(_s(m, 'bio'), textAlign: cols == 1 ? TextAlign.start : TextAlign.center, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                  ],
                ),
              ),
            ],
          ),
        ),
    ]),
  ]);
}

String _thousands(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

Widget _stats(Map<String, dynamic> p, Color color) {
  final animate = _b(p, 'animate', true);
  return _grid(_d(p, 'columns', 2).round(), 10, [
    for (final it in _objs(p, 'items'))
      Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: animate ? 0 : _d(it, 'value', 0), end: _d(it, 'value', 0)),
              duration: Duration(milliseconds: animate ? 1200 : 0),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('${_s(it, 'prefix')}${_thousands(v.round())}${_s(it, 'suffix')}',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: color, fontFeatures: const [FontFeature.tabularFigures()])),
              ),
            ),
            Text(_s(it, 'label'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
          ]),
        ),
      ),
  ]);
}

Widget _logos(Map<String, dynamic> p, LeafEnv env) {
  final h = _d(p, 'height', 40);
  final grey = _b(p, 'grayscale', true);
  final title = _s(p, 'title');
  const greyMatrix = <double>[0.2126, 0.7152, 0.0722, 0, 0, 0.2126, 0.7152, 0.0722, 0, 0, 0.2126, 0.7152, 0.0722, 0, 0, 0, 0, 0, 1, 0];
  return Column(children: [
    if (title.isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(title.toUpperCase(), style: const TextStyle(fontSize: 12, letterSpacing: 1.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
      ),
    _grid(_d(p, 'columns', 3).round(), 16, [
      for (final l in _objs(p, 'logos'))
        SizedBox(
          height: h,
          child: Center(
            child: Opacity(
              opacity: grey ? .7 : 1,
              child: _hasPic(l)
                  ? ColorFiltered(
                      colorFilter: grey ? const ColorFilter.matrix(greyMatrix) : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
                      child: pictureOf(l, env, height: h, fit: BoxFit.contain),
                    )
                  : Text(_s(l, 'label'), style: TextStyle(fontSize: h * .4 < 13 ? 13 : h * .4, fontWeight: FontWeight.w700, color: const Color(0xFF475569))),
            ),
          ),
        ),
    ]),
  ]);
}
