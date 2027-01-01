// QR / barcode scanner (feature: scanner). Stub: template/stubs/scanner.dart.
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

const bool scannerAvailable = true;

/// Opens the camera; returns the scanned text, or null when cancelled.
/// formatMode: all | retail | code128
Future<String?> scanCode(BuildContext context, {String formatMode = 'all'}) => Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => _ScanPage(formatMode: formatMode), fullscreenDialog: true),
    );

class _ScanPage extends StatefulWidget {
  const _ScanPage({this.formatMode = 'all'});
  final String formatMode;
  @override
  State<_ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<_ScanPage> {
  late final MobileScannerController controller = MobileScannerController(formats: switch (widget.formatMode) {
    'retail' => const [BarcodeFormat.ean13, BarcodeFormat.ean8, BarcodeFormat.upcA, BarcodeFormat.upcE],
    'code128' => const [BarcodeFormat.code128, BarcodeFormat.code39, BarcodeFormat.qrCode],
    _ => const [BarcodeFormat.all],
  });
  bool done = false;

  @override
  void dispose() { controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: const Text('Scan a code'),
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          actions: [IconButton(tooltip: 'Torch', icon: const Icon(Icons.flashlight_on_outlined), onPressed: controller.toggleTorch)],
        ),
        body: Stack(children: [
          MobileScanner(
            controller: controller,
            onDetect: (capture) {
              if (done) return;
              for (final b in capture.barcodes) {
                final v = b.rawValue;
                if (v == null || v.isEmpty) continue;
                done = true;
                Navigator.of(context).pop(v);
                return;
              }
            },
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('The camera is not available. Allow camera access in the phone settings.\n(${error.errorCode.name})',
                    textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
              ),
            ),
          ),
          Center(
            child: Container(
              width: 240, height: 240,
              decoration: BoxDecoration(border: Border.all(color: Colors.white, width: 3), borderRadius: BorderRadius.circular(20)),
            ),
          ),
        ]),
      );
}
