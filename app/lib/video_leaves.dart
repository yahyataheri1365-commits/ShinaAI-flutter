// The video editor's screens, one of the tool apps. Mirrors web/src/VideoLeaves.jsx.
part of 'leaves.dart';

/// Colour filters as 4x5 matrices, the same for the preview and the export.
const _vdFilters = <String, List<double>?>{
  'Normal': null,
  'Bright': [1.15, 0, 0, 0, 12, 0, 1.15, 0, 0, 12, 0, 0, 1.15, 0, 12, 0, 0, 0, 1, 0],
  'Warm': [1.18, 0, 0, 0, 8, 0, 1.04, 0, 0, 2, 0, 0, .86, 0, -6, 0, 0, 0, 1, 0],
  'Cool': [.88, 0, 0, 0, -6, 0, 1.02, 0, 0, 2, 0, 0, 1.18, 0, 10, 0, 0, 0, 1, 0],
  'B & W': [.299, .587, .114, 0, 0, .299, .587, .114, 0, 0, .299, .587, .114, 0, 0, 0, 0, 0, 1, 0],
  'Vintage': [.393, .769, .189, 0, -12, .349, .686, .168, 0, -12, .272, .534, .131, 0, -12, 0, 0, 0, 1, 0],
};
const _vdColors = <String, Color>{'White': Colors.white, 'Yellow': Color(0xFFFACC15), 'Red': Color(0xFFEF4444), 'Green': Color(0xFF22C55E), 'Blue': Color(0xFF38BDF8), 'Black': Color(0xFF111111)};

extension _TlVideo on _ToolState {
  List<_TlRow> get projects => [for (final x in v['projects'] as List? ?? const []) (x as Map).cast<String, dynamic>()];
  List<_TlRow> clipsOf(_TlRow p) => [for (final x in p['clips'] as List? ?? const []) (x as Map).cast<String, dynamic>()];
  double seconds(_TlRow clip) => math.max(0, _n(clip['end']) - _n(clip['start'])).toDouble();
  double total(_TlRow p) => clipsOf(p).fold(0.0, (sum, c) => sum + seconds(c));
  String clock(double s) => '${s ~/ 60}:${(s.round() % 60).toString().padLeft(2, '0')}';

  void keep(_TlRow p) {
    if (p['id'] == madeFor) made = '';
    set({'projects': [for (final x in projects) x['id'] == p['id'] ? p : x]});
  }

  Future<void> addClips(_TlRow p, bool video) async {
    try {
      final added = <_TlRow>[];
      if (video) {
        final path = await videoedit.pickClip();
        if (path != null) {
          final length = await videoedit.clipSeconds(path);
          if (length <= 0) throw Exception('no length');
          added.add({'path': path, 'video': true, 'start': 0.0, 'end': length, 'length': length});
        }
      } else {
        for (final path in await videoedit.pickPhotos()) {
          added.add({'path': path, 'video': false, 'start': 0.0, 'end': 3.0, 'length': 10.0});
        }
      }
      if (added.isEmpty || !mounted) return;
      final now = projects.firstWhere((x) => x['id'] == p['id'], orElse: () => p);
      pick = clipsOf(now).length;
      keep({...now, 'clips': [...clipsOf(now), ...added]});
    } catch (e) {
      say('That file could not be opened');
    }
  }

  void newProject([bool? video]) {
    final p = <String, dynamic>{'id': 'p${DateTime.now().microsecondsSinceEpoch}', 'name': 'Project ${projects.length + 1}', 'at': _tlDay(), 'clips': [], 'filter': 'Normal', 'text': '', 'color': 'White', 'place': 'Bottom'};
    pick = 0;
    set({'projects': [p, ...projects], 'open': p['id']});
    if (video != null) addClips(p, video);
  }

  Future<void> makeVideo(_TlRow p) async {
    if (making != null) return;
    making = 0;
    made = '';
    madeFor = _str(p['id']);
    set({});
    try {
      made = await videoedit.exportVideo(
        clipsOf(p),
        text: _str(p['text']),
        textColor: _vdColors[p['color']] ?? Colors.white,
        textPlace: _str(p['place']),
        matrix: _vdFilters[p['filter']],
        mute: p['mute'] == true,
        progress: (x) {
          making = x;
          if (mounted) set({});
        },
      );
      say('Your video is ready');
    } catch (e) {
      say('The video could not be made. Try shorter or fewer clips.');
    }
    making = null;
    if (mounted) set({});
  }

  Widget thumb(_TlRow p, double size) {
    final first = clipsOf(p).firstOrNull;
    return ClipRRect(
      borderRadius: BorderRadius.circular(math.min(radius, 14)),
      child: Container(
        width: size,
        height: size,
        color: deep,
        alignment: Alignment.center,
        child: first == null ? const Icon(Icons.movie_creation_outlined, color: Colors.white) : videoedit.clipThumb(_str(first['path']), first['video'] == true, size),
      ),
    );
  }

  String about(_TlRow p) => '${clipsOf(p).length} clip${clipsOf(p).length == 1 ? '' : 's'}  ${clock(total(p))}';

  Widget remove(_TlRow p) => IconButton(
        onPressed: () {
          if (armed != p['id']) {
            armed = _str(p['id']);
            say('Tap the bin again to delete this project');
            set({});
            return;
          }
          armed = '';
          videoedit.dropClips([for (final c in clipsOf(p)) _str(c['path'])]);
          set({'projects': [for (final x in projects) if (x['id'] != p['id']) x]});
        },
        icon: Icon(armed == p['id'] ? Icons.delete_forever : Icons.delete_outline, color: armed == p['id'] ? _tlRed : mut),
      );

  Widget projectRow(_TlRow p) => box(
        Row(children: [
          thumb(p, 58),
          const SizedBox(width: 12),
          Expanded(child: col([text(_str(p['name']), size: 14.5, weight: FontWeight.w800), muted(about(p))], gap: 2)),
          remove(p),
        ]),
        onTap: () {
          pick = 0;
          made = '';
          set({'open': p['id']});
        },
        row: true,
      );

  Widget tile(IconData icon, String label, VoidCallback tap) => box(
        Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 30, color: tone), const SizedBox(height: 8), text(label, size: 12.5, weight: FontWeight.w800, align: TextAlign.center)]),
        onTap: tap,
        pad: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
      );

  /// The first screen. Each of the five designs lays it out its own way.
  List<Widget> videoHome() {
    final look = _str(d['id']);
    final list = projects;
    final create = painted(
      Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        text('Make a new video', size: 22, weight: FontWeight.w800, color: Colors.white, title: true),
        const SizedBox(height: 4),
        text('Join clips and photos, add words and a filter, save as MP4.', size: 12.5, color: Colors.white.withValues(alpha: .85)),
        const SizedBox(height: 14),
        Align(alignment: Alignment.centerLeft, child: IntrinsicWidth(child: button('New project', () => newProject(), fill: Colors.white, tint: color, side: 20))),
      ]),
    );
    final videos = tile(Icons.video_library_outlined, 'Start with a video', () => newProject(true));
    final photos = tile(Icons.photo_library_outlined, 'Start with photos', () => newProject(false));
    final pair = Row(children: [Expanded(child: videos), const SizedBox(width: 10), Expanded(child: photos)]);
    final empty_ = empty('Your projects will show here');

    final head = switch (look) {
      'mono' => [button('New project', () => newProject(), height: 54, size: 15), pair],
      'pop' => [pair, button('Empty project', () => newProject(), height: 50)],
      'paper' => [create, box(col([
            InkWell(onTap: () => newProject(true), child: spread('Start with a video', '+', size: 14, second: tone)),
            Divider(color: line, height: 1),
            InkWell(onTap: () => newProject(false), child: spread('Start with photos', '+', size: 14, second: tone)),
          ], gap: 12))],
      _ => [create, pair],
    };

    Widget grid() => LayoutBuilder(builder: (context, space) {
          final wide = (space.maxWidth - 10) / 2;
          return Wrap(spacing: 10, runSpacing: 10, children: [
            for (final p in list)
              SizedBox(
                width: wide,
                child: box(
                  Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                    Center(child: thumb(p, wide - 30)),
                    const SizedBox(height: 8),
                    Row(children: [Expanded(child: col([text(_str(p['name']), size: 13, weight: FontWeight.w800), muted(about(p))], gap: 0)), remove(p)]),
                  ]),
                  onTap: () {
                    pick = 0;
                    made = '';
                    set({'open': p['id']});
                  },
                  pad: const EdgeInsets.all(10),
                ),
              ),
          ]);
        });

    return [
      title(),
      ...head,
      if (list.isNotEmpty) text('Your projects', size: 15, weight: FontWeight.w800, title: true),
      if (list.isEmpty) empty_ else if (look == 'aurora' || look == 'pop') grid() else for (final p in list) projectRow(p),
    ];
  }

  List<Widget> videoView() {
    final p = projects.where((x) => x['id'] == v['open']).firstOrNull;
    if (p == null) return videoHome();
    final clips = clipsOf(p);
    final at = clips.isEmpty ? 0 : pick.clamp(0, clips.length - 1);
    final clip = clips.isEmpty ? null : clips[at];
    final matrix = _vdFilters[p['filter']];
    final words = _str(p['text']);
    void change(_TlRow next) => keep({...p, 'clips': [for (var i = 0; i < clips.length; i++) i == at ? next : clips[i]]});
    void move(int by) {
      final next = [...clips];
      final to = at + by;
      if (to < 0 || to >= next.length) return;
      next.insert(to, next.removeAt(at));
      pick = to;
      keep({...p, 'clips': next});
    }

    Widget screenView = clip == null
        ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.movie_creation_outlined, size: 42, color: Colors.white54), const SizedBox(height: 8), text('Add a video or photos', color: Colors.white70)]))
        : videoedit.clipView(_str(clip['path']), clip['video'] == true, start: _n(clip['start']).toDouble(), end: _n(clip['end']).toDouble());
    if (matrix != null) screenView = ColorFiltered(colorFilter: ColorFilter.matrix(matrix), child: screenView);

    final tools = switch (tab) {
      'Text' => [
          input('words ${p['id']}', 'Words on the video', start: words, changed: (t) => keep({...p, 'text': t})),
          muted('Colour'),
          pills(_vdColors.keys.toList(), _str(p['color']), (c) => keep({...p, 'color': c})),
          muted('Place'),
          pills(const ['Top', 'Middle', 'Bottom'], _str(p['place']), (c) => keep({...p, 'place': c})),
        ],
      'Filter' => [pills(_vdFilters.keys.toList(), _str(p['filter']), (f) => keep({...p, 'filter': f}))],
      'Sound' => [box(Row(children: [Expanded(child: text('Sound of the clips', weight: FontWeight.w700)), Switch(value: p['mute'] != true, activeTrackColor: color, activeThumbColor: Colors.white, onChanged: (on) => keep({...p, 'mute': !on}))]))],
      _ => [
          if (clip != null && clip['video'] == true && _n(clip['length']) > 1)
            box(col([
              spread('Trim', '${clock(_n(clip['start']).toDouble())} to ${clock(_n(clip['end']).toDouble())}', second: tone),
              RangeSlider(
                values: RangeValues(_n(clip['start']).toDouble(), _n(clip['end']).toDouble()),
                min: 0,
                max: _n(clip['length']).toDouble(),
                activeColor: color,
                onChanged: (r) {
                  if (r.end - r.start >= .5) change({...clip, 'start': r.start, 'end': r.end});
                },
              ),
            ], gap: 4)),
          if (clip != null && clip['video'] != true)
            box(col([
              spread('Show this photo for', '${seconds(clip).round()} seconds', second: tone),
              Slider(value: seconds(clip).clamp(1, 10).toDouble(), min: 1, max: 10, divisions: 9, activeColor: color, onChanged: (s) => change({...clip, 'end': s.roundToDouble()})),
            ], gap: 4)),
          if (clip != null)
            Row(children: [
              Expanded(child: button('Move left', () => move(-1), ghost: true)),
              const SizedBox(width: 8),
              Expanded(child: button('Move right', () => move(1), ghost: true)),
              const SizedBox(width: 8),
              Expanded(
                child: button('Remove', () {
                  videoedit.dropClips([_str(clip['path'])]);
                  keep({...p, 'clips': [for (var i = 0; i < clips.length; i++) if (i != at) clips[i]]});
                }, ghost: true, tint: _tlRed),
              ),
            ]),
        ],
    };

    return [
      Row(children: [
        IconButton(
          onPressed: () {
            made = '';
            set({'open': ''});
          },
          icon: Icon(Icons.arrow_back, color: ink),
        ),
        Expanded(child: TextField(controller: ctl('name ${p['id']}', _str(p['name'])), onChanged: (t) => keep({...p, 'name': t}), style: style(17, weight: FontWeight.w800, title: true), decoration: const InputDecoration.collapsed(hintText: 'Project name'))),
        text(clock(total(p)), size: 13, weight: FontWeight.w800, color: tone),
      ]),
      Container(
        height: 340,
        decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(math.min(radius, 22)), border: shape == 'hard' ? Border.all(color: ink, width: 3) : null),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(math.min(radius, 20)),
          child: Stack(fit: StackFit.expand, children: [
            screenView,
            if (words.trim().isNotEmpty)
              IgnorePointer(
                child: Align(
                  alignment: p['place'] == 'Top' ? const Alignment(0, -.82) : p['place'] == 'Middle' ? Alignment.center : const Alignment(0, .78),
                  child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: Text(words, textAlign: TextAlign.center, style: TextStyle(color: _vdColors[p['color']], fontSize: 18, fontWeight: FontWeight.w800, shadows: const [Shadow(color: Colors.black87, blurRadius: 6)]))),
                ),
              ),
          ]),
        ),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (var i = 0; i < clips.length; i++)
            GestureDetector(
              onTap: () {
                pick = i;
                set({});
              },
              child: Container(
                width: 62,
                height: 62,
                margin: const EdgeInsets.only(right: 7),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(color: deep, borderRadius: BorderRadius.circular(12), border: Border.all(color: i == at ? color : Colors.transparent, width: 3)),
                child: videoedit.clipThumb(_str(clips[i]['path']), clips[i]['video'] == true, 62),
              ),
            ),
          IconButton.filled(onPressed: () => addClips(p, true), style: IconButton.styleFrom(backgroundColor: color), icon: const Icon(Icons.video_call, color: Colors.white)),
          IconButton.filledTonal(onPressed: () => addClips(p, false), style: IconButton.styleFrom(backgroundColor: soft), icon: Icon(Icons.add_photo_alternate_outlined, color: tone)),
        ]),
      ),
      pills(const ['Clips', 'Text', 'Filter', 'Sound'], tab, (t) {
        tab = t;
        set({});
      }),
      ...tools,
      if (making != null) col([bar(making!, height: 10), muted('Making your video ${(making! * 100).round()}%. Keep the app open.')], gap: 6) else button('Export MP4', clips.isEmpty ? () => say('Add a clip first') : () => makeVideo(p), height: 52, size: 15),
      if (made.isNotEmpty && making == null && madeFor == p['id'])
        Row(children: [
          Expanded(
            child: button('Save to phone', () async {
              try {
                await videoedit.saveToGallery(made);
                say('Saved to your gallery');
              } catch (e) {
                say('Allow access to the gallery to save it');
              }
            }, ghost: true, height: 48),
          ),
          const SizedBox(width: 10),
          Expanded(child: button('Share', () => videoedit.shareVideo(made), ghost: true, height: 48)),
        ]),
      if (!videoedit.videoEditAvailable) muted('The video editor is not part of this build.'),
    ];
  }
}
