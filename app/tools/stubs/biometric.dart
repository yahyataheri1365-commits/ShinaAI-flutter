// Stub used when the app has no Biometric auth. Real code: lib/features/biometric.dart.
const bool biometricAvailable = false;

Future<(bool ok, String message)> authenticateBiometric({required String reason, bool biometricOnly = false}) async =>
    (false, 'Biometric authentication is not enabled in this build.');
