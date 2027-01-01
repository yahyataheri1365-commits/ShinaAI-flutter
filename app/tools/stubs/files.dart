// Stub used when the app has no file picker. Real code: lib/features/files.dart.
import 'dart:typed_data';

const bool filesAvailable = false;

Future<List<(String, int)>> pickAppFiles({required bool multiple, required String kinds}) async => const [];

Future<(String, int, Uint8List?)?> pickSingleUploadFile({required String kinds}) async => null;
