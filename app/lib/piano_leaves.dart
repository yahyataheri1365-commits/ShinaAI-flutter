// The piano, one of the tool apps: play, record, and follow a song key by key. Each design has its own
// keyboard. Mirrors web/src/PianoLeaves.jsx.
part of 'leaves.dart';

const _pnNames = ['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'];
const _pnWhite = [0, 2, 4, 5, 7, 9, 11, 12];
const _pnBlack = {0: 1, 1: 3, 3: 6, 4: 8, 5: 10}; // after which white key each black key sits
const _pnVoices = ['Piano', 'Organ', 'Bell', 'Flute'];
const _pnSongs = <String, List<int>>{
  'Sa Re Ga Ma': [0, 2, 4, 5, 7, 9, 11, 12, 12, 11, 9, 7, 5, 4, 2, 0],
  'Twinkle Twinkle': [0, 0, 7, 7, 9, 9, 7, 5, 5, 4, 4, 2, 2, 0],
  'Happy Birthday': [0, 0, 2, 0, 5, 4, 0, 0, 2, 0, 7, 5],
  'Jingle Bells': [4, 4, 4, 4, 4, 4, 4, 7, 0, 2, 4],
  'Mary Had a Lamb': [4, 2, 0, 2, 4, 4, 4, 2, 2, 2, 4, 7, 7],
};
const _pnRainbow = [Color(0xFFEF4444), Color(0xFFF97316), Color(0xFFF59E0B), Color(0xFF22C55E), Color(0xFF14B8A6), Color(0xFF3B82F6), Color(0xFF8B5CF6), Color(0xFFEC4899)];

extension _TlPiano on _ToolState {
  String get voice => _pnVoices.contains(v['voice']) ? _str(v['voice']) : 'Piano';
  int get octave => v['octave'] == null ? 4 : _n(v['octave']).round().clamp(2, 6);
  int get base => 12 * (octave + 1);

  /// The key the song wants next, counted from C, or -1.
  int get wanted => _pnSongs[song]?.elementAtOrNull(step) ?? -1;

  void press(int midi) {
    sound(midi);
    final recorded = recording;
    if (recorded != null && recorded.length < 600) recorded.add([midi, DateTime.now().difference(recStart).inMilliseconds]);
    lit = midi;
    if (song.isNotEmpty && midi - base == wanted) {
      step++;
      if (step >= _pnSongs[song]!.length) {
        step = 0;
        say('Well played');
      }
    }
    set({});
    final mine = ++presses;
    Future.delayed(const Duration(milliseconds: 180), () {
      if (mounted && mine == presses) {
        lit = -1;
        set({});
      }
    });
  }

  void sound(int midi) => ToneBox.play(midi, voice);

  void record() {
    if (recording == null) {
      recording = [];
      recStart = DateTime.now();
      set({});
      return;
    }
    final notes = recording!;
    recording = null;
    if (notes.isEmpty) return set({});
    final takes = v['takes'] as List? ?? const [];
    set({'takes': [{'id': 't${DateTime.now().microsecondsSinceEpoch}', 'name': 'Tune ${takes.length + 1}', 'notes': notes}, ...takes.take(19)]});
  }

  Future<void> replay(List notes) async {
    final mine = ++playing;
    var at = 0;
    for (final note in notes) {
      final when = _n((note as List)[1]).round();
      await Future.delayed(Duration(milliseconds: (when - at).clamp(0, 4000)));
      if (!mounted || mine != playing) return;
      at = when;
      lit = _n(note[0]).round();
      sound(lit);
      set({});
    }
    lit = -1;
    if (mounted) set({});
  }

  Widget key_(int midi, Widget child) => Listener(onPointerDown: (_) => press(midi), child: child);
  bool wants(int midi) => song.isNotEmpty && midi - base == wanted;
  String nameOf(int midi) => _pnNames[midi % 12];

  /// A real keyboard: one octave, white keys with the black ones on top.
  Widget keyboard(int from, double height) => SizedBox(
        height: height,
        child: LayoutBuilder(builder: (context, b) {
          final wide = b.maxWidth / _pnWhite.length;
          return Stack(children: [
            for (var i = 0; i < _pnWhite.length; i++)
              Positioned(
                left: i * wide,
                width: wide,
                top: 0,
                bottom: 0,
                child: key_(
                  from + _pnWhite[i],
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    alignment: Alignment.bottomCenter,
                    padding: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: lit == from + _pnWhite[i] ? Color.lerp(color, Colors.white, .5) : wants(from + _pnWhite[i]) ? Color.lerp(color, Colors.white, .7) : Colors.white,
                      border: Border.all(color: const Color(0xFFCBD5E1)),
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(math.min(radius, 10))),
                    ),
                    child: Text(nameOf(from + _pnWhite[i]), style: style(11, weight: FontWeight.w800, color: const Color(0xFF64748B))),
                  ),
                ),
              ),
            for (final e in _pnBlack.entries)
              Positioned(
                left: (e.key + 1) * wide - wide * .32,
                width: wide * .64,
                top: 0,
                height: height * .6,
                child: key_(
                  from + e.value,
                  Container(
                    decoration: BoxDecoration(
                      color: lit == from + e.value || wants(from + e.value) ? color : const Color(0xFF111827),
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(6)),
                    ),
                  ),
                ),
              ),
          ]);
        }),
      );

  /// Every half step as a bar across the phone, low notes at the bottom.
  Widget bars() => col([
        for (var i = 12; i >= 0; i--)
          key_(
            base + i,
            Container(
              height: 34,
              margin: EdgeInsets.only(right: nameOf(base + i).length > 1 ? 90 : 0),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.centerRight,
              decoration: BoxDecoration(
                color: lit == base + i || wants(base + i) ? color : nameOf(base + i).length > 1 ? ink : panel,
                border: Border.all(color: line),
                borderRadius: BorderRadius.circular(math.min(radius, 8)),
              ),
              child: Text(nameOf(base + i), style: style(12, weight: FontWeight.w800, color: lit == base + i || wants(base + i) ? Colors.white : nameOf(base + i).length > 1 ? paper : ink)),
            ),
          ),
      ], gap: 3);

  /// Square pads that glow.
  Widget pads() => LayoutBuilder(builder: (context, b) {
        final side = (b.maxWidth - 20) / 3;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (var i = 0; i < 12; i++)
            key_(
              base + i,
              Container(
                width: side,
                height: side * .72,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: lit == base + i ? color : color.withValues(alpha: nameOf(base + i).length > 1 ? .1 : .24),
                  border: Border.all(color: wants(base + i) ? Colors.white : color.withValues(alpha: .7), width: wants(base + i) ? 3 : 1),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [if (lit == base + i || wants(base + i)) BoxShadow(color: color, blurRadius: 24)],
                ),
                child: Text(nameOf(base + i), style: style(18, weight: FontWeight.w900, color: lit == base + i ? Colors.white : ink)),
              ),
            ),
        ]);
      });

  /// Rainbow xylophone for children.
  Widget xylophone() => SizedBox(
        height: 330,
        child: Row(children: [
          for (var i = 0; i < 8; i++)
            Expanded(
              child: key_(
                base + _pnWhite[i],
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 3, vertical: i * 11.0),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: lit == base + _pnWhite[i] ? Color.lerp(_pnRainbow[i], Colors.white, .45) : _pnRainbow[i],
                      border: Border.all(color: wants(base + _pnWhite[i]) ? ink : Colors.transparent, width: 4),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(nameOf(base + _pnWhite[i]), style: style(15, weight: FontWeight.w900, color: Colors.white)),
                  ),
                ),
              ),
            ),
        ]),
      );

  List<Widget> pianoView() {
    final look = _str(d['id']);
    final takes = [for (final t in v['takes'] as List? ?? const []) (t as Map).cast<String, dynamic>()];
    final board = switch (look) {
      'mono' => bars(),
      'midnight' => pads(),
      'pop' => xylophone(),
      'paper' => col([
          box(Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            muted(song.isEmpty ? 'Pick a song below to learn it' : '$song: note ${step + 1} of ${_pnSongs[song]!.length}'),
            text(song.isEmpty ? 'Play freely' : 'Press ${nameOf(base + wanted)}', size: 30, weight: FontWeight.w800, title: true),
            if (song.isNotEmpty) bar(step / _pnSongs[song]!.length),
          ])),
          keyboard(base, 210),
        ]),
      _ => col([keyboard(base + 12, 150), keyboard(base, 150)]),
    };
    return [
      title(),
      pills(_pnVoices, voice, (x) => set({'voice': x})),
      Row(children: [
        Expanded(child: button('Lower', () => set({'octave': math.max(2, octave - 1)}), ghost: true, height: 36)),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: text('Octave $octave', size: 13, weight: FontWeight.w800)),
        Expanded(child: button('Higher', () => set({'octave': math.min(6, octave + 1)}), ghost: true, height: 36)),
      ]),
      board,
      button(recording == null ? 'Record' : 'Stop and save (${recording!.length} notes)', record, fill: recording == null ? null : const Color(0xFFDC2626)),
      head('Learn a song'),
      pills(['Free play', ..._pnSongs.keys], song.isEmpty ? 'Free play' : song, (x) {
        song = x == 'Free play' ? '' : x;
        step = 0;
        set({});
      }),
      if (song.isNotEmpty && look != 'paper') muted('Note ${step + 1} of ${_pnSongs[song]!.length}. Press the marked key: ${nameOf(base + wanted)}'),
      if (takes.isNotEmpty) head('Your recordings'),
      for (final t in takes)
        box(Row(children: [
          Expanded(child: Text(_str(t['name']), maxLines: 1, overflow: TextOverflow.ellipsis, style: style(13.5, weight: FontWeight.w800))),
          small('Play', () => replay(t['notes'] as List)),
          IconButton(
            onPressed: () {
              if (sure('pn ${t['id']}')) set({'takes': takes.where((x) => x['id'] != t['id']).toList()});
            },
            icon: Icon(Icons.delete_outline, size: 18, color: mut),
            visualDensity: VisualDensity.compact,
          ),
        ]), row: true),
    ];
  }
}
