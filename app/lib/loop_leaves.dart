// The loop player screen: pads, banks, library and settings. Mirrors web/src/LoopLeaves.jsx.
part of 'leaves.dart';

Widget? _loopLeaf(BuildContext context, String type, Map<String, dynamic> p, LeafEnv env, Color primary) =>
    type == 'looppad' ? _LoopPlayer(title: _s(p, 'title', 'Loop Master'), look: _s(p, 'look', 'neon')) : null;

const _loopInk = Color(0xFFF4F4F8);
const _loopDim = Color(0xFF8B8B9E);

typedef _Skin = ({Color bg, Color card, Color line, Color accent, List<Color> pads, double radius, double fill, Color lit});

_Skin _loopSkin(String look) => switch (look) {
      'amber' => (bg: const Color(0xFF100C08), card: const Color(0xFF1D1710), line: const Color(0xFF352A1C), accent: const Color(0xFFF59E0B),
          pads: const [Color(0xFFF59E0B), Color(0xFFF97316), Color(0xFFEAB308)], radius: 18, fill: 0.16, lit: const Color(0xFFFFFFFF)),
      'mint' => (bg: const Color(0xFF07100F), card: const Color(0xFF0F1C1A), line: const Color(0xFF1D3430), accent: const Color(0xFF2DD4BF),
          pads: const [Color(0xFF2DD4BF), Color(0xFF38BDF8), Color(0xFF4ADE80)], radius: 18, fill: 0.16, lit: const Color(0xFF06201C)),
      'crimson' => (bg: const Color(0xFF0E0708), card: const Color(0xFF1B1012), line: const Color(0xFF3A1C20), accent: const Color(0xFFEF4444),
          pads: const [Color(0xFFEF4444), Color(0xFFF97316), Color(0xFFF43F5E)], radius: 6, fill: 0.28, lit: const Color(0xFFFFFFFF)),
      'royal' => (bg: const Color(0xFF070707), card: const Color(0xFF121110), line: const Color(0xFF2E2A1E), accent: const Color(0xFFD4A72C),
          pads: const [Color(0xFFD4A72C), Color(0xFFF2D675), Color(0xFFB08D2A)], radius: 60, fill: 0.08, lit: const Color(0xFF1A1400)),
      'wave' => (bg: const Color(0xFF060B16), card: const Color(0xFF0E1626), line: const Color(0xFF1C2A45), accent: const Color(0xFF3B82F6),
          pads: const [Color(0xFF3B82F6), Color(0xFF22D3EE), Color(0xFF818CF8)], radius: 36, fill: 0.2, lit: const Color(0xFFFFFFFF)),
      'candy' => (bg: const Color(0xFF120A18), card: const Color(0xFF1E1228), line: const Color(0xFF3A2249), accent: const Color(0xFFF472B6),
          pads: const [Color(0xFFF472B6), Color(0xFFC084FC), Color(0xFFFBBF24)], radius: 26, fill: 0.55, lit: const Color(0xFF2A0A1E)),
      'matrix' => (bg: const Color(0xFF020604), card: const Color(0xFF07110A), line: const Color(0xFF12301C), accent: const Color(0xFF22C55E),
          pads: const [Color(0xFF22C55E), Color(0xFF84CC16), Color(0xFF10B981)], radius: 2, fill: 0.1, lit: const Color(0xFF02150A)),
      _ => (bg: const Color(0xFF0B0B12), card: const Color(0xFF15151F), line: const Color(0xFF28283A), accent: const Color(0xFF8B5CF6),
          pads: const [Color(0xFF8B5CF6), Color(0xFF06B6D4), Color(0xFFEC4899)], radius: 18, fill: 0.16, lit: const Color(0xFFFFFFFF)),
    };

class _LoopPlayer extends StatefulWidget {
  const _LoopPlayer({required this.title, required this.look});
  final String title, look;
  @override
  State<_LoopPlayer> createState() => _LoopPlayerState();
}

class _LoopPlayerState extends State<_LoopPlayer> with SingleTickerProviderStateMixin {
  LoopEngine? _engine;
  String? _error;
  int _tab = 0;
  late final _ticker = createTicker((_) {
    final e = _engine;
    if (e == null || !e.playing) return;
    e.tick();
    setState(() {});
  });

  @override
  void initState() {
    super.initState();
    if (!loopAudioAvailable) {
      _error = 'The loop player works in the installed app.';
      return;
    }
    LoopEngine.open().then((e) async {
      if (!mounted) return;
      setState(() => _engine = e);
      _ticker.start();
      await e.warm(e.bank);
    }).catchError((Object err) {
      if (mounted) setState(() => _error = 'Audio could not start on this phone.\n$err');
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _engine?.stop();
    super.dispose();
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _press(int pad) async {
    final e = _engine!;
    if (e.fileOn(e.bank, pad) == null) return _choose(pad);
    HapticFeedback.lightImpact();
    try {
      if (!await e.play(pad)) _say('This file cannot be played.');
    } catch (_) {
      _say('This file cannot be played.');
    }
    if (mounted) setState(() {});
  }

  Future<void> _import({int? pad}) async {
    final e = _engine!;
    try {
      final added = await e.importFiles();
      if (added.isEmpty) return;
      if (pad != null) e.assign(pad, added.first);
      _say('${added.length} file${added.length == 1 ? '' : 's'} added');
    } catch (_) {
      _say('Could not add that file.');
    }
    if (mounted) setState(() {});
  }

  /// What goes on a pad: a library file, a new one, or nothing.
  Future<void> _choose(int pad) async {
    final e = _engine!;
    final skin = _loopSkin(widget.look);
    final current = e.fileOn(e.bank, pad);
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: skin.card,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * .7),
        child: ListView(shrinkWrap: true, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(pad == endingPad ? 'Ending sound' : 'Pad ${pad + 1}', style: const TextStyle(color: _loopInk, fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          ListTile(leading: Icon(Icons.add, color: skin.accent), title: const Text('Import WAV / MP3', style: TextStyle(color: _loopInk)), onTap: () => Navigator.pop(sheet, '+')),
          if (e.library.isEmpty)
            ListTile(leading: Icon(Icons.auto_awesome, color: skin.accent), title: const Text('Load demo kit', style: TextStyle(color: _loopInk)), onTap: () => Navigator.pop(sheet, 'demo')),
          if (current != null)
            ListTile(leading: const Icon(Icons.backspace_outlined, color: _loopDim), title: const Text('Clear this pad', style: TextStyle(color: _loopInk)), onTap: () => Navigator.pop(sheet, '')),
          for (final f in e.library)
            ListTile(
              leading: Icon(f['file'] == current ? Icons.check_circle : Icons.music_note, color: f['file'] == current ? skin.accent : _loopDim),
              title: Text('${f['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _loopInk)),
              onTap: () => Navigator.pop(sheet, f['file'] as String),
            ),
        ]),
      ),
    );
    if (picked == null || !mounted) return;
    if (picked == '+') return _import(pad: pad);
    if (picked == 'demo') {
      await e.loadDemo();
      if (mounted) setState(() {});
      return;
    }
    setState(() => e.assign(pad, picked.isEmpty ? null : picked));
  }

  Future<String?> _ask(String title, String value, {bool number = false}) async {
    final box = TextEditingController(text: value);
    return showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: TextField(controller: box, autofocus: true, maxLength: number ? 3 : 20, keyboardType: number ? TextInputType.number : TextInputType.text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(d, box.text.trim()), child: const Text('Save')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final skin = _loopSkin(widget.look);
    // the page scrolls, so the height is worked out: the screen without the status and gesture bars
    final view = View.of(context);
    final height = math.max(520.0, MediaQuery.sizeOf(context).height - (view.viewPadding.top + view.viewPadding.bottom) / view.devicePixelRatio - 32);
    final e = _engine;
    return Container(
      height: height,
      decoration: BoxDecoration(color: skin.bg, borderRadius: BorderRadius.circular(22)),
      padding: const EdgeInsets.all(12),
      child: e == null
          ? Center(child: _error == null ? CircularProgressIndicator(color: skin.accent) : Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: _loopDim)))
          : Column(children: [
              Row(children: [
                Icon(Icons.graphic_eq, color: skin.accent),
                const SizedBox(width: 8),
                Expanded(child: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _loopInk, fontSize: 18, fontWeight: FontWeight.w800))),
                Text(e.playing ? '${e.banks[e.playingBank]['name']} · playing' : 'Ready', style: const TextStyle(color: _loopDim, fontSize: 12)),
              ]),
              const SizedBox(height: 10),
              Expanded(child: _tab == 0 ? _play(e, skin) : _tab == 1 ? _library(e, skin) : _settings(e, skin)),
              const SizedBox(height: 8),
              Row(children: [
                for (final (i, icon, label) in const [(0, Icons.grid_view_rounded, 'Play'), (1, Icons.library_music_outlined, 'Library'), (2, Icons.tune, 'Settings')])
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _tab = i),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(children: [
                          Icon(icon, color: _tab == i ? skin.accent : _loopDim),
                          Text(label, style: TextStyle(color: _tab == i ? skin.accent : _loopDim, fontSize: 11, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ]),
    );
  }

  Widget _play(LoopEngine e, _Skin skin) {
    final b = e.banks[e.bank];
    final waiting = e.queuedPad >= 0;
    Widget step(IconData icon, int by) => _LoopKey(
          color: skin.card,
          border: skin.line,
          onTap: waiting ? null : () => setState(() => e.setTempo((b['tempo'] as int) + by)),
          child: Icon(icon, color: waiting ? _loopDim : _loopInk),
        );
    return Column(children: [
      Row(children: [
        for (var i = 0; i < loopBanks; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: i == 0 ? 0 : 6),
              child: _LoopKey(
                height: 38,
                color: e.bank == i ? skin.accent : skin.card,
                border: e.playingBank == i ? skin.accent : skin.line,
                onTap: () {
                  setState(() => e.bank = i);
                  e.save();
                  e.warm(i);
                },
                child: Text(String.fromCharCode(65 + i), style: TextStyle(color: e.bank == i ? skin.lit : _loopDim, fontWeight: FontWeight.w800)),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        decoration: BoxDecoration(color: skin.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: skin.line)),
        child: Column(children: [
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${b['tempo']}', style: const TextStyle(color: _loopInk, fontSize: 34, height: 1.1, fontWeight: FontWeight.w800, fontFeatures: [FontFeature.tabularFigures()])),
            const Padding(padding: EdgeInsets.only(left: 6, bottom: 4), child: Text('BPM', style: TextStyle(color: _loopDim, fontWeight: FontWeight.w700))),
            const Spacer(),
            Text('${b['name']}', style: TextStyle(color: skin.accent, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: e.progress, minHeight: 6, color: skin.accent, backgroundColor: skin.line)),
        ]),
      ),
      const SizedBox(height: 10),
      Expanded(
        child: Column(children: [
          for (var row = 0; row < 3; row++)
            Expanded(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (var col = 0; col < 3; col++) Expanded(child: _pad(e, skin, row * 3 + col)),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 6),
      Row(children: [
        Expanded(child: step(Icons.remove, -1)),
        const SizedBox(width: 8),
        Expanded(
          child: _LoopKey(
            color: const Color(0xFF3A1620),
            border: const Color(0xFF7F1D33),
            onTap: () => setState(e.stop),
            child: const Icon(Icons.stop_rounded, color: Color(0xFFFF6B81), size: 30),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: _LoopKey(
            color: e.playingPad == endingPad && e.playingBank == e.bank ? skin.accent : skin.card,
            border: e.queuedPad == endingPad && e.queuedBank == e.bank ? skin.accent : skin.line,
            onTap: () => _press(endingPad),
            onLongPress: () => _choose(endingPad),
            child: Text(e.queuedPad == endingPad ? 'ENDING…' : 'ENDING', style: TextStyle(color: e.playingPad == endingPad && e.playingBank == e.bank ? skin.lit : _loopInk, fontWeight: FontWeight.w800, letterSpacing: 1)),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: step(Icons.add, 1)),
      ]),
    ]);
  }

  Widget _pad(LoopEngine e, _Skin skin, int pad) {
    final file = e.fileOn(e.bank, pad);
    final color = skin.pads[pad ~/ 3];
    final on = e.playingBank == e.bank && e.playingPad == pad;
    final next = e.queuedBank == e.bank && e.queuedPad == pad;
    final blink = next && DateTime.now().millisecondsSinceEpoch % 360 < 180;
    return Padding(
      padding: const EdgeInsets.all(4),
      // on touch down, not on release or after the scroll check: a late pad is a wrong note
      child: Listener(
        onPointerDown: file == null ? null : (_) => _press(pad),
        child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(skin.radius),
          onTap: file == null ? () => _choose(pad) : () {},
          onLongPress: () => _choose(pad),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(skin.radius),
              color: on || blink ? color : file == null ? skin.card : color.withValues(alpha: skin.fill),
              border: Border.all(color: file == null ? skin.line : color, width: on || next ? 2.5 : 1.2),
              boxShadow: on ? [BoxShadow(color: color.withValues(alpha: .55), blurRadius: 18)] : null,
            ),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (file == null)
                  const Icon(Icons.add, color: _loopDim)
                else ...[
                  Text('${pad + 1}', style: TextStyle(color: on ? skin.lit : skin.fill > .5 ? Colors.white : color, fontSize: 24, fontWeight: FontWeight.w800)),
                  Text(e.nameOf(file), maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: TextStyle(color: on ? skin.lit : _loopInk, fontSize: 11)),
                ],
              ]),
            ),
          ),
        ),
        ),
      ),
    );
  }

  Widget _library(LoopEngine e, _Skin skin) => Column(children: [
        SizedBox(width: double.infinity, child: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: skin.accent, foregroundColor: skin.lit), onPressed: _import, icon: const Icon(Icons.add), label: const Text('Import WAV / MP3'))),
        const SizedBox(height: 8),
        Expanded(
          child: e.library.isEmpty
              ? const Center(child: Text('No files yet.\nImport your loops, or load the demo kit in Settings.', textAlign: TextAlign.center, style: TextStyle(color: _loopDim)))
              : ListView.builder(
                  itemCount: e.library.length,
                  itemBuilder: (_, i) {
                    final f = e.library[i];
                    return Card(
                      color: skin.card,
                      child: ListTile(
                        leading: Icon(Icons.music_note, color: skin.accent),
                        title: Text('${f['name']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _loopInk)),
                        subtitle: Text('${f['file']}'.split('.').last.toUpperCase(), style: const TextStyle(color: _loopDim, fontSize: 11)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: _loopDim),
                          onPressed: () async {
                            await e.remove(f['file'] as String);
                            if (mounted) setState(() {});
                          },
                        ),
                      ),
                    );
                  },
                ),
        ),
      ]);

  Widget _settings(LoopEngine e, _Skin skin) {
    final b = e.banks[e.bank];
    Widget tile(String title, String note, {Widget? trailing, VoidCallback? onTap}) => Card(
          color: skin.card,
          child: ListTile(
            title: Text(title, style: const TextStyle(color: _loopInk, fontWeight: FontWeight.w600)),
            subtitle: Text(note, style: const TextStyle(color: _loopDim, fontSize: 12)),
            trailing: trailing ?? const Icon(Icons.chevron_right, color: _loopDim),
            onTap: onTap,
          ),
        );
    return ListView(children: [
      tile('Switch loops at the end of the bar', 'Off: the new loop starts the moment you tap',
          trailing: Switch(value: e.switchAtEnd, activeThumbColor: skin.accent, onChanged: (v) {
            setState(() => e.switchAtEnd = v);
            e.save();
          })),
      tile('Keep pitch when BPM changes', 'Off: faster also sounds higher',
          trailing: Switch(value: e.keepPitch, activeThumbColor: skin.accent, onChanged: (v) {
            setState(() {
              e.stop();
              e.keepPitch = v;
            });
            e.save();
          })),
      tile('Name of this bank', '${b['name']}', onTap: () async {
        final name = await _ask('Bank name', '${b['name']}');
        if (name == null || name.isEmpty || !mounted) return;
        setState(() => b['name'] = name);
        e.save();
      }),
      tile('Recorded BPM of this bank', '${b['bpm']} BPM: the tempo your files were made at', onTap: () async {
        final bpm = int.tryParse(await _ask('Recorded BPM', '${b['bpm']}', number: true) ?? '');
        if (bpm != null && mounted) setState(() => e.setRecordedBpm(bpm));
      }),
      tile('Load demo kit on this bank', 'Practice loops made on your phone. Replaces the pads of ${b['name']}.', onTap: () async {
        await e.loadDemo();
        if (mounted) setState(() => _tab = 0);
      }),
    ]);
  }
}

class _LoopKey extends StatelessWidget {
  const _LoopKey({required this.child, required this.color, required this.border, this.onTap, this.onLongPress, this.height = 56});
  final Widget child;
  final Color color, border;
  final VoidCallback? onTap, onLongPress;
  final double height;
  @override
  Widget build(BuildContext context) => Material(
        color: color,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: border, width: 1.5)),
        child: InkWell(
          customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          onTap: onTap,
          onLongPress: onLongPress,
          child: SizedBox(height: height, child: Center(child: child)),
        ),
      );
}
