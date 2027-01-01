// Device & App metadata (feature: deviceinfo). Stub: template/stubs/deviceinfo.dart.
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

const bool deviceInfoAvailable = true;

class AppDeviceDetails {
  const AppDeviceDetails({required this.model, required this.brand, required this.osVersion, required this.appVersion, required this.buildNumber, required this.isPhysical});
  final String model;
  final String brand;
  final String osVersion;
  final String appVersion;
  final String buildNumber;
  final bool isPhysical;
}

Future<AppDeviceDetails> loadDeviceDetails() async {
  final pkg = await PackageInfo.fromPlatform();
  final di = DeviceInfoPlugin();
  if (Platform.isAndroid) {
    final a = await di.androidInfo;
    return AppDeviceDetails(
      model: a.model,
      brand: a.brand,
      osVersion: 'Android ${a.version.release} (SDK ${a.version.sdkInt})',
      appVersion: pkg.version,
      buildNumber: pkg.buildNumber,
      isPhysical: a.isPhysicalDevice,
    );
  }
  return AppDeviceDetails(
    model: Platform.operatingSystem,
    brand: 'Device',
    osVersion: Platform.operatingSystemVersion,
    appVersion: pkg.version,
    buildNumber: pkg.buildNumber,
    isPhysical: true,
  );
}
