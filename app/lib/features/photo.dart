// Take or choose a photo, or record camera video (feature: photo). Stub: template/stubs/photo.dart.
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

const bool photoAvailable = true;

/// source: camera | gallery. Returns the picture's bytes, or null when cancelled.
Future<Uint8List?> pickPhoto(String source) async {
  final file = await ImagePicker().pickImage(
    source: source == 'camera' ? ImageSource.camera : ImageSource.gallery,
    maxWidth: 2000,
    imageQuality: 85,
  );
  return file?.readAsBytes();
}

/// Captures a photo using the front or rear camera lens at the specified quality.
Future<Uint8List?> pickCameraPhoto({String side = 'rear', int quality = 85}) async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.camera,
    preferredCameraDevice: side == 'front' ? CameraDevice.front : CameraDevice.rear,
    maxWidth: 2000,
    imageQuality: quality.clamp(20, 100),
  );
  return file?.readAsBytes();
}

/// Records a video clip using the device camera; returns (fileName, bytesLength) or null if cancelled.
Future<(String, int)?> recordCameraVideo({String side = 'rear', int maxSeconds = 60}) async {
  final file = await ImagePicker().pickVideo(
    source: ImageSource.camera,
    preferredCameraDevice: side == 'front' ? CameraDevice.front : CameraDevice.rear,
    maxDuration: Duration(seconds: maxSeconds.clamp(5, 300)),
  );
  if (file == null) return null;
  final bytes = await file.length();
  return (file.name, bytes);
}
