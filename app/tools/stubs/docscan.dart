// Stub used when the app has no Document scanner. Real code: lib/features/docscan.dart.
const bool docScanAvailable = false;

Future<(List<String>, String?)> scanDocuments({int pageLimit = 5, String mode = 'full'}) async => (const <String>[], null);
