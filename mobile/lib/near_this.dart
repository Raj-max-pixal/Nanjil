// What is close to a tourist spot, measured in a straight line.
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import 'city_prefs.dart';
import 'listings_data.dart';
import 'spot_detail_screen.dart';
import 'theme.dart';
import 'tourism_data.dart';

double _km(TourSpot a, double lat, double lng) => const Distance().as(LengthUnit.Meter, LatLng(a.lat, a.lng), LatLng(lat, lng)) / 1000;

String _away(double km) => km < 1 ? '${(km * 1000).round()} m' : '${km.toStringAsFixed(1)} km';

/// Up to [count] of [all] within [within] km, nearest first.
List<(T, double)> nearest<T>(Iterable<T> all, double Function(T) km, {required double within, int count = 5}) {
  final rows = [
    for (final x in all)
      if (km(x) <= within) (x, km(x))
  ]..sort((a, b) => a.$2.compareTo(b.$2));
  return rows.take(count).toList();
}

class NearThisSpot extends StatelessWidget {
  final TourSpot spot;
  const NearThisSpot(this.spot, {super.key});

  static const _kinds = {
    'food': ('Food', 'உணவு', Icons.restaurant_rounded),
    'hotel': ('Stay', 'தங்குமிடம்', Icons.hotel_rounded),
    'bus': ('Bus stand', 'பேருந்து நிலையம்', Icons.directions_bus_rounded),
    'train': ('Railway station', 'ரயில் நிலையம்', Icons.train_rounded),
    'hospital': ('Hospital', 'மருத்துவமனை', Icons.local_hospital_rounded),
    'police': ('Police', 'காவல்', Icons.local_police_rounded),
  };

  @override
  Widget build(BuildContext context) {
    final sights = nearest<TourSpot>(tourSpots.where((s) => s.id != spot.id), (s) => _km(spot, s.lat, s.lng), within: 10);
    final places = [
      for (final kind in _kinds.keys)
        ...nearest<Listing>(listings.where((l) => l.cat == kind), (l) => _km(spot, l.lat, l.lng), within: 5, count: 1)
    ];
    if (sights.isEmpty && places.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 16),
      Text(tr('Close to this place', 'அருகில் உள்ளவை'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
      Text(tr('Straight-line distance', 'நேர்கோட்டுத் தூரம்'), style: TextStyle(fontSize: 12, color: fore(const Color(0xFF5B5468)))),
      for (final (s, km) in sights)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.photo_camera_rounded),
          title: Text(tr(s.name, spotInfo[s.id]?.ta ?? '')),
          subtitle: Text(_away(km)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SpotDetailScreen(s))),
        ),
      for (final (l, km) in places)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(_kinds[l.cat]!.$3),
          title: Text(l.name),
          subtitle: Text('${tr(_kinds[l.cat]!.$1, _kinds[l.cat]!.$2)} · ${_away(km)}'),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            if (l.phone.isNotEmpty) IconButton(tooltip: tr('Call', 'அழை'), icon: const Icon(Icons.call_rounded), onPressed: () => openLink('tel:${l.phone}')),
            IconButton(tooltip: tr('Directions', 'வழி'), icon: const Icon(Icons.directions_rounded), onPressed: () => openLink('https://www.google.com/maps/dir/?api=1&destination=${l.lat},${l.lng}')),
          ]),
        ),
    ]);
  }
}
