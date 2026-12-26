import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'empty_state.dart';
import 'near_me.dart';
import 'salon_owner.dart' show EditSalonScreen;
import 'salons.dart';
import 'spot_detail_screen.dart' show openLink;
import 'ui/auth_prompt.dart';
import 'theme.dart';

const _green = Color(0xFF0B4F3F);
const _blue = Color(0xFF1B3F8B);
TextStyle get _small => TextStyle(fontSize: 13.5, height: 1.45, color: fore(salonMuted));

/// Boards and kinds of college. The key is what the server keeps.
const streams = <String, Map<String, (String, String)>>{
  'school': {
    'govt': ('Government', 'அரசுப் பள்ளி'),
    'state': ('Other state board', 'மற்ற மாநிலப் பாடத்திட்டம்'),
    'matric': ('Matriculation', 'மெட்ரிகுலேஷன்'),
    'cbse': ('CBSE', 'சிபிஎஸ்இ'),
    'icse': ('ICSE', 'ஐசிஎஸ்இ'),
    'other': ('Board not known', 'பாடத்திட்டம் தெரியவில்லை'),
  },
  'college': {
    'engineering': ('Engineering', 'பொறியியல்'),
    'arts': ('Arts and science', 'கலை, அறிவியல்'),
    'medical': ('Medical', 'மருத்துவம்'),
    'polytechnic': ('Polytechnic and ITI', 'பாலிடெக்னிக், ஐடிஐ'),
    'other': ('Other college', 'மற்ற கல்லூரி'),
  },
};

String streamName(String kind, String stream) {
  final n = streams[kind]?[stream];
  return n == null ? kind : tr(n.$1, n.$2);
}

/// What we show about each place, in this order.
const eduFacts = <String, (String, String, IconData)>{
  'status': ('About', 'விவரம்', Icons.info_outline_rounded),
  'quality': ('Grade and rank', 'தரம், தரவரிசை', Icons.verified_outlined),
  'courses': ('Courses or classes', 'பாடப்பிரிவுகள், வகுப்புகள்', Icons.menu_book_rounded),
  'admission': ('How to join', 'சேர்க்கை', Icons.how_to_reg_rounded),
  'fees': ('Fees', 'கட்டணம்', Icons.payments_outlined),
  'results': ('Exam results', 'தேர்வு முடிவுகள்', Icons.fact_check_outlined),
  'placement': ('Placement', 'வேலைவாய்ப்பு', Icons.work_outline_rounded),
  'training': ('Training and workshops', 'பயிற்சி, பட்டறைகள்', Icons.engineering_outlined),
  'events': ('Events and activities', 'நிகழ்ச்சிகள்', Icons.celebration_outlined),
  'facilities': ('Facilities', 'வசதிகள்', Icons.apartment_rounded),
  'benefits': ('Help for students', 'மாணவர் நலன்', Icons.volunteer_activism_outlined),
  'after': ('What students became', 'படித்தவர்கள் இன்று', Icons.emoji_people_rounded),
};

/// The facts on one school or college page, with where each came from.
class EduFactsBox extends StatelessWidget {
  final Salon s;
  const EduFactsBox(this.s, {super.key});
  @override
  Widget build(BuildContext context) => SalonBox(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final f in eduFacts.entries)
            if (s.eduItems[f.key] case final text?)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(f.value.$3, size: 22, color: fore(_green)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(tr(f.value.$1, f.value.$2),
                          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 3),
                      Text(text, style: const TextStyle(fontSize: 14.5, height: 1.5)),
                    ]),
                  ),
                ]),
              ),
          if (s.eduItems.isEmpty)
            Text(tr('No details here yet.', 'இன்னும் விவரம் இல்லை.'), style: _small),
          if (s.eduSources.isEmpty)
            Text(tr('Written by the ${s.noun} itself.', 'நிறுவனமே எழுதியது.'), style: _small)
          else ...[
            Text(tr('Where this is from, read on 23 Dec 2026:', 'ஆதாரம், பார்த்த நாள் 23 டிச 2026:'), style: _small),
            Wrap(spacing: 4, children: [
              for (final x in s.eduSources)
                x.$2.isEmpty
                    ? Padding(padding: const EdgeInsets.all(8), child: Text(x.$1, style: _small))
                    : TextButton(onPressed: () => openLink(x.$2), child: Text(x.$1)),
            ]),
            Text(tr('Fees, seats and grades change every year. Confirm with the ${s.noun} before you pay.',
                'கட்டணம், இடங்கள், தரம் ஆண்டுதோறும் மாறும். பணம் கட்டும் முன் உறுதிசெய்யவும்.'), style: _small),
          ],
        ]),
      );
}

class EducationScreen extends StatefulWidget {
  /// "school" or "college". Each has a page of its own.
  final String kind;
  final List<Salon>? places;
  const EducationScreen(this.kind, {super.key, this.places});
  @override
  State<EducationScreen> createState() => _EducationScreenState();
}

class _EducationScreenState extends State<EducationScreen> {
  late List<Salon>? _all = widget.places;
  bool _failed = false;
  String get _kind => widget.kind;
  bool get _school => _kind == 'school';
  String _stream = '', _q = '';
  LatLng? _here;
  final _picked = <String>{};

  /// Long lists open a page at a time.
  static const _page = 30;
  int _limit = _page;

  @override
  void initState() {
    super.initState();
    if (_all == null) _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final rows = await ApiClient.instance.getShops(_kind);
      if (mounted) setState(() => _all = rows.map(Salon.fromJson).toList());
    } catch (_) {
      if (mounted) setState(() => _failed = _all == null);
    }
  }

  Future<void> _go(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) _load();
  }

  Future<void> _add() async {
    if (await ensureSignedIn(context) && mounted) {
      _go(EditSalonScreen(null, kind: _kind));
    }
  }

  List<Salon> get _shown {
    final q = _q.toLowerCase();
    final rows = [
      for (final s in _all ?? const <Salon>[])
        if (s.kind == _kind &&
            (_stream.isEmpty || s.stream == _stream) &&
            '${s.name} ${s.area} ${s.address} ${streamName(s.kind, s.stream)} ${s.eduItems.values.join(' ')}'
                .toLowerCase()
                .contains(q))
          s
    ];
    // Places we can tell more about come first, then by name.
    int detail(Salon s) => s.eduItems.length > 1 ? 0 : 1;
    rows.sort((a, b) {
      final d = detail(a).compareTo(detail(b));
      return d != 0 ? d : a.name.compareTo(b.name);
    });
    if (_here != null) {
      rows.sort((a, b) => salonDistance(a, _here!).$1.compareTo(salonDistance(b, _here!).$1));
    }
    return rows;
  }

  Widget _card(Salon s) {
    final on = _picked.contains(s.id);
    return SalonBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(s.name, style: const TextStyle(fontSize: 17.5, height: 1.25, fontWeight: FontWeight.w900)),
        const SizedBox(height: 3),
        Text([
          streamName(s.kind, s.stream),
          s.area,
          if (s.reviewCount > 0) '${s.rating.toStringAsFixed(1)} / 5 (${s.reviewCount})',
        ].join(' · '), style: _small),
        for (final k in ['quality', 'placement', 'results'])
          if (s.eduItems[k] case final text?)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Text(text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, height: 1.45)),
            ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton(
              onPressed: () => _go(SalonDetailScreen(s.id, preview: s)),
              child: Text(tr('See everything', 'முழு விவரம்'))),
          OutlinedButton.icon(
              onPressed: !on && _picked.length >= 3
                  ? null
                  : () => setState(() => on ? _picked.remove(s.id) : _picked.add(s.id)),
              icon: Icon(on ? Icons.check_rounded : Icons.compare_arrows_rounded, size: 18),
              label: Text(on ? tr('Picked', 'தேர்ந்தது') : tr('Compare', 'ஒப்பிடு'))),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final shown = _shown;
          final picked = [for (final s in _all ?? const <Salon>[]) if (_picked.contains(s.id)) s];
          return SalonPage(
            title: _school ? tr('Schools', 'பள்ளிகள்') : tr('Colleges', 'கல்லூரிகள்'),
            onRefresh: _load,
            bottom: picked.length < 2
                ? null
                : SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: FilledButton(
                          onPressed: () => _go(CompareScreen(picked)),
                          child: Text(tr('Compare these ${picked.length}', 'இந்த ${picked.length}-ஐ ஒப்பிடு'))),
                    ),
                  ),
            children: [
              SalonBox(
                color: _school ? _blue : _green,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('Choose with facts, not adverts', 'விளம்பரம் அல்ல, உண்மை பார்த்துத் தேர்வு செய்யுங்கள்'),
                      style: const TextStyle(color: Colors.white, fontSize: 23, height: 1.2, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text(
                      !_school
                          ? tr('Grades, courses, fees and placements, with the source of each. Compare up to three.',
                              'தரம், பாடப்பிரிவுகள், கட்டணம், வேலைவாய்ப்பு, ஆதாரத்துடன். மூன்று வரை ஒப்பிடலாம்.')
                          : tr('Results, fees, classes and facilities, with the source of each. In 2026 our district came third in Tamil Nadu in Class 12: 97.63% passed, and 120 schools had everyone pass.',
                          'தேர்ச்சி, கட்டணம், வகுப்புகள், வசதிகள், ஆதாரத்துடன். 2026 பிளஸ் 2 தேர்வில் நம் மாவட்டம் தமிழ்நாட்டில் மூன்றாம் இடம்: 97.63% தேர்ச்சி; 120 பள்ளிகள் முழுத் தேர்ச்சி.'),
                      style: const TextStyle(color: Color(0xFFD5E9E1), fontSize: 14, height: 1.45)),
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: brand(salonLime), foregroundColor: salonInk),
                        onPressed: () => _go(BeforeYouJoinScreen(_kind)),
                        child: Text(tr('Before you join', 'சேரும் முன்'))),
                    OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54)),
                        onPressed: _add,
                        child: Text(_school ? tr('Add my school', 'என் பள்ளியைச் சேர்') : tr('Add my college', 'என் கல்லூரியைச் சேர்'))),
                  ]),
                ]),
              ),
              TextField(
                  onChanged: (v) => setState(() {
                        _q = v.trim();
                        _limit = _page;
                      }),
                  decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      hintText: _school ? tr('School name or town…', 'பள்ளி அல்லது ஊர்…') : tr('Name, course, town…', 'பெயர், பாடம், ஊர்…'))),
              const SizedBox(height: 10),
              Wrap(spacing: 7, runSpacing: 7, children: [
                salonChip(tr('All', 'அனைத்தும்'), _stream.isEmpty,
                    () => setState(() {
                          _stream = '';
                          _limit = _page;
                        })),
                for (final x in streams[_kind]!.keys)
                  if ((_all ?? const <Salon>[]).any((s) => s.kind == _kind && s.stream == x))
                    salonChip(streamName(_kind, x), _stream == x,
                        () => setState(() {
                              _stream = x;
                              _limit = _page;
                            })),
                NearMeChip(here: _here, onChanged: (v) => setState(() => _here = v)),
              ]),
              const SizedBox(height: 12),
              if (_failed)
                EmptyNote(
                    icon: Icons.wifi_off_rounded,
                    title: tr('The list did not load', 'பட்டியல் கிடைக்கவில்லை'),
                    body: tr('The server may be waking up. Try again in a minute.',
                        'சர்வர் தொடங்கிக்கொண்டிருக்கலாம். ஒரு நிமிடத்தில் முயலவும்.'),
                    actions: [(tr('Try again', 'மீண்டும் முயல்க'), _load)])
              else if (_all == null)
                const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()))
              else if (shown.isEmpty)
                EmptyNote(
                    icon: Icons.school_outlined,
                    title: tr('Nothing matches', 'பொருந்தவில்லை'),
                    body: tr('Try another word, or add it yourself.', 'வேறு சொல்லை முயலவும், அல்லது நீங்களே சேர்க்கவும்.'),
                    actions: [(_school ? tr('Add a school', 'பள்ளி சேர்') : tr('Add a college', 'கல்லூரி சேர்'), _add)])
              else ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                      _school
                          ? tr(shown.length == 1 ? '1 school' : '${shown.length} schools', '${shown.length} பள்ளிகள்')
                          : tr(shown.length == 1 ? '1 college' : '${shown.length} colleges', '${shown.length} கல்லூரிகள்'),
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                for (final s in shown.take(_limit)) _card(s),
                if (shown.length > _limit)
                  OutlinedButton(
                      onPressed: () => setState(() => _limit += _page),
                      child: Text(tr('Show more', 'மேலும் காட்டு'))),
              ],
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                    onPressed: () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                            builder: (_) => EducationScreen(_school ? 'college' : 'school'))),
                    child: Text(_school
                        ? tr('Looking for a college? See Colleges', 'கல்லூரி தேடுகிறீர்களா? கல்லூரிகள் பக்கம்')
                        : tr('Looking for a school? See Schools', 'பள்ளி தேடுகிறீர்களா? பள்ளிகள் பக்கம்'))),
              ),
              Text(
                  tr(_school
                          ? 'Most schools are from the district education department list, read on 23 Dec 2026. Some may have moved, changed their name or closed. Those we know more about come first. This is not a ranking, and we take no money to list anyone.'
                          : 'This is a starting list, not every college here. Those we know more about come first. This is not a ranking, and we take no money to list anyone.',
                      _school
                          ? 'பெரும்பாலான பள்ளிகள் மாவட்டக் கல்வித் துறைப் பட்டியலிலிருந்து (23 டிச 2026). சில மாறியிருக்கலாம் அல்லது மூடப்பட்டிருக்கலாம். அதிக விவரம் உள்ளவை முதலில். இது தரவரிசை அல்ல; பட்டியலிட யாரிடமும் பணம் பெறுவதில்லை.'
                          : 'இது தொடக்கப் பட்டியல்; அனைத்தும் இதில் இல்லை. அதிக விவரம் உள்ளவை முதலில். இது தரவரிசை அல்ல; பட்டியலிட யாரிடமும் பணம் பெறுவதில்லை.'),
                  style: TextStyle(fontSize: 12.5, height: 1.5, color: fore(salonMuted))),
            ],
          );
        },
      );
}

/// Two or three places, fact by fact.
class CompareScreen extends StatelessWidget {
  final List<Salon> places;
  const CompareScreen(this.places, {super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => SalonPage(
          title: tr('Compare', 'ஒப்பிடு'),
          children: [
            for (final f in eduFacts.entries)
              if (places.any((s) => s.eduItems.containsKey(f.key)))
                SalonBox(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(f.value.$3, size: 22, color: fore(_green)),
                      const SizedBox(width: 10),
                      Expanded(child: SalonHead(tr(f.value.$1, f.value.$2))),
                    ]),
                    for (final s in places) ...[
                      const SizedBox(height: 8),
                      Text(s.name, style: TextStyle(fontWeight: FontWeight.w900, color: fore(_green))),
                      Text(s.eduItems[f.key] ?? tr('Not known. Ask them.', 'தெரியவில்லை. கேளுங்கள்.'),
                          style: TextStyle(
                              fontSize: 14.5,
                              height: 1.45,
                              color: s.eduItems.containsKey(f.key) ? null : fore(salonMuted))),
                    ],
                  ]),
                ),
            if (places.first.kind == 'college') Text(
                tr('Colleges count placements in different ways, so compare the share of students placed, not only the highest pay.',
                    'கல்லூரிகள் வேலைவாய்ப்பை வெவ்வேறு முறையில் கணக்கிடுகின்றன. அதிகபட்ச சம்பளத்தை மட்டும் அல்ல, எத்தனை பேருக்கு வேலை கிடைத்தது என்பதை ஒப்பிடவும்.'),
                style: _small),
          ],
        ),
      );
}

/// The last value says who a question is for: "school", "college" or both.
const _ask = <(String, String, String)>[
  ('The full fee for every year in writing: tuition, bus, hostel, food, exam and uniform.', 'ஒவ்வொரு ஆண்டின் முழுக் கட்டணம் எழுத்தில்: கல்வி, பேருந்து, விடுதி, உணவு, தேர்வு, சீருடை.', ''),
  ('How many of last year\'s students were placed, out of how many, and the middle salary.', 'கடந்த ஆண்டு எத்தனை பேரில் எத்தனை பேருக்கு வேலை, நடுத்தரச் சம்பளம் எவ்வளவு.', 'college'),
  ('The NAAC and NBA certificate, with the date it ends, for your own course.', 'உங்கள் பாடப்பிரிவுக்கான NAAC, NBA சான்றிதழும் அதன் முடிவுத் தேதியும்.', 'college'),
  ('Board exam pass results for the last three years.', 'கடந்த மூன்று ஆண்டுத் தேர்ச்சி விவரம்.', 'school'),
  ('Which board it follows, and which subject groups it has in Class 11 and 12.', 'எந்தப் பாடத்திட்டம், 11, 12-ஆம் வகுப்பில் எந்தப் பிரிவுகள் உள்ளன.', 'school'),
  ('How the bus is run: attendant, speed and who hands over your child.', 'பேருந்தில் உதவியாளர், வேகம், குழந்தையை யார் ஒப்படைப்பார்.', 'school'),
  ('How many teachers there are for your class, and whether they stay.', 'உங்கள் வகுப்புக்கு எத்தனை ஆசிரியர்கள், தொடர்ந்து இருக்கிறார்களா.', ''),
  ('What you get back if you leave, and when they return your certificates.', 'விலகினால் எவ்வளவு திரும்பக் கிடைக்கும், சான்றிதழ்கள் எப்போது கிடைக்கும்.', ''),
  ('Who to call about ragging, bullying or safety.', 'ராகிங், துன்புறுத்தல், பாதுகாப்பு பற்றி யாரை அழைப்பது.', ''),
];

const _official = <(String, String, String, String)>[
  ('Engineering counselling (TNEA)', 'பொறியியல் கலந்தாய்வு (TNEA)', 'https://www.tneaonline.org', 'college'),
  ('NAAC grades', 'NAAC தரம்', 'https://www.naac.gov.in', 'college'),
  ('National rankings (NIRF)', 'தேசியத் தரவரிசை (NIRF)', 'https://www.nirfindia.org', 'college'),
  ('Tamil Nadu board results', 'தேர்வு முடிவுகள்', 'https://tnresults.nic.in', 'school'),
  ('Scholarships', 'உதவித்தொகை', 'https://scholarships.gov.in/', ''),
  ('Naan Mudhalvan free skill courses', 'நான் முதல்வன் இலவசப் பயிற்சி', 'https://www.naanmudhalvan.tn.gov.in', ''),
  ('Jobs and career guidance', 'வேலை, வழிகாட்டல்', 'https://www.ncs.gov.in/', 'college'),
  ('Anti-ragging complaints', 'ராகிங் புகார்', 'https://www.antiragging.in', 'college'),
];

/// Questions to ask, and the official sites that answer some of them.
class BeforeYouJoinScreen extends StatelessWidget {
  final String kind;
  const BeforeYouJoinScreen(this.kind, {super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => SalonPage(
          title: tr('Before you join', 'சேரும் முன்'),
          children: [
            SalonBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SalonHead(tr('Ask these', 'இவற்றைக் கேளுங்கள்')),
                for (final (i, x) in _ask.where((x) => x.$3.isEmpty || x.$3 == kind).indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SizedBox(
                          width: 28,
                          child: Text('${i + 1}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: fore(_green)))),
                      Expanded(child: Text(tr(x.$1, x.$2), style: const TextStyle(fontSize: 14.5, height: 1.45))),
                    ]),
                  ),
              ]),
            ),
            if (kind == 'college') SalonBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SalonHead(tr('What the words mean', 'சொற்களின் பொருள்')),
                for (final x in [
                  (tr('Autonomous', 'தன்னாட்சி'), tr('The college sets its own syllabus and exams, but the university still gives the degree.', 'கல்லூரியே பாடத்திட்டம், தேர்வு நடத்தும்; பட்டம் பல்கலைக்கழகம் வழங்கும்.')),
                  (tr('Constituent college', 'உறுப்புக் கல்லூரி'), tr('Run by the university itself.', 'பல்கலைக்கழகமே நேரடியாக நடத்துவது.')),
                  ('NAAC', tr('Grades a whole college. A++ is the highest.', 'முழுக் கல்லூரிக்கான தரம். A++ உயர்ந்தது.')),
                  ('NBA', tr('Checks one course at a time, not the whole college.', 'ஒவ்வொரு பாடப்பிரிவாகச் சரிபார்க்கும்.')),
                  (tr('Median pay', 'நடுத்தரச் சம்பளம்'), tr('Half of those placed got more than this and half got less.', 'வேலை பெற்றவர்களில் பாதிப் பேர் இதைவிட அதிகம், பாதிப் பேர் குறைவு.')),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: '${x.$1}: ', style: const TextStyle(fontWeight: FontWeight.w900)),
                      TextSpan(text: x.$2),
                    ]), style: const TextStyle(fontSize: 14.5, height: 1.45)),
                  ),
              ]),
            ),
            SalonBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SalonHead(tr('Official sites', 'அதிகாரப்பூர்வ தளங்கள்')),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final x in _official.where((x) => x.$4.isEmpty || x.$4 == kind))
                    OutlinedButton(onPressed: () => openLink(x.$3), child: Text(tr(x.$1, x.$2))),
                ]),
              ]),
            ),
          ],
        ),
      );
}

/// Home cards: one for schools, one for colleges.
class EducationSection extends StatelessWidget {
  const EducationSection({super.key});

  Widget _card(BuildContext context, String kind, Color color, IconData icon, String title, String text) =>
      Material(
        color: color,
        borderRadius: BorderRadius.circular(26),
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => EducationScreen(kind))),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(children: [
              Icon(icon, color: salonLime, size: 34),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title,
                      style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                  Text(text, style: const TextStyle(color: Color(0xFFDDE8F2), fontSize: 13.5, height: 1.4)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white70),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => Column(children: [
          _card(context, 'school', _blue, Icons.backpack_rounded, tr('Schools', 'பள்ளிகள்'),
              tr('Results, fees, classes and reviews', 'தேர்ச்சி, கட்டணம், வகுப்புகள், விமர்சனம்')),
          const SizedBox(height: 10),
          _card(context, 'college', _green, Icons.school_rounded, tr('Colleges', 'கல்லூரிகள்'),
              tr('Engineering, arts and medical: grades and placements', 'பொறியியல், கலை, மருத்துவம்: தரம், வேலைவாய்ப்பு')),
        ]),
      );
}
