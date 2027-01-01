// Stub used when the app has no Map. Real code: lib/features/map.dart.
import 'package:flutter/material.dart';

const bool mapAvailable = false;

class AppMap extends StatelessWidget {
  const AppMap({super.key, required this.lat, required this.lng, required this.zoom, this.marker = true, this.label = '', required this.color, this.packageName = 'com.example.app'});
  final double lat, lng, zoom;
  final bool marker;
  final String label;
  final Color color;
  final String packageName;
  @override
  Widget build(BuildContext context) => const ColoredBox(color: Color(0xFFE2E8F0));
}
