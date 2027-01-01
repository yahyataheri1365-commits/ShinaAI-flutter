// Loop player engine (feature: loopaudio). Stub: template/stubs/loopaudio.dart.
// Everything stays on the phone: audio files are copied into the app's own folder, nothing is uploaded.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const bool loopAudioAvailable = true;

const int loopPads = 9;
const int loopBanks = 6;
const int endingPad = 9; // pad number of the Ending button
const String _storeKey = 'looppad.v1';

class _Voice {
  _Voice(this.handle, this.bank, this.pad, this.seconds, this.speed, this.start);
  final SoundHandle handle;
  final int bank, pad;
  final double seconds; // length of the file at normal speed
  double speed;
  double start; // engine time (seconds) at which this pass of the loop began
  double get length => seconds / speed;
}

class LoopEngine {
  LoopEngine._();
  static LoopEngine? _one;
  static Future<LoopEngine>? _opening;

  static Future<LoopEngine> open() => _opening ??= _open().catchError((Object e) {
        _opening = null;
        throw e;
      });

  static Future<LoopEngine> _open() async {
    final e = _one ?? LoopEngine._();
    final docs = await getApplicationDocumentsDirectory();
    e._dir = Directory('${docs.path}/loops')..createSync(recursive: true);
    final prefs = await SharedPreferences.getInstance();
    e._prefs = prefs;
    e._read(prefs.getString(_storeKey));
    if (!SoLoud.instance.isInitialized) await SoLoud.instance.init(bufferSize: 512);
    _one = e;
    return e;
  }

  late Directory _dir;
  late SharedPreferences _prefs;
  final Map<String, Future<AudioSource?>> _sources = {};

  int bank = 0;
  bool switchAtEnd = true; // change loops when the running one finishes its round
  bool keepPitch = true; // tempo changes do not change the pitch
  final List<Map<String, dynamic>> banks = [];
  final List<Map<String, dynamic>> library = []; // {file, name}

  _Voice? _now;
  _Voice? _next;
  double _nextAt = 0;

  void _read(String? raw) {
    Map<String, dynamic> saved = {};
    try {
      if (raw != null) saved = (jsonDecode(raw) as Map).cast<String, dynamic>();
    } catch (_) {}
    bank = ((saved['bank'] as num?)?.toInt() ?? 0).clamp(0, loopBanks - 1);
    switchAtEnd = saved['switchAtEnd'] as bool? ?? true;
    keepPitch = saved['keepPitch'] as bool? ?? true;
    library
      ..clear()
      ..addAll(((saved['library'] as List?) ?? []).whereType<Map>().map((m) => m.cast<String, dynamic>()));
    final kept = (saved['banks'] as List?) ?? [];
    banks.clear();
    for (var i = 0; i < loopBanks; i++) {
      final b = i < kept.length ? (kept[i] as Map).cast<String, dynamic>() : <String, dynamic>{};
      final pads = (b['pads'] as List?) ?? [];
      banks.add({
        'name': b['name'] ?? 'Bank ${String.fromCharCode(65 + i)}',
        'bpm': (b['bpm'] as num?)?.toInt() ?? 100, // tempo the loops were recorded at
        'tempo': (b['tempo'] as num?)?.toInt() ?? (b['bpm'] as num?)?.toInt() ?? 100, // tempo they play at
        'pads': [for (var p = 0; p <= endingPad; p++) p < pads.length ? pads[p] as String? : null],
      });
    }
  }

  Future<void> save() => _prefs.setString(_storeKey, jsonEncode({'bank': bank, 'switchAtEnd': switchAtEnd, 'keepPitch': keepPitch, 'library': library, 'banks': banks}));

  String? fileOn(int bankIndex, int pad) => (banks[bankIndex]['pads'] as List)[pad] as String?;
  String nameOf(String? file) => library.where((f) => f['file'] == file).map((f) => f['name'] as String).firstOrNull ?? '';

  int get playingBank => _now?.bank ?? -1;
  int get playingPad => _now?.pad ?? -1;
  int get queuedBank => _next?.bank ?? -1;
  int get queuedPad => _next?.pad ?? -1;
  bool get playing => _now != null;

  double get _time => SoLoud.instance.getEngineTime().inMicroseconds / 1e6;
  Duration _at(double s) => Duration(microseconds: (s * 1e6).round());

  /// How far the running loop is through its round, 0 to 1.
  double get progress {
    final v = _now;
    if (v == null || v.length <= 0) return 0;
    final p = (_time - v.start) / v.length;
    return p < 0 ? 0 : p % 1;
  }

  double _speedOf(int bankIndex) => ((banks[bankIndex]['tempo'] as int) / (banks[bankIndex]['bpm'] as int)).clamp(0.5, 2.0);

  Future<AudioSource?> _load(String file) => _sources[file] ??= _read1(file);

  Future<AudioSource?> _read1(String file) async {
    try {
      final path = '${_dir.path}/$file';
      if (File(path).existsSync()) return await SoLoud.instance.loadFile(path);
    } catch (_) {}
    _sources.remove(file); // not kept: the next tap tries again
    return null;
  }

  int _asked = 0; // counts taps and stops, so a slow load never starts a sound that is no longer wanted

  /// Loads a bank's sounds before they are needed, so a tap starts at once.
  Future<void> warm(int bankIndex) async {
    for (var p = 0; p <= endingPad; p++) {
      final f = fileOn(bankIndex, p);
      if (f != null) await _load(f);
    }
  }

  void _stopVoice(_Voice? v) {
    if (v != null) SoLoud.instance.stop(v.handle, fadeOut: const Duration(milliseconds: 12));
  }

  void stop() {
    _asked++;
    _stopVoice(_now);
    _stopVoice(_next);
    _now = null;
    _next = null;
  }

  /// Starts the sound on a pad. False when the pad is empty or its file cannot be played.
  Future<bool> play(int pad) async {
    final bankIndex = bank;
    final file = fileOn(bankIndex, pad);
    if (file == null) return false;
    final ask = ++_asked;
    final source = await _load(file);
    if (ask != _asked) return true; // Stop or another pad was pressed meanwhile
    if (source == null) return false;
    tick();
    final seconds = SoLoud.instance.getLength(source).inMicroseconds / 1e6;
    if (seconds <= 0) return false;
    final speed = _speedOf(bankIndex);
    final pitch = keepPitch && speed != 1 ? PreservePitchMode.music : null;
    final looping = pad != endingPad;
    final running = _now;
    if (running != null && switchAtEnd) {
      // A change already waiting keeps its moment: only what starts then is swapped.
      var at = _next != null ? _nextAt : 0.0;
      if (at == 0) {
        final rounds = math.max(1, ((_time + 0.06 - running.start) / running.length).ceil());
        at = running.start + rounds * running.length;
        SoLoud.instance.stopScheduled(running.handle, _at(at), fadeOut: const Duration(milliseconds: 8));
      }
      _stopVoice(_next);
      final handle = SoLoud.instance.playScheduled(source, _at(at), looping: looping, scale: speed, preservePitch: pitch);
      _next = _Voice(handle, bankIndex, pad, seconds, speed, at);
      _nextAt = at;
    } else {
      stop();
      final handle = SoLoud.instance.play(source, looping: looping, scale: speed, preservePitch: pitch);
      _now = _Voice(handle, bankIndex, pad, seconds, speed, _time);
    }
    return true;
  }

  /// Called every frame: moves a waiting loop to "playing" and notices when the ending has finished.
  void tick() {
    if (_next != null && _time >= _nextAt) {
      _now = _next;
      _next = null;
    }
    final v = _now;
    if (v != null && v.pad == endingPad && _next == null && _time - v.start > v.length + 0.05) _now = null;
  }

  /// Changes the tempo of the bank on screen. Not while a change of loop is waiting.
  void setTempo(int tempo) {
    if (_next != null) return;
    final b = banks[bank];
    final base = b['bpm'] as int;
    b['tempo'] = tempo.clamp((base / 2).ceil(), math.min(300, base * 2));
    final v = _now;
    if (v != null && v.bank == bank) {
      final at = progress;
      v.speed = _speedOf(bank);
      v.start = _time - at * v.length;
      SoLoud.instance.setRelativePlaySpeed(v.handle, v.speed);
      SoLoud.instance.setPreservePitch(v.handle, keepPitch && v.speed != 1 ? PreservePitchMode.music : null);
    }
    save();
  }

  /// The tempo the bank's files were recorded at: playing at it leaves them untouched.
  void setRecordedBpm(int bpm) {
    stop();
    banks[bank]['bpm'] = bpm.clamp(40, 240);
    banks[bank]['tempo'] = banks[bank]['bpm'];
    save();
  }

  void assign(int pad, String? file) {
    if (playingBank == bank && playingPad == pad || queuedBank == bank && queuedPad == pad) stop();
    (banks[bank]['pads'] as List)[pad] = file;
    save();
    warm(bank);
  }

  /// Lets the user pick WAV / MP3 files and copies them into the library. Returns the new file ids.
  Future<List<String>> importFiles() async {
    final picked = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['wav', 'mp3']);
    final added = <String>[];
    for (final f in picked) {
      final path = f.path;
      if (path == null) continue;
      final ext = f.name.toLowerCase().endsWith('.mp3') ? 'mp3' : 'wav';
      final id = '${DateTime.now().microsecondsSinceEpoch}-${added.length}.$ext';
      try {
        await File(path).copy('${_dir.path}/$id');
      } catch (_) {
        continue;
      }
      library.add({'file': id, 'name': f.name.replaceAll(RegExp(r'\.(wav|mp3)$', caseSensitive: false), '')});
      added.add(id);
    }
    await save();
    return added;
  }

  Future<void> remove(String file) async {
    stop();
    library.removeWhere((f) => f['file'] == file);
    for (final b in banks) {
      final pads = b['pads'] as List;
      for (var p = 0; p < pads.length; p++) {
        if (pads[p] == file) pads[p] = null;
      }
    }
    final source = _sources.remove(file);
    final loaded = await source;
    if (loaded != null) await SoLoud.instance.disposeSource(loaded);
    final f = File('${_dir.path}/$file');
    if (f.existsSync()) f.deleteSync();
    await save();
  }

  /// Puts built-in practice loops (made on the phone, one bar each at 100 BPM) on the bank on screen.
  Future<void> loadDemo() async {
    stop();
    const names = ['Kick', 'Beat', 'Hats', 'Clap beat', 'Bass', 'Groove', 'Toms', 'Shaker', 'Full kit', 'Ending'];
    final pads = banks[bank]['pads'] as List;
    for (var i = 0; i < names.length; i++) {
      final id = 'demo-$i.wav';
      final f = File('${_dir.path}/$id');
      if (!f.existsSync()) await f.writeAsBytes(_demoWav(i));
      if (!library.any((x) => x['file'] == id)) library.add({'file': id, 'name': 'Demo ${names[i]}'});
      pads[i] = id;
    }
    banks[bank]['bpm'] = 100;
    banks[bank]['tempo'] = 100;
    await save();
    await warm(bank);
  }
}

/// One bar of 4/4 at 100 BPM as a 16-bit mono WAV. Mirrors demoLoop() in web/src/LoopLeaves.jsx.
Uint8List _demoWav(int kind) {
  const rate = 44100;
  const step = rate * 60 ~/ 100 ~/ 4; // a sixteenth note
  final data = Float64List(step * 16);
  final rand = math.Random(7 + kind);
  void hit(int at, double secs, double Function(double t) wave, double volume) {
    final from = at * step;
    final n = (secs * rate).round();
    for (var i = 0; i < n && from + i < data.length; i++) {
      final t = i / rate;
      data[from + i] += wave(t) * volume * math.exp(-t * 5 / secs) * math.min(1, i / 40);
    }
  }

  double kick(double t) => math.sin(2 * math.pi * (45 * t + 6 * (1 - math.exp(-t * 30))));
  double noise(double t) => rand.nextDouble() * 2 - 1;
  double Function(double) tone(double hz) => (t) => math.sin(2 * math.pi * hz * t) + .3 * math.sin(4 * math.pi * hz * t);
  void kicks(List<int> at) => at.forEach((s) => hit(s, .28, kick, .9));
  void snares(List<int> at) => at.forEach((s) => hit(s, .18, noise, .45));
  void hats(List<int> at) => at.forEach((s) => hit(s, .05, noise, .22));
  void notes(Map<int, double> at, double len) => at.forEach((s, hz) => hit(s, len, tone(hz), .4));
  const every2 = [0, 2, 4, 6, 8, 10, 12, 14];
  switch (kind) {
    case 0:
      kicks([0, 4, 8, 12]);
    case 1:
      kicks([0, 8, 10]);
      snares([4, 12]);
      hats(every2);
    case 2:
      hats([for (var i = 0; i < 16; i++) i]);
    case 3:
      kicks([0, 7, 8]);
      snares([4, 12, 14]);
    case 4:
      notes({0: 55, 3: 55, 6: 65.4, 8: 73.4, 11: 73.4, 14: 82.4}, .25);
    case 5:
      kicks([0, 6, 10]);
      snares([4, 12]);
      notes({0: 110, 6: 130.8, 10: 98}, .3);
    case 6:
      notes({0: 147, 2: 147, 4: 110, 7: 98, 8: 147, 12: 110, 14: 98}, .2);
    case 7:
      hats([for (var i = 0; i < 16; i++) i]);
      hats([2, 6, 10, 14]);
    case 8:
      kicks([0, 4, 8, 12]);
      snares([4, 12]);
      hats(every2);
      notes({0: 55, 6: 65.4, 8: 73.4, 14: 82.4}, .3);
    default:
      kicks([0, 4, 8]);
      snares([10, 11, 12]);
      notes({12: 110, 13: 82.4, 14: 55}, .5);
  }
  final out = ByteData(44 + data.length * 2);
  void tag(int at, String s) {
    for (var i = 0; i < 4; i++) {
      out.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  out.setUint32(4, 36 + data.length * 2, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  out.setUint32(16, 16, Endian.little);
  out.setUint16(20, 1, Endian.little);
  out.setUint16(22, 1, Endian.little);
  out.setUint32(24, rate, Endian.little);
  out.setUint32(28, rate * 2, Endian.little);
  out.setUint16(32, 2, Endian.little);
  out.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  out.setUint32(40, data.length * 2, Endian.little);
  for (var i = 0; i < data.length; i++) {
    out.setInt16(44 + i * 2, (data[i].clamp(-1.0, 1.0) * 32000).round(), Endian.little);
  }
  return out.buffer.asUint8List();
}

/// Piano notes, made on the phone: no sound files. [midi] 60 is middle C.
class ToneBox {
  static final Map<String, Future<AudioSource?>> _made = {};

  static Uint8List _wav(int midi, String voice) {
    const rate = 22050;
    final seconds = voice == 'Bell' ? 2.0 : 1.4;
    final count = (rate * seconds).round();
    final hz = 440 * math.pow(2, (midi - 69) / 12);
    final parts = switch (voice) {
      'Organ' => const [(1.0, .5), (2.0, .3), (4.0, .2)],
      'Bell' => const [(1.0, .5), (2.76, .3), (5.4, .2)],
      'Flute' => const [(1.0, .85), (2.0, .15)],
      _ => const [(1.0, .6), (2.0, .25), (3.0, .1), (4.0, .05)],
    };
    final data = ByteData(44 + count * 2);
    void tag(int at, String s) {
      for (var i = 0; i < 4; i++) {
        data.setUint8(at + i, s.codeUnitAt(i));
      }
    }

    tag(0, 'RIFF');
    data.setUint32(4, 36 + count * 2, Endian.little);
    tag(8, 'WAVE');
    tag(12, 'fmt ');
    data.setUint32(16, 16, Endian.little);
    data.setUint16(20, 1, Endian.little);
    data.setUint16(22, 1, Endian.little);
    data.setUint32(24, rate, Endian.little);
    data.setUint32(28, rate * 2, Endian.little);
    data.setUint16(32, 2, Endian.little);
    data.setUint16(34, 16, Endian.little);
    tag(36, 'data');
    data.setUint32(40, count * 2, Endian.little);
    final steady = voice == 'Organ' || voice == 'Flute';
    for (var i = 0; i < count; i++) {
      final t = i / rate;
      var sample = 0.0;
      for (final (k, level) in parts) {
        sample += level * math.sin(2 * math.pi * hz * k * t);
      }
      final attack = math.min(1.0, t / (voice == 'Flute' ? .08 : .006));
      final fade = steady ? math.min(1.0, (seconds - t) / .25) : math.exp(-t * (voice == 'Bell' ? 2.2 : 3.2)) * math.min(1.0, (seconds - t) / .05);
      data.setInt16(44 + i * 2, (sample * attack * fade * 14000).round().clamp(-32767, 32767), Endian.little);
    }
    return data.buffer.asUint8List();
  }

  static Future<void> play(int midi, String voice) async {
    try {
      if (!SoLoud.instance.isInitialized) await SoLoud.instance.init(bufferSize: 512);
      final key = '$voice-$midi';
      final source = await (_made[key] ??= SoLoud.instance.loadMem('tone-$key.wav', _wav(midi, voice)).then<AudioSource?>((s) => s));
      if (source != null) SoLoud.instance.play(source);
    } catch (_) {
      _made.remove('$voice-$midi'); // try again on the next press
    }
  }
}
