import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'core/api_client.dart';
import 'ui/gen_z.dart';
import 'theme.dart';
import 'city_prefs.dart';

/// A place the planner can route through.
class PlannerStop {
  final String name;
  final String area;
  final String category;
  final double lat;
  final double lng;
  const PlannerStop({
    required this.name,
    required this.area,
    required this.category,
    required this.lat,
    required this.lng,
  });
}

const plannerTowns = <String, (double, double)>{
  'Nagercoil': (8.1833, 77.4119),
  'Kanyakumari': (8.0883, 77.5385),
  'Suchindram': (8.1590, 77.4660),
  'Thuckalay': (8.2500, 77.3000),
  'Marthandam': (8.3050, 77.2230),
  'Colachel': (8.1770, 77.2570),
  'Muttom': (8.1235, 77.3204),
};

class _Slot {
  final String label;
  final IconData icon;
  final List<String> categories;
  const _Slot(this.label, this.icon, this.categories);
}

const _vibes = <String, List<_Slot>>{
  'Culture': [
    _Slot('Morning', Icons.wb_sunny_outlined, ['Places', 'Worship']),
    _Slot('Lunch', Icons.restaurant_outlined, ['Restaurants', 'Hotels']),
    _Slot('Afternoon', Icons.explore_outlined,
        ['Places', 'Worship', 'Markets']),
    _Slot('Evening', Icons.nightlight_outlined,
        ['Places', 'Markets', 'Shops']),
  ],
  'Foodie': [
    _Slot('Breakfast', Icons.free_breakfast_outlined, ['Restaurants']),
    _Slot('Lunch', Icons.restaurant_outlined, ['Restaurants']),
    _Slot('Snack hunt', Icons.storefront_outlined, ['Markets', 'Shops']),
    _Slot('Dinner', Icons.dinner_dining_outlined, ['Restaurants']),
  ],
  'Shopping': [
    _Slot('Morning', Icons.shopping_bag_outlined, ['Markets', 'Shops']),
    _Slot('Lunch', Icons.restaurant_outlined, ['Restaurants']),
    _Slot('Afternoon', Icons.local_mall_outlined, ['Shops', 'Markets']),
    _Slot('Evening', Icons.nightlight_outlined, ['Places', 'Restaurants']),
  ],
};

double plannerDistanceKm(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLon = rad(lon2 - lon1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) *
          math.cos(rad(lat2)) *
          math.pow(math.sin(dLon / 2), 2);
  return 2 * r * math.asin(math.min(1, math.sqrt(a)));
}

class _PlanStep {
  final _Slot slot;
  final PlannerStop? stop;
  final double legKm;
  const _PlanStep(this.slot, this.stop, this.legKm);
}

/// Greedy day plan: for each time slot pick the nearest unused place of a
/// matching category within [maxKm] of the previous stop. Uses only real
/// places from the directory; nothing is invented.
List<_PlanStep> _buildPlan(
  List<PlannerStop> stops,
  (double, double) start,
  String vibe, {
  double maxKm = 45,
}) {
  final used = <PlannerStop>{};
  var lat = start.$1;
  var lng = start.$2;
  final steps = <_PlanStep>[];
  for (final slot in _vibes[vibe]!) {
    PlannerStop? best;
    var bestKm = double.infinity;
    for (final s in stops) {
      if (used.contains(s) || !slot.categories.contains(s.category)) continue;
      final km = plannerDistanceKm(lat, lng, s.lat, s.lng);
      if (km <= maxKm && km < bestKm) {
        best = s;
        bestKm = km;
      }
    }
    if (best == null) {
      steps.add(_PlanStep(slot, null, 0));
    } else {
      used.add(best);
      steps.add(_PlanStep(slot, best, bestKm));
      lat = best.lat;
      lng = best.lng;
    }
  }
  return steps;
}

/// "Plan my day": pick a starting town and a vibe, get a route through
/// real places in the directory.
class DayPlannerScreen extends StatefulWidget {
  /// Used when the server directory is empty or unreachable.
  final List<PlannerStop> fallback;
  const DayPlannerScreen({super.key, required this.fallback});
  @override
  State<DayPlannerScreen> createState() => _DayPlannerScreenState();
}

class _DayPlannerScreenState extends State<DayPlannerScreen> {
  String town = 'Nagercoil';
  String vibe = 'Culture';
  late List<PlannerStop> stops = widget.fallback;
  bool fromServer = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final remote = await ApiClient.instance.getPlaces();
      final mapped = [
        for (final p in remote)
          if (p.latitude != null && p.longitude != null)
            PlannerStop(
                name: p.name,
                area: p.locality,
                category: p.category,
                lat: p.latitude!,
                lng: p.longitude!),
      ];
      if (!mounted || mapped.isEmpty) return;
      setState(() {
        stops = mapped;
        fromServer = true;
      });
    } on ApiException {
      // Keep the bundled places.
    }
  }

  Future<void> _openRoute(List<_PlanStep> steps) async {
    final picked = [for (final s in steps) if (s.stop != null) s.stop!];
    if (picked.isEmpty) return;
    final origin = plannerTowns[town]!;
    String pt(double a, double b) => '$a,$b';
    final dest = picked.last;
    final via = picked.take(picked.length - 1);
    final url = 'https://www.google.com/maps/dir/?api=1'
        '&origin=${pt(origin.$1, origin.$2)}'
        '&destination=${pt(dest.lat, dest.lng)}'
        '${via.isEmpty ? '' : '&waypoints=${via.map((s) => pt(s.lat, s.lng)).join('%7C')}'}'
        '&travelmode=driving';
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final steps = _buildPlan(stops, plannerTowns[town]!, vibe);
    final found = steps.where((s) => s.stop != null).length;
    final totalKm = steps.fold<double>(0, (a, s) => a + s.legKm);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(tr('Plan my day', 'என் நாளைத் திட்டமிடு'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 30),
        children: [
          Text(tr('Start from', 'தொடங்கும் இடம்'),
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 6),
          Wrap(spacing: 7, runSpacing: 4, children: [
            for (final t in plannerTowns.keys)
              ChoiceChip(
                label: Text(t),
                selected: town == t,
                onSelected: (_) => setState(() => town = t),
              ),
          ]),
          const SizedBox(height: 12),
          Text(tr('Your vibe', 'உங்கள் விருப்பம்'),
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 6),
          Wrap(spacing: 7, children: [
            for (final v in _vibes.keys)
              ChoiceChip(
                label: Text(v),
                selected: vibe == v,
                onSelected: (_) => setState(() => vibe = v),
              ),
          ]),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: genZGradient,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                    color: genZPink.withValues(alpha: .3),
                    blurRadius: 22,
                    offset: const Offset(0, 9)),
              ],
            ),
            child: Row(children: [
              const Icon(Icons.route_rounded, color: Colors.white, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                    found == 0
                        ? tr('No matching places near $town yet', '$town அருகில் பொருத்தமான இடங்கள் இன்னும் இல்லை')
                        : '$found stops · about ${totalKm.round()} km of driving',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w800)),
              ),
              if (found > 0)
                FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: paint(Colors.white),
                      foregroundColor: genZViolet),
                  onPressed: () => _openRoute(steps),
                  child: Text(tr('Open in Maps', 'வரைபடத்தில் திற')),
                ),
            ]),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < steps.length; i++)
            Reveal(
              index: i,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Tilt3D(
                  radius: 18,
                  maxTilt: .07,
                  child: Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: paint(Colors.white.withValues(alpha: .88)),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: paint(Color(0xFFEDE7FA))),
                    ),
                    child: Row(children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                            color: genZViolet.withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(14)),
                        child: Icon(steps[i].slot.icon, color: genZViolet),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(steps[i].slot.label.toUpperCase(),
                                  style: const TextStyle(
                                      fontSize: 11.5,
                                      letterSpacing: .8,
                                      fontWeight: FontWeight.w800,
                                      color: genZViolet)),
                              const SizedBox(height: 2),
                              if (steps[i].stop != null) ...[
                                Text(steps[i].stop!.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14)),
                                Text(
                                    '${steps[i].stop!.category} · ${steps[i].stop!.area} · ${steps[i].legKm.toStringAsFixed(1)} km from previous stop',
                                    style: TextStyle(
                                        fontSize: 12, color: fore(Colors.black54))),
                              ] else
                                Text(tr('Nothing nearby in the directory yet', 'அருகில் இன்னும் பட்டியலில் எதுவும் இல்லை'),
                                    style: TextStyle(
                                        fontSize: 12, color: fore(Colors.black54))),
                            ]),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
                '${fromServer ? 'Built from the live district directory' : 'Built from saved places'} (${stops.length} places). Distances are straight-line; check opening hours before you go.',
                style: TextStyle(fontSize: 12, color: fore(Colors.black54))),
          ),
        ],
      ),
    );
  }
}
