// Stub used when the app has no Website view. Real code: lib/features/webview.dart.
import 'package:flutter/material.dart';

const bool webviewAvailable = false;

class AppWebView extends StatelessWidget {
  const AppWebView({super.key, required this.url});
  final String url;
  @override
  Widget build(BuildContext context) => const ColoredBox(color: Color(0xFFF1F5F9));
}
