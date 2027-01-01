// Stub used when the app has no Device info feature. Real code: lib/features/deviceinfo.dart.
const bool deviceInfoAvailable = false;

class AppDeviceDetails {
  const AppDeviceDetails({required this.model, required this.brand, required this.osVersion, required this.appVersion, required this.buildNumber, required this.isPhysical});
  final String model;
  final String brand;
  final String osVersion;
  final String appVersion;
  final String buildNumber;
  final bool isPhysical;
}

Future<AppDeviceDetails> loadDeviceDetails() async => const AppDeviceDetails(
      model: 'Unknown', brand: 'Device', osVersion: 'Android', appVersion: '1.0.0', buildNumber: '1', isPhysical: true,
    );
