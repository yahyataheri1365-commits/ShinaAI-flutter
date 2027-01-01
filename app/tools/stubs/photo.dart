// Stub used when the app has no Photo picker or Camera capture. Real code: lib/features/photo.dart.
import 'dart:typed_data';

const bool photoAvailable = false;

Future<Uint8List?> pickPhoto(String source) async => null;

Future<Uint8List?> pickCameraPhoto({String side = 'rear', int quality = 85}) async => null;

Future<(String, int)?> recordCameraVideo({String side = 'rear', int maxSeconds = 60}) async => null;
