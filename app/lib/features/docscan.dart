// Document scanner via Google ML Kit (feature: docscan). Stub: template/stubs/docscan.dart.
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';

const bool docScanAvailable = true;

/// Launches native Android ML Kit Document Scanner; returns scanned image paths and optional PDF URI.
Future<(List<String>, String?)> scanDocuments({int pageLimit = 5, String mode = 'full'}) async {
  final scanner = DocumentScanner(
    options: DocumentScannerOptions(
      documentFormats: const {DocumentFormat.pdf},
      mode: mode == 'base' ? ScannerMode.base : ScannerMode.full,
      pageLimit: pageLimit.clamp(1, 20),
      isGalleryImport: true,
    ),
  );
  try {
    final result = await scanner.scanDocument();
    return (result.images ?? const <String>[], result.pdf?.uri);
  } finally {
    await scanner.close();
  }
}
