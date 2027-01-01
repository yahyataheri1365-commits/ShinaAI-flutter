// Map (feature: map), OpenStreetMap tiles: no API key needed. Stub: template/stubs/map.dart.
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

const bool mapAvailable = true;

class AppMap extends StatelessWidget {
  const AppMap({super.key, required this.lat, required this.lng, required this.zoom, this.marker = true, this.label = '', required this.color, this.packageName = 'com.example.app'});
  final double lat, lng, zoom;
  final bool marker;
  final String label;
  final Color color;
  final String packageName;

  @override
  Widget build(BuildContext context) {
    final point = LatLng(lat, lng);
    return FlutterMap(
      key: ValueKey('$lat,$lng,$zoom'),
      options: MapOptions(initialCenter: point, initialZoom: zoom, interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate)),
      children: [
        TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: packageName),
        if (marker)
          MarkerLayer(markers: [
            Marker(
              point: point,
              width: 180,
              height: 74,
              alignment: Alignment.topCenter,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (label.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)]),
                    child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                Icon(Icons.location_on, color: color, size: 40),
              ]),
            ),
          ]),
        const Align(
          alignment: Alignment.bottomRight,
          child: Padding(padding: EdgeInsets.all(4), child: Text('© OpenStreetMap', style: TextStyle(fontSize: 10, color: Colors.black54, backgroundColor: Colors.white70))),
        ),
      ],
    );
  }
}
