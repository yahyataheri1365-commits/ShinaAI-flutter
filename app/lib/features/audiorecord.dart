// Voice / Audio recorder (feature: audiorecord). Stub: template/stubs/audiorecord.dart.
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

const bool audioRecordAvailable = true;

class AppAudioRecorder {
  final AudioRecorder _rec = AudioRecorder();

  Future<bool> hasPermission() => _rec.hasPermission();

  Future<bool> start({bool highQuality = true}) async {
    if (!await _rec.hasPermission()) return false;
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _rec.start(
      RecordConfig(encoder: AudioEncoder.aacLc, bitRate: highQuality ? 128000 : 64000),
      path: path,
    );
    return true;
  }

  Future<String?> stop() => _rec.stop();

  void dispose() {
    _rec.dispose();
  }
}
