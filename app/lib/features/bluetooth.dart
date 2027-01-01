// Bluetooth Low Energy scanner & device connector (feature: bluetooth). Stub: template/stubs/bluetooth.dart.
import 'dart:async';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

const bool bluetoothAvailable = true;

class BleDeviceInfo {
  const BleDeviceInfo({required this.id, required this.name, required this.rssi, required this.device});
  final String id;
  final String name;
  final int rssi;
  final BluetoothDevice device;
}

Future<List<BleDeviceInfo>> scanBleDevices({int seconds = 8, String serviceUuid = ''}) async {
  final state = await FlutterBluePlus.adapterState.first;
  if (state != BluetoothAdapterState.on) {
    throw 'Turn on Bluetooth in Android settings first.';
  }
  final map = <String, BleDeviceInfo>{};
  final sub = FlutterBluePlus.onScanResults.listen((results) {
    for (final r in results) {
      final id = r.device.remoteId.str;
      final name = r.device.platformName.isNotEmpty ? r.device.platformName : r.advertisementData.advName;
      map[id] = BleDeviceInfo(id: id, name: name.isEmpty ? 'BLE Device ($id)' : name, rssi: r.rssi, device: r.device);
    }
  });
  try {
    final withServices = serviceUuid.trim().isEmpty ? const <Guid>[] : [Guid(serviceUuid.trim())];
    await FlutterBluePlus.startScan(timeout: Duration(seconds: seconds.clamp(3, 30)), withServices: withServices);
    await FlutterBluePlus.isScanning.where((v) => !v).first;
    return map.values.toList()..sort((a, b) => b.rssi.compareTo(a.rssi));
  } finally {
    await sub.cancel();
  }
}

Future<void> connectBleDevice(BleDeviceInfo info) => info.device.connect(license: License.nonprofit);
Future<void> disconnectBleDevice(BleDeviceInfo info) => info.device.disconnect();
