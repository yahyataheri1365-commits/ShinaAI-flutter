// The rental manager, one of the tool apps: rooms, tenants, rent collected, receipts and expenses.
// Each design has its own home screen. Mirrors web/src/RentLeaves.jsx.
part of 'leaves.dart';

const _rnGood = Color(0xFF16A34A), _rnPart = Color(0xFFD97706), _rnBad = Color(0xFFDC2626), _rnIdle = Color(0xFF64748B);
Color _rnTone(String s) => switch (s) { 'Paid' => _rnGood, 'Part paid' => _rnPart, 'Overdue' => _rnBad, 'Due' => _rnPart, _ => _rnIdle };
String _rnMonthName(String m) => '${_tlMonths[int.parse(m.substring(5)) - 1]} ${m.substring(0, 4)}';
String _rnShift(String m, int by) {
  final d = DateTime(int.parse(m.substring(0, 4)), int.parse(m.substring(5)) + by);
  return '${d.year}-${d.month.toString().padLeft(2, '0')}';
}

extension _TlRent on _ToolState {
  List<_TlRow> _rnList(Object? x) => [for (final r in x as List? ?? const []) (r as Map).cast<String, dynamic>()];
  List<_TlRow> get units => _rnList(v['units']);
  List<_TlRow> get spends => _rnList(v['spends']);
  String get month => day.substring(0, 7);
  bool vacant(_TlRow u) => _str(u['tenant']).isEmpty;

  double billed(_TlRow u, String m) => vacant(u) || m.compareTo(_str(u['from'])) < 0 ? 0 : _n(u['rent']) + _n((u['extra'] as Map?)?[m]);
  double paidIn(_TlRow u, String m) => _n(((u['paid'] as Map?)?[m] as Map?)?['amt']);

  /// Everything still owed up to the end of month [m], earlier months included.
  double owed(_TlRow u, String m) {
    if (vacant(u) || _str(u['from']).isEmpty) return 0;
    var sum = 0.0;
    var at = _str(u['from']);
    for (var i = 0; i < 120 && at.compareTo(m) <= 0; i++) {
      sum += billed(u, at) - paidIn(u, at);
      at = _rnShift(at, 1);
    }
    return math.max(0, sum);
  }

  String status(_TlRow u, String m) {
    if (vacant(u)) return 'Vacant';
    if (billed(u, m) == 0) return 'Not started';
    if (owed(u, m) <= 0) return 'Paid';
    if (paidIn(u, m) > 0) return 'Part paid';
    final now = _tlDay().substring(0, 7);
    final late = m.compareTo(now) < 0 || (m == now && DateTime.now().day > _n(u['due']));
    return late ? 'Overdue' : 'Due';
  }

  double get expected => units.fold(0.0, (s, u) => s + billed(u, month));
  double collectedIn(String m) => units.fold(0.0, (s, u) => s + paidIn(u, m) + _rnList(u['old']).where((o) => o['m'] == m).fold(0.0, (t, o) => t + _n(o['amt'])));
  double spentIn(String m) => spends.where((x) => _str(x['on']).startsWith(m)).fold(0.0, (s, x) => s + _n(x['amt']));
  double get pending => units.fold(0.0, (s, u) => s + owed(u, month));

  void keepUnit(_TlRow u) => set({'units': [for (final x in units) x['id'] == u['id'] ? u : x]});

  Widget one(String value, {double size = 13.5, FontWeight weight = FontWeight.w500, Color? tint, TextAlign? align, bool title = false}) =>
      Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: align, style: style(size, weight: weight, color: tint, title: title));

  /// A number that shrinks instead of running off the screen.
  Widget figure(String value, {double size = 20, Color? tint, Alignment at = Alignment.centerLeft}) =>
      FittedBox(fit: BoxFit.scaleDown, alignment: at, child: Text(value, style: style(size, weight: FontWeight.w800, color: tint, title: true)));

  Widget chip(String s) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: _rnTone(s).withValues(alpha: .14), borderRadius: BorderRadius.circular(99)),
        child: Text(s, style: style(10.5, weight: FontWeight.w800, color: _rnTone(s))),
      );

  Widget monthBar() => Row(children: [
        IconButton(onPressed: () {
          day = '${_rnShift(month, -1)}-01';
          set({});
        }, icon: Icon(Icons.chevron_left, color: ink), visualDensity: VisualDensity.compact),
        Expanded(child: one(_rnMonthName(month), size: 14, weight: FontWeight.w800, align: TextAlign.center, title: true)),
        IconButton(onPressed: () {
          day = '${_rnShift(month, 1)}-01';
          set({});
        }, icon: Icon(Icons.chevron_right, color: ink), visualDensity: VisualDensity.compact),
      ]);

  void openUnit(_TlRow u) {
    ctl('rn pay').text = owed(u, month) > 0 ? _tlTrim(owed(u, month)) : '';
    ctl('rn extra').text = _n((u['extra'] as Map?)?[month]) > 0 ? _tlTrim(_n((u['extra'] as Map)[month])) : '';
    set({'open': u['id']});
  }

  void editUnit([_TlRow? u]) {
    for (final key in ['name', 'tenant', 'phone', 'rent', 'due', 'deposit']) {
      ctl('rn $key').text = _str(u?[key]).isEmpty && key == 'due' ? '5' : _str(u?[key]);
    }
    edit = {...?u};
    set({});
  }

  void saveUnit() {
    final old = edit!;
    String val(String key) => ctl('rn $key').text.trim();
    if (val('name').isEmpty) return say('Write the room or shop name');
    if (val('tenant').isNotEmpty && _n(val('rent')) <= 0) return say('Write the monthly rent');
    final u = <String, dynamic>{
      ...old,
      'id': old['id'] ?? 'u${DateTime.now().microsecondsSinceEpoch}',
      'name': val('name'),
      'tenant': val('tenant'),
      'phone': val('phone'),
      'rent': _n(val('rent')),
      'due': _n(val('due')).clamp(1, 28),
      'deposit': _n(val('deposit')),
      'from': _str(old['tenant']).isEmpty ? month : old['from'],
    };
    edit = null;
    set({'units': old['id'] == null ? [...units, u] : [for (final x in units) x['id'] == u['id'] ? u : x]});
  }

  /// The tenant leaves: what they paid stays in the reports, the room starts clean.
  void moveOut(_TlRow u) {
    final paid = (u['paid'] as Map?) ?? const {};
    keepUnit({...u, 'tenant': '', 'phone': '', 'deposit': 0, 'from': '', 'paid': {}, 'extra': {}, 'old': [..._rnList(u['old']), for (final e in paid.entries) {'m': e.key, 'amt': _n((e.value as Map)['amt'])}]});
  }

  String receipt(_TlRow u) {
    final got = ((u['paid'] as Map?)?[month] as Map?) ?? const {};
    final other = _n((u['extra'] as Map?)?[month]);
    return [
      'RENT RECEIPT',
      place,
      '',
      'Tenant: ${u['tenant']}',
      'Room: ${u['name']}',
      'Month: ${_rnMonthName(month)}',
      'Rent: ${_tlMoney(u['rent'])}',
      if (other > 0) 'Other charges: ${_tlMoney(other)}',
      'Received: ${_tlMoney(got['amt'])} on ${_tlNice(got['on'])} by ${got['mode']}',
      'Balance: ${_tlMoney(owed(u, month))}',
    ].join('\n');
  }

  // ---- the five homes ----

  Widget unitLine(_TlRow u) => Row(children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(math.min(radius, 13))),
          child: Text(_str(u['name']).characters.take(3).toString(), maxLines: 1, style: style(12, weight: FontWeight.w800, color: tone)),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: col([one(vacant(u) ? _str(u['name']) : _str(u['tenant']), weight: FontWeight.w800), one(vacant(u) ? 'No tenant' : '${u['name']}, ${_tlMoney(u['rent'])} a month', size: 11.5, tint: mut)], gap: 1),
        ),
        const SizedBox(width: 8),
        chip(status(u, month)),
      ]);

  List<Widget> homeRing() => [
        box(Row(children: [
          ringOf(expected == 0 ? 0 : collectedIn(month) / expected, 104, 11, soft, color, figure('${expected == 0 ? 0 : (collectedIn(month) / expected * 100).round().clamp(0, 100)}%', size: 18, at: Alignment.center)),
          const SizedBox(width: 16),
          Expanded(child: col([muted('Collected'), figure(_tlMoney(collectedIn(month)), size: 24), muted('of ${_tlMoney(expected)}'), one('${_tlMoney(pending)} pending', size: 12, weight: FontWeight.w800, tint: pending > 0 ? _rnBad : _rnGood)], gap: 2)),
        ])),
        for (final u in units) box(unitLine(u), onTap: () => openUnit(u), row: true),
      ];

  List<Widget> homeTable() {
    Widget cells(Widget a, Widget b, Widget c) => Row(children: [Expanded(flex: 3, child: a), const SizedBox(width: 8), Expanded(flex: 4, child: b), const SizedBox(width: 8), Expanded(flex: 3, child: c)]);
    Widget ruled(Widget child, {VoidCallback? onTap, double width = 1, Color? rule}) =>
        InkWell(onTap: onTap, child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(border: Border(bottom: BorderSide(color: rule ?? line, width: width))), child: child));
    return [
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ruled(cells(muted('Room'), muted('Tenant'), one('Balance', size: 11.5, tint: mut, align: TextAlign.right)), rule: ink, width: 2),
        for (final u in units)
          ruled(
            cells(
              one(_str(u['name']), weight: FontWeight.w800),
              one(vacant(u) ? 'Vacant' : _str(u['tenant']), tint: vacant(u) ? mut : ink),
              figure(vacant(u) ? '-' : _tlMoney(owed(u, month)), size: 14, tint: owed(u, month) > 0 ? _rnTone(status(u, month)) : mut, at: Alignment.centerRight),
            ),
            onTap: () => openUnit(u),
          ),
        if (units.isNotEmpty) ruled(cells(one('Total', weight: FontWeight.w800), one('got ${_tlMoney(collectedIn(month))}', size: 11.5, tint: mut), figure(_tlMoney(pending), size: 16, at: Alignment.centerRight)), rule: ink, width: 2),
      ]),
    ];
  }

  List<Widget> homeDoors() => [
        Row(children: [
          for (final (i, s) in [('Collected', collectedIn(month)), ('Pending', pending)].indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(child: box(col([muted(s.$1), figure(_tlMoney(s.$2), size: 22, tint: i == 0 ? _rnGood : _rnBad)], gap: 2))),
          ],
        ]),
        LayoutBuilder(builder: (context, b) {
          final wide = (b.maxWidth - 10) / 2;
          return Wrap(spacing: 10, runSpacing: 10, children: [
            for (final u in units)
              SizedBox(
                width: wide,
                child: InkWell(
                  onTap: () => openUnit(u),
                  child: Container(
                    height: 132,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _rnTone(status(u, month)).withValues(alpha: .13),
                      border: Border.all(color: _rnTone(status(u, month)).withValues(alpha: .6)),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(40), bottom: Radius.circular(10)),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.center, children: [
                      one(_str(u['name']), size: 20, weight: FontWeight.w800, align: TextAlign.center),
                      one(vacant(u) ? 'To let' : _str(u['tenant']), size: 11.5, tint: mut, align: TextAlign.center),
                      const SizedBox(height: 8),
                      chip(status(u, month)),
                    ]),
                  ),
                ),
              ),
          ]);
        }),
      ];

  List<Widget> homeSlips() => [
        for (final u in units)
          box(
            col([
              Row(children: [
                Expanded(child: one(vacant(u) ? 'Vacant room' : _str(u['tenant']), size: 17, weight: FontWeight.w800, title: true)),
                const SizedBox(width: 8),
                Transform.rotate(
                  angle: -.12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(border: Border.all(color: _rnTone(status(u, month)), width: 2), borderRadius: BorderRadius.circular(5)),
                    child: Text(status(u, month).toUpperCase(), style: style(10.5, weight: FontWeight.w900, color: _rnTone(status(u, month)))),
                  ),
                ),
              ]),
              Divider(height: 1, color: line),
              spread('Room', _str(u['name']), size: 12),
              if (!vacant(u)) ...[spread('Rent and charges', _tlMoney(billed(u, month)), size: 12), spread('Received', _tlMoney(paidIn(u, month)), size: 12)],
            ], gap: 6),
            onTap: () => openUnit(u),
          ),
      ];

  List<Widget> homeCollect() {
    final due = [for (final u in units) if (owed(u, month) > 0) u]..sort((a, b) => owed(b, month).compareTo(owed(a, month)));
    final rest = [for (final u in units) if (owed(u, month) <= 0) u];
    return [
      box(col([
        one(due.isEmpty ? 'All rent is in' : 'To collect from ${due.length}', size: 13, weight: FontWeight.w800, tint: Colors.white),
        figure(_tlMoney(pending), size: 34, tint: Colors.white),
        one('${_tlMoney(collectedIn(month))} already received', size: 12, tint: Colors.white70),
      ], gap: 2), fill: color),
      for (final u in due)
        box(col([
          Row(children: [
            Expanded(child: col([one(_str(u['tenant']), size: 15, weight: FontWeight.w800), one('${u['name']}, due on ${_tlTrim(_n(u['due']))}', size: 11.5, tint: mut)], gap: 1)),
            const SizedBox(width: 8),
            Text(_tlMoney(owed(u, month)), style: style(18, weight: FontWeight.w900, color: _rnTone(status(u, month)))),
          ]),
          Row(children: [
            Expanded(child: button('Mark paid', () => openUnit(u), height: 38)),
            const SizedBox(width: 10),
            Expanded(child: button('Remind', () => share('Hello ${u['tenant']}, rent of ${_tlMoney(owed(u, month))} for ${u['name']} is pending. Please pay it soon. $place'), ghost: true, height: 38)),
          ]),
        ], gap: 10)),
      if (rest.isNotEmpty) head('Nothing to collect'),
      for (final u in rest) box(unitLine(u), onTap: () => openUnit(u), row: true),
    ];
  }

  // ---- one room ----

  List<Widget> unitView(_TlRow u) {
    final got = (u['paid'] as Map?)?[month] as Map?;
    final mode = _str(v['mode']).isEmpty ? 'Cash' : _str(v['mode']);
    final history = [for (final e in ((u['paid'] as Map?) ?? const {}).entries) (m: '${e.key}', row: e.value as Map)]..sort((a, b) => b.m.compareTo(a.m));
    return [
      Row(children: [
        IconButton(onPressed: () => set({'open': ''}), icon: Icon(Icons.arrow_back, color: ink)),
        Expanded(child: one(_str(u['name']), size: 19, weight: FontWeight.w800, title: true)),
        IconButton(onPressed: () => editUnit(u), icon: Icon(Icons.edit_outlined, color: ink)),
        IconButton(
          onPressed: () {
            if (sure('rn ${u['id']}')) set({'units': units.where((x) => x['id'] != u['id']).toList(), 'open': ''});
          },
          icon: Icon(Icons.delete_outline, color: mut),
        ),
      ]),
      if (vacant(u))
        ...[empty('No tenant in this room'), button('Add a tenant', () => editUnit(u))]
      else ...[
        box(col([
          Row(children: [Expanded(child: one(_str(u['tenant']), size: 17, weight: FontWeight.w800)), chip(status(u, month))]),
          if (_str(u['phone']).isNotEmpty) muted(_str(u['phone'])),
          spread('Monthly rent', _tlMoney(u['rent'])),
          spread('Deposit held', _tlMoney(u['deposit'])),
          spread('Balance', _tlMoney(owed(u, month)), second: owed(u, month) > 0 ? _rnBad : _rnGood),
        ], gap: 5)),
        monthBar(),
        box(col([
          input('rn extra', 'Electricity and other charges', type: 'money'),
          button('Add to this month', () {
            keepUnit({...u, 'extra': {...?(u['extra'] as Map?), month: _n(ctl('rn extra').text)}});
            ctl('rn pay').text = _tlTrim(owed(units.firstWhere((x) => x['id'] == u['id']), month));
          }, ghost: true, height: 38),
          input('rn pay', 'Amount received', type: 'money'),
          pills(const ['Cash', 'UPI', 'Bank'], mode, (x) => set({'mode': x})),
          button('Save payment', () {
            final amt = _n(ctl('rn pay').text);
            if (amt <= 0) return say('Write the amount');
            keepUnit({...u, 'paid': {...?(u['paid'] as Map?), month: {'amt': paidIn(u, month) + amt, 'on': _tlDay(), 'mode': mode}}});
            ctl('rn pay').text = '';
            say('Payment saved');
          }),
          if (got != null) button('Share receipt', () => share(receipt(u)), ghost: true),
        ], gap: 9)),
        if (history.isNotEmpty) head('Payments'),
        for (final h in history)
          box(Row(children: [
            Expanded(child: col([one(_rnMonthName(h.m), weight: FontWeight.w800), one('${_tlNice(h.row['on'])} by ${h.row['mode']}', size: 11.5, tint: mut)], gap: 1)),
            Text(_tlMoney(h.row['amt']), style: style(14, weight: FontWeight.w800, color: _rnGood)),
            IconButton(
              onPressed: () {
                if (sure('rn ${h.m}')) keepUnit({...u, 'paid': {...(u['paid'] as Map)}..remove(h.m)});
              },
              icon: Icon(Icons.close, size: 18, color: mut),
              visualDensity: VisualDensity.compact,
            ),
          ]), row: true),
        button('Tenant moved out', () {
          if (sure('rn out')) moveOut(u);
        }, ghost: true),
      ],
    ];
  }

  List<Widget> unitForm() => [
        Row(children: [
          IconButton(
            onPressed: () {
              edit = null;
              set({});
            },
            icon: Icon(Icons.close, color: ink),
          ),
          Expanded(child: one(edit!['id'] == null ? 'New room or shop' : 'Edit details', size: 18, weight: FontWeight.w800, title: true)),
        ]),
        box(col([
          input('rn name', 'Room, flat or shop number'),
          input('rn tenant', 'Tenant name (leave empty if vacant)'),
          input('rn phone', 'Tenant mobile', type: 'phone'),
          input('rn rent', 'Monthly rent', type: 'money'),
          input('rn due', 'Rent due on (day of month)', type: 'number'),
          input('rn deposit', 'Security deposit', type: 'money'),
        ], gap: 9)),
        button('Save', saveUnit),
      ];

  List<Widget> expensesTab() {
    final rows = spends.where((x) => _str(x['on']).startsWith(month)).toList().reversed.toList();
    return [
      monthBar(),
      box(col([
        input('rn what', 'Spent on (repair, tax, painting)'),
        input('rn cost', 'Amount', type: 'money'),
        button('Add expense', () {
          final what = ctl('rn what').text.trim(), cost = _n(ctl('rn cost').text);
          if (what.isEmpty || cost <= 0) return say('Write what and how much');
          final on = month == _tlDay().substring(0, 7) ? _tlDay() : '$month-01';
          set({'spends': [...spends, {'id': 's${DateTime.now().microsecondsSinceEpoch}', 'title': what, 'amt': cost, 'on': on}]});
          ctl('rn what').text = '';
          ctl('rn cost').text = '';
        }),
      ], gap: 9)),
      if (rows.isEmpty) empty('No expenses this month'),
      for (final x in rows)
        box(Row(children: [
          Expanded(child: col([one(_str(x['title']), weight: FontWeight.w800), one(_tlNice(x['on']), size: 11.5, tint: mut)], gap: 1)),
          Text(_tlMoney(x['amt']), style: style(14, weight: FontWeight.w800)),
          IconButton(
            onPressed: () {
              if (sure('rn ${x['id']}')) set({'spends': spends.where((s) => s['id'] != x['id']).toList()});
            },
            icon: Icon(Icons.delete_outline, size: 18, color: mut),
            visualDensity: VisualDensity.compact,
          ),
        ]), row: true),
    ];
  }

  List<Widget> reportTab() {
    final got = collectedIn(month), out = spentIn(month);
    final months = [for (var i = 5; i >= 0; i--) _rnShift(month, -i)];
    final most = months.fold(1.0, (m, x) => math.max(m, math.max(collectedIn(x), spentIn(x))));
    return [
      monthBar(),
      box(col([
        muted('Profit this month'),
        figure(_tlMoney(got - out), size: 32, tint: got >= out ? _rnGood : _rnBad),
        spread('Rent collected', _tlMoney(got)),
        spread('Expenses', _tlMoney(out)),
        spread('Still pending', _tlMoney(pending)),
        spread('Deposits held', _tlMoney(units.fold<double>(0.0, (s, u) => s + _n(u['deposit'])))),
        spread('Rooms let', '${units.where((u) => !vacant(u)).length} of ${units.length}'),
      ], gap: 6)),
      head('Last 6 months'),
      box(SizedBox(
        height: 130,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final m in months)
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Container(width: 10, height: 4 + 90 * collectedIn(m) / most, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
                  const SizedBox(width: 3),
                  Container(width: 10, height: 4 + 90 * spentIn(m) / most, decoration: BoxDecoration(color: _rnBad.withValues(alpha: .7), borderRadius: BorderRadius.circular(4))),
                ]),
                const SizedBox(height: 6),
                muted(_rnMonthName(m).substring(0, 3)),
              ]),
            ),
        ]),
      )),
      muted('Tall coloured bar: rent collected. Red bar: expenses.'),
    ];
  }

  List<Widget> rentView() {
    if (edit != null) return unitForm();
    final open = units.where((u) => u['id'] == v['open']).firstOrNull;
    if (open != null) return unitView(open);
    final now = const ['Rooms', 'Expenses', 'Report'].contains(tab) ? tab : 'Rooms';
    return [
      title(),
      pills(const ['Rooms', 'Expenses', 'Report'], now, (x) {
        tab = x;
        set({});
      }),
      if (now == 'Expenses')
        ...expensesTab()
      else if (now == 'Report')
        ...reportTab()
      else ...[
        monthBar(),
        if (units.isEmpty)
          empty('Add your first room, flat or shop')
        else
          ...switch (_str(d['id'])) { 'mono' => homeTable(), 'midnight' => homeDoors(), 'paper' => homeSlips(), 'pop' => homeCollect(), _ => homeRing() },
        button('Add room or shop', editUnit),
      ],
    ];
  }
}
