import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'tourism_data.dart';

const _walkBase = 'https://namma-kumari-web-2kf8.onrender.com/walk/index.html';
const _gold = Color(0xFFF5B301);
const _teal = Color(0xFF19C3A6);
const _ink = Color(0xFF0E0B16);

IconData _iconFor(String kind) {
  switch (kind) {
    case 'Beach':
      return Icons.beach_access_rounded;
    case 'Temple':
      return Icons.temple_hindu_rounded;
    case 'Church':
      return Icons.church_rounded;
    case 'Fort':
      return Icons.castle_rounded;
    case 'Waterfall':
      return Icons.water_rounded;
    case 'Dam':
      return Icons.waves_rounded;
    case 'Museum':
      return Icons.museum_rounded;
    case 'Hill':
      return Icons.terrain_rounded;
    case 'Nature':
      return Icons.park_rounded;
    case 'Viewpoint':
      return Icons.wb_sunny_rounded;
    case 'Heritage':
      return Icons.account_balance_rounded;
    default:
      return Icons.place_rounded;
  }
}

Future<void> _open(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

class TourismScreen extends StatefulWidget {
  const TourismScreen({super.key});
  @override
  State<TourismScreen> createState() => _TourismScreenState();
}

class _TourismScreenState extends State<TourismScreen> {
  String _tab = 'popular';

  @override
  Widget build(BuildContext context) {
    final list = tourSpots
        .where((s) => _tab == 'all' || s.type == _tab)
        .toList();
    return Scaffold(
      backgroundColor: const Color(0xFFF6F4FA),
      appBar: AppBar(title: const Text('Tourism')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_ink, Color(0xFF2B1B4D)]),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Explore Kanyakumari district',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.4)),
              const SizedBox(height: 6),
              Text(
                  '${tourSpots.where((s) => !s.hidden).length} popular spots and ${tourSpots.where((s) => s.hidden).length} hidden gems. Tap Walk there to drop into the 3D city at that place and earn XP.',
                  style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.35)),
            ]),
          ),
          const SizedBox(height: 14),
          Row(children: [
            _tabChip('popular', '⭐ Popular'),
            const SizedBox(width: 8),
            _tabChip('hidden', '💎 Hidden'),
            const SizedBox(width: 8),
            _tabChip('all', 'All'),
          ]),
          const SizedBox(height: 12),
          for (final s in list) _SpotCard(s),
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
                'Locations come from OpenStreetMap and may be a little off. Popular and hidden is our own pick.',
                style: TextStyle(fontSize: 11.5, color: Colors.black54)),
          ),
        ],
      ),
    );
  }

  Widget _tabChip(String id, String label) {
    final on = _tab == id;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = id),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? _ink : Colors.white,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: on ? _ink : Colors.black12),
          ),
          child: Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: on ? Colors.white : _ink)),
        ),
      ),
    );
  }
}

class _SpotCard extends StatelessWidget {
  final TourSpot s;
  const _SpotCard(this.s);

  @override
  Widget build(BuildContext context) {
    final col = s.hidden ? _teal : _gold;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(.06)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                color: col.withOpacity(.18),
                borderRadius: BorderRadius.circular(14)),
            child: Icon(_iconFor(s.kind), color: s.hidden ? const Color(0xFF0D9488) : const Color(0xFFB07600)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.name,
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              Text('${s.hidden ? "💎 Hidden" : "⭐ Popular"} · ${s.kind} · ${s.area}',
                  style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ]),
          ),
        ]),
        const SizedBox(height: 8),
        Text(s.blurb, style: const TextStyle(fontSize: 13, height: 1.4)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(
            onPressed: () =>
                _open('$_walkBase?lat=${s.lat}&lng=${s.lng}&spot=${s.id}'),
            icon: const Icon(Icons.directions_walk_rounded, size: 18),
            label: const Text('Walk there'),
          ),
          OutlinedButton.icon(
            onPressed: () => _open(
                'https://www.google.com/maps/dir/?api=1&destination=${s.lat},${s.lng}'),
            icon: const Icon(Icons.directions_rounded, size: 18),
            label: const Text('Directions'),
          ),
        ]),
      ]),
    );
  }
}
