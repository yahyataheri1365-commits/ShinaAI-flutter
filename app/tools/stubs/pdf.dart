// Stub used when the app has no PDF viewer. Real code: lib/features/pdf.dart.
import 'package:flutter/material.dart';

const bool pdfAvailable = false;

class AppPdf extends StatelessWidget {
  const AppPdf({super.key, required this.url});
  final String url;
  @override
  Widget build(BuildContext context) => const ColoredBox(color: Color(0xFFF1F5F9));
}
