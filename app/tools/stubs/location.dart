// Stub used when the app has no My location component. Real code: lib/features/location.dart.
const bool locationAvailable = false;

Future<(double, double)> currentLocation() async => throw 'Location is not part of this app.';
