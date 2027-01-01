// Stub used when the app has no Audio recorder. Real code: lib/features/audiorecord.dart.
const bool audioRecordAvailable = false;

class AppAudioRecorder {
  Future<bool> hasPermission() async => false;
  Future<bool> start({bool highQuality = true}) async => false;
  Future<String?> stop() async => null;
  void dispose() {}
}
