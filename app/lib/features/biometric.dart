// Biometric authentication (feature: biometric). Stub: template/stubs/biometric.dart.
import 'package:local_auth/local_auth.dart';

const bool biometricAvailable = true;
final _auth = LocalAuthentication();

Future<(bool ok, String message)> authenticateBiometric({required String reason, bool biometricOnly = false}) async {
  try {
    final supported = await _auth.isDeviceSupported();
    final canCheck = await _auth.canCheckBiometrics;
    if (!supported && !canCheck) {
      return (false, 'Biometric hardware not available on this device');
    }
    final ok = await _auth.authenticate(
      localizedReason: reason.isEmpty ? 'Authenticate to continue' : reason,
      biometricOnly: biometricOnly,
      persistAcrossBackgrounding: true,
    );
    return (ok, ok ? 'Authenticated successfully' : 'Authentication cancelled');
  } catch (e) {
    return (false, 'Biometric error: $e');
  }
}
