// Stub used when the app has no Loop player. Real code: lib/features/loopaudio.dart.
const bool loopAudioAvailable = false;

const int loopPads = 9;
const int loopBanks = 6;
const int endingPad = 9;

class LoopEngine {
  static Future<LoopEngine> open() async => LoopEngine();
  int bank = 0;
  bool switchAtEnd = true;
  bool keepPitch = true;
  final List<Map<String, dynamic>> banks = [];
  final List<Map<String, dynamic>> library = [];
  int get playingBank => -1;
  int get playingPad => -1;
  int get queuedBank => -1;
  int get queuedPad => -1;
  bool get playing => false;
  double get progress => 0;
  String? fileOn(int bankIndex, int pad) => null;
  String nameOf(String? file) => '';
  Future<void> save() async {}
  Future<void> warm(int bankIndex) async {}
  void stop() {}
  Future<bool> play(int pad) async => false;
  void tick() {}
  void setTempo(int tempo) {}
  void setRecordedBpm(int bpm) {}
  void assign(int pad, String? file) {}
  Future<List<String>> importFiles() async => [];
  Future<void> remove(String file) async {}
  Future<void> loadDemo() async {}
}

class ToneBox {
  static Future<void> play(int midi, String voice) async {}
}
