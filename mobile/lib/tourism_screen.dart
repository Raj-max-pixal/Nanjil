import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'city_prefs.dart';
import 'spot_detail_screen.dart';
import 'tourism_data.dart';

String spotName(TourSpot s) => tr(s.name, spotInfo[s.id]?.ta ?? '');

void openSpot(BuildContext context, TourSpot s) => Navigator.push(
    context, MaterialPageRoute(builder: (_) => SpotDetailScreen(s)));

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
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
      valueListenable: tamilOn, builder: (context, _, __) => _page(context));

  Widget _page(BuildContext context) {
    final list = tourSpots
        .where((s) => _tab == 'all' || s.type == _tab)
        .toList();
    return Scaffold(
      backgroundColor: const Color(0xFFF6F4FA),
      appBar: AppBar(title: Text(tr('Tourism', 'சுற்றுலா')), actions: const [
        Padding(
            padding: EdgeInsets.only(right: 12),
            child: Center(child: LangToggle()))
      ]),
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
          // ignore: prefer_const_constructors
          for (final s in list) _SpotCard(s, key: ValueKey('${s.id}${tamilOn.value}')),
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
  const _SpotCard(this.s, {super.key});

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
              Text(spotName(s),
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              Text('${s.hidden ? "💎 Hidden" : "⭐ Popular"} · ${s.kind} · ${s.area}',
                  style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ]),
          ),
        ]),
        const SizedBox(height: 8),
        Text(tr(s.blurb, spotInfo[s.id]?.blurbTa ?? ''),
            style: const TextStyle(fontSize: 13, height: 1.4)),
        if (spotInfo[s.id] != null) ...[
          const SizedBox(height: 6),
          Text('🕒 ${tr(spotInfo[s.id]!.hours, spotInfo[s.id]!.hoursTa)}',
              style: const TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.4)),
        ],
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(
            onPressed: () => openSpot(context, s),
            icon: const Icon(Icons.info_outline_rounded, size: 18),
            label: Text(tr('More info', 'மேலும்')),
          ),
          OutlinedButton.icon(
            onPressed: () =>
                _open('$_walkBase?lat=${s.lat}&lng=${s.lng}&spot=${s.id}'),
            icon: const Icon(Icons.directions_walk_rounded, size: 18),
            label: Text(tr('Walk there', '3D நடை')),
          ),
          OutlinedButton.icon(
            onPressed: () => _open(
                'https://www.google.com/maps/dir/?api=1&destination=${s.lat},${s.lng}'),
            icon: const Icon(Icons.directions_rounded, size: 18),
            label: Text(tr('Directions', 'வழி')),
          ),
        ]),
      ]),
    );
  }
}

const _servicesTa = {
  'Hotels & stay': 'விடுதிகள்',
  'Hospitals': 'மருத்துவமனை',
  'Transit': 'போக்குவரத்து',
  'Emergency': 'அவசரம்',
  'Local news': 'செய்திகள்',
  'Business': 'வணிகம்',
  'Restaurants': 'உணவகங்கள்',
  'Festivals': 'திருவிழாக்கள்',
  'Taste of Kumari': 'குமரியின் சுவை',
  'Police': 'காவல்',
  'City map': 'வரைபடம்',
  'Text & contrast': 'எழுத்து அளவு',
};

class HomeTourismSection extends StatelessWidget {
  final List<(String, IconData, Color, VoidCallback)> services;
  const HomeTourismSection({super.key, required this.services});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
      valueListenable: tamilOn, builder: (context, _, __) => _section(context));

  Widget _section(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    void all() => Navigator.push(
        context, MaterialPageRoute(builder: (_) => const TourismScreen()));
    Widget row(String title, List<TourSpot> items) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 10, 2, 6),
              child: Text(title,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
            ),
            SizedBox(
              height: 112 * scale,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final s = items[i];
                  final col = s.hidden ? _teal : _gold;
                  return InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => openSpot(context, s),
                    child: Container(
                      width: 150,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [col.withOpacity(.30), Colors.white]),
                        border: Border.all(color: col.withOpacity(.5)),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(_iconFor(s.kind), color: _ink, size: 24),
                            const Spacer(),
                            Text(spotName(s),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 12.5, fontWeight: FontWeight.w900, height: 1.15)),
                            Text(s.area,
                                style: const TextStyle(fontSize: 11, color: Colors.black54)),
                          ]),
                    ),
                  );
                },
              ),
            ),
          ],
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(13, 11, 13, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.black.withOpacity(.06)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text(tr('Discover Kumari', 'குமரியைக் காண்போம்'),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -.5))),
          const LangToggle(),
          TextButton(onPressed: all, child: Text(tr('See all →', 'அனைத்தும் →'))),
        ]),
        row(tr('⭐ Popular spots', '⭐ பிரபல இடங்கள்'), tourSpots.where((s) => !s.hidden).take(10).toList()),
        row(tr('💎 Hidden gems', '💎 மறைந்த இடங்கள்'), tourSpots.where((s) => s.hidden).toList()),
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
          child: Text(tr('Local services', 'உள்ளூர் சேவைகள்'),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
        ),
        GridView(
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 150,
              mainAxisExtent: 84 * scale,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final sv in services)
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: sv.$4,
                child: Container(
                  decoration: BoxDecoration(
                    color: sv.$3.withOpacity(.10),
                    border: Border.all(color: sv.$3.withOpacity(.25)),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(sv.$2, color: sv.$3, size: 26),
                    const SizedBox(height: 6),
                    Text(tr(sv.$1, _servicesTa[sv.$1] ?? ''),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                  ]),
                ),
              ),
          ],
        ),
      ]),
    );
  }
}
