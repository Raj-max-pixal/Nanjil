import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'empty_state.dart';
import 'helplines_screen.dart';
import 'spot_detail_screen.dart';
import 'tourism_data.dart';
import 'tourism_screen.dart';
import 'ui/photo_ui.dart';
import 'theme.dart';

const _ink = Color(0xFF17121F);
const _muted = Color(0xFF5B5468);
const _soft = Color(0xFFC9C4DA);
const _lime = Color(0xFFC8FF4D);
const _water = Color(0xFF3B9CF0);
const _reportPage = 'https://beta-tnsmart.rimes.int/';
const _flowPage = 'https://tnagriculture.in/ARS/home/reservoir';

class DamReading {
  final DateTime date;
  final double level, storage, percent;
  const DamReading(this.date, this.level, this.storage, this.percent);

  static DamReading? from(Object? j) => j is Map
      ? DamReading(
          DateTime.parse(j['date'] as String),
          (j['level_ft'] as num).toDouble(),
          (j['storage_mcft'] as num).toDouble(),
          (j['percent'] as num).toDouble())
      : null;
}

class DamLevel {
  final String id;
  final double full, capacity;
  final DamReading? latest, previous, lastYear;
  final double? inflow, outflow;
  final DateTime? flowDate;
  final List<DamReading> history;

  DamLevel.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        full = (j['full_ft'] as num).toDouble(),
        capacity = (j['capacity_mcft'] as num).toDouble(),
        latest = DamReading.from(j['latest']),
        previous = DamReading.from(j['previous']),
        lastYear = DamReading.from(j['last_year']),
        inflow = (j['inflow_cusecs'] as num?)?.toDouble(),
        outflow = (j['outflow_cusecs'] as num?)?.toDouble(),
        flowDate = DateTime.tryParse(j['flow_date'] as String? ?? ''),
        history = [
          for (final r in j['history'] as List<dynamic>) DamReading.from(r)!
        ];

  double? get change =>
      latest == null || previous == null ? null : latest!.level - previous!.level;
}

class DamReport {
  final DateTime today;
  final bool updating, offline;
  final List<DamLevel> dams;

  DamReport.fromJson(Map<String, dynamic> j)
      : today = DateTime.parse(j['today'] as String),
        updating = j['updating'] as bool,
        offline = j['offline'] == true,
        dams = [
          for (final d in j['dams'] as List<dynamic>)
            DamLevel.fromJson(d as Map<String, dynamic>)
        ];

  List<DamLevel> get reported => dams.where((d) => d.latest != null).toList();
  DateTime? get newest => reported.isEmpty
      ? null
      : reported
          .map((d) => d.latest!.date)
          .reduce((a, b) => a.isAfter(b) ? a : b);
  double get storage => reported.fold(0, (s, d) => s + d.latest!.storage);
  double get capacity => reported.fold(0, (s, d) => s + d.capacity);
}

/// What does not change from day to day.
class DamFacts {
  final String id, name, ta, river, riverTa, place, placeTa, built, builtTa;
  final String about, aboutTa, source, spot;
  const DamFacts(this.id, this.name, this.ta,
      {required this.river,
      required this.riverTa,
      required this.place,
      required this.placeTa,
      this.built = '',
      this.builtTa = '',
      required this.about,
      required this.aboutTa,
      required this.source,
      this.spot = ''});
}

const damFacts = [
  DamFacts('pechiparai', 'Pechiparai Dam', 'பேச்சிப்பாறை அணை',
      river: 'Kodayar',
      riverTa: 'கோதையாறு',
      place: 'Pechiparai, about 43 km from Nagercoil',
      placeTa: 'பேச்சிப்பாறை, நாகர்கோவிலில் இருந்து சுமார் 43 கி.மீ.',
      built: '1897 to 1906, later raised from 42 to 48 ft',
      builtTa: '1897 முதல் 1906 வரை; பின்னர் 42 அடியில் இருந்து 48 அடியாக உயர்த்தப்பட்டது',
      about:
          'The largest dam in the district. It gives water for farming and drinking, and part of it goes to Radhapuram in Tirunelveli district.',
      aboutTa:
          'மாவட்டத்தின் மிகப்பெரிய அணை. விவசாயத்துக்கும் குடிநீருக்கும் நீர் தருகிறது; ஒரு பகுதி திருநெல்வேலி மாவட்டம் ராதாபுரத்துக்குச் செல்கிறது.',
      source: 'https://en.wikipedia.org/wiki/Pechiparai_Reservoir',
      spot: 'pechiparai-dam'),
  DamFacts('perunchani', 'Perunchani Dam', 'பெருஞ்சாணி அணை',
      river: 'Paralayar',
      riverTa: 'பறளியாறு',
      place: 'Perunchani, Kalkulam taluk',
      placeTa: 'பெருஞ்சாணி, கல்குளம் வட்டம்',
      built: 'Opened in December 1952',
      builtTa: '1952 டிசம்பரில் திறக்கப்பட்டது',
      about:
          'A masonry dam built to store flood water of the Paralayar for the Kodayar irrigation system.',
      aboutTa:
          'கோதையாறு பாசனத் திட்டத்துக்காகப் பறளியாற்றின் வெள்ளநீரைச் சேமிக்கக் கட்டப்பட்ட அணை.',
      source: 'https://en.wikipedia.org/wiki/Perunchani_Dam',
      spot: 'perunchani-dam'),
  DamFacts('chittar-1', 'Chittar 1 Dam', 'சிற்றாறு 1 அணை',
      river: 'Chittar 1',
      riverTa: 'சிற்றாறு 1',
      place: 'Vilavancode taluk',
      placeTa: 'விளவங்கோடு வட்டம்',
      about:
          'An earthen dam. The river starts in the Kalamalai reserve forest and joins the Kodayar about 4.8 km below Pechiparai.',
      aboutTa:
          'மண் அணை. மேற்குத் தொடர்ச்சி மலைக் காட்டில் தொடங்கும் இந்த ஆறு, பேச்சிப்பாறைக்குக் கீழே சுமார் 4.8 கி.மீ. தொலைவில் கோதையாற்றில் சேர்கிறது.',
      source: 'https://wrd.tn.gov.in/?p=2293'),
  DamFacts('chittar-2', 'Chittar 2 Dam', 'சிற்றாறு 2 அணை',
      river: 'Chittar 2',
      riverTa: 'சிற்றாறு 2',
      place: 'Kaliyal, Vilavancode taluk',
      placeTa: 'களியல், விளவங்கோடு வட்டம்',
      built: '1964 to 1969',
      builtTa: '1964 முதல் 1969 வரை',
      about:
          'The larger of the two Chittar dams. It is an earthen dam and a quiet place to visit.',
      aboutTa:
          'இரண்டு சிற்றாறு அணைகளில் பெரியது. மண் அணை; அமைதியான சுற்றுலா இடம்.',
      source: 'https://kanniyakumari.nic.in/tspot_cd/',
      spot: 'chittar-dam'),
  DamFacts('mambazhathuraiyaru', 'Mambazhathuraiyaru Dam', 'மாம்பழத்துறையாறு அணை',
      river: 'Mambazhathuraiyaru',
      riverTa: 'மாம்பழத்துறையாறு',
      place: 'Near Anaikidangu, Villukuri, Kalkulam taluk',
      placeTa: 'ஆனைக்கிடங்கு அருகே, வில்லுக்குறி, கல்குளம் வட்டம்',
      about:
          'The smallest reservoir in this list, so its level can change quickly. Its river joins the Valliyar, which meets the sea near Kadiyapattinam.',
      aboutTa:
          'இந்தப் பட்டியலில் மிகச் சிறிய நீர்த்தேக்கம்; அதனால் நீர்மட்டம் வேகமாக மாறலாம். இதன் ஆறு வள்ளியாற்றில் சேர்ந்து கடியப்பட்டினம் அருகே கடலில் கலக்கிறது.',
      source: 'https://wrd.tn.gov.in/?p=4004'),
  DamFacts('poigai', 'Poigai Dam', 'பொய்கை அணை',
      river: 'Poigaiyar',
      riverTa: 'பொய்கையாறு',
      place: 'Near Aralvaimozhi, Thovalai taluk',
      placeTa: 'ஆரல்வாய்மொழி அருகே, தோவாளை வட்டம்',
      built: 'Opened in 2000',
      builtTa: '2000-ல் திறக்கப்பட்டது',
      about:
          'Its river starts in the Poigai Malai forest and joins the Pazhayar. The water serves farms in Kanyakumari and Tirunelveli districts.',
      aboutTa:
          'இதன் ஆறு பொய்கை மலைக் காட்டில் தொடங்கி பழையாற்றில் சேர்கிறது. கன்னியாகுமரி, திருநெல்வேலி மாவட்ட விவசாயத்துக்குப் பயன்படுகிறது.',
      source: 'https://wrd.tn.gov.in/ta/?p=2422'),
  DamFacts('mukkadal', 'Mukkadal Dam', 'முக்கடல் அணை',
      river: 'Vambaru',
      riverTa: 'வம்பாறு',
      place: 'Near Thuvarankadu, about 10 km from Nagercoil',
      placeTa: 'துவரங்காடு அருகே, நாகர்கோவிலில் இருந்து சுமார் 10 கி.மீ.',
      built: '1945',
      builtTa: '1945',
      about:
          'Drinking water for Nagercoil. The city corporation owns it, and it can hold about 105 million cubic feet.',
      aboutTa:
          'நாகர்கோவிலின் குடிநீர் ஆதாரம். மாநகராட்சிக்குச் சொந்தமானது; சுமார் 105 மில்லியன் கன அடி கொள்ளளவு.',
      source: 'https://en.wikipedia.org/wiki/Mukkadal_Dam'),
];

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _monthsTa = [
  'ஜன', 'பிப்', 'மார்', 'ஏப்', 'மே', 'ஜூன்', //
  'ஜூலை', 'ஆக', 'செப்', 'அக்', 'நவ', 'டிச',
];

String _day(DateTime d, {bool year = false}) =>
    '${d.day} ${tr(_months[d.month - 1], _monthsTa[d.month - 1])}${year ? ' ${d.year}' : ''}';

/// 29.90 becomes 29.9 and 48.00 becomes 48.
String _n(double v, [int digits = 2]) {
  final s = v.toStringAsFixed(digits);
  return s.contains('.')
      ? s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')
      : s;
}

String _big(double v) => v
    .round()
    .toString()
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');

String _ft(double v) => '${_n(v)} ${tr('ft', 'அடி')}';
String _mcft(double v) =>
    '${v < 100 ? _n(v, 1) : _big(v)} ${tr('million cu ft', 'மில்லியன் கன அடி')}';

(String, Color, Color) _state(double percent) => switch (percent) {
      < 25 => (tr('Low', 'குறைவு'), const Color(0xFFFDE4D3), const Color(0xFF8A3208)),
      < 50 => (tr('Below half', 'பாதிக்குக் கீழ்'), const Color(0xFFFFF0C7), const Color(0xFF6B4700)),
      < 85 => (tr('Above half', 'பாதிக்கு மேல்'), const Color(0xFFDDEEFF), const Color(0xFF0B4A80)),
      _ => (tr('Nearly full', 'நிரம்பும் நிலை'), const Color(0xFFD5F5E3), const Color(0xFF0B5A35)),
    };

String _changeText(DamLevel d) {
  final c = d.change;
  if (c == null) return '';
  final since = _day(d.previous!.date);
  if (c.abs() < .005) return tr('No change since $since', '$since முதல் மாற்றமில்லை');
  return c > 0
      ? tr('Up ${_n(c)} ft since $since', '$since முதல் ${_n(c)} அடி உயர்வு')
      : tr('Down ${_n(-c)} ft since $since', '$since முதல் ${_n(-c)} அடி குறைவு');
}

/// Loads the report, and asks again while the server is still collecting days.
mixin _DamLoader<T extends StatefulWidget> on State<T> {
  static DamReport? _last;
  static DateTime? _at;
  Timer? _again;
  int _tries = 0;
  DamReport? report;
  bool failed = false, loading = false;

  Future<void> load({bool force = false}) async {
    final fresh = _at != null && DateTime.now().difference(_at!).inMinutes < 10;
    if (!force && fresh && _last != null && !_last!.updating) {
      report = _last;
      return;
    }
    _again?.cancel();
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final next = DamReport.fromJson(await ApiClient.instance.getDams());
      _last = next;
      _at = next.offline ? null : DateTime.now();
      if (!mounted) return;
      setState(() => report = next);
      if (next.updating && _tries++ < 8) {
        _again = Timer(const Duration(seconds: 8), () => load(force: true));
      }
    } catch (_) {
      if (mounted) setState(() => failed = report == null);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void stopLoading() => _again?.cancel();
}

/// A tank filled to the share of water it holds.
class DamTank extends StatelessWidget {
  final double? percent;
  final double width, height;
  const DamTank(this.percent, {super.key, this.width = 84, this.height = 108});

  @override
  Widget build(BuildContext context) {
    final target = ((percent ?? 0) / 100).clamp(0.0, 1.0);
    final still = MediaQuery.of(context).disableAnimations;
    return Semantics(
      label: percent == null
          ? tr('No reading', 'தரவு இல்லை')
          : tr('${percent!.round()} percent full', '${percent!.round()} சதவீதம் நிரம்பியுள்ளது'),
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: width,
          height: height,
          color: paint(Color(0xFFE4EDF8)),
          child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: still ? target : 0, end: target),
                duration: Duration(milliseconds: still ? 0 : 900),
                curve: Curves.easeOutCubic,
                builder: (_, v, __) => CustomPaint(painter: _WaterPainter(v)),
              ),
            ),
            Text(percent == null ? '–' : '${percent!.round()}%',
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                    fontSize: width * .27,
                    fontWeight: FontWeight.w900,
                    color: fore(_ink))),
          ]),
        ),
      ),
    );
  }
}

class _WaterPainter extends CustomPainter {
  final double share;
  const _WaterPainter(this.share);

  @override
  void paint(Canvas canvas, Size size) {
    if (share <= 0) return;
    final top = size.height * (1 - share);
    final wave = share > .97 ? 0.0 : 3.0;
    void layer(double phase, Color color) {
      final p = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width; x += 2) {
        p.lineTo(x, top + wave * math.sin(x / size.width * 2 * math.pi + phase));
      }
      p
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(p, Paint()..color = color);
    }

    layer(2.2, const Color(0xFFA9D5FB));
    layer(share * 4, const Color(0xFF6DB8F6));
  }

  @override
  bool shouldRepaint(_WaterPainter old) => old.share != share;
}

/// Every dam in the district with its latest reported level.
class DamsScreen extends StatefulWidget {
  final DamReport? report;
  const DamsScreen({super.key, this.report});
  @override
  State<DamsScreen> createState() => _DamsScreenState();
}

class _DamsScreenState extends State<DamsScreen> with _DamLoader {
  @override
  void initState() {
    super.initState();
    report = widget.report;
    if (report == null) load();
  }

  @override
  void dispose() {
    stopLoading();
    super.dispose();
  }

  void _share(DamReport r) {
    final lines = [
      '${tr('Kanyakumari dam levels', 'குமரி அணைகளின் நீர்மட்டம்')}, ${_day(r.newest!, year: true)}',
      for (final f in damFacts)
        for (final d in r.reported.where((d) => d.id == f.id))
          '${tr(f.name, f.ta)}: ${_n(d.latest!.level)} / ${_ft(d.full)} (${d.latest!.percent.round()}%)',
      tr('Source: TNSMART, Government of Tamil Nadu', 'ஆதாரம்: TNSMART, தமிழ்நாடு அரசு'),
      'https://namma-kumari-web-2kf8.onrender.com',
    ];
    openLink('https://wa.me/?text=${Uri.encodeComponent(lines.join('\n'))}');
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final r = report;
          return Scaffold(
            backgroundColor: paint(Color(0xFFF6F4FA)),
            appBar: AppBar(
                title: Text(tr('Dam water levels', 'அணைகளின் நீர்மட்டம்')),
                actions: const [
                  Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: Center(child: LangToggle()))
                ]),
            body: RefreshIndicator(
              onRefresh: () => load(force: true),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
                    children: [
                      if (r != null && r.reported.isNotEmpty)
                        _summary(r)
                      else if (loading || (r?.updating ?? false))
                        _waiting()
                      else
                        EmptyNote(
                          icon: Icons.water_rounded,
                          title: tr('The levels did not load',
                              'நீர்மட்டம் கிடைக்கவில்லை'),
                          body: tr(
                              'The state report could not be read just now. Try again in a few minutes.',
                              'மாநில அறிக்கையை இப்போது படிக்க முடியவில்லை. சில நிமிடங்களில் மீண்டும் முயலவும்.'),
                          actions: [
                            (tr('Try again', 'மீண்டும் முயல்க'), () => load(force: true)),
                            (tr('Official report', 'அதிகாரப்பூர்வ தளம்'), () => openLink(_reportPage)),
                          ],
                        ),
                      const SizedBox(height: 14),
                      LayoutBuilder(builder: (context, box) {
                        final w = box.maxWidth >= 720
                            ? (box.maxWidth - 12) / 2
                            : box.maxWidth;
                        return Wrap(spacing: 12, runSpacing: 12, children: [
                          for (final f in damFacts)
                            SizedBox(
                                width: w,
                                child: _DamCard(f,
                                    r?.dams.where((d) => d.id == f.id).firstOrNull)),
                        ]);
                      }),
                      const SizedBox(height: 16),
                      const _SafetyNote(),
                      const SizedBox(height: 12),
                      const _Sources(),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );

  Widget _waiting() => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: paint(Colors.white), borderRadius: BorderRadius.circular(24)),
        child: Row(children: [
          const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(strokeWidth: 3)),
          const SizedBox(width: 16),
          Expanded(
              child: Text(
                  tr('Getting the latest levels. The first load can take a minute.',
                      'சமீபத்திய நீர்மட்டம் பெறப்படுகிறது. முதல் முறை ஒரு நிமிடம் ஆகலாம்.'),
                  style: const TextStyle(fontSize: 14.5, height: 1.45))),
        ]),
      );

  Widget _summary(DamReport r) {
    final share = r.storage / r.capacity * 100;
    final newest = r.newest!;
    final late = newest.isBefore(r.today);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: _ink, borderRadius: BorderRadius.circular(28)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        DamTank(share, width: 88, height: 132),
        const SizedBox(width: 18),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
                tr('${r.reported.length} dams together hold ${share.round()}%',
                    '${r.reported.length} அணைகளில் மொத்தம் ${share.round()}% நீர்'),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(
                tr('${_big(r.storage)} of ${_mcft(r.capacity)}',
                    '${_mcft(r.capacity)} கொள்ளளவில் ${_big(r.storage)}'),
                style: const TextStyle(color: _soft, fontSize: 13.5, height: 1.45)),
            const SizedBox(height: 4),
            Text(
                tr('State report for ${_day(newest, year: true)}',
                    'மாநில அறிக்கை: ${_day(newest, year: true)}'),
                style: const TextStyle(
                    color: _lime, fontSize: 13.5, fontWeight: FontWeight.w800)),
            if (r.offline || late) ...[
              const SizedBox(height: 4),
              Text(
                  r.offline
                      ? tr('You are offline. This is the last report on this device.',
                          'இணையம் இல்லை. இந்தச் சாதனத்தில் கடைசியாகச் சேமித்த அறிக்கை.')
                      : tr("Today's report is not out yet.",
                          'இன்றைய அறிக்கை இன்னும் வெளியாகவில்லை.'),
                  style: const TextStyle(color: _soft, fontSize: 13, height: 1.4)),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: brand(_lime), foregroundColor: _ink),
                onPressed: () => _share(r),
                icon: const Icon(Icons.share_rounded, size: 18),
                label: Text(tr('Share on WhatsApp', 'வாட்ஸ்அப்பில் பகிர்'))),
          ]),
        ),
      ]),
    );
  }
}

class _DamCard extends StatelessWidget {
  final DamFacts facts;
  final DamLevel? level;
  const _DamCard(this.facts, this.level);

  @override
  Widget build(BuildContext context) {
    final now = level?.latest;
    return Material(
      color: paint(Colors.white),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => DamDetailScreen(facts, level))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            DamTank(now?.percent),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr(facts.name, facts.ta),
                        style: const TextStyle(
                            fontSize: 16.5,
                            height: 1.25,
                            fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    if (now == null)
                      Text(
                          facts.id == 'mukkadal'
                              ? tr("Not in the state's daily report.",
                                  'மாநில தினசரி அறிக்கையில் இல்லை.')
                              : tr('No reading yet.', 'தரவு இன்னும் இல்லை.'),
                          style: TextStyle(
                              fontSize: 13.5, height: 1.4, color: fore(_muted)))
                    else ...[
                      Text.rich(TextSpan(children: [
                        TextSpan(
                            text: _ft(now.level),
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w900)),
                        TextSpan(
                            text: '  / ${_ft(level!.full)}',
                            style: TextStyle(
                                fontSize: 14, color: fore(_muted))),
                      ])),
                      const SizedBox(height: 6),
                      Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _StateChip(now.percent),
                            if (level!.change != null)
                              Text(_changeText(level!),
                                  style: TextStyle(
                                      fontSize: 12.5, color: fore(_muted))),
                          ]),
                    ],
                  ]),
            ),
            Icon(Icons.chevron_right_rounded, color: fore(_muted)),
          ]),
        ),
      ),
    );
  }
}

class _StateChip extends StatelessWidget {
  final double percent;
  const _StateChip(this.percent);

  @override
  Widget build(BuildContext context) {
    final (label, back, front) = _state(percent);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: back, borderRadius: BorderRadius.circular(99)),
      child: Text(label,
          style: TextStyle(
              fontSize: 12.5, fontWeight: FontWeight.w800, color: front)),
    );
  }
}

class DamDetailScreen extends StatefulWidget {
  final DamFacts facts;
  final DamLevel? level;
  const DamDetailScreen(this.facts, this.level, {super.key});
  @override
  State<DamDetailScreen> createState() => _DamDetailScreenState();
}

class _DamDetailScreenState extends State<DamDetailScreen> {
  bool _all = false;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final f = widget.facts;
          final d = widget.level;
          final now = d?.latest;
          final spot = tourSpots.where((s) => s.id == f.spot).firstOrNull;
          return Scaffold(
            backgroundColor: paint(Color(0xFFF6F4FA)),
            appBar: AppBar(title: Text(tr(f.name, f.ta)), actions: const [
              Padding(
                  padding: EdgeInsets.only(right: 12),
                  child: Center(child: LangToggle()))
            ]),
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
                  children: [
                    if (now == null)
                      EmptyNote(
                          icon: Icons.water_rounded,
                          title: tr('No daily reading', 'தினசரி தரவு இல்லை'),
                          body: f.id == 'mukkadal'
                              ? tr(
                                  "This dam belongs to Nagercoil corporation and is not in the state's daily report. Local newspapers sometimes print its level.",
                                  'இது நாகர்கோவில் மாநகராட்சியின் அணை; மாநில தினசரி அறிக்கையில் இல்லை. உள்ளூர் நாளிதழ்களில் சில நேரம் வெளியாகும்.')
                              : tr('Go back and refresh to try again.',
                                  'பின்சென்று மீண்டும் முயலவும்.'))
                    else ...[
                      _hero(d!, now),
                      const SizedBox(height: 12),
                      _numbers(d, now),
                      if (d.history.length > 1) ...[
                        const SizedBox(height: 12),
                        _chart(d),
                      ],
                    ],
                    const SizedBox(height: 12),
                    _about(f),
                    const SizedBox(height: 12),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      FilledButton.icon(
                          onPressed: () => openLink(
                              'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('${f.name}, Kanyakumari district')}'),
                          icon: const Icon(Icons.map_rounded, size: 18),
                          label: Text(tr('Open in Maps', 'வரைபடம்'))),
                      if (spot != null)
                        OutlinedButton.icon(
                            onPressed: () => openSpot(context, spot),
                            icon: const Icon(Icons.photo_library_outlined, size: 18),
                            label: Text(tr('Photos, buses and visiting',
                                'படங்கள், பேருந்து, பயணம்'))),
                    ]),
                    const SizedBox(height: 16),
                    const _SafetyNote(),
                    const SizedBox(height: 12),
                    const _Sources(),
                  ],
                ),
              ),
            ),
          );
        },
      );

  Widget _hero(DamLevel d, DamReading now) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: _ink, borderRadius: BorderRadius.circular(28)),
        child: Row(children: [
          DamTank(now.percent, width: 110, height: 168),
          const SizedBox(width: 20),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('Water level', 'நீர்மட்டம்'),
                  style: const TextStyle(color: _soft, fontSize: 13.5)),
              Text(_ft(now.level),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      height: 1.2,
                      fontWeight: FontWeight.w900)),
              Text(
                  tr('Full level is ${_ft(d.full)}', 'முழு கொள்ளளவு ${_ft(d.full)}'),
                  style: const TextStyle(color: _soft, fontSize: 14, height: 1.4)),
              const SizedBox(height: 10),
              _StateChip(now.percent),
              const SizedBox(height: 10),
              if (d.change != null)
                Text(_changeText(d),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700)),
              Text(
                  tr('State report for ${_day(now.date, year: true)}',
                      'மாநில அறிக்கை: ${_day(now.date, year: true)}'),
                  style: const TextStyle(color: _lime, fontSize: 13, height: 1.5)),
            ]),
          ),
        ]),
      );

  Widget _numbers(DamLevel d, DamReading now) {
    final old = d.lastYear;
    final week = d.history
        .where((r) => now.date.difference(r.date).inHours >= 6 * 24 + 12)
        .lastOrNull;
    final rows = <(IconData, String, String)>[
      (Icons.water_drop_outlined, tr('Water stored', 'நீர் இருப்பு'),
          '${_mcft(now.storage)} (${_n(now.percent, 1)}%)'),
      (Icons.inventory_2_outlined, tr('Full capacity', 'முழு கொள்ளளவு'),
          _mcft(d.capacity)),
      (Icons.vertical_align_top_rounded, tr('Left to the full level', 'நிரம்ப மீதம்'),
          _ft(math.max(0, d.full - now.level))),
      if (d.inflow != null)
        (Icons.south_west_rounded, tr('Water coming in', 'நீர்வரத்து'),
            '${_big(d.inflow!)} ${tr('cu ft a second', 'கன அடி / வினாடி')} (${_day(d.flowDate!)})'),
      if (d.outflow != null)
        (Icons.north_east_rounded, tr('Water let out', 'நீர் வெளியேற்றம்'),
            '${_big(d.outflow!)} ${tr('cu ft a second', 'கன அடி / வினாடி')} (${_day(d.flowDate!)})'),
      if (week != null)
        (Icons.date_range_rounded, tr('On ${_day(week.date)}', '${_day(week.date)} அன்று'),
            '${_ft(week.level)} (${_n(week.percent, 1)}%)'),
      if (old != null)
        (Icons.history_rounded, tr('Last year, ${_day(old.date, year: true)}', 'கடந்த ஆண்டு, ${_day(old.date, year: true)}'),
            '${_ft(old.level)} (${_n(old.percent, 1)}%)'),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
          color: paint(Colors.white), borderRadius: BorderRadius.circular(24)),
      child: Column(children: [
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) const Divider(height: 1, color: Color(0xFFECE8F4)),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(row.$1, size: 20, color: fore(Color(0xFF1668B5))),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(row.$2,
                      style: TextStyle(
                          fontSize: 14, height: 1.4, color: fore(_muted)))),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(row.$3,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                          fontSize: 14.5,
                          height: 1.4,
                          fontWeight: FontWeight.w800))),
            ]),
          ),
        ],
      ]),
    );
  }

  Widget _chart(DamLevel d) {
    final h = d.history;
    final low = h.map((r) => r.level).reduce(math.min);
    final high = h.map((r) => r.level).reduce(math.max);
    final list = h.reversed.take(_all ? h.length : 5).toList();
    final label = TextStyle(fontSize: 12.5, color: fore(_muted));
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: paint(Colors.white), borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Level over the last weeks', 'கடந்த வாரங்களின் நீர்மட்டம்'),
            style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text(
            tr('Lowest ${_ft(low)}, highest ${_ft(high)}',
                'குறைந்தது ${_ft(low)}, அதிகம் ${_ft(high)}'),
            style: label),
        const SizedBox(height: 14),
        Semantics(
          label: tr(
              'Line from ${_ft(h.first.level)} on ${_day(h.first.date)} to ${_ft(h.last.level)} on ${_day(h.last.date)}',
              '${_day(h.first.date)} ${_ft(h.first.level)} முதல் ${_day(h.last.date)} ${_ft(h.last.level)} வரை'),
          child: SizedBox(
              height: 140,
              width: double.infinity,
              child: CustomPaint(painter: _TrendPainter(h))),
        ),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(_day(h.first.date), style: label),
          Text(_day(h.last.date), style: label),
        ]),
        const SizedBox(height: 10),
        for (final r in list)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              Expanded(child: Text(_day(r.date), style: const TextStyle(fontSize: 14))),
              Expanded(
                  child: Text(_ft(r.level),
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w800))),
              Text('${_n(r.percent, 1)}%',
                  style: TextStyle(fontSize: 14, color: fore(_muted))),
            ]),
          ),
        if (h.length > 5)
          TextButton(
              onPressed: () => setState(() => _all = !_all),
              child: Text(_all
                  ? tr('Show fewer days', 'குறைவாகக் காட்டு')
                  : tr('Show all ${h.length} days', '${h.length} நாட்களையும் காட்டு'))),
      ]),
    );
  }

  Widget _about(DamFacts f) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: paint(Colors.white), borderRadius: BorderRadius.circular(24)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('About this dam', 'அணையைப் பற்றி'),
              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text(tr(f.about, f.aboutTa),
              style: const TextStyle(fontSize: 14.5, height: 1.5)),
          const SizedBox(height: 10),
          for (final row in [
            (tr('River', 'ஆறு'), tr(f.river, f.riverTa)),
            (tr('Place', 'இடம்'), tr(f.place, f.placeTa)),
            if (f.built.isNotEmpty) (tr('Built', 'கட்டப்பட்டது'), tr(f.built, f.builtTa)),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                    width: 104,
                    child: Text(row.$1,
                        style: TextStyle(fontSize: 14, color: fore(_muted)))),
                Expanded(
                    child: Text(row.$2,
                        style: const TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            fontWeight: FontWeight.w700))),
              ]),
            ),
          TextButton(
              onPressed: () => openLink(f.source),
              child: Text(tr('Source: ${Uri.parse(f.source).host}',
                  'ஆதாரம்: ${Uri.parse(f.source).host}'))),
        ]),
      );
}

class _TrendPainter extends CustomPainter {
  final List<DamReading> data;
  const _TrendPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = const Color(0xFFECE8F4)
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    var low = data.map((r) => r.level).reduce(math.min);
    var high = data.map((r) => r.level).reduce(math.max);
    // Keeps a tiny change from looking like a big one.
    if (high - low < 2) {
      final mid = (high + low) / 2;
      low = mid - 1;
      high = mid + 1;
    }
    final days =
        math.max(1, data.last.date.difference(data.first.date).inHours);
    Offset at(DamReading r) => Offset(
        6 + (size.width - 12) * r.date.difference(data.first.date).inHours / days,
        8 + (size.height - 16) * (1 - (r.level - low) / (high - low)));
    final line = Path()..moveTo(at(data.first).dx, at(data.first).dy);
    for (final r in data.skip(1)) {
      line.lineTo(at(r).dx, at(r).dy);
    }
    final area = Path.from(line)
      ..lineTo(at(data.last).dx, size.height)
      ..lineTo(at(data.first).dx, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = const Color(0x263B9CF0));
    canvas.drawPath(
        line,
        Paint()
          ..color = _water
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round);
    canvas.drawCircle(at(data.last), 6, Paint()..color = const Color(0xFF1668B5));
  }

  @override
  bool shouldRepaint(_TrendPainter old) => old.data != data;
}

class _SafetyNote extends StatelessWidget {
  const _SafetyNote();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: paint(Color(0xFFFFF0C7)),
            borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
              tr('This is a daily reading, not a flood warning. In heavy rain, levels can change within hours. Stay away from rivers and dams, and follow the district administration.',
                  'இது தினசரி அளவு; வெள்ள எச்சரிக்கை அல்ல. கனமழையில் சில மணி நேரத்தில் நீர்மட்டம் மாறலாம். ஆறு, அணைப் பகுதிகளைத் தவிர்த்து, மாவட்ட நிர்வாகத்தின் அறிவிப்பைப் பின்பற்றவும்.'),
              style: TextStyle(
                  fontSize: 14, height: 1.5, color: fore(Color(0xFF4A3200)))),
          const SizedBox(height: 10),
          OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  foregroundColor: fore(Color(0xFF4A3200))),
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const HelplinesScreen())),
              icon: const Icon(Icons.sos_rounded, size: 18),
              label: Text(tr('Emergency numbers', 'அவசர எண்கள்'))),
        ]),
      );
}

class _Sources extends StatelessWidget {
  const _Sources();

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
            tr('Levels and storage come from the daily TNSMART reservoir report. Water coming in and going out is from the Tamil Nadu Agriculture department, for the two largest dams only. The percentage is by water stored, not by height.',
                'நீர்மட்டமும் இருப்பும் TNSMART தினசரி அறிக்கையில் இருந்து. நீர்வரத்து, வெளியேற்றம் இரண்டு பெரிய அணைகளுக்கு மட்டும்; தமிழ்நாடு வேளாண்மைத் துறையிலிருந்து. சதவீதம் நீர் இருப்பைக் குறிக்கிறது; உயரத்தை அல்ல.'),
            style: TextStyle(fontSize: 12.5, height: 1.5, color: fore(_muted))),
        Wrap(spacing: 4, children: [
          TextButton(
              onPressed: () => openLink(_reportPage),
              child: const Text('TNSMART')),
          TextButton(
              onPressed: () => openLink(_flowPage),
              child: Text(tr('Agriculture department', 'வேளாண்மைத் துறை'))),
        ]),
      ]);
}

/// Home panel: the dams at a glance.
class DamsSection extends StatefulWidget {
  const DamsSection({super.key});
  @override
  State<DamsSection> createState() => _DamsSectionState();
}

class _DamsSectionState extends State<DamsSection> with _DamLoader {
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    stopLoading();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final day = report?.newest;
          final scale = MediaQuery.textScalerOf(context).scale(1);
          void open() => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const DamsScreen()));
          return NightPanel(
            title: tr('Dam water levels', 'அணைகளின் நீர்மட்டம்'),
            sub: day == null
                ? tr('Pechiparai, Perunchani and every dam in the district.',
                    'பேச்சிப்பாறை, பெருஞ்சாணி உட்பட மாவட்டத்தின் அணைகள்.')
                : tr('State report for ${_day(day, year: true)}',
                    'மாநில அறிக்கை: ${_day(day, year: true)}'),
            trailing: TextButton(
                onPressed: open,
                style: TextButton.styleFrom(foregroundColor: _lime),
                child: Text(tr('See all dams →', 'அனைத்து அணைகள் →'))),
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: SizedBox(
                height: 118 + 46 * scale,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  itemCount: 6,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, i) {
                    final f = damFacts[i];
                    final d =
                        report?.dams.where((d) => d.id == f.id).firstOrNull;
                    return Material(
                      color: nightCard,
                      borderRadius: BorderRadius.circular(22),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: d?.latest == null
                            ? open
                            : () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => DamDetailScreen(f, d))),
                        child: SizedBox(
                          width: 132,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
                            child: Column(children: [
                              DamTank(d?.latest?.percent, width: 76, height: 84),
                              const SizedBox(height: 8),
                              Text(
                                  tr(f.name.replaceFirst(' Dam', ''),
                                      f.ta.replaceFirst(' அணை', '')),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 2),
                              Text(
                                  d?.latest == null
                                      ? (loading ? tr('Loading', 'ஏற்றுகிறது') : tr('Tap to open', 'திறக்க'))
                                      : '${_n(d!.latest!.level)} / ${_ft(d.full)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: _soft, fontSize: 12.5)),
                            ]),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
      );
}
