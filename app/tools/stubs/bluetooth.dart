// Stub used when the app has no Bluetooth feature. Real code: lib/features/bluetooth.dart.
const bool bluetoothAvailable = false;

class BleDeviceInfo {
  const BleDeviceInfo({required this.id, required this.name, required this.rssi});
  final String id;
  final String name;
  final int rssi;
}

Future<List<BleDeviceInfo>> scanBleDevices({int seconds = 8, String serviceUuid = ''}) async => const [];
Future<void> connectBleDevice(BleDeviceInfo info) async {}
Future<void> disconnectBleDevice(BleDeviceInfo info) async {}
