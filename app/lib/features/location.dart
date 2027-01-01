// The phone's current location (feature: location). Stub: template/stubs/location.dart.
import 'package:geolocator/geolocator.dart';

const bool locationAvailable = true;

/// Returns (lat, lng). Throws a readable message when location is off or not allowed.
Future<(double, double)> currentLocation() async {
  if (!await Geolocator.isLocationServiceEnabled()) throw 'Location is turned off. Turn it on in the phone settings.';
  var perm = await Geolocator.checkPermission();
  if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
  if (perm == LocationPermission.denied) throw 'Location permission was not given.';
  if (perm == LocationPermission.deniedForever) throw 'Location is blocked for this app. Allow it in the phone settings.';
  final pos = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)));
  return (pos.latitude, pos.longitude);
}
