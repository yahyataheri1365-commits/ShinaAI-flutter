// File picker & upload byte reader (feature: files). Stub: template/stubs/files.dart.
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';

const bool filesAvailable = true;

/// Lets the user choose files; returns (name, size in bytes) for each. kinds: any | image | pdf | doc.
Future<List<(String, int)>> pickAppFiles({required bool multiple, required String kinds}) async {
  final type = switch (kinds) { 'image' => FileType.image, 'pdf' || 'doc' => FileType.custom, _ => FileType.any };
  final ext = switch (kinds) { 'pdf' => ['pdf'], 'doc' => ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt', 'csv'], _ => null };
  if (multiple) {
    final files = await FilePicker.pickFiles(type: type, allowedExtensions: ext);
    return [for (final f in files) (f.name, f.lengthSync() ?? 0)];
  }
  final f = await FilePicker.pickFile(type: type, allowedExtensions: ext);
  return f == null ? const [] : [(f.name, f.lengthSync() ?? 0)];
}

/// Picks a single file and reads its bytes for streamed upload progress tracking.
Future<(String, int, Uint8List?)?> pickSingleUploadFile({required String kinds}) async {
  final type = switch (kinds) { 'image' => FileType.image, 'pdf' || 'doc' => FileType.custom, _ => FileType.any };
  final ext = switch (kinds) { 'pdf' => ['pdf'], 'doc' => ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt', 'csv'], _ => null };
  final f = await FilePicker.pickFile(type: type, allowedExtensions: ext);
  if (f == null) return null;
  Uint8List? data;
  if (f.path != null) {
    try {
      data = await File(f.path!).readAsBytes();
    } catch (_) {}
  }
  return (f.name, f.lengthSync() ?? (data?.length ?? 0), data);
}
