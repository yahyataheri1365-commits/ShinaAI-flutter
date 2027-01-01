// Stub used when the app has no Runtime permissions widget. Real code: lib/features/permissions.dart.
const bool permissionsAvailable = false;

Future<bool> checkAppPermission(String kind) async => false;

Future<String> requestAppPermission(String kind) async => 'denied';
