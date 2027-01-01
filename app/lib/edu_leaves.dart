// The learning apps. Mirrors web/src/EduLeaves.jsx; answers, scores and paid courses are decided by the server.
part of 'leaves.dart';

final List<_TlRow> _edKinds = [for (final k in jsonDecode(_edConfig) as List) (k as Map).cast<String, dynamic>()];
_TlRow _edKind(String id) => _edKinds.firstWhere((k) => k['id'] == id, orElse: () => _edKinds.first);

Widget? _eduLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  if (type != 'eduhome' && type != 'eduview') return null;
  final view = type == 'eduhome' ? 'home' : _s(p, 'view', 'progress');
  final kind = _edKind(_s(p, 'look', 'online'));
  final design = _tlPick('designs', _s(p, 'design', 'aurora'));
  return _Edu(key: ValueKey('ed $view ${kind['id']} ${design['id']}'), env: env, view: view, kind: kind, design: design, color: _c(p, 'color') ?? primary, place: _s(p, 'place', ''));
}

class _Edu extends StatefulWidget {
  const _Edu({super.key, required this.env, required this.view, required this.kind, required this.design, required this.color, required this.place});
  final LeafEnv env;
  final String view, place;
  final _TlRow kind, design;
  final Color color;
  @override
  State<_Edu> createState() => _EduState();
}

class _EduState extends State<_Edu> with _TlSkin<_Edu> {
  @override
  _TlRow get kind => widget.kind;
  @override
  _TlRow get d => widget.design;
  @override
  Color get color => widget.color;
  @override
  String get place => widget.place.isEmpty ? _str(kind['name']) : widget.place;
  String get engine => _str(kind['engine']);
  String get noun => _str(kind['noun']);
  String get many => noun == 'quiz' ? 'quizzes' : '${noun}s';
  String get view => widget.view;
  bool get planner => engine == 'planner';
  bool get scored => engine == 'quiz' || engine == 'course';

  final data = <String, List<_TlRow>>{};
  List<_TlRow> mine = [];
  _TlRow? me, result, editing, payTo;
  String open = '', tag = 'All', day = _tlDay(), type = '', right = 'A';
  bool loading = false, again = false, busy = false, locked = false, loadedPieces = false, flipped = false;
  int card = 0, seen = -1, end = 0;
  int? reading;
  double size = 14.5;
  Map<String, String>? answers; // a test that is running
  Timer? clock;

  List<_TlRow> rows(String name) => data[name] ?? const [];
  String get role => _str(me?['role']).isEmpty ? 'user' : _str(me?['role']);
  bool get staff => role == 'admin' || role == 'teacher';
  List<_TlRow> get units => [...mine, ...rows('unit_list')];
  _TlRow? get unit => units.where((u) => u['id'] == open).firstOrNull;
  bool get mayEdit => unit != null && (staff || (_str(unit!['maker']).isNotEmpty && engine == 'cards'));
  bool get online => AppData.instance.hasServer && AppData.instance.loggedIn;

  @override
  void initState() {
    super.initState();
    AppData.instance.addListener(_load);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    AppData.instance.removeListener(_load);
    clock?.cancel();
    for (final c in boxes.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<Map> flow(String name, [Map<String, dynamic> body = const {}]) async => await AppData.instance.api(name, method: 'POST', body: body, quiet: true) as Map;
  static List<_TlRow> list(Object? v) => [for (final r in v is List ? v : const []) (r as Map).cast<String, dynamic>()];

  Future<void> fetch(String name, [Map<String, dynamic> body = const {}]) async {
    try {
      final res = await flow(name, body);
      data[name] = list(res['items']);
      if (name == 'unit_list') mine = list(res['mine']);
      if (name == 'piece_list') locked = _n(res['locked']) == 1;
    } on DataError catch (_) {
      data[name] ??= [];
    }
  }

  /// Everything this screen shows. Runs again after a change and after logging in or out.
  Future<void> _load({bool force = false}) async {
    if (!mounted || !online) return;
    if (loading) {
      again = true;
      return;
    }
    if (!force && !again && seen == AppData.instance.version) return;
    seen = AppData.instance.version;
    loading = true;
    again = false;
    try {
      try {
        me = ((await flow('me'))['me'] as Map?)?.cast<String, dynamic>();
      } on DataError catch (_) {}
      await Future.wait([
        if (planner) fetch('task_list') else fetch('unit_list'),
        if (!planner) fetch('mark_list'),
        if (scored && view == 'progress') fetch('result_list'),
        if (engine == 'course' && view == 'progress') fetch('enrol_list'),
      ]);
      if (open.isNotEmpty) await loadUnit();
    } finally {
      loading = false;
    }
    if (mounted) setState(() {});
    if (again) _load();
  }

  Future<void> loadUnit() async {
    final id = open;
    await fetch('piece_list', {'unit': id});
    if (scored) await fetch('board', {'unit': id});
    if (engine == 'course' && _n(unit?['price']) > 0) {
      try {
        payTo = list((await flow('info_get'))['items']).firstOrNull;
      } on DataError catch (_) {}
    }
    if (mounted && id == open) setState(() => loadedPieces = true);
  }

  void say(String message) {
    if (mounted && message.isNotEmpty) ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(message)));
  }

  /// Runs a change, shows its message and reads the screen again.
  Future<Map?> send(String name, Map<String, dynamic> body, {bool quiet = false}) async {
    if (busy) return null;
    busy = true;
    try {
      final res = await flow(name, body);
      if (!quiet) say('${res['message'] ?? 'Saved'}');
      busy = false;
      await _load(force: true);
      return res;
    } on DataError catch (e) {
      say(e.message);
      return null;
    } finally {
      busy = false;
    }
  }

  String armed = '';
  bool sure(String key) {
    if (armed == key) {
      armed = '';
      return true;
    }
    armed = key;
    Future.delayed(const Duration(seconds: 4), () {
      if (armed == key) armed = '';
    });
    say('Tap again to confirm');
    return false;
  }

  bool marked(String piece, String what) => rows('mark_list').any((m) => m['piece'] == piece && m['kind'] == what);
  void mark(String piece, String what, bool on) => send('mark_set', {'unit': open, 'piece': piece, 'kind': what, 'on': on ? '1' : ''}, quiet: true);

  void redraw() => setState(() {});
  void setTag(String t) => setState(() => tag = t);
  void setDay(String v) => setState(() => day = v);

  void back() {
    clock?.cancel();
    setState(() {
      open = '';
      answers = null;
      result = null;
      reading = null;
      editing = null;
      card = 0;
      flipped = false;
    });
  }

  String val(String key) => ctl(key).text.trim();

  // ---- the teacher's two forms ----

  void editUnit(_TlRow u) {
    for (final k in ['title', 'about', 'tag', 'price', 'minutes', 'negative']) {
      ctl('u $k').text = _str(u[k]) == '0' ? '' : _str(u[k]);
    }
    setState(() => editing = {...u, 'form': 'unit'});
  }

  List<String> get types => switch (engine) { 'course' => ['Lesson', 'Question'], 'quiz' => ['Question', 'Reading'], 'cards' => ['Card'], _ => ['Chapter'] };

  void addPiece() {
    for (final k in ['title', 'body', 'a', 'b', 'c', 'd', 'url', 'why']) {
      ctl('p $k').text = '';
    }
    setState(() {
      type = types.first;
      right = 'A';
      editing = {'form': 'piece'};
    });
  }

  Widget unitForm() {
    final id = _str(editing!['id']);
    return box(col([
      head('${id.isEmpty ? 'New' : 'Edit'} $noun'),
      input('u title', 'Title'),
      input('u about', 'About', type: 'long'),
      input('u tag', 'Group'),
      if (engine == 'quiz') input('u minutes', 'Minutes (0 is no limit)', type: 'number'),
      if (engine == 'quiz') input('u negative', 'Marks cut for a wrong answer', type: 'number'),
      if (engine == 'course' && staff) input('u price', 'Price in ₹ (0 is free)', type: 'number'),
      button('Save', () async {
        final res = await send('unit_save', {'id': id, 'title': val('u title'), 'about': val('u about'), 'tag': val('u tag'), 'price': _n(val('u price')), 'minutes': _n(val('u minutes')), 'negative': _n(val('u negative'))});
        if (res != null && mounted) setState(() => editing = null);
      }),
      button('Cancel', () => setState(() => editing = null), ghost: true),
    ], gap: 10));
  }

  Widget pieceForm() => box(col([
        head('Add ${type.toLowerCase()}'),
        if (types.length > 1) pills(types, type, (x) => setState(() => type = x)),
        if (type == 'Question') ...[
          input('p title', 'Question', type: 'long'),
          input('p a', 'Option A'),
          input('p b', 'Option B'),
          input('p c', 'Option C'),
          input('p d', 'Option D'),
          muted('Right option'),
          pills(const ['A', 'B', 'C', 'D'], right, (x) => setState(() => right = x)),
          input('p why', 'Explanation (optional)', type: 'long'),
        ] else if (type == 'Card') ...[
          input('p title', 'Front'),
          input('p body', 'Back', type: 'long'),
        ] else ...[
          input('p title', 'Title'),
          input('p body', 'Text', type: 'long'),
          if (engine == 'course') input('p url', 'Video or file link (optional)'),
        ],
        button('Save', () async {
          final res = await send('piece_save', {
            'unit': open,
            'type': type == 'Question' ? 'Q' : type == 'Card' ? 'C' : 'L',
            for (final k in ['title', 'body', 'a', 'b', 'c', 'd', 'url', 'why']) k: val('p $k'),
            'right': right.toLowerCase(),
          });
          if (res != null && mounted) setState(() => editing = null);
        }),
        button('Cancel', () => setState(() => editing = null), ghost: true),
      ], gap: 10));

  Widget removePiece(_TlRow p) => Align(
        alignment: Alignment.centerLeft,
        child: small('Remove', () {
          if (sure('piece ${p['id']}')) send('piece_remove', {'unit': open, 'id': p['id']});
        }, ghost: true, tint: _tlRed),
      );

  // ---- a test ----

  void start() {
    final minutes = _n(unit?['minutes']);
    clock?.cancel();
    setState(() {
      answers = {};
      result = null;
      end = DateTime.now().millisecondsSinceEpoch + (minutes * 60000).round();
    });
    if (minutes <= 0) return;
    clock = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!mounted) return;
      if (DateTime.now().millisecondsSinceEpoch >= end) {
        submit();
      } else {
        setState(() {});
      }
    });
  }

  Future<void> submit() async {
    clock?.cancel();
    final res = await send('quiz_submit', {'unit': open, 'answers': '|${answers!.entries.map((e) => '${e.key}:${e.value}').join('|')}|'}, quiet: true);
    if (res != null && mounted) setState(() => result = res.cast<String, dynamic>());
  }

  List<Widget> test(List<_TlRow> questions) {
    final keys = {for (final k in list(result?['keys'])) _str(k['piece']): k};
    final left = math.max(0, ((end - DateTime.now().millisecondsSinceEpoch) / 1000).ceil());
    const green = Color(0xFF16A34A);
    Widget option(_TlRow q, String o) {
      final id = _str(q['id']);
      final picked = answers![id] == o;
      final good = result != null && keys[id]?['right'] == o;
      final bad = result != null && picked && !good;
      final edge = good ? green : bad ? _tlRed : picked ? color : line;
      return Material(
        color: good ? green.withValues(alpha: .13) : bad ? _tlRed.withValues(alpha: .13) : picked ? soft : Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(math.min(radius, 12)), side: BorderSide(color: edge, width: picked || good || bad ? 2 : 1)),
        child: InkWell(
          onTap: result != null ? null : () => setState(() => answers![id] = o),
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11), child: text('${o.toUpperCase()}. ${q[o]}', size: 13, weight: FontWeight.w700)),
        ),
      );
    }

    return [
      if (result != null)
        hero('${_tlTrim(_n(result!['score']))}/${_str(result!['total'])}', '${result!['right']} right · ${result!['wrong']} wrong')
      else
        spread('${answers!.length} of ${questions.length} answered', _n(unit?['minutes']) > 0 ? '${(left ~/ 60).toString().padLeft(2, '0')}:${(left % 60).toString().padLeft(2, '0')}' : '', second: tone),
      for (var i = 0; i < questions.length; i++)
        box(col([
          text('${i + 1}. ${questions[i]['title']}', size: 14, weight: FontWeight.w800),
          for (final o in const ['a', 'b', 'c', 'd'])
            if (_str(questions[i][o]).isNotEmpty) option(questions[i], o),
          if (result != null && _str(keys[questions[i]['id']]?['why']).isNotEmpty) muted(_str(keys[questions[i]['id']]?['why'])),
        ], gap: 8)),
      if (result == null) button('Submit', submit),
      button(result == null ? 'Leave the test' : 'Done', () {
        clock?.cancel();
        setState(() {
          answers = null;
          result = null;
        });
      }, ghost: true),
    ];
  }

  // ---- one course, quiz, deck or book ----

  List<Widget> inside() {
    final u = unit!;
    final pieces = rows('piece_list').where((p) => p['unit'] == open).toList();
    final lessons = pieces.where((p) => p['type'] == 'L').toList();
    final questions = pieces.where((p) => p['type'] == 'Q').toList();
    final cards = pieces.where((p) => p['type'] == 'C').toList();
    if (answers != null) return test(questions);
    if (editing != null) return [editing!['form'] == 'unit' ? unitForm() : pieceForm()];
    if (reading != null && reading! < lessons.length) {
      final p = lessons[reading!];
      final saved = marked(_str(p['id']), 'save');
      return [
        Wrap(spacing: 8, runSpacing: 8, children: [
          small('← Back', () => setState(() => reading = null), ghost: true),
          small('A−', () => setState(() => size = math.max(12, size - 1.5)), ghost: true),
          small('A+', () => setState(() => size = math.min(22, size + 1.5)), ghost: true),
          small(saved ? '★ Saved' : '☆ Bookmark', () => mark(_str(p['id']), 'save', !saved), ghost: !saved),
        ]),
        text(_str(p['title']), size: 21, weight: FontWeight.w800, title: true),
        Text(_str(p['body']), style: style(size).copyWith(height: 1.75, fontFamily: serif)),
        muted('${reading! + 1} of ${lessons.length}'),
        Row(children: [
          if (reading! > 0) Expanded(child: button('Previous', () => setState(() => reading = reading! - 1), ghost: true)),
          if (reading! > 0 && reading! < lessons.length - 1) const SizedBox(width: 8),
          if (reading! < lessons.length - 1) Expanded(child: button('Next', () => setState(() => reading = reading! + 1))),
        ]),
        if (mayEdit) removePiece(p),
      ];
    }
    final done = lessons.where((p) => marked(_str(p['id']), 'done')).length;
    final known = cards.where((p) => marked(_str(p['id']), 'done')).length;
    final c = cards.isEmpty ? null : cards[card % cards.length];
    void next(bool ok) {
      mark(_str(c!['id']), 'done', ok);
      setState(() {
        card++;
        flipped = false;
      });
    }

    final board = rows('board').where((r) => r['unit'] == open).take(5).toList();
    return [
      Align(alignment: Alignment.centerLeft, child: small('← Back', back, ghost: true)),
      text(_str(u['title']), size: 21, weight: FontWeight.w800, title: true),
      if (_str(u['about']).isNotEmpty) muted(_str(u['about'])),
      if (!loadedPieces)
        muted('Loading…')
      else if (locked)
        box(col([
          head('Unlock for ${_tlMoney(u['price'])}'),
          muted(_str(payTo?['upi']).isEmpty ? 'Payments are not set up yet. Ask the seller.' : 'Pay ${_tlMoney(u['price'])} by UPI to ${payTo!['upi']}, then write the reference number here.'),
          if (_str(payTo?['upi']).isNotEmpty) button('Open UPI app', () => widget.env.onAction({'type': 'url', 'url': 'upi://pay?pa=${Uri.encodeComponent(_str(payTo!['upi']))}&pn=${Uri.encodeComponent(place)}&am=${_tlTrim(_n(u['price']))}&cu=INR'}), ghost: true),
          input('ref', 'UPI reference number'),
          button('I have paid', () async {
            final res = await send('enrol_add', {'unit': open, 'ref': val('ref')});
            if (res != null) ctl('ref').clear();
          }),
        ]))
      else ...[
        if (engine == 'course' && lessons.isNotEmpty) spread('$done of ${lessons.length} lessons done', '${(done / lessons.length * 100).round()}%', second: tone),
        if (engine == 'course' && lessons.isNotEmpty) bar(done / lessons.length),
        if (engine == 'course')
          for (final p in lessons)
            box(col([
              text(_str(p['title']), size: 14.5, weight: FontWeight.w800, title: true),
              text(_str(p['body']), size: 13),
              if (_str(p['url']).isNotEmpty) Align(alignment: Alignment.centerLeft, child: small('Open video / file', () => widget.env.onAction({'type': 'url', 'url': p['url']}), ghost: true)),
              Wrap(spacing: 8, runSpacing: 8, children: [
                small(marked(_str(p['id']), 'done') ? '✓ Done' : 'Mark done', () => mark(_str(p['id']), 'done', !marked(_str(p['id']), 'done')), ghost: !marked(_str(p['id']), 'done')),
                if (mayEdit) removePiece(p),
              ]),
            ], gap: 8)),
        if ((engine == 'books' || engine == 'quiz') && lessons.isNotEmpty) head(engine == 'books' ? 'Chapters' : 'Read first'),
        if (engine == 'books' || engine == 'quiz')
          for (var i = 0; i < lessons.length; i++) box(spread(_str(lessons[i]['title']), marked(_str(lessons[i]['id']), 'save') ? '★' : '›', second: tone), onTap: () => setState(() => reading = i), row: true),
        if (engine == 'cards' && c != null) ...[
          spread('Card ${card % cards.length + 1} of ${cards.length}', '$known known', second: tone),
          bar(known / cards.length),
          box(
            SizedBox(
              height: 190,
              child: Center(
                child: SingleChildScrollView(child: text(_str(flipped ? c['body'] : c['title']), size: flipped ? 17 : 26, weight: FontWeight.w800, color: flipped ? Colors.white : ink, align: TextAlign.center, title: true)),
              ),
            ),
            fill: flipped ? color : null,
            onTap: () => setState(() => flipped = !flipped),
          ),
          if (flipped)
            Row(children: [Expanded(child: button('Again', () => next(false), ghost: true)), const SizedBox(width: 8), Expanded(child: button('I knew it', () => next(true)))])
          else
            muted('Tap the card to flip it'),
          if (mayEdit) removePiece(c),
        ],
        if (questions.isNotEmpty) ...[
          button('${engine == 'quiz' ? 'Start' : 'Take the quiz'} · ${questions.length} question${questions.length == 1 ? '' : 's'}${_n(u['minutes']) > 0 ? ' · ${_tlTrim(_n(u['minutes']))} min' : ''}', start),
          if (_n(u['negative']) > 0) muted('${_tlTrim(_n(u['negative']))} marks are cut for a wrong answer.'),
          if (mayEdit)
            for (final q in questions) box(col([text(_str(q['title']), size: 12.5), removePiece(q)], gap: 6), row: true),
          if (board.isNotEmpty) head('Leaderboard'),
          for (var i = 0; i < board.length; i++) box(spread('${i + 1}. ${_str(board[i]['name']).isEmpty ? 'Learner' : board[i]['name']}', '${_tlTrim(_n(board[i]['score']))}/${_str(board[i]['total'])}', second: tone), row: true),
        ],
        if (pieces.isEmpty) empty(mayEdit ? 'Nothing inside yet. Add the first one.' : 'Nothing inside yet.'),
      ],
      if (mayEdit) ...[
        button('+ Add ${types.map((t) => t.toLowerCase()).join(' or ')}', addPiece),
        button('Edit $noun', () => editUnit(u), ghost: true),
        button('Delete $noun', () async {
          if (!sure('unit $open')) return;
          if (await send('unit_remove', {'unit': open}) != null) back();
        }, ghost: true, tint: _tlRed),
      ],
    ];
  }

  List<Widget> catalogue() {
    if (editing != null) return [unitForm()];
    final all = units;
    final tags = {for (final u in all) if (_str(u['tag']).isNotEmpty) _str(u['tag'])}.toList();
    final q = ctl('q').text.toLowerCase();
    final shown = all.where((u) => (tag == 'All' || u['tag'] == tag) && '${u['title']} ${u['about']} ${u['tag']}'.toLowerCase().contains(q)).toList();
    int count(String what) => rows('mark_list').where((m) => m['kind'] == what).length;
    return [
      edHome(_EdModel(
        big: '${all.length}',
        label: '$many to explore',
        stats: engine == 'quiz' ? const [] : [('${count('done')}', engine == 'cards' ? 'cards known' : 'done'), ('${count('save')}', 'saved')],
        find: 'Search $many',
        tags: tags.length > 1 ? ['All', ...tags] : const [],
        items: [for (final u in shown) _EdItem(_str(u['title']), _str(u['about']), _n(u['price']) > 0 ? _tlMoney(u['price']) : _str(u['maker']).isNotEmpty ? 'Mine' : _str(u['tag']), () => openUnit(_str(u['id'])))],
      )),
      if (online && data['unit_list'] == null) muted('Loading…') else if (shown.isEmpty) empty(all.isEmpty ? 'No $many yet' : 'Nothing matches here'),
      if (staff || engine == 'cards') button('+ Add $noun', () => editUnit({})),
    ];
  }

  void openUnit(String id) {
    setState(() {
      open = id;
      loadedPieces = false;
      card = 0;
      flipped = false;
    });
    loadUnit();
  }

  // ---- study planner ----

  void editTask(_TlRow t) {
    ctl('t title').text = _str(t['title']);
    ctl('t subject').text = _str(t['subject']);
    ctl('t minutes').text = _str(t['minutes']);
    setState(() => editing = t);
  }

  Map<String, dynamic> task(_TlRow t, [Map<String, dynamic> more = const {}]) => {for (final k in ['id', 'title', 'subject', 'day', 'minutes', 'done']) k: t[k] ?? '', ...more};

  List<Widget> plan() {
    if (editing != null) {
      final t = editing!;
      final id = _str(t['id']);
      return [
        box(col([
          head(id.isEmpty ? 'New session' : 'Edit session'),
          input('t title', 'What will you study?'),
          input('t subject', 'Subject'),
          muted('Day'),
          button(_tlNice(t['day']), () async {
            final pick = await showDatePicker(context: context, initialDate: DateTime.tryParse(_str(t['day'])) ?? DateTime.now(), firstDate: DateTime(2024), lastDate: DateTime(2100));
            if (pick != null && mounted) setState(() => editing = {...t, 'day': '${pick.year}-${pick.month.toString().padLeft(2, '0')}-${pick.day.toString().padLeft(2, '0')}'});
          }, ghost: true),
          input('t minutes', 'Minutes', type: 'number'),
          button('Save', () async {
            final res = await send('task_save', task(t, {'title': val('t title'), 'subject': val('t subject'), 'minutes': _n(val('t minutes'))}));
            if (res != null && mounted) setState(() => editing = null);
          }),
          button('Cancel', () => setState(() => editing = null), ghost: true),
          if (id.isNotEmpty)
            button('Delete', () async {
              if (!sure('task $id')) return;
              if (await send('task_remove', {'id': id}) != null && mounted) setState(() => editing = null);
            }, ghost: true, tint: _tlRed),
        ], gap: 10)),
      ];
    }
    final tasks = rows('task_list');
    final shown = tasks.where((t) => t['day'] == day).toList();
    final minutes = shown.fold<double>(0, (a, t) => a + _n(t['minutes']));
    return [
      edHome(_EdModel(
        big: _tlTrim(minutes),
        label: 'minutes planned for this day',
        stats: [('${shown.where((t) => t['done'] == '1').length}/${shown.length}', 'done'), ('${tasks.where((t) => t['done'] != '1').length}', 'open in all')],
        days: true,
        sessions: [
          for (final t in shown)
            _EdSession(_str(t['title']), [_str(t['subject']), if (_n(t['minutes']) > 0) '${_tlTrim(_n(t['minutes']))} min'].where((x) => x.isNotEmpty).join(', '), t['done'] == '1',
                () => send('task_save', task(t, {'done': t['done'] == '1' ? '' : '1'}), quiet: true), () => editTask(t)),
        ],
      )),
      if (shown.isEmpty) empty('Nothing planned. Add a session.'),
      button('+ Add session', () => editTask({'day': day, 'minutes': 30})),
    ];
  }

  List<Widget> progress() {
    final title = text('Your progress', size: 24, weight: FontWeight.w800, title: true);
    Widget number(String value, String label, double s) => box(Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [text(value, size: s, weight: FontWeight.w800, color: tone), muted(label)]));
    if (planner) {
      final done = rows('task_list').where((t) => t['done'] == '1');
      final by = <String, double>{};
      for (final t in done) {
        final key = _str(t['subject']).isEmpty ? 'Other' : _str(t['subject']);
        by[key] = (by[key] ?? 0) + _n(t['minutes']);
      }
      final top = by.values.fold<double>(1, math.max);
      return [
        title,
        number('${_tlTrim(done.fold<double>(0, (a, t) => a + _n(t['minutes'])))} min', 'studied and ticked off', 34),
        for (final e in by.entries) col([spread(e.key, '${_tlTrim(e.value)} min', second: tone), bar(e.value / top)], gap: 4),
      ];
    }
    final results = rows('result_list');
    final got = results.fold<double>(0, (a, r) => a + _n(r['score']));
    final of = results.fold<double>(0, (a, r) => a + _n(r['total']));
    int count(String what) => rows('mark_list').where((m) => m['kind'] == what).length;
    final numbers = [
      if (scored) ('${results.length}', 'tests taken'),
      if (scored) (of > 0 ? '${(got / of * 100).round()}%' : '—', 'average score'),
      ('${count('done')}', engine == 'cards' ? 'cards known' : 'lessons done'),
      ('${count('save')}', 'bookmarks'),
    ];
    final enrols = rows('enrol_list');
    return [
      title,
      for (var i = 0; i < numbers.length; i += 2)
        Row(children: [Expanded(child: number(numbers[i].$1, numbers[i].$2, 26)), const SizedBox(width: 10), Expanded(child: number(numbers[i + 1].$1, numbers[i + 1].$2, 26))]),
      if (results.isNotEmpty) head('Recent tests'),
      for (final r in results.take(20)) box(spread(_str(r['title']), '${_tlTrim(_n(r['score']))}/${_str(r['total'])}', second: tone), row: true),
      if (enrols.isNotEmpty) head(role == 'admin' ? 'Payments' : 'My purchases'),
      for (final e in enrols)
        box(
            col([
              spread(role == 'admin' ? '${e['title']} · ${e['name']}' : _str(e['title']), _str(e['status']), second: tone),
              muted('${_tlMoney(e['price'])} · ref ${e['ref']}'),
              if (role == 'admin' && e['status'] == 'Waiting')
                Wrap(spacing: 8, children: [
                  small('Accept', () => send('enrol_decide', {'id': e['id'], 'ok': '1'})),
                  small('Reject', () => send('enrol_decide', {'id': e['id'], 'ok': ''}), ghost: true),
                ]),
            ], gap: 6),
            row: true),
    ];
  }

  List<Widget> profile() => [
        text('Profile', size: 24, weight: FontWeight.w800, title: true),
        box(col([
          text(_str(me?['name']).isEmpty ? 'Learner' : _str(me?['name']), size: 17, weight: FontWeight.w800),
          muted(_str(me?['email'])),
          text(role == 'user' ? 'Learner' : role, size: 12, weight: FontWeight.w800, color: tone),
        ], gap: 4)),
        if (engine == 'course' && role == 'admin')
          box(col([
            head('Where buyers pay you'),
            input('upi', 'Your UPI ID'),
            button('Save UPI ID', () => send('info_save', {'upi': val('upi'), 'phone': ''})),
          ])),
        button('Log out', () => AppData.instance.run({'type': 'logout'}), ghost: true),
        button('Delete account', () async {
          if (!sure('account')) return;
          try {
            await AppData.instance.deleteAccount();
          } on DataError catch (e) {
            say(e.message);
          }
        }, ghost: true, tint: _tlRed),
      ];

  @override
  Widget build(BuildContext context) {
    if (AppData.instance.hasServer && !AppData.instance.loggedIn) {
      return col([empty('Log in to start'), button('Log in', () => widget.env.onAction({'type': 'screen', 'screen': 'login'}))]);
    }
    if (view == 'profile') return col(profile());
    if (view == 'progress') return col(progress());
    if (planner) return col(plan());
    return col(unit != null ? inside() : catalogue());
  }
}
