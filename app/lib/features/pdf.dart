// PDF viewer (feature: pdf). Stub: template/stubs/pdf.dart.
// Downloads the file once, then shows its pages (pinch to zoom, scroll to turn pages).
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

const bool pdfAvailable = true;

Future<Uint8List> _download(String url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final req = await client.getUrl(Uri.parse(url));
    final res = await req.close();
    if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
    final bytes = await consolidateHttpClientResponseBytes(res);
    if (bytes.length < 5 || String.fromCharCodes(bytes.sublist(0, 5)) != '%PDF-') throw const FormatException('Not a PDF');
    return bytes;
  } finally {
    client.close();
  }
}

class AppPdf extends StatefulWidget {
  const AppPdf({super.key, required this.url});
  final String url;
  @override
  State<AppPdf> createState() => _AppPdfState();
}

class _AppPdfState extends State<AppPdf> {
  PdfControllerPinch? ctrl;
  bool failed = false;
  int page = 1, pages = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    ctrl?.dispose();
    ctrl = null;
    failed = false;
    final uri = Uri.tryParse(widget.url);
    if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http')) { failed = true; return; }
    // A failed download or a broken file ends in onDocumentError below.
    ctrl = PdfControllerPinch(document: _download(widget.url).then(PdfDocument.openData));
  }

  @override
  void didUpdateWidget(AppPdf old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) setState(_load);
  }

  @override
  void dispose() {
    ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (failed || ctrl == null) {
      return Container(
        color: const Color(0xFFF1F5F9),
        alignment: Alignment.center,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.picture_as_pdf_outlined, color: Colors.black38, size: 36),
          const SizedBox(height: 8),
          const Text("Couldn't open the PDF."),
          TextButton(onPressed: () => setState(_load), child: const Text('Try again')),
        ]),
      );
    }
    return Stack(children: [
      Positioned.fill(
        child: ColoredBox(
          color: const Color(0xFFE2E8F0),
          // The pages scroll and zoom themselves instead of the screen around them.
          child: RawGestureDetector(
            gestures: {
              EagerGestureRecognizer: GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(EagerGestureRecognizer.new, (_) {}),
            },
            child: PdfViewPinch(
              controller: ctrl!,
              onDocumentLoaded: (d) => setState(() => pages = d.pagesCount),
              onPageChanged: (p) => setState(() => page = p),
              onDocumentError: (_) => setState(() => failed = true),
            ),
          ),
        ),
      ),
      if (pages > 0)
        Positioned(
          right: 10, bottom: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: const Color(0xCC0F172A), borderRadius: BorderRadius.circular(999)),
            child: Text('$page / $pages', style: const TextStyle(color: Colors.white, fontSize: 12)),
          ),
        ),
    ]);
  }
}
