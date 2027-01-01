// Advanced form components: OTP / PIN, searchable and multi-select dropdowns, tags, autocomplete, country and
// phone code, currency, address, signature, multi-step form, repeatable fields, messages, password, captcha, files.
// Props and defaults match shared/components.js; the web look is in web/src/FormLeaves.jsx.
part of 'leaves.dart';

Widget? _formLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) {
  final color = _c(p, 'color') ?? primary;
  switch (type) {
    case 'otp':
      return _CodeBoxes(p: p, color: color, pin: false);
    case 'pin':
      return _CodeBoxes(p: p, color: color, pin: true);
    case 'searchselect':
      return _SearchSelect(p: p);
    case 'multiselect':
      return _MultiSelect(p: p, color: color);
    case 'taginput':
      return _TagInput(p: p, color: color);
    case 'autocomplete':
      return _AutoComplete(p: p);
    case 'country':
      return _CountryPicker(p: p);
    case 'currency':
      return _CurrencyInput(p: p);
    case 'address':
      return _AddressInput(p: p);
    case 'signature':
      return _SignaturePad(p: p);
    case 'wizard':
      return _Wizard(p: p, env: env, color: color);
    case 'repeater':
      return _Repeater(p: p, color: color);
    case 'formmessage':
      return _FormMessage(p: p);
    case 'password':
      return _PasswordField(p: p);
    case 'captcha':
      return _Captcha(p: p);
    case 'filepicker':
      return _FilePickerBox(p: p);
  }
  return null;
}

InputDecoration _deco(String label, {String? hint, Widget? prefix, Widget? suffix, bool required = false}) => InputDecoration(
      labelText: label.isEmpty ? null : (required ? '$label *' : label),
      hintText: hint,
      prefixIcon: prefix,
      suffixIcon: suffix,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );

Widget _title(String t, {double size = 16}) =>
    t.isEmpty ? const SizedBox.shrink() : Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(t, style: TextStyle(fontSize: size, fontWeight: FontWeight.w700)));

/// A text field for a wizard / repeater / address field: keyboard, check and date picker from its spec.
class _SpecField extends StatefulWidget {
  const _SpecField({super.key, required this.spec, required this.value, required this.onChanged, this.validate});
  final FieldSpec spec;
  final String value;
  final ValueChanged<String> onChanged;
  final String? validate;
  @override
  State<_SpecField> createState() => _SpecFieldState();
}

class _SpecFieldState extends State<_SpecField> {
  late final ctrl = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(covariant _SpecField old) {
    super.didUpdateWidget(old);
    if (widget.value != ctrl.text) ctrl.text = widget.value;
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.spec;
    const kb = {'email': TextInputType.emailAddress, 'phone': TextInputType.phone, 'number': TextInputType.numberWithOptions(decimal: true), 'multiline': TextInputType.multiline};
    final date = s.type == 'date';
    return TextFormField(
      controller: ctrl,
      readOnly: date,
      keyboardType: kb[s.type],
      obscureText: s.type == 'password',
      minLines: s.type == 'multiline' ? 3 : 1,
      maxLines: s.type == 'multiline' ? 6 : 1,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      decoration: _deco(s.label, required: s.required, suffix: date ? const Icon(Icons.calendar_today_outlined) : null),
      validator: (v) => validateValue(v, required: s.required, validate: widget.validate ?? typeRule(s.type)),
      onChanged: widget.onChanged,
      onTap: !date
          ? null
          : () async {
              final d = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(1900), lastDate: DateTime(2100));
              if (d == null || !context.mounted) return;
              final t = MaterialLocalizations.of(context).formatMediumDate(d);
              ctrl.text = t;
              widget.onChanged(t);
            },
    );
  }
}

/* ---------- OTP / PIN ---------- */

class _CodeBoxes extends StatefulWidget {
  const _CodeBoxes({required this.p, required this.color, required this.pin});
  final Map<String, dynamic> p;
  final Color color;
  final bool pin;
  @override
  State<_CodeBoxes> createState() => _CodeBoxesState();
}

class _CodeBoxesState extends State<_CodeBoxes> {
  final ctrl = TextEditingController();
  final focus = FocusNode();
  Timer? timer;
  int left = 0;

  int get n => _d(widget.p, 'length', widget.pin ? 4 : 6).round().clamp(4, 8);

  void _startTimer() {
    timer?.cancel();
    if (widget.pin || !_b(widget.p, 'resend', true)) return;
    setState(() => left = _d(widget.p, 'seconds', 30).round());
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => left--);
      if (left <= 0) t.cancel();
    });
  }

  @override
  void initState() {
    super.initState();
    ctrl.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _startTimer());
  }

  @override
  void dispose() {
    timer?.cancel();
    ctrl.dispose();
    focus.dispose();
    super.dispose();
  }

  void _press(String d) {
    final t = ctrl.text;
    ctrl.text = d == '⌫' ? (t.isEmpty ? t : t.substring(0, t.length - 1)) : (t.length >= n ? t : t + d);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final code = ctrl.text;
    final c = widget.color;
    final label = _s(p, 'label');
    return Column(children: [
      if (label.isNotEmpty) Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      if (!widget.pin && _s(p, 'hint').isNotEmpty)
        Padding(padding: const EdgeInsets.only(top: 4), child: Text(_s(p, 'hint'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)))),
      const SizedBox(height: 12),
      Stack(alignment: Alignment.center, children: [
        FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < n; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: widget.pin
                  ? AnimatedContainer(
                      duration: const Duration(milliseconds: 100),
                      width: 16, height: 16, margin: const EdgeInsets.all(12),
                      decoration: BoxDecoration(shape: BoxShape.circle, color: i < code.length ? c : Colors.transparent, border: Border.all(color: i < code.length ? c : const Color(0xFFCBD5E1), width: 2)),
                    )
                  : Container(
                      width: 42, height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: (focus.hasFocus && i == code.length.clamp(0, n - 1)) || code.length == n ? c : const Color(0xFFCBD5E1), width: 1.5),
                      ),
                      child: Text(i < code.length ? code[i] : '', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                    ),
            ),
        ])),
        // The real field is invisible over the boxes: it gets the keyboard and the SMS code autofill.
        Positioned.fill(
          child: Opacity(
            opacity: 0,
            child: TextField(
              controller: ctrl,
              focusNode: focus,
              readOnly: widget.pin && _b(p, 'keypad', true),
              showCursor: false,
              keyboardType: TextInputType.number,
              autofillHints: widget.pin ? null : const [AutofillHints.oneTimeCode],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(n)],
              decoration: const InputDecoration(border: InputBorder.none, counterText: ''),
            ),
          ),
        ),
      ]),
      if (!widget.pin && _b(p, 'resend', true))
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: left > 0
              ? Text('Resend code in 0:${left.toString().padLeft(2, '0')}', style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)))
              : TextButton(onPressed: () { ctrl.clear(); _startTimer(); }, child: Text('Resend code', style: TextStyle(color: c))),
        ),
      if (widget.pin && _b(p, 'keypad', true))
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: SizedBox(
            width: 230,
            child: GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.25,
              children: [
                for (final d in ['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', '⌫'])
                  d.isEmpty
                      ? const SizedBox.shrink()
                      : Material(
                          color: const Color(0xFFF1F5F9),
                          shape: const StadiumBorder(),
                          child: InkWell(
                            customBorder: const StadiumBorder(),
                            onTap: () => _press(d),
                            child: Center(
                              child: d == '⌫'
                                  ? const Icon(Icons.backspace_outlined, semanticLabel: 'Delete')
                                  : Text(d, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ),
              ],
            ),
          ),
        ),
    ]);
  }
}

/* ---------- choosing from lists ---------- */

/// Bottom sheet with a search box and a list; returns the picked item.
Future<T?> _pickFromSheet<T>(BuildContext context, {required String title, required List<T> items, required String Function(T) text, Widget Function(T)? leading, String Function(T)? trailing, T? selected}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      var q = '';
      return StatefulBuilder(builder: (ctx, setState) {
        final query = q.trim().toLowerCase();
        final found = items.where((it) => query.isEmpty || '${text(it)} ${trailing?.call(it) ?? ''}'.toLowerCase().contains(query)).toList();
        final primary = Theme.of(ctx).colorScheme.primary;
        return SizedBox(
          height: MediaQuery.of(ctx).size.height * .75,
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(children: [
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Text(title, style: Theme.of(ctx).textTheme.titleMedium)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(autofocus: true, onChanged: (v) => setState(() => q = v), decoration: _deco('', hint: 'Search…', prefix: const Icon(Icons.search))),
              ),
              Expanded(
                child: found.isEmpty
                    ? const Center(child: Text('Nothing found', style: TextStyle(color: Color(0xFF64748B))))
                    : ListView.builder(
                        itemCount: found.length,
                        itemBuilder: (_, i) {
                          final it = found[i];
                          final on = it == selected;
                          return ListTile(
                            leading: leading?.call(it),
                            title: Text(text(it), style: on ? TextStyle(color: primary, fontWeight: FontWeight.w600) : null),
                            trailing: trailing != null ? Text(trailing(it), style: const TextStyle(color: Color(0xFF64748B))) : (on ? Icon(Icons.check, color: primary) : null),
                            onTap: () => Navigator.of(ctx).pop(it),
                          );
                        },
                      ),
              ),
            ]),
          ),
        );
      });
    },
  );
}

class _SearchSelect extends StatefulWidget {
  const _SearchSelect({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_SearchSelect> createState() => _SearchSelectState();
}

class _SearchSelectState extends State<_SearchSelect> {
  String? value;
  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final v = await _pickFromSheet<String>(context, title: _s(p, 'label', 'Choose'), items: _strs(p, 'options', const []), text: (s) => s, selected: value);
        if (v != null) setState(() => value = v);
      },
      child: InputDecorator(
        decoration: _deco(_s(p, 'label'), required: _b(p, 'required', false), suffix: const Icon(Icons.arrow_drop_down)),
        child: Text(value ?? _s(p, 'placeholder'), style: value == null ? const TextStyle(color: Colors.black45) : null),
      ),
    );
  }
}

class _MultiSelect extends StatefulWidget {
  const _MultiSelect({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_MultiSelect> createState() => _MultiSelectState();
}

class _MultiSelectState extends State<_MultiSelect> {
  final sel = <String>[];

  Future<void> _open() async {
    final p = widget.p;
    final max = _d(p, 'max', 0).round();
    final opts = _strs(p, 'options', const []);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) {
        void toggle(String o) {
          setSheet(() {});
          setState(() => sel.contains(o) ? sel.remove(o) : (max == 0 || sel.length < max ? sel.add(o) : null));
        }

        return SizedBox(
          height: MediaQuery.of(ctx).size.height * .7,
          child: Column(children: [
            Text('${_s(p, 'label', 'Choose')}${max > 0 ? ' (up to $max)' : ''}', style: Theme.of(ctx).textTheme.titleMedium),
            Expanded(
              child: ListView(children: [
                for (final o in opts)
                  CheckboxListTile(
                    value: sel.contains(o),
                    activeColor: widget.color,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(o),
                    onChanged: !sel.contains(o) && max > 0 && sel.length >= max ? null : (_) => toggle(o),
                  ),
              ]),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: widget.color),
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(sel.isEmpty ? 'Done' : 'Done (${sel.length})'),
                  ),
                ),
              ),
            ),
          ]),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: _open,
      child: InputDecorator(
        decoration: _deco(_s(p, 'label'), suffix: const Icon(Icons.arrow_drop_down)),
        child: sel.isEmpty
            ? Text(_s(p, 'placeholder'), style: const TextStyle(color: Colors.black45))
            : Wrap(spacing: 6, runSpacing: 6, children: [
                for (final o in sel)
                  InputChip(
                    label: Text(o),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: widget.color.withValues(alpha: .1),
                    side: BorderSide.none,
                    onDeleted: () => setState(() => sel.remove(o)),
                  ),
              ]),
      ),
    );
  }
}

class _TagInput extends StatefulWidget {
  const _TagInput({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_TagInput> createState() => _TagInputState();
}

class _TagInputState extends State<_TagInput> {
  late final tags = [..._strs(widget.p, 'tags', const [])];
  final ctrl = TextEditingController();

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  int get max => _d(widget.p, 'max', 10).round();

  void _add() {
    final t = ctrl.text.trim().replaceAll(RegExp(r',$'), '');
    if (t.isNotEmpty && !tags.contains(t) && (max == 0 || tags.length < max)) setState(() => tags.add(t));
    ctrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final full = max > 0 && tags.length >= max;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      InputDecorator(
        decoration: _deco(_s(p, 'label')),
        child: Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          for (final t in tags)
            InputChip(
              label: Text(t),
              visualDensity: VisualDensity.compact,
              backgroundColor: widget.color.withValues(alpha: .1),
              side: BorderSide.none,
              onDeleted: () => setState(() => tags.remove(t)),
            ),
          if (!full)
            SizedBox(
              width: 140,
              child: TextField(
                controller: ctrl,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(isDense: true, border: InputBorder.none, hintText: tags.isEmpty ? _s(p, 'placeholder') : 'Add…'),
                onChanged: (v) { if (v.endsWith(',')) _add(); },
                onSubmitted: (_) => _add(),
              ),
            ),
        ]),
      ),
      if (max > 0) Padding(padding: const EdgeInsets.only(top: 4, left: 4), child: Text('${tags.length} / $max', style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)))),
    ]);
  }
}

class _AutoComplete extends StatelessWidget {
  const _AutoComplete({required this.p});
  final Map<String, dynamic> p;

  @override
  Widget build(BuildContext context) {
    final all = _strs(p, 'suggestions', const []);
    final free = _b(p, 'free', true);
    return Autocomplete<String>(
      optionsBuilder: (v) {
        final q = v.text.trim().toLowerCase();
        if (q.isEmpty) return const Iterable<String>.empty();
        return all.where((s) => s.toLowerCase().contains(q) && s.toLowerCase() != q).take(6);
      },
      fieldViewBuilder: (context, ctrl, focus, onSubmit) => TextFormField(
        controller: ctrl,
        focusNode: focus,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: _deco(_s(p, 'label'), hint: _s(p, 'placeholder')),
        validator: (v) => free || (v ?? '').isEmpty || all.any((s) => s.toLowerCase() == v!.trim().toLowerCase()) ? null : 'Choose one of the suggestions',
        onFieldSubmitted: (_) => onSubmit(),
      ),
    );
  }
}

class _CountryPicker extends StatefulWidget {
  const _CountryPicker({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_CountryPicker> createState() => _CountryPickerState();
}

class _CountryPickerState extends State<_CountryPicker> {
  late String iso = _s(widget.p, 'initial', 'IN');

  @override
  void didUpdateWidget(covariant _CountryPicker old) {
    super.didUpdateWidget(old);
    if (old.p['initial'] != widget.p['initial']) iso = _s(widget.p, 'initial', 'IN');
  }

  Future<void> _open(bool phone) async {
    final c = await _pickFromSheet<List<String>>(
      context,
      title: phone ? 'Country code' : 'Choose country',
      items: countries,
      text: (c) => c[1],
      leading: (c) => Text(flagOf(c[0]), style: const TextStyle(fontSize: 22)),
      trailing: (c) => '+${c[2]}',
    );
    if (c != null) setState(() => iso = c[0]);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final cur = countries.firstWhere((c) => c[0] == iso, orElse: () => countries.first);
    final phone = _s(p, 'mode', 'country') == 'phone';
    if (!phone) {
      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _open(false),
        child: InputDecorator(
          decoration: _deco(_s(p, 'label'), suffix: const Icon(Icons.arrow_drop_down)),
          child: Row(children: [Text(flagOf(cur[0]), style: const TextStyle(fontSize: 20)), const SizedBox(width: 10), Expanded(child: Text(cur[1]))]),
        ),
      );
    }
    return TextField(
      keyboardType: TextInputType.phone,
      autofillHints: const [AutofillHints.telephoneNumberNational],
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]'))],
      decoration: _deco(_s(p, 'label'), hint: _s(p, 'placeholder')).copyWith(
        prefixIcon: InkWell(
          onTap: () => _open(true),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(flagOf(cur[0]), style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 6),
              Text('+${cur[2]}'),
              const Icon(Icons.arrow_drop_down),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Formats an amount while it is typed (1,00,000.50).
class _AmountFormatter extends TextInputFormatter {
  _AmountFormatter(this.decimals, this.indian);
  final bool decimals, indian;
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final t = formatAmount(newValue.text, decimals: decimals, indian: indian);
    return TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
  }
}

class _CurrencyInput extends StatefulWidget {
  const _CurrencyInput({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_CurrencyInput> createState() => _CurrencyInputState();
}

class _CurrencyInputState extends State<_CurrencyInput> {
  late String code = _s(widget.p, 'currency', 'INR');

  @override
  void didUpdateWidget(covariant _CurrencyInput old) {
    super.didUpdateWidget(old);
    if (old.p['currency'] != widget.p['currency']) code = _s(widget.p, 'currency', 'INR');
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final cur = currencies.firstWhere((c) => c[0] == code, orElse: () => currencies.first);
    final decimals = _b(p, 'decimals', true);
    final prefix = _b(p, 'choose', false)
        ? Padding(
            padding: const EdgeInsets.only(left: 8),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: code,
                items: [for (final c in currencies) DropdownMenuItem(value: c[0], child: Text('${c[1]} ${c[0]}'))],
                onChanged: (v) => setState(() => code = v ?? code),
              ),
            ),
          )
        : Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: Text(cur[1], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)));
    return TextField(
      keyboardType: TextInputType.numberWithOptions(decimal: decimals),
      inputFormatters: [_AmountFormatter(decimals, _b(p, 'indian', true))],
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()]),
      decoration: _deco(_s(p, 'label'), hint: _s(p, 'placeholder', '0')).copyWith(prefixIcon: prefix, prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0)),
    );
  }
}

class _AddressInput extends StatefulWidget {
  const _AddressInput({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_AddressInput> createState() => _AddressInputState();
}

class _AddressInputState extends State<_AddressInput> {
  final vals = <String, String>{};

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final req = _b(p, 'required', true);
    Widget f(String k, String label, {bool required = false, String type = 'text', String? validate}) => _SpecField(
          spec: FieldSpec(label, type, required),
          value: vals[k] ?? '',
          validate: validate,
          onChanged: (v) => vals[k] = v,
        );
    Widget pair(Widget a, Widget? b) => b == null ? a : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 10), Expanded(child: b)]);
    final rows = <Widget>[
      f('line1', 'House / flat, street', required: req),
      if (_b(p, 'line2', true)) f('line2', 'Area / locality'),
      if (_b(p, 'landmark', true)) f('landmark', 'Landmark'),
      pair(f('city', 'City', required: req), _b(p, 'state', true) ? f('state', 'State') : null),
      if (_b(p, 'pincode', true) || _b(p, 'country', false))
        pair(
          _b(p, 'pincode', true) ? f('pin', 'PIN code', required: req, type: 'number', validate: 'pincode') : f('country', 'Country'),
          _b(p, 'pincode', true) && _b(p, 'country', false) ? f('country', 'Country') : null,
        ),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(_s(p, 'label')),
      for (var i = 0; i < rows.length; i++) ...[if (i > 0) const SizedBox(height: 10), rows[i]],
    ]);
  }
}

/* ---------- signature ---------- */

class _SignaturePad extends StatefulWidget {
  const _SignaturePad({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_SignaturePad> createState() => _SignaturePadState();
}

class _SignaturePadState extends State<_SignaturePad> {
  final strokes = <List<Offset>>[];

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final h = _d(p, 'height', 180);
    final pen = _c(p, 'penColor') ?? const Color(0xFF0F172A);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text(_s(p, 'label'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
        if (strokes.isNotEmpty) TextButton(onPressed: () => setState(strokes.clear), child: const Text('Clear', style: TextStyle(color: Color(0xFFDC2626)))),
      ]),
      Container(
        height: h,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5)),
        // Drawing takes the finger at once, so the screen doesn't scroll while signing.
        child: RawGestureDetector(
          gestures: {EagerGestureRecognizer: GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(EagerGestureRecognizer.new, (_) {})},
          child: Listener(
            onPointerDown: (e) => setState(() => strokes.add([e.localPosition])),
            onPointerMove: (e) => setState(() => strokes.last.add(e.localPosition)),
            child: CustomPaint(
              painter: _SignPainter(strokes, pen, _d(p, 'penWidth', 3)),
              child: strokes.isEmpty ? const Center(child: Text('✍  Sign with your finger', style: TextStyle(color: Color(0xFF94A3B8)))) : const SizedBox.expand(),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _SignPainter extends CustomPainter {
  _SignPainter(this.strokes, this.color, this.width);
  final List<List<Offset>> strokes;
  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()..color = const Color(0xFFE2E8F0);
    canvas.drawLine(Offset(16, size.height * .72), Offset(size.width - 16, size.height * .72), line);
    final pen = Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final s in strokes) {
      if (s.length == 1) {
        canvas.drawPoints(PointMode.points, s, pen);
        continue;
      }
      final path = Path()..moveTo(s.first.dx, s.first.dy);
      for (final o in s.skip(1)) {
        path.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(path, pen);
    }
  }

  @override
  bool shouldRepaint(covariant _SignPainter old) => true;
}

/* ---------- wizard and repeater ---------- */

class _Wizard extends StatefulWidget {
  const _Wizard({required this.p, required this.env, required this.color});
  final Map<String, dynamic> p;
  final LeafEnv env;
  final Color color;
  @override
  State<_Wizard> createState() => _WizardState();
}

class _WizardState extends State<_Wizard> {
  int i = 0;
  bool done = false;
  final vals = <String, String>{};
  final formKey = GlobalKey<FormState>();

  void _next(List<Map<String, dynamic>> steps) {
    if (!(formKey.currentState?.validate() ?? true)) return;
    if (i < steps.length - 1) {
      setState(() => i++);
      return;
    }
    setState(() => done = true);
    final a = widget.p['action'];
    if (a is! Map || a['type'] == 'none') return;
    final action = a.cast<String, dynamic>();
    if (const ['whatsapp', 'sms', 'email', 'share'].contains(action['type'])) {
      final pairs = <(String, String)>[
        for (var si = 0; si < steps.length; si++)
          for (final (fi, f) in _strs(steps[si], 'fields', const []).indexed) (parseFieldSpec(f).label, vals['$si.$fi'] ?? ''),
      ];
      final msg = [if (_s(action, 'message').isNotEmpty) _s(action, 'message'), answersText(pairs)].join('\n\n');
      widget.env.onAction({...action, 'message': msg});
    } else {
      widget.env.onAction(action);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final steps = _objs(p, 'steps');
    if (steps.isEmpty) return const SizedBox.shrink();
    final c = widget.color;
    final n = steps.length;
    final step = steps[i.clamp(0, n - 1)];
    if (done) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            CircleAvatar(radius: 26, backgroundColor: c, child: const Icon(Icons.check, color: Colors.white, size: 28)),
            const SizedBox(height: 12),
            Text(_s(p, 'done'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            TextButton(onPressed: () => setState(() { done = false; i = 0; vals.clear(); }), child: Text('Fill again', style: TextStyle(color: c))),
          ]),
        ),
      );
    }
    final header = _s(p, 'header', 'stepper') == 'bar'
        ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text(_s(step, 'title'), style: const TextStyle(fontWeight: FontWeight.w700))),
              Text('Step ${i + 1} of $n', style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
            ]),
            const SizedBox(height: 6),
            ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: (i + 1) / n, minHeight: 8, color: c, backgroundColor: const Color(0xFFE2E8F0))),
          ])
        : _Stepper(p: {'steps': [for (final s in steps) _s(s, 'title')], 'current': i + 1, 'buttons': false, 'color': p['color'], 'style': 'numbers'});
    final specs = _strs(step, 'fields', const []).map(parseFieldSpec).toList();
    return Form(
      key: formKey,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        header,
        const SizedBox(height: 14),
        for (var fi = 0; fi < specs.length; fi++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _SpecField(key: ValueKey('$i.$fi'), spec: specs[fi], value: vals['$i.$fi'] ?? '', onChanged: (v) => vals['$i.$fi'] = v),
          ),
        Row(children: [
          if (i > 0) ...[
            Expanded(child: SizedBox(height: 48, child: OutlinedButton(onPressed: () => setState(() => i--), child: const Text('Back')))),
            const SizedBox(width: 8),
          ],
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 48,
              child: FilledButton(style: FilledButton.styleFrom(backgroundColor: c), onPressed: () => _next(steps), child: Text(i < n - 1 ? 'Next' : _s(p, 'submit', 'Submit'))),
            ),
          ),
        ]),
      ]),
    );
  }
}

class _Repeater extends StatefulWidget {
  const _Repeater({required this.p, required this.color});
  final Map<String, dynamic> p;
  final Color color;
  @override
  State<_Repeater> createState() => _RepeaterState();
}

class _RepeaterState extends State<_Repeater> {
  late final groups = List.generate(_d(widget.p, 'min', 1).round(), (_) => <int, String>{});
  int _next = 0;
  late final keys = List.generate(groups.length, (_) => _next++);

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final specs = _strs(p, 'fields', const []).map(parseFieldSpec).toList();
    final min = _d(p, 'min', 1).round(), max = _d(p, 'max', 5).round();
    final name = _s(p, 'itemName', 'Item');
    final c = widget.color;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(_s(p, 'label')),
      for (var gi = 0; gi < groups.length; gi++)
        Card(
          key: ValueKey(keys[gi]),
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: Text('$name ${gi + 1}', style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 13))),
                if (groups.length > min)
                  TextButton(
                    onPressed: () => setState(() { groups.removeAt(gi); keys.removeAt(gi); }),
                    child: const Text('Remove', style: TextStyle(color: Color(0xFFDC2626))),
                  ),
              ]),
              for (var fi = 0; fi < specs.length; fi++)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: _SpecField(spec: specs[fi], value: groups[gi][fi] ?? '', onChanged: (v) => groups[gi][fi] = v),
                ),
            ]),
          ),
        ),
      if (groups.length < max)
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46), foregroundColor: c, side: BorderSide(color: c.withValues(alpha: .4))),
          onPressed: () => setState(() { groups.add({}); keys.add(_next++); }),
          icon: const Icon(Icons.add),
          label: Text('Add ${name.toLowerCase()}'),
        ),
    ]);
  }
}

/* ---------- messages, password, captcha, files ---------- */

class _FormMessage extends StatefulWidget {
  const _FormMessage({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_FormMessage> createState() => _FormMessageState();
}

class _FormMessageState extends State<_FormMessage> {
  bool shown = true;
  static const kinds = {
    'error': (Color(0xFFFEF2F2), Color(0xFFDC2626), Color(0xFF991B1B), Icons.error_outline),
    'warning': (Color(0xFFFFFBEB), Color(0xFFD97706), Color(0xFF92400E), Icons.warning_amber_rounded),
    'success': (Color(0xFFF0FDF4), Color(0xFF16A34A), Color(0xFF166534), Icons.check_circle_outline),
    'info': (Color(0xFFEFF6FF), Color(0xFF2563EB), Color(0xFF1E40AF), Icons.info_outline),
  };

  @override
  Widget build(BuildContext context) {
    if (!shown) return const SizedBox.shrink();
    final p = widget.p;
    final (bg, c, fg, icon) = kinds[_s(p, 'kind', 'info')] ?? kinds['info']!;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.withValues(alpha: .35))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: c),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (_s(p, 'title').isNotEmpty) Text(_s(p, 'title'), style: TextStyle(fontWeight: FontWeight.w700, color: fg)),
              if (_s(p, 'text').isNotEmpty) Text(_s(p, 'text'), style: TextStyle(fontSize: 13, color: fg)),
            ]),
          ),
          if (_b(p, 'dismiss', true))
            IconButton(visualDensity: VisualDensity.compact, tooltip: 'Close', icon: Icon(Icons.close, color: fg, size: 18), onPressed: () => setState(() => shown = false)),
        ]),
      ),
    );
  }
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  String pw = '', again = '';
  bool show = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final s = passwordStrength(pw, _d(p, 'minLength', 8).round());
    final eye = IconButton(tooltip: show ? 'Hide password' : 'Show password', icon: Icon(show ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => show = !show));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
        obscureText: !show,
        autofillHints: const [AutofillHints.newPassword],
        decoration: _deco(_s(p, 'label'), hint: _s(p, 'placeholder'), suffix: eye),
        onChanged: (v) => setState(() => pw = v),
      ),
      const SizedBox(height: 8),
      Row(children: [
        for (var k = 1; k <= 4; k++)
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 5,
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(color: Color(s.score >= k ? strengthColors[s.score] : strengthColors[0]), borderRadius: BorderRadius.circular(4)),
            ),
          ),
        SizedBox(width: 52, child: Text(s.label, textAlign: TextAlign.right, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(strengthColors[s.score])))),
      ]),
      if (_b(p, 'rules', true))
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final (t, ok) in s.checks)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Row(children: [
                  Icon(ok ? Icons.check_circle : Icons.radio_button_unchecked, size: 14, color: ok ? const Color(0xFF16A34A) : const Color(0xFF94A3B8)),
                  const SizedBox(width: 6),
                  Text(t, style: TextStyle(fontSize: 12, color: ok ? const Color(0xFF16A34A) : const Color(0xFF64748B))),
                ]),
              ),
          ]),
        ),
      if (_b(p, 'confirm', false)) ...[
        const SizedBox(height: 10),
        TextField(
          obscureText: !show,
          decoration: _deco('Type it again', suffix: eye).copyWith(errorText: again.isNotEmpty && again != pw ? "The passwords don't match" : null),
          onChanged: (v) => setState(() => again = v),
        ),
      ],
    ]);
  }
}

class _Captcha extends StatefulWidget {
  const _Captcha({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_Captcha> createState() => _CaptchaState();
}

class _CaptchaState extends State<_Captcha> {
  final rnd = math.Random();
  final ctrl = TextEditingController();
  late (String, String) puzzle = _new();
  bool? ok;

  (String, String) _new() {
    if (_s(widget.p, 'kind', 'math') == 'text') {
      const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
      final t = String.fromCharCodes(List.generate(5, (_) => chars.codeUnitAt(rnd.nextInt(chars.length))));
      return (t, t);
    }
    final x = 2 + rnd.nextInt(8), y = 1 + rnd.nextInt(9);
    return ('$x + $y = ?', '${x + y}');
  }

  @override
  void didUpdateWidget(covariant _Captcha old) {
    super.didUpdateWidget(old);
    if (old.p['kind'] != widget.p['kind']) {
      puzzle = _new();
      ok = null;
      ctrl.clear();
    }
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  void _check() {
    final good = ctrl.text.trim().toUpperCase() == puzzle.$2;
    setState(() {
      ok = good;
      if (!good) {
        puzzle = _new();
        ctrl.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final text = _s(p, 'kind', 'math') == 'text';
    if (ok == true) return const _FormMessage(p: {'kind': 'success', 'title': 'Verified', 'text': '', 'dismiss': false});
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_s(p, 'label').isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(_s(p, 'label'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
      Row(children: [
        Semantics(
          label: text ? 'Letters: ${puzzle.$1.split('').join(' ')}' : puzzle.$1,
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: const Color(0xFFE0E7FF), borderRadius: BorderRadius.circular(12)),
            child: Text(puzzle.$1,
                style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: const Color(0xFF3730A3), letterSpacing: text ? 4 : 1,
                  fontStyle: text ? FontStyle.italic : null, decoration: text ? TextDecoration.lineThrough : null, decorationColor: const Color(0xFFA5B4FC),
                )),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: ctrl,
            keyboardType: text ? TextInputType.text : TextInputType.number,
            decoration: _deco('', hint: 'Answer').copyWith(errorText: ok == false ? 'Not quite. Try this one.' : null),
            onSubmitted: (_) => _check(),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(height: 52, child: FilledButton(onPressed: _check, child: const Text('Check'))),
      ]),
    ]);
  }
}

class _FilePickerBox extends StatefulWidget {
  const _FilePickerBox({required this.p});
  final Map<String, dynamic> p;
  @override
  State<_FilePickerBox> createState() => _FilePickerBoxState();
}

class _FilePickerBoxState extends State<_FilePickerBox> {
  final files = <(String, int)>[];
  String err = '';

  String _size(int b) => b >= 1048576 ? '${(b / 1048576).toStringAsFixed(1)} MB' : '${(b / 1024).round().clamp(1, 1023)} KB';

  Future<void> _pick() async {
    final p = widget.p;
    final multiple = _b(p, 'multiple', true);
    final max = multiple ? _d(p, 'maxFiles', 5).round() : 1;
    final maxBytes = _d(p, 'maxMb', 10) * 1048576;
    try {
      final got = await pickAppFiles(multiple: multiple, kinds: _s(p, 'kinds', 'any'));
      if (!mounted || got.isEmpty) return;
      final big = got.where((f) => f.$2 > maxBytes).toList();
      final fine = got.where((f) => f.$2 <= maxBytes);
      setState(() {
        if (!multiple) files.clear();
        files.addAll(fine);
        final over = files.length > max;
        if (over) files.removeRange(max, files.length);
        err = big.isNotEmpty ? '${big.map((f) => f.$1).join(', ')} is bigger than ${_d(p, 'maxMb', 10).round()} MB' : over ? 'Up to $max files' : '';
      });
    } catch (_) {
      if (mounted) setState(() => err = "Couldn't open the files. Check the app's permission.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final primary = Theme.of(context).colorScheme.primary;
    const kinds = {'any': 'Any file', 'image': 'Images', 'pdf': 'PDF', 'doc': 'PDF, Word, Excel'};
    final multiple = _b(p, 'multiple', true);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_s(p, 'label').isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(_s(p, 'label'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
      Material(
        color: const Color(0xFFF8FAFC),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.5)),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: _pick,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 12),
            child: Column(children: [
              Icon(Icons.folder_open_outlined, size: 30, color: primary),
              const SizedBox(height: 4),
              Text(_s(p, 'text'), style: const TextStyle(fontWeight: FontWeight.w600)),
              Text('${kinds[_s(p, 'kinds', 'any')]} · up to ${_d(p, 'maxMb', 10).round()} MB${multiple ? ' · ${_d(p, 'maxFiles', 5).round()} files' : ''}',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
            ]),
          ),
        ),
      ),
      if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(err, style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626)))),
      for (final (i, f) in files.indexed)
        Container(
          margin: const EdgeInsets.only(top: 6),
          padding: const EdgeInsets.only(left: 10),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE2E8F0))),
          child: Row(children: [
            Icon(Icons.insert_drive_file_outlined, size: 18, color: primary),
            const SizedBox(width: 10),
            Expanded(child: Text(f.$1, maxLines: 1, overflow: TextOverflow.ellipsis)),
            Text(_size(f.$2), style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
            IconButton(tooltip: 'Remove ${f.$1}', icon: const Icon(Icons.close, size: 18), onPressed: () => setState(() => files.removeAt(i))),
          ]),
        ),
    ]);
  }
}
