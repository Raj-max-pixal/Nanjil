import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'city_prefs.dart';
import 'listings_data.dart';
import 'near_me.dart';
import 'spot_detail_screen.dart';
import 'tourism_data.dart';
import 'transit_matrix.dart';
import 'theme.dart';

const _bg = Color(0xFFF6F4FA);
const _muted = Color(0xFF5B5468);

Widget _page(BuildContext context, String en, String ta,
        List<Widget> Function(BuildContext) body) =>
    ValueListenableBuilder<bool>(
      valueListenable: tamilOn,
      builder: (context, _, __) => Scaffold(
        backgroundColor: paint(_bg),
        appBar: AppBar(title: Text(tr(en, ta)), actions: const [
          Padding(
              padding: EdgeInsets.only(right: 12),
              child: Center(child: LangToggle()))
        ]),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
                children: body(context)),
          ),
        ),
      ),
    );

Widget _tile({
  required IconData icon,
  required String title,
  String sub = '',
  Color color = const Color(0xFF7C3AED),
  VoidCallback? onTap,
  List<Widget> actions = const [],
}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: paint(Colors.white),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Icon(icon, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 14.5, fontWeight: FontWeight.w800)),
                      if (sub.isNotEmpty)
                        Text(sub,
                            style: TextStyle(
                                fontSize: 12.5, height: 1.45, color: fore(_muted))),
                    ]),
              ),
              ...actions,
            ]),
          ),
        ),
      ),
    );

Widget _heading(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(2, 12, 2, 8),
      child: Text(t,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
    );

// ---------------------------------------------------------------- live card

/// Weather and the countdown to the next sunrise or sunset at the cape.
class LiveKumariCard extends StatefulWidget {
  const LiveKumariCard({super.key});
  @override
  State<LiveKumariCard> createState() => _LiveKumariCardState();
}

class _LiveKumariCardState extends State<LiveKumariCard> {
  Timer? _tick;
  Map<String, dynamic>? _data;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await http
          .get(Uri.https('api.open-meteo.com', '/v1/forecast', {
            'latitude': '8.08',
            'longitude': '77.55',
            'current':
                'temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code',
            'daily': 'sunrise,sunset',
            'timezone': 'Asia/Kolkata',
            'forecast_days': '3',
          }))
          .timeout(const Duration(seconds: 12));
      if (r.statusCode != 200) throw Exception('weather ${r.statusCode}');
      final d = jsonDecode(r.body) as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          _data = d;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  (String, String) _sky(int c) {
    if (c == 0) return ('Clear sky', 'தெளிவான வானம்');
    if (c <= 3) return ('Partly cloudy', 'மேகமூட்டம்');
    if (c <= 48) return ('Mist', 'மூடுபனி');
    if (c <= 67) return ('Rain', 'மழை');
    if (c <= 82) return ('Showers', 'மழைத் தூறல்');
    return ('Thunderstorm', 'இடியுடன் மழை');
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final d = _data;
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                  colors: [Color(0xFF17121F), Color(0xFF43206B), Color(0xFFB4532A)]),
            ),
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: Colors.white),
              child: d == null
                  ? Row(children: [
                      Expanded(
                          child: Text(_failed
                              ? tr('Live weather did not load.',
                                  'வானிலை திறக்கவில்லை.')
                              : tr('Loading live weather…',
                                  'வானிலை ஏற்றப்படுகிறது…'))),
                      if (_failed)
                        TextButton(
                            onPressed: _load,
                            style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFFC8FF4D)),
                            child: Text(tr('Try again', 'மீண்டும் முயல்க'))),
                    ])
                  : _body(d),
            ),
          );
        },
      );

  Widget _body(Map<String, dynamic> d) {
    final cur = d['current'] as Map<String, dynamic>;
    final daily = d['daily'] as Map<String, dynamic>;
    final now = DateTime.now().toUtc();
    final events = <(bool, DateTime, String)>[
      for (final s in daily['sunrise'] as List)
        (true, DateTime.parse('$s:00+05:30'), '$s'.split('T').last),
      for (final s in daily['sunset'] as List)
        (false, DateTime.parse('$s:00+05:30'), '$s'.split('T').last),
    ]
      ..removeWhere((e) => !e.$2.isAfter(now))
      ..sort((a, b) => a.$2.compareTo(b.$2));
    final next = events.isEmpty ? null : events.first;
    final left = next?.$2.difference(now);
    final sky = _sky((cur['weather_code'] as num).toInt());
    return Wrap(
      spacing: 28,
      runSpacing: 14,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Kanyakumari now', 'கன்னியாகுமரியில் இப்போது'),
              style: const TextStyle(fontSize: 12.5, color: Colors.white70)),
          Text('${(cur['temperature_2m'] as num).round()}°C  ${tr(sky.$1, sky.$2)}',
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
          Text(
              tr('Wind ${(cur['wind_speed_10m'] as num).round()} km/h, humidity ${cur['relative_humidity_2m']}%',
                  'காற்று ${(cur['wind_speed_10m'] as num).round()} கி.மீ/மணி, ஈரப்பதம் ${cur['relative_humidity_2m']}%'),
              style: const TextStyle(fontSize: 12.5, color: Colors.white70)),
        ]),
        if (next != null && left != null)
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
                next.$1
                    ? tr('Next sunrise at ${next.$3}', 'அடுத்த சூரிய உதயம் ${next.$3}')
                    : tr('Next sunset at ${next.$3}', 'அடுத்த சூரிய அஸ்தமனம் ${next.$3}'),
                style: const TextStyle(fontSize: 12.5, color: Colors.white70)),
            Text(
                tr('in ${left.inHours} h ${left.inMinutes % 60} min',
                    'இன்னும் ${left.inHours} மணி ${left.inMinutes % 60} நிமிடம்'),
                style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFC8FF4D))),
            Text(tr('Weather by Open-Meteo', 'வானிலை: Open-Meteo'),
                style: const TextStyle(fontSize: 11, color: Colors.white70)),
          ]),
      ],
    );
  }
}

// ---------------------------------------------------------------- directory

const _towns = [
  ('Nagercoil', 'நாகர்கோவில்', 8.1833, 77.4310),
  ('Kanyakumari', 'கன்னியாகுமரி', 8.0830, 77.5490),
  ('Thuckalay', 'தக்கலை', 8.2429, 77.3185),
  ('Marthandam', 'மார்த்தாண்டம்', 8.3050, 77.2220),
  ('Colachel', 'குளச்சல்', 8.1785, 77.2550),
];

const _cats = {
  'hotel': ('Hotels and stay', 'விடுதிகள்', Icons.hotel_rounded),
  'hospital': ('Hospitals', 'மருத்துவமனைகள்', Icons.local_hospital_rounded),
  'food': ('Restaurants', 'உணவகங்கள்', Icons.restaurant_rounded),
  'police': ('Police', 'காவல் நிலையங்கள்', Icons.local_police_rounded),
  'bus': ('Bus stands', 'பேருந்து நிலையங்கள்', Icons.directions_bus_rounded),
  'train': ('Railway stations', 'ரயில் நிலையங்கள்', Icons.train_rounded),
};

double _km(double a, double b, double c, double d) {
  final y = (a - c) * 111.32;
  final x = (b - d) * 111.32 * math.cos(a * math.pi / 180);
  return math.sqrt(x * x + y * y);
}

void _call(String n) => launchUrl(Uri(scheme: 'tel', path: n));

Widget _listing(Listing l, {String sub = ''}) => _tile(
      icon: _cats[l.cat]!.$3,
      title: l.name,
      sub: sub,
      actions: [
        if (l.phone.isNotEmpty)
          IconButton(
              tooltip: tr('Call', 'அழை'),
              onPressed: () => _call(l.phone),
              icon: Icon(Icons.call_rounded, color: fore(Color(0xFF15803D)))),
        IconButton(
            tooltip: tr('Directions', 'வழி'),
            onPressed: () => openLink(
                'https://www.google.com/maps/dir/?api=1&destination=${l.lat},${l.lng}'),
            icon: Icon(Icons.directions_rounded, color: fore(Color(0xFF2563EB)))),
      ],
    );

class DirectoryScreen extends StatefulWidget {
  final String cat;
  const DirectoryScreen(this.cat, {super.key});
  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  late String _cat = widget.cat;
  int _town = 0;
  LatLng? _here;
  String _q = '';

  @override
  Widget build(BuildContext context) =>
      _page(context, 'Kumari directory', 'குமரி வழிகாட்டி', (context) {
        final t = _towns[_town];
        final rows = [
          for (final l in listings)
            if (l.cat == _cat && l.name.toLowerCase().contains(_q.toLowerCase()))
              (l, _km(l.lat, l.lng, _here?.latitude ?? t.$3, _here?.longitude ?? t.$4))
        ]..sort((a, b) => a.$2.compareTo(b.$2));
        return [
          Wrap(spacing: 7, runSpacing: 7, children: [
            for (final c in _cats.entries)
              ChoiceChip(
                label: Text(tr(c.value.$1, c.value.$2)),
                selected: _cat == c.key,
                labelStyle: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                    color: _cat == c.key
                        ? const Color(0xFFC8FF4D)
                        : fore(Color(0xFF4B4458))),
                onSelected: (_) => setState(() => _cat = c.key),
              ),
          ]),
          const SizedBox(height: 10),
          TextField(
            onChanged: (v) => setState(() => _q = v.trim()),
            decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: tr('Search by name', 'பெயரால் தேடுக')),
          ),
          const SizedBox(height: 10),
          Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
            Text(tr('Nearest to', 'அருகில்'),
                style: const TextStyle(fontWeight: FontWeight.w800)),
            DropdownButton<int>(
              value: _town,
              onChanged: (v) => setState(() {
                _town = v ?? 0;
                _here = null;
              }),
              items: [
                for (var i = 0; i < _towns.length; i++)
                  DropdownMenuItem(
                      value: i, child: Text(tr(_towns[i].$1, _towns[i].$2))),
              ],
            ),
            NearMeChip(
                here: _here, onChanged: (v) => setState(() => _here = v)),
          ]),
          const SizedBox(height: 8),
          if (_cat == 'hospital' || _cat == 'police')
            _tile(
                icon: Icons.sos_rounded,
                color: const Color(0xFFDC2626),
                title: tr('Emergency: call 112', 'அவசரம்: 112 அழைக்கவும்'),
                sub: tr('Ambulance 108, police 100',
                    'ஆம்புலன்ஸ் 108, காவல் 100'),
                onTap: () => _call('112')),
          if (rows.isEmpty)
            Text(tr('Nothing matches that name.', 'எதுவும் கிடைக்கவில்லை.')),
          for (final r in rows)
            _listing(r.$1,
                sub: _here != null
                    ? tr('${r.$2.toStringAsFixed(1)} km from you',
                        'உங்களிடமிருந்து ${r.$2.toStringAsFixed(1)} கி.மீ')
                    : tr('${r.$2.toStringAsFixed(1)} km from ${t.$1}',
                    '${t.$2}: ${r.$2.toStringAsFixed(1)} கி.மீ')),
          const SizedBox(height: 6),
          Text(
              tr('Listings © OpenStreetMap contributors. This is not a full list, and distances are straight-line. Call before you travel.',
                  'தகவல் © OpenStreetMap பங்களிப்பாளர்கள். இது முழுப் பட்டியல் அல்ல; தூரம் நேர்கோட்டில். செல்லும் முன் அழைத்து உறுதி செய்யவும்.'),
              style: TextStyle(fontSize: 11.5, color: fore(_muted))),
        ];
      });
}

// ---------------------------------------------------------------- transit

class TransitScreen extends StatelessWidget {
  const TransitScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      _page(context, 'Getting around', 'போக்குவரத்து', (context) => [
            _tile(
                icon: Icons.grid_on_rounded,
                title: tr('Transit matrix', 'போக்குவரத்து அட்டவணை'),
                sub: tr('Distance, time and bus numbers between towns and spots',
                    'ஊர்களுக்கிடையே தூரம், நேரம், பேருந்து எண்கள்'),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const TransitMatrixScreen()))),
            _heading(tr('Book and check live', 'முன்பதிவு மற்றும் நேரலை')),
            _tile(
                icon: Icons.train_rounded,
                title: tr('Live train running status', 'ரயில் நேரலை நிலை'),
                sub: tr('Official Indian Railways enquiry site',
                    'இந்திய ரயில்வே அதிகாரப்பூர்வ தளம்'),
                onTap: () => openLink('https://enquiry.indianrail.gov.in/mntes/')),
            _tile(
                icon: Icons.confirmation_number_outlined,
                title: tr('Book train tickets', 'ரயில் டிக்கெட்'),
                sub: 'IRCTC',
                onTap: () => openLink('https://www.irctc.co.in/')),
            _tile(
                icon: Icons.directions_bus_rounded,
                title: tr('Book government buses', 'அரசுப் பேருந்து முன்பதிவு'),
                sub: 'TNSTC / SETC',
                onTap: () => openLink('https://www.tnstc.in/')),
            _tile(
                icon: Icons.directions_boat_rounded,
                title: tr('Vivekananda Rock ferry tickets',
                    'விவேகானந்தர் பாறை படகு டிக்கெட்'),
                sub: tr('Poompuhar Shipping Corporation, official site',
                    'பூம்புகார் கப்பல் போக்குவரத்துக் கழகம்'),
                onTap: () => openLink(ferryUrl)),
            _heading(tr('Bus numbers to tourist spots',
                'சுற்றுலா இடங்களுக்கான பேருந்து எண்கள்')),
            for (final s in tourSpots)
              if ((spotInfo[s.id]?.bus ?? '').isNotEmpty)
                _tile(
                    icon: Icons.signpost_rounded,
                    title: tr(s.name, spotInfo[s.id]!.ta),
                    sub: spotInfo[s.id]!.bus,
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => SpotDetailScreen(s)))),
            Text(
                tr('Route numbers come from the district website and can change. There is no live bus tracking.',
                    'எண்கள் மாவட்ட இணையதளத்தில் இருந்து; மாறக்கூடும். நேரலை கண்காணிப்பு இல்லை.'),
                style: TextStyle(fontSize: 12, color: fore(_muted))),
            _heading(tr('Bus stands', 'பேருந்து நிலையங்கள்')),
            for (final l in listings)
              if (l.cat == 'bus') _listing(l),
            _heading(tr('Railway stations', 'ரயில் நிலையங்கள்')),
            for (final l in listings)
              if (l.cat == 'train') _listing(l),
          ]);
}

// ---------------------------------------------------------------- festivals

// (English, Tamil, place, months it usually falls in, month text)
const _festivals = [
  ('Pongal', 'பொங்கல்', 'Whole district', [1], 'January'),
  ('Thai Amavasai', 'தை அமாவாசை', 'Kanyakumari', [1, 2], 'January to February'),
  ('Masi festival', 'மாசித் திருவிழா', 'Suchindram', [2, 3], 'February to March'),
  ('Mandaikadu Kodai, 10 days', 'மண்டைக்காடு கொடை விழா', 'Mandaikadu', [2, 3], 'February to March'),
  ('Chithirai festival', 'சித்திரைத் திருவிழா', 'Suchindram', [4, 5], 'April to May'),
  ('Kumari Thiruvizha', 'குமரித் திருவிழா', 'Kanyakumari', [5], 'May'),
  ('Vaikasi Visakam, 10 days', 'வைகாசி விசாகம்', 'Kanyakumari', [5, 6], 'May to June'),
  ('Aadi Amavasai', 'ஆடி அமாவாசை', 'Kanyakumari', [7, 8], 'July to August'),
  ('Avani festival', 'ஆவணித் திருவிழா', 'Suchindram', [8, 9], 'August to September'),
  ('Navaratri, 10 days', 'நவராத்திரி', 'Kanyakumari', [9, 10], 'September to October'),
  ('Thirukarthigai', 'திருக்கார்த்திகை', 'Kanyakumari', [11, 12], 'November to December'),
  ('Margazhi festival', 'மார்கழித் திருவிழா', 'Suchindram', [12, 1], 'December to January'),
];

class FestivalsScreen extends StatelessWidget {
  const FestivalsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      _page(context, 'Festivals', 'திருவிழாக்கள்', (context) {
        final m = DateTime.now().month;
        return [
          for (final f in _festivals)
            _tile(
                icon: Icons.celebration_rounded,
                color: f.$4.contains(m)
                    ? const Color(0xFFDB2777)
                    : const Color(0xFF9333EA),
                title: tr(f.$1, f.$2),
                sub: '${f.$3} · ${f.$5}'
                    '${f.$4.contains(m) ? tr('\nUsually around this time', '\nபொதுவாக இந்தக் காலத்தில்') : ''}'),
          Text(
              tr('Dates follow the Tamil calendar and move every year. Confirm with the temple. Festival list: kanniyakumari.nic.in.',
                  'தேதிகள் தமிழ் நாட்காட்டியைப் பொறுத்து ஆண்டுதோறும் மாறும். கோயிலில் உறுதி செய்யவும். பட்டியல்: kanniyakumari.nic.in.'),
              style: TextStyle(fontSize: 12, color: fore(_muted))),
        ];
      });
}

// ---------------------------------------------------------------- taste

class TasteScreen extends StatelessWidget {
  const TasteScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      _page(context, 'Taste of Kumari', 'குமரியின் சுவை', (context) => [
            _tile(
                icon: Icons.eco_rounded,
                color: const Color(0xFFB45309),
                title: tr('Kanyakumari Matti banana (GI tagged)',
                    'கன்னியாகுமரி மட்டி வாழைப்பழம் (புவிசார் குறியீடு)'),
                sub: tr('Small, sweet and fragrant. Grown around Agastheeswaram, Thovalai and Thiruvattar.',
                    'சிறிய, இனிப்பான, மணமுள்ள பழம். அகஸ்தீஸ்வரம், தோவாளை, திருவட்டார் பகுதிகளில் விளைகிறது.')),
            _tile(
                icon: Icons.park_rounded,
                color: const Color(0xFF15803D),
                title: tr('Eathamozhi tall coconut (GI tagged)',
                    'ஈத்தாமொழி நெட்டைத் தேங்காய் (புவிசார் குறியீடு)'),
                sub: tr('A tall local coconut variety known for its large nuts.',
                    'பெரிய காய்களுக்குப் பெயர்பெற்ற உள்ளூர் நெட்டை ரகம்.')),
            _tile(
                icon: Icons.spa_rounded,
                color: fore(const Color(0xFF7C2D12)),
                title: tr('Kanyakumari clove (GI tagged)',
                    'கன்னியாகுமரி கிராம்பு (புவிசார் குறியீடு)'),
                sub: tr('Grown in the district\'s hills and prized for its strong aroma.',
                    'மலைப்பகுதிகளில் விளையும், மணம் மிகுந்த கிராம்பு.')),
            _tile(
                icon: Icons.cookie_rounded,
                color: const Color(0xFFCA8A04),
                title: tr('Nagercoil nendran chips', 'நாகர்கோவில் நேந்திரம் சிப்ஸ்'),
                sub: tr('Thin nendran banana slices fried in coconut oil.',
                    'தேங்காய் எண்ணெயில் பொரித்த நேந்திரம் வாழைக்காய் வறுவல்.')),
            _heading(tr('Where to eat', 'எங்கே சாப்பிடலாம்')),
            _tile(
                icon: Icons.restaurant_rounded,
                title: tr('See restaurants', 'உணவகங்களைக் காண்க'),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const DirectoryScreen('food')))),
          ]);
}
