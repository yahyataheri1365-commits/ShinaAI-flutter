// Stub used when the app has no QR / barcode scanner. Real code: lib/features/scanner.dart.
import 'package:flutter/widgets.dart';

const bool scannerAvailable = false;

Future<String?> scanCode(BuildContext context, {String formatMode = 'all'}) async => null;
