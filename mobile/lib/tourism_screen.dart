import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'city_prefs.dart';
import 'dams.dart';
import 'spot_detail_screen.dart';
import 'photo_data.dart';
import 'tourism_data.dart';
import 'ui/photo_ui.dart';
import 'tour_mode.dart';
import 'theme.dart';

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
      backgroundColor: paint(Color(0xFFF6F4FA)),
      appBar: AppBar(title: Text(tr('Tourism', 'சுற்றுலா')), actions: [
        IconButton(
            tooltip: tr('Tour mode', 'சுற்றுலா முறை'),
            icon: const Icon(Icons.explore_rounded),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TourModeScreen()))),
        const Padding(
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
              Text(tr('Explore Kanyakumari district', 'கன்னியாகுமரி மாவட்டத்தைச் சுற்றிப் பாருங்கள்'),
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
            _tabChip('popular', 'Popular'),
            const SizedBox(width: 8),
            _tabChip('hidden', 'Hidden'),
            const SizedBox(width: 8),
            _tabChip('all', 'All'),
          ]),
          const SizedBox(height: 12),
          // ignore: prefer_const_constructors
          for (final s in list) _SpotCard(s, key: ValueKey('${s.id}${tamilOn.value}')),
          Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
                tr('Locations come from OpenStreetMap and may be a little off. Popular and hidden is our own pick.', 'இடங்கள் OpenStreetMap-இல் இருந்து வருகின்றன; சற்று விலகி இருக்கலாம். பிரபலம், மறைந்தவை என்பது எங்கள் தேர்வு.'),
                style: TextStyle(fontSize: 11.5, color: fore(Colors.black54))),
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
            color: on ? _ink : paint(Colors.white),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: on ? _ink : Colors.black12),
          ),
          child: Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: on ? Colors.white : fore(_ink))),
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
        color: paint(Colors.white),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(.06)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (spotPhotos[s.id] != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GestureDetector(
              onTap: () => openSpot(context, s),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                    height: 200,
                    width: double.infinity,
                    child: PhotoFill(spotPhotos[s.id]!.first, size: 1280)),
              ),
            ),
          ),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                color: col.withOpacity(.18),
                borderRadius: BorderRadius.circular(14)),
            child: Icon(_iconFor(s.kind), color: s.hidden ? fore(Color(0xFF0D9488)) : fore(Color(0xFFB07600))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(spotName(s),
                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              Text('${s.hidden ? "Hidden" : "Popular"} · ${s.kind} · ${s.area}',
                  style: TextStyle(fontSize: 12, color: fore(Colors.black54))),
            ]),
          ),
        ]),
        const SizedBox(height: 8),
        Text(tr(s.blurb, spotInfo[s.id]?.blurbTa ?? ''),
            style: const TextStyle(fontSize: 13, height: 1.4)),
        if (spotInfo[s.id] != null) ...[
          const SizedBox(height: 6),
          Text('${tr(spotInfo[s.id]!.hours, spotInfo[s.id]!.hoursTa)}',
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
          if (s.kind == 'Dam')
            OutlinedButton.icon(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const DamsScreen())),
              icon: const Icon(Icons.water_rounded, size: 18),
              label: Text(tr('Dam levels', 'அணை நீர்மட்டம்')),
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
  'Transit matrix': 'தூர அட்டவணை',
  'Emergency': 'அவசரம்',
  'Local news': 'செய்திகள்',
  'Business': 'வணிகம்',
  'Dam levels': 'அணை நீர்மட்டம்',
  'Salons': 'சலூன், பார்லர்',
  'Rent a vehicle': 'வாடகை வண்டி',
  'Home food': 'வீட்டுச் சாப்பாடு',
  'Shops': 'கடைகள்',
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
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 9),
              child: Text(title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800)),
            ),
            SizedBox(
              height: 268,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 11),
                itemBuilder: (_, i) => SpotPhotoCard(items[i],
                    onTap: () => openSpot(context, items[i])),
              ),
            ),
          ],
        );
    // Places with photos come first.
    List<TourSpot> pick(bool hidden) => [
          ...tourSpots.where((s) => s.hidden == hidden && spotPhotos[s.id] != null),
          ...tourSpots.where((s) => s.hidden == hidden && spotPhotos[s.id] == null),
        ];

    return NightPanel(
      title: tr('Discover Kumari', 'குமரியைக் காண்போம்'),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        const LangToggle(),
        TextButton(
            onPressed: all,
            style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFC8FF4D)),
            child: Text(tr('See all →', 'அனைத்தும் →'))),
      ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        row(tr('Popular spots', 'பிரபல இடங்கள்'), pick(false)),
        row(tr('Hidden gems', 'மறைந்த இடங்கள்'), pick(true)),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 9),
          child: Text(tr('Local services', 'உள்ளூர் சேவைகள்'),
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800)),
        ),
        GridView(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 150,
              mainAxisExtent: 84 * scale,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final sv in services)
              Material(
                color: nightCard,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: sv.$4,
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(sv.$2,
                            color: Color.lerp(sv.$3, Colors.white, .45),
                            size: 26),
                        const SizedBox(height: 6),
                        Text(tr(sv.$1, _servicesTa[sv.$1] ?? ''),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700)),
                      ]),
                ),
              ),
          ],
        ),
      ]),
    );
  }
}
