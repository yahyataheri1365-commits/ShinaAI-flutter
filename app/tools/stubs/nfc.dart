// Stub used when the app has no NFC feature. Real code: lib/features/nfc.dart.
const bool nfcAvailable = false;

Future<String> runNfcSession({required bool write, String payload = ''}) async => 'NFC is not enabled in this build.';
