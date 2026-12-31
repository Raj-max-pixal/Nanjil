// The posted problems that have a location, on a map.
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'city_prefs.dart';
import 'problems.dart';

class ProblemsMapScreen extends StatelessWidget {
  final List<Problem> problems;
  const ProblemsMapScreen(this.problems, {super.key});

  @override
  Widget build(BuildContext context) {
    final placed = [
      for (final p in problems)
        if (p.lat != null && p.lng != null) p
    ];
    return Scaffold(
      appBar: AppBar(title: Text(tr('Problems on the map', 'வரைபடத்தில் பிரச்சனைகள்'))),
      body: Column(children: [
        if (placed.length < problems.length)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(tr('${problems.length - placed.length} posts have no location, so they are not on the map.', '${problems.length - placed.length} பதிவுகளுக்கு இருப்பிடம் இல்லை.')),
          ),
        Expanded(
          child: FlutterMap(
            options: MapOptions(initialCenter: placed.isEmpty ? const LatLng(8.1833, 77.4119) : LatLng(placed.first.lat!, placed.first.lng!), initialZoom: 12),
            children: [
              TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'in.nammakumari.app'),
              MarkerLayer(markers: [
                for (final p in placed)
                  Marker(
                    point: LatLng(p.lat!, p.lng!),
                    width: 44,
                    height: 44,
                    child: IconButton(
                      tooltip: p.title,
                      icon: Icon(Icons.location_on_rounded, size: 34, color: p.fixed ? const Color(0xFF15803D) : const Color(0xFFDC2626)),
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProblemScreen(p.id, preview: p))),
                    ),
                  ),
              ]),
              const Align(alignment: Alignment.bottomRight, child: ColoredBox(color: Colors.white70, child: Padding(padding: EdgeInsets.all(3), child: Text('© OpenStreetMap', style: TextStyle(fontSize: 11, color: Colors.black87))))),
            ],
          ),
        ),
      ]),
    );
  }
}
