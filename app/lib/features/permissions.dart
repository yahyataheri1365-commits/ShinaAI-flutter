// Runtime Android permission requester (feature: permissions). Stub: template/stubs/permissions.dart.
import 'package:permission_handler/permission_handler.dart';

const bool permissionsAvailable = true;

Permission _mapKind(String kind) => switch (kind) {
      'location' => Permission.locationWhenInUse,
      'microphone' => Permission.microphone,
      'contacts' => Permission.contacts,
      'notifications' => Permission.notification,
      'bluetooth' => Permission.bluetoothConnect,
      _ => Permission.camera,
    };

Future<bool> checkAppPermission(String kind) async => (await _mapKind(kind).status).isGranted;

Future<String> requestAppPermission(String kind) async {
  final res = await _mapKind(kind).request();
  if (res.isGranted) return 'granted';
  if (res.isPermanentlyDenied) {
    await openAppSettings();
    return 'settings';
  }
  return 'denied';
}
