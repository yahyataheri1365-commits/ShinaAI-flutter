// Website view (feature: webview). Stub: template/stubs/webview.dart.
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

const bool webviewAvailable = true;

class AppWebView extends StatefulWidget {
  const AppWebView({super.key, required this.url});
  final String url;
  @override
  State<AppWebView> createState() => _AppWebViewState();
}

class _AppWebViewState extends State<AppWebView> {
  late final WebViewController c;
  int progress = 0;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) { if (mounted) setState(() => progress = p); },
        onWebResourceError: (e) { if (e.isForMainFrame == true && mounted) setState(() => failed = true); },
      ));
    _load();
  }

  void _load() {
    final uri = Uri.tryParse(widget.url);
    if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http')) { failed = true; return; }
    failed = false;
    c.loadRequest(uri);
  }

  @override
  void didUpdateWidget(AppWebView old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) setState(_load);
  }

  @override
  Widget build(BuildContext context) {
    if (failed) {
      return Container(
        color: const Color(0xFFF1F5F9),
        alignment: Alignment.center,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.wifi_off_rounded, color: Colors.black38),
          const SizedBox(height: 8),
          const Text("Couldn't open the page. Check the internet connection."),
          TextButton(onPressed: () => setState(_load), child: const Text('Try again')),
        ]),
      );
    }
    return Stack(children: [
      // The page scrolls itself instead of the screen around it.
      WebViewWidget(controller: c, gestureRecognizers: {Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer())}),
      if (progress < 100) LinearProgressIndicator(value: progress / 100, minHeight: 2),
    ]);
  }
}
