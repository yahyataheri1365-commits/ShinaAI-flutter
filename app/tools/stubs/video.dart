// Stub used when the app has no Video component (keeps the APK small). Real code: lib/features/video.dart.
import 'package:flutter/material.dart';

const bool videoAvailable = false;

class AppVideo extends StatelessWidget {
  const AppVideo({super.key, required this.url, required this.aspect, this.autoplay = false, this.loop = false, this.muted = false, this.controls = true});
  final String url;
  final double aspect;
  final bool autoplay, loop, muted, controls;
  @override
  Widget build(BuildContext context) => AspectRatio(aspectRatio: aspect, child: const ColoredBox(color: Colors.black));
}
