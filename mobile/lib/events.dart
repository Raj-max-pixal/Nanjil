import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show Uint8List;

import 'city_guide.dart' show FestivalsScreen;
import 'city_prefs.dart';
import 'community_photos.dart' show openSharePhoto, salonNames;
import 'compose.dart' show PhotoBox, sendPhoto;
import 'core/api_client.dart';
import 'empty_state.dart';
import 'event_photos.dart';
import 'gov_services.dart' show dial;
import 'platform/web_tools.dart';
import 'problems.dart' show townName;
import 'salons.dart'
    show SalonBox, SalonHead, SalonPage, clockOf, istNow, isoDay, monthName, niceDay, niceTime, salonChip, salonError, salonInk, salonLime, salonMuted, saySalon, weekdayName;
import 'spot_detail_screen.dart' show openLink;
import 'transit_data.dart';
import 'ui/photo_ui.dart' show PhotoFill, openPhoto;
import 'ui/auth_prompt.dart';
import 'theme.dart';

const _site = 'https://namma-kumari-web-2kf8.onrender.com';
const _plum = Color(0xFF5B1A6E);

const eventKinds = <String, (String, String, IconData)>{
  'temple': ('Temple', 'கோயில்', Icons.temple_hindu_rounded),
  'church': ('Church', 'தேவாலயம்', Icons.church_rounded),
  'mosque': ('Muslim', 'இஸ்லாமிய', Icons.mosque_rounded),
  'public': ('Public day', 'பொது நாள்', Icons.flag_rounded),
  'culture': ('Culture and music', 'கலை, இசை', Icons.theater_comedy_rounded),
  'sports': ('Sports', 'விளையாட்டு', Icons.sports_cricket_rounded),
  'market': ('Fair or exhibition', 'கண்காட்சி, சந்தை', Icons.storefront_rounded),
  'learning': ('Class or job fair', 'பயிற்சி, வேலை முகாம்', Icons.school_rounded),
  'health': ('Health camp', 'மருத்துவ முகாம்', Icons.medical_services_rounded),
  'other': ('Other', 'மற்றவை', Icons.event_rounded),
};

String eventKind(String k) =>
    tr(eventKinds[k]?.$1 ?? k, eventKinds[k]?.$2 ?? k);

DateTime _today() {
  final n = istNow();
  return DateTime(n.year, n.month, n.day);
}

class CityEvent {
  final String id, kind, basis, link, place, town, time, holiday, price, phone, status, reviewNote;
  final String _title, _titleTa, _summary, _summaryTa;
  final String? photoUrl;
  final DateTime day, end;
  final bool cancelled, mine, iGo;
  final int going;

  CityEvent.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        _title = j['title'] as String,
        _titleTa = j['title_ta'] as String? ?? '',
        _summary = j['summary'] as String? ?? '',
        _summaryTa = j['summary_ta'] as String? ?? '',
        kind = j['kind'] as String,
        basis = j['basis'] as String,
        link = j['link'] as String? ?? '',
        place = j['place'] as String? ?? '',
        town = j['town'] as String,
        time = j['time'] as String? ?? '',
        holiday = j['holiday'] as String? ?? '',
        price = j['price'] as String? ?? '',
        phone = j['phone'] as String? ?? '',
        status = j['status'] as String? ?? 'approved',
        reviewNote = j['review_note'] as String? ?? '',
        photoUrl = ApiClient.absolute(j['photo_url'] as String?),
        day = DateTime.parse(j['day'] as String),
        end = DateTime.parse(j['end_day'] as String),
        cancelled = j['cancelled'] == true,
        mine = j['mine'] == true,
        iGo = j['i_go'] == true,
        going = j['going'] as int? ?? 0;

  String get title => _titleTa.isEmpty ? _title : tr(_title, _titleTa);
  String get summary => _summaryTa.isEmpty ? _summary : tr(_summary, _summaryTa);
  /// The same festival every year. Empty for one-off events people add.
  String get series => basis == 'organiser'
      ? ''
      : id == 'suchindram-car-${day.year}'
          ? 'suchindram-margazhi'
          : id.replaceFirst(RegExp(r'-\d{4}$'), '');
  List<FestivalPhoto> get past => festivalPhotos[series] ?? const [];
  bool get several => end.isAfter(day);
  String get where => [
        if (place.isNotEmpty) place,
        town == 'Whole district' ? tr(town, 'மாவட்டம் முழுவதும்') : townName(town),
      ].join(', ');
  String get when =>
      '${several ? '${niceDay(day)} – ${niceDay(end)}' : niceDay(day)}${time.isEmpty ? '' : ', ${niceTime(time)}'}';

  /// Today, tomorrow, or how many days are left.
  String get soon {
    final n = (day.difference(_today()).inHours / 24).round();
    if (n <= 0 && !end.isBefore(_today())) {
      return several && n < 0 ? tr('On now', 'நடக்கிறது') : tr('Today', 'இன்று');
    }
    if (n < 0) return tr('Over', 'முடிந்தது');
    return n == 1 ? tr('Tomorrow', 'நாளை') : tr('In $n days', '$n நாளில்');
  }

  String get basisText => switch (basis) {
        'official' => tr('Date from the Tamil Nadu government holiday list.', 'தேதி: தமிழக அரசு விடுமுறைப் பட்டியல்.'),
        'news' => tr('Date and programme from a news report.', 'தேதி, நிகழ்ச்சி: செய்தி அறிக்கை.'),
        'calendar' => tr('Date from the yearly calendar.', 'தேதி: ஆண்டு நாட்காட்டி.'),
        'expected' => tr('Expected date only. The organiser has not announced it yet.', 'எதிர்பார்க்கும் தேதி மட்டுமே. இன்னும் அறிவிக்கப்படவில்லை.'),
        _ => tr('Added by the organiser and checked by a moderator.', 'ஏற்பாட்டாளர் சேர்த்தது; மதிப்பாய்வாளர் பார்த்தது.'),
      };

  String get _start => isoDay(day).replaceAll('-', '');
  String get _stop => isoDay(DateTime(end.year, end.month, end.day + 1)).replaceAll('-', '');

  /// A timed event takes two hours in the calendar unless it runs for days.
  (String, String) get _slot {
    if (time.isEmpty || several) return (_start, _stop);
    final from = DateTime(day.year, day.month, day.day, int.parse(time.substring(0, 2)), int.parse(time.substring(3)));
    String stamp(DateTime d) =>
        '${isoDay(d).replaceAll('-', '')}T${clockOf(d.hour * 60 + d.minute).replaceAll(':', '')}00';
    return (stamp(from), stamp(from.add(const Duration(hours: 2))));
  }

  String get googleLink => Uri.https('calendar.google.com', '/calendar/render', {
        'action': 'TEMPLATE',
        'text': title,
        'dates': '${_slot.$1}/${_slot.$2}',
        'ctz': 'Asia/Kolkata',
        'location': where,
        'details': '$summary\n$_site/?event=$id',
      }).toString();

  /// A calendar file that phones and computers understand.
  String get ics {
    String safe(String s) => s
        .replaceAll('\\', '\\\\')
        .replaceAll(';', '\\;')
        .replaceAll(',', '\\,')
        .replaceAll('\n', '\\n');
    final whole = !_slot.$1.contains('T');
    return [
      'BEGIN:VCALENDAR', 'VERSION:2.0', 'PRODID:-//Naanjil//Events//EN', 'BEGIN:VEVENT',
      'UID:$id@nammakumari', 'DTSTAMP:${_start}T000000Z',
      whole ? 'DTSTART;VALUE=DATE:${_slot.$1}' : 'DTSTART;TZID=Asia/Kolkata:${_slot.$1}',
      whole ? 'DTEND;VALUE=DATE:${_slot.$2}' : 'DTEND;TZID=Asia/Kolkata:${_slot.$2}',
      'SUMMARY:${safe(title)}', 'LOCATION:${safe(where)}',
      'DESCRIPTION:${safe('$summary $_site/?event=$id')}',
      'BEGIN:VALARM', 'ACTION:DISPLAY', 'DESCRIPTION:${safe(title)}', 'TRIGGER:-P1D', 'END:VALARM',
      'END:VEVENT', 'END:VCALENDAR', '',
    ].join('\r\n');
  }
}

Future<void> shareEvent(BuildContext context, CityEvent e) async {
  final link = '$_site/?event=${e.id}';
  final text = '${e.title}\n${e.when}\n${e.where}';
  if (await shareLink(text, link)) return;
  await Clipboard.setData(ClipboardData(text: '$text\n$link'));
  if (context.mounted) {
    saySalon(context, tr('Link copied. Paste it anywhere.', 'இணைப்பு நகலெடுக்கப்பட்டது. எங்கும் ஒட்டலாம்.'));
  }
}

class _DateBlock extends StatelessWidget {
  final CityEvent e;
  const _DateBlock(this.e);
  @override
  Widget build(BuildContext context) => Container(
        width: 64,
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
            color: e.cancelled ? const Color(0xFF6B6478) : _plum,
            borderRadius: BorderRadius.circular(18)),
        child: Column(children: [
          Text('${e.day.day}',
              style: const TextStyle(
                  color: salonLime, fontSize: 23, height: 1.1, fontWeight: FontWeight.w900)),
          Text(monthName(e.day.month),
              style: const TextStyle(
                  color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
          Text(weekdayName(e.day.weekday - 1),
              style: const TextStyle(color: Color(0xFFE9D5F2), fontSize: 12)),
        ]),
      );
}

class EventCard extends StatelessWidget {
  final CityEvent e;
  final VoidCallback? onBack;
  const EventCard(this.e, {super.key, this.onBack});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: paint(Colors.white),
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () async {
              await Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => EventScreen(e.id, preview: e)));
              onBack?.call();
            },
            child: Column(children: [
              if (e.photoUrl != null || e.past.isNotEmpty)
                SizedBox(
                  height: 130,
                  width: double.infinity,
                  child: e.photoUrl != null
                      ? Image.network(e.photoUrl!,
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink())
                      : PhotoFill(e.past.first.photo),
                ),
              Padding(
              padding: const EdgeInsets.all(13),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _DateBlock(e),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(e.title,
                        style: TextStyle(
                            fontSize: 16.5,
                            height: 1.25,
                            fontWeight: FontWeight.w900,
                            decoration: e.cancelled ? TextDecoration.lineThrough : null)),
                    const SizedBox(height: 3),
                    Text(e.where, style: TextStyle(fontSize: 13.5, color: fore(salonMuted))),
                    if (e.several || e.time.isNotEmpty)
                      Text(e.when, style: TextStyle(fontSize: 13.5, color: fore(salonMuted))),
                    const SizedBox(height: 6),
                    EventTags(e),
                  ]),
                ),
              ]),
            ),
            ]),
          ),
        ),
      );
}

class EventTags extends StatelessWidget {
  final CityEvent e;
  const EventTags(this.e, {super.key});
  @override
  Widget build(BuildContext context) => Wrap(spacing: 6, runSpacing: 6, children: [
        for (final (text, back, front) in [
          if (e.cancelled)
            (tr('Cancelled', 'ரத்தானது'), const Color(0xFFFDE4D3), const Color(0xFF8A3208))
          else
            (e.soon, const Color(0xFFC8FF4D), salonInk),
          if (e.holiday == 'state')
            (tr('Public holiday', 'அரசு விடுமுறை'), const Color(0xFFD5F5E3), const Color(0xFF0B5A35)),
          if (e.holiday == 'local')
            (tr('Local holiday', 'உள்ளூர் விடுமுறை'), const Color(0xFFD5F5E3), const Color(0xFF0B5A35)),
          if (e.basis == 'expected')
            (tr('Expected date', 'எதிர்பார்க்கும் தேதி'), const Color(0xFFFFF0C7), const Color(0xFF6B4700)),
          if (e.status == 'pending')
            (tr('Being checked', 'சரிபார்க்கப்படுகிறது'), const Color(0xFFFFF0C7), const Color(0xFF6B4700)),
          if (e.status == 'rejected')
            (tr('Not approved', 'ஏற்கப்படவில்லை'), const Color(0xFFFDE4D3), const Color(0xFF8A3208)),
          if (e.going > 0)
            (tr('${e.going} going', '${e.going} பேர் செல்கின்றனர்'), const Color(0xFFE6DFF6), const Color(0xFF3B1D6E)),
        ])
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: back, borderRadius: BorderRadius.circular(99)),
              child: Text(text,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: front))),
      ]);
}

/// Festivals, holidays and local events, soonest first.
class EventsScreen extends StatefulWidget {
  final bool mine;
  final List<CityEvent>? events;
  /// Which chip is chosen when the page opens, such as 'holiday'.
  final String filter;
  const EventsScreen({super.key, this.mine = false, this.events, this.filter = ''});
  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  late List<CityEvent>? _all = widget.events;
  late bool _mine = widget.mine;
  bool _failed = false;
  late String _filter = widget.filter;
  String _q = '';

  @override
  void initState() {
    super.initState();
    if (_all == null) _load();
  }

  Future<void> _load() async {
    final mine = _mine;
    setState(() => _failed = false);
    try {
      final rows = await ApiClient.instance.getCityEvents(mine: mine);
      if (mounted && mine == _mine) {
        setState(() => _all = rows.map(CityEvent.fromJson).toList());
      }
    } catch (_) {
      if (mounted) setState(() => _failed = _all == null);
    }
  }

  Future<void> _add() async {
    if (!await ensureSignedIn(context) || !mounted) return;
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => const AddEventScreen()));
    if (mounted) _load();
  }

  Future<void> _switch() async {
    if (!_mine && !await ensureSignedIn(context)) return;
    if (!mounted) return;
    setState(() {
      _mine = !_mine;
      _all = null;
      _filter = '';
    });
    _load();
  }

  bool _fits(CityEvent e) {
    final today = _today();
    return switch (_filter) {
      '' => true,
      'week' => e.day.isBefore(today.add(const Duration(days: 7))),
      'holiday' => e.holiday.isNotEmpty,
      'local' => e.basis == 'organiser',
      _ => e.kind == _filter,
    };
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final all = _all;
          final q = _q.toLowerCase();
          final shown = [
            for (final e in all ?? const <CityEvent>[])
              if (_fits(e) &&
                  '${e._title} ${e._titleTa} ${e.place} ${e.town}'.toLowerCase().contains(q))
                e
          ];
          String month = '';
          return SalonPage(
            title: tr('Festivals and events', 'திருவிழா, நிகழ்ச்சிகள்'),
            onRefresh: _load,
            children: [
              SalonBox(
                color: _plum,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_mine ? tr('Events you added', 'நீங்கள் சேர்த்தவை') : tr('What is coming up in Kumari', 'குமரியில் வரவிருப்பவை'),
                      style: const TextStyle(
                          color: Colors.white, fontSize: 23, height: 1.2, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text(
                      tr('Festivals, holidays and local events. Save a date to your calendar, or add your own event.',
                          'திருவிழா, விடுமுறை, உள்ளூர் நிகழ்ச்சிகள். நாட்காட்டியில் சேமிக்கலாம், உங்கள் நிகழ்ச்சியையும் சேர்க்கலாம்.'),
                      style: const TextStyle(color: Color(0xFFE9D5F2), fontSize: 14, height: 1.45)),
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton.icon(
                        style: FilledButton.styleFrom(
                            backgroundColor: brand(salonLime), foregroundColor: salonInk),
                        onPressed: _add,
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text(tr('Add an event', 'நிகழ்ச்சியைச் சேர்'))),
                    OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54)),
                        onPressed: _switch,
                        child: Text(_mine
                            ? tr('All events', 'அனைத்தும்')
                            : tr('My events', 'என் நிகழ்ச்சிகள்'))),
                  ]),
                ]),
              ),
              if (!_mine && (all ?? const []).isNotEmpty) ...[
                TextField(
                    onChanged: (v) => setState(() => _q = v.trim()),
                    decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded),
                        hintText: tr('Search festival or place', 'திருவிழா அல்லது இடம்'))),
                const SizedBox(height: 10),
                Wrap(spacing: 7, runSpacing: 7, children: [
                  for (final f in [
                    ('', tr('All', 'அனைத்தும்')),
                    ('week', tr('Next 7 days', 'அடுத்த 7 நாள்')),
                    ('holiday', tr('Holidays', 'விடுமுறை')),
                    if (all!.any((e) => e.basis == 'organiser'))
                      ('local', tr('Local events', 'உள்ளூர் நிகழ்ச்சி')),
                    for (final k in eventKinds.keys)
                      if (all.any((e) => e.kind == k)) (k, eventKind(k)),
                  ])
                    salonChip(f.$2, _filter == f.$1, () => setState(() => _filter = f.$1)),
                ]),
                const SizedBox(height: 14),
              ],
              if (_failed)
                EmptyNote(
                    icon: Icons.wifi_off_rounded,
                    title: tr('Events did not load', 'நிகழ்ச்சிகள் கிடைக்கவில்லை'),
                    body: tr('The server may be waking up. Try again in a minute.',
                        'சர்வர் தொடங்கிக்கொண்டிருக்கலாம். ஒரு நிமிடத்தில் முயலவும்.'),
                    actions: [(tr('Try again', 'மீண்டும் முயல்க'), _load)])
              else if (all == null)
                const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(child: CircularProgressIndicator()))
              else if (shown.isEmpty)
                EmptyNote(
                    icon: Icons.event_rounded,
                    title: _mine
                        ? tr('You have not added an event', 'நீங்கள் எதுவும் சேர்க்கவில்லை')
                        : tr('Nothing matches', 'பொருந்தவில்லை'),
                    body: tr('Running a festival, match, class, camp or fair? Add it free.',
                        'திருவிழா, போட்டி, பயிற்சி, முகாம், கண்காட்சி நடத்துகிறீர்களா? இலவசமாகச் சேர்க்கவும்.'),
                    actions: [(tr('Add an event', 'நிகழ்ச்சியைச் சேர்'), _add)])
              else
                for (final e in shown) ...[
                  if (month != (month = '${monthName(e.day.month)} ${e.day.year}')) ...[
                    const SizedBox(height: 4),
                    SalonHead(month),
                  ],
                  EventCard(e, onBack: _load),
                ],
              if (!_mine)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                      onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const FestivalsScreen())),
                      child: Text(tr('Every yearly festival, by season', 'ஆண்டுத் திருவிழாக்கள், பருவ வாரியாக'))),
                ),
              Text(
                  tr('Dates were checked on 23 Dec 2026 and can change. Confirm with the temple, church, mosque or organiser before you travel.',
                      'தேதிகள் 23 டிச 2026 அன்று பார்க்கப்பட்டன; மாறலாம். பயணத்துக்கு முன் கோயில், தேவாலயம், பள்ளிவாசல் அல்லது ஏற்பாட்டாளரிடம் உறுதி செய்யவும்.'),
                  style: TextStyle(fontSize: 12.5, height: 1.5, color: fore(salonMuted))),
            ],
          );
        },
      );
}

class EventScreen extends StatefulWidget {
  final String id;
  final CityEvent? preview, loaded;
  const EventScreen(this.id, {super.key, this.preview, this.loaded});
  @override
  State<EventScreen> createState() => _EventScreenState();
}

class _EventScreenState extends State<EventScreen> {
  late CityEvent? _e = widget.loaded ?? widget.preview;
  bool _busy = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    if (widget.loaded == null) _load();
  }

  Future<void> _run(Future<Map<String, dynamic>> Function() work, {bool first = false}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final next = CityEvent.fromJson(await work());
      if (mounted) setState(() => _e = next);
    } catch (e) {
      if (mounted) {
        first && _e == null
            ? setState(() => _error = salonError(e))
            : saySalon(context, salonError(e));
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _load() => _run(() => ApiClient.instance.getCityEvent(widget.id), first: true);

  Future<void> _go(CityEvent e) async {
    if (!await ensureSignedIn(context) || !mounted) return;
    await _run(() => ApiClient.instance.goToEvent(e.id, !e.iGo));
  }

  Future<bool> _sure(String title, String yes) async =>
      await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
                title: Text(title),
                content: Text(tr('This cannot be undone.', 'இதைத் திரும்பப் பெற முடியாது.')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: Text(tr('Go back', 'திரும்பு'))),
                  FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(yes)),
                ],
              )) ==
      true;

  Future<void> _delete(CityEvent e) async {
    if (!await _sure(tr('Delete this event?', 'நிகழ்ச்சியை நீக்கவா?'), tr('Delete event', 'நீக்கு')) || !mounted) return;
    try {
      await ApiClient.instance.deleteCityEvent(e.id);
      if (mounted) Navigator.pop(context);
    } catch (x) {
      if (mounted) saySalon(context, salonError(x));
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final e = _e;
          return SalonPage(
            title: tr('Event', 'நிகழ்ச்சி'),
            onRefresh: _load,
            children: [
              if (_error.isNotEmpty)
                EmptyNote(
                    icon: Icons.info_outline_rounded,
                    title: tr('This did not load', 'கிடைக்கவில்லை'),
                    body: _error,
                    actions: [(tr('Try again', 'மீண்டும் முயல்க'), _load)])
              else if (e == null)
                const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()))
              else ..._content(e),
            ],
          );
        },
      );

  List<Widget> _content(CityEvent e) {
    final live = e.status == 'approved' && !e.cancelled && !e.end.isBefore(_today());
    return [
      if (e.photoUrl != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Image.network(e.photoUrl!,
                height: 280,
                width: double.infinity,
                fit: BoxFit.cover,
                semanticLabel: e.title,
                errorBuilder: (_, __, ___) => const SizedBox.shrink()),
          ),
        ),
      SalonBox(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          EventTags(e),
          const SizedBox(height: 10),
          Text(e.title,
              style: const TextStyle(fontSize: 24, height: 1.2, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          for (final (icon, text) in [
            (Icons.schedule_rounded, e.when),
            (Icons.place_rounded, e.where),
            (eventKinds[e.kind]?.$3 ?? Icons.event_rounded, eventKind(e.kind)),
            if (e.price.isNotEmpty) (Icons.confirmation_number_outlined, e.price),
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, size: 20, color: fore(_plum)),
                const SizedBox(width: 10),
                Expanded(child: Text(text, style: const TextStyle(fontSize: 15.5, height: 1.35))),
              ]),
            ),
          if (e.summary.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(e.summary, style: const TextStyle(fontSize: 15, height: 1.5)),
          ],
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (live)
              FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: e.iGo ? salonInk : brand(salonLime),
                      foregroundColor: e.iGo ? salonLime : salonInk),
                  onPressed: _busy ? null : () => _go(e),
                  icon: Icon(e.iGo ? Icons.check_circle_rounded : Icons.celebration_rounded, size: 18),
                  label: Text(e.iGo ? tr('You are going', 'நீங்கள் செல்கிறீர்கள்') : tr('I am going', 'நான் செல்கிறேன்'))),
            if (e.status == 'approved')
              OutlinedButton.icon(
                  onPressed: () => shareEvent(context, e),
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: Text(tr('Share', 'பகிர்'))),
            if (e.place.isNotEmpty)
              OutlinedButton.icon(
                  onPressed: () => openLink(
                      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('${e.place}, ${e.town == 'Whole district' ? '' : '${e.town}, '}Kanyakumari district')}'),
                  icon: const Icon(Icons.directions_rounded, size: 18),
                  label: Text(tr('Map', 'வரைபடம்'))),
            if (e.phone.isNotEmpty)
              OutlinedButton.icon(
                  onPressed: () => dial(e.phone),
                  icon: const Icon(Icons.call_rounded, size: 18),
                  label: Text(tr('Call ${e.phone}', 'அழை ${e.phone}'))),
          ]),
        ]),
      ),
      if (e.series.isNotEmpty) PastPhotos(e),
      if (live)
        SalonBox(
          color: const Color(0xFFE6DFF6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SalonHead(tr('Do not miss it', 'மறக்காதீர்கள்')),
            Text(tr('Save it to your calendar and your phone will remind you.', 'நாட்காட்டியில் சேமித்தால் போன் நினைவூட்டும்.'),
                style: const TextStyle(fontSize: 14, height: 1.45)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.icon(
                  onPressed: () => openLink(e.googleLink),
                  icon: const Icon(Icons.event_available_rounded, size: 18),
                  label: const Text('Google Calendar')),
              OutlinedButton(
                  onPressed: () {
                    final ok = downloadBytes(Uint8List.fromList(utf8.encode(e.ics)),
                        'text/calendar', 'event-${isoDay(e.day)}.ics');
                    if (!ok) openLink(e.googleLink);
                  },
                  child: Text(tr('iPhone or other calendar', 'ஐபோன், பிற நாட்காட்டி'))),
            ]),
          ]),
        ),
      SalonBox(
        color: e.basis == 'expected' ? const Color(0xFFFFF0C7) : Colors.white,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${e.basisText} ${tr('Plans can change, so confirm before you travel.', 'திட்டம் மாறலாம்; பயணத்துக்கு முன் உறுதி செய்யவும்.')}',
              style: const TextStyle(fontSize: 14, height: 1.5)),
          if (e.link.isNotEmpty)
            TextButton(
                onPressed: () => openLink(e.link),
                child: Text(e.basis == 'organiser'
                    ? tr('Open the organiser\'s link', 'ஏற்பாட்டாளர் இணைப்பு')
                    : tr('See where this is from', 'ஆதாரத்தைப் பார்'))),
        ]),
      ),
      if (e.mine)
        SalonBox(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SalonHead(tr('Your event', 'உங்கள் நிகழ்ச்சி')),
            if (e.status == 'rejected')
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(tr('Not approved: ${e.reviewNote}', 'ஏற்கப்படவில்லை: ${e.reviewNote}'),
                    style: const TextStyle(fontSize: 14.5, height: 1.45)),
              ),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (live)
                OutlinedButton(
                    onPressed: () async {
                      if (await _sure(tr('Cancel this event?', 'நிகழ்ச்சியை ரத்து செய்யவா?'), tr('Cancel event', 'ரத்து செய்'))) {
                        await _run(() => ApiClient.instance.cancelCityEvent(e.id));
                      }
                    },
                    child: Text(tr('Cancel event', 'ரத்து செய்'))),
              TextButton(onPressed: () => _delete(e), child: Text(tr('Delete event', 'நீக்கு'))),
            ]),
          ]),
        ),
    ];
  }
}

/// Photos from past years: freely licensed ones, and those people share here.
class PastPhotos extends StatefulWidget {
  final CityEvent e;
  final List<CommunityPhoto>? shared;
  const PastPhotos(this.e, {super.key, this.shared});
  @override
  State<PastPhotos> createState() => _PastPhotosState();
}

class _PastPhotosState extends State<PastPhotos> {
  late List<CommunityPhoto> _shared = widget.shared ?? const [];
  String get _target => 'fest:${widget.e.series}';

  @override
  void initState() {
    super.initState();
    if (widget.shared == null) _load();
  }

  Future<void> _load() async {
    try {
      final rows = await ApiClient.instance.getSpotPhotos(spotId: _target);
      if (mounted) setState(() => _shared = rows);
    } catch (_) {
      // The other photos still show.
    }
  }

  Future<void> _add() async {
    salonNames[_target] = widget.e.title;
    await openSharePhoto(context, spotId: _target);
    if (mounted) _load();
  }

  void _open(CommunityPhoto p) => showDialog<void>(
      context: context,
      builder: (c) => Dialog(
            backgroundColor: Colors.black,
            clipBehavior: Clip.antiAlias,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Flexible(
                  child: InteractiveViewer(
                      child: Image.network(p.url(),
                          semanticLabel: p.caption,
                          errorBuilder: (_, __, ___) => const SizedBox(height: 120)))),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                    '${p.caption.isEmpty ? '' : '${p.caption}\n'}${tr('Photo: ${p.name}', 'படம்: ${p.name}')}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4)),
              ),
              TextButton(
                  style: TextButton.styleFrom(foregroundColor: salonLime),
                  onPressed: () => Navigator.pop(c),
                  child: Text(tr('Close', 'மூடு'))),
            ]),
          ));

  Widget _tile(Widget image, String caption, String credit, VoidCallback tap) =>
      SizedBox(
        width: 250,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: tap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(height: 165, width: 250, child: image)),
            const SizedBox(height: 7),
            if (caption.isNotEmpty)
              Text(caption,
                  style: const TextStyle(fontSize: 14, height: 1.35, fontWeight: FontWeight.w800)),
            Text(credit, style: TextStyle(fontSize: 12.5, color: fore(salonMuted))),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final free = widget.e.past;
    final all = [for (final f in free) f.photo];
    final none = _shared.isEmpty && !free.any((f) => f.festival);
    return SalonBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SalonHead(tr('Photos from past years', 'முந்தைய ஆண்டுகளின் படங்கள்')),
        if (none)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
                tr('We have no festival photos yet. Did you take some in an earlier year? Be the first to share.',
                    'இன்னும் திருவிழாப் படங்கள் இல்லை. முந்தைய ஆண்டில் எடுத்தீர்களா? முதலில் பகிருங்கள்.'),
                style: TextStyle(fontSize: 14, height: 1.45, color: fore(salonMuted))),
          ),
        if (_shared.isNotEmpty || free.isNotEmpty) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
              for (final p in _shared)
                _tile(
                    Image.network(p.url(thumb: true),
                        fit: BoxFit.cover,
                        semanticLabel: p.caption,
                        errorBuilder: (_, __, ___) =>
                            ColoredBox(color: paint(Color(0xFFE6DFF6)))),
                    p.caption,
                    tr('Photo: ${p.name}', 'படம்: ${p.name}'),
                    () => _open(p)),
              for (final (i, f) in free.indexed)
                _tile(PhotoFill(f.photo), f.caption, tr('Photo: ${f.photo.credit}', 'படம்: ${f.photo.credit}'),
                    () => openPhoto(context, all, i)),
            ]),
          ),
          const SizedBox(height: 12),
        ],
        FilledButton.icon(
            onPressed: _add,
            icon: const Icon(Icons.add_a_photo_rounded, size: 18),
            label: Text(tr('Add your photo from any year', 'எந்த ஆண்டின் படத்தையும் சேர்'))),
        const SizedBox(height: 6),
        Text(tr('Share only photos you took. Each one is checked before it shows.', 'நீங்கள் எடுத்த படங்களை மட்டும் பகிரவும். ஒவ்வொன்றும் சரிபார்த்த பின் தோன்றும்.'),
            style: TextStyle(fontSize: 13, height: 1.4, color: fore(salonMuted))),
      ]),
    );
  }
}

class AddEventScreen extends StatefulWidget {
  const AddEventScreen({super.key});
  @override
  State<AddEventScreen> createState() => _AddEventScreenState();
}

class _AddEventScreenState extends State<AddEventScreen> {
  final _title = TextEditingController(), _place = TextEditingController(), _what = TextEditingController();
  final _price = TextEditingController(), _phone = TextEditingController(), _link = TextEditingController();
  String _kind = '', _town = transitTowns.first.name, _time = '', _error = '';
  DateTime? _from, _to;
  Uint8List? _photo;
  bool _own = false, _busy = false;

  @override
  void dispose() {
    for (final c in [_title, _place, _what, _price, _phone, _link]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _dates() async {
    final first = _today();
    final r = await showDateRangePicker(
        context: context,
        firstDate: first,
        lastDate: first.add(const Duration(days: 365)),
        initialDateRange: _from == null ? null : DateTimeRange(start: _from!, end: _to!));
    if (r != null && mounted) {
      setState(() {
        _from = r.start;
        _to = r.end;
      });
    }
  }

  Future<void> _clock() async {
    final t = await showTimePicker(
        context: context, initialTime: const TimeOfDay(hour: 10, minute: 0));
    if (t != null && mounted) setState(() => _time = clockOf(t.hour * 60 + t.minute));
  }

  Future<void> _send() async {
    final problem = _kind.isEmpty
        ? tr('Choose what kind of event it is.', 'எந்த வகை நிகழ்ச்சி எனத் தேர்ந்தெடுக்கவும்.')
        : _title.text.trim().length < 4
            ? tr('Enter the name of the event.', 'நிகழ்ச்சியின் பெயரை எழுதவும்.')
            : _from == null
                ? tr('Choose the date.', 'தேதியைத் தேர்ந்தெடுக்கவும்.')
                : _place.text.trim().length < 3
                    ? tr('Enter the place.', 'இடத்தை எழுதவும்.')
                    : _what.text.trim().length < 10
                        ? tr('Write a little about it, at least 10 letters.', 'குறைந்தது 10 எழுத்துகளில் விவரம் எழுதவும்.')
                        : _photo != null && !_own
                            ? tr('Confirm that you took this photo.', 'இது நீங்கள் எடுத்த படம் என உறுதி செய்யவும்.')
                            : '';
    setState(() => _error = problem);
    if (problem.isNotEmpty) return;
    if (!await ensureSignedIn(context) || !mounted) return;
    setState(() => _busy = true);
    final link = _link.text.trim();
    try {
      final made = await ApiClient.instance.addCityEvent({
        'title': _title.text.trim(),
        'kind': _kind,
        'place': _place.text.trim(),
        'town': _town,
        'summary': _what.text.trim(),
        'day': isoDay(_from!),
        'end_day': isoDay(_to!),
        'time': _time,
        'price': _price.text.trim(),
        'phone': _phone.text.trim(),
        'link': link.isEmpty || link.startsWith('http') ? link : 'https://$link',
      });
      final note = await sendPhoto('event:${made['id']}', _title.text.trim(), _photo);
      if (!mounted) return;
      saySalon(context, '${tr('Sent. It is public after a quick check.', 'அனுப்பப்பட்டது. சரிபார்த்த பின் பொதுவில் வரும்.')}$note');
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) => EventScreen('${made['id']}', loaded: CityEvent.fromJson(made))));
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = salonError(e);
        });
      }
    }
  }

  Widget _field(TextEditingController c, String label, {int max = 160, int lines = 1, TextInputType? type}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
            controller: c,
            maxLength: max,
            minLines: lines,
            maxLines: lines == 1 ? 1 : lines + 4,
            keyboardType: type,
            decoration: InputDecoration(labelText: label, counterText: '')),
      );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => SalonPage(
          title: tr('Add an event', 'நிகழ்ச்சியைச் சேர்'),
          children: [
            SalonHead(tr('What kind of event?', 'எந்த வகை நிகழ்ச்சி?')),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final k in eventKinds.keys)
                if (k != 'public')
                  salonChip(eventKind(k), _kind == k, () => setState(() => _kind = k)),
            ]),
            const SizedBox(height: 16),
            _field(_title, tr('Name of the event', 'நிகழ்ச்சியின் பெயர்'), max: 140),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(
                  onPressed: _dates,
                  icon: const Icon(Icons.date_range_rounded, size: 18),
                  label: Text(_from == null
                      ? tr('Choose the date', 'தேதி தேர்வு')
                      : _from == _to
                          ? niceDay(_from!)
                          : '${niceDay(_from!)} – ${niceDay(_to!)}')),
              OutlinedButton.icon(
                  onPressed: _clock,
                  icon: const Icon(Icons.schedule_rounded, size: 18),
                  label: Text(_time.isEmpty ? tr('Start time (optional)', 'தொடங்கும் நேரம் (விருப்பம்)') : niceTime(_time))),
            ]),
            const SizedBox(height: 14),
            _field(_place, tr('Place, such as a hall or ground', 'இடம், எ.கா. மண்டபம், மைதானம்')),
            DropdownButtonFormField<String>(
              value: _town,
              isExpanded: true,
              decoration: InputDecoration(labelText: tr('Nearest town', 'அருகிலுள்ள ஊர்')),
              items: [
                for (final t in transitTowns)
                  DropdownMenuItem(value: t.name, child: Text(tr(t.name, t.ta))),
              ],
              onChanged: (v) => setState(() => _town = v ?? _town),
            ),
            const SizedBox(height: 12),
            _field(_what, tr('What happens there?', 'அங்கே என்ன நடக்கும்?'), max: 1200, lines: 3),
            _field(_price, tr('Entry, such as Free or ₹50 (optional)', 'நுழைவு, எ.கா. இலவசம், ₹50 (விருப்பம்)'), max: 60),
            _field(_phone, tr('Contact number, everyone can see it (optional)', 'தொடர்பு எண், அனைவருக்கும் தெரியும் (விருப்பம்)'), max: 20, type: TextInputType.phone),
            _field(_link, tr('Website or ticket link (optional)', 'இணையதளம், டிக்கெட் இணைப்பு (விருப்பம்)'), max: 280, type: TextInputType.url),
            PhotoBox(
                bytes: _photo,
                confirmed: _own,
                enabled: !_busy,
                onChanged: (b, ok) => setState(() {
                      _photo = b;
                      _own = ok;
                    })),
            const SizedBox(height: 12),
            Text(tr('A moderator checks every event before it is public.', 'ஒவ்வொரு நிகழ்ச்சியும் பொதுவில் வரும் முன் சரிபார்க்கப்படும்.'),
                style: TextStyle(fontSize: 13, color: fore(salonMuted))),
            if (_error.isNotEmpty)
              Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(_error,
                      style: TextStyle(
                          fontSize: 14.5, fontWeight: FontWeight.w700, color: fore(Color(0xFFB91C1C))))),
            const SizedBox(height: 14),
            FilledButton(
                onPressed: _busy ? null : _send,
                child: Text(_busy ? tr('Sending…', 'அனுப்புகிறது…') : tr('Send for a check', 'சரிபார்க்க அனுப்பு'))),
          ],
        ),
      );
}

/// Moderators check events people add.
class ReviewEventsScreen extends StatefulWidget {
  const ReviewEventsScreen({super.key});
  @override
  State<ReviewEventsScreen> createState() => _ReviewEventsScreenState();
}

class _ReviewEventsScreenState extends State<ReviewEventsScreen> {
  List<CityEvent>? _rows;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = '');
    try {
      final rows = await ApiClient.instance.getPendingEvents();
      if (mounted) setState(() => _rows = rows.map(CityEvent.fromJson).toList());
    } catch (e) {
      if (mounted) setState(() => _error = salonError(e));
    }
  }

  Future<void> _decide(CityEvent e, bool approve) async {
    String? note;
    if (!approve) {
      note = await showDialog<String>(
          context: context,
          builder: (c) => SimpleDialog(title: Text(tr('Why?', 'ஏன்?')), children: [
                for (final r in const [
                  'We could not confirm this event',
                  'The date, time or place is not clear',
                  'This is an advertisement, not an event',
                  'This event is already listed',
                ])
                  SimpleDialogOption(onPressed: () => Navigator.pop(c, r), child: Text(r)),
              ]));
      if (note == null) return;
    }
    try {
      await ApiClient.instance.decideEvent(e.id, approve, note);
    } catch (x) {
      if (mounted) saySalon(context, salonError(x));
    }
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) =>
      SalonPage(title: tr('Review events', 'நிகழ்வுகளைச் சரிபார்'), onRefresh: _load, children: [
        if (_error.isNotEmpty)
          EmptyNote(
              icon: Icons.wifi_off_rounded,
              title: tr('This did not load', 'இது ஏற்றப்படவில்லை'),
              body: _error,
              actions: [('Try again', _load)])
        else if (_rows == null)
          const Center(child: CircularProgressIndicator())
        else if (_rows!.isEmpty)
          EmptyNote(
              icon: Icons.fact_check_rounded,
              title: tr('Nothing is waiting', 'காத்திருப்பவை எதுவும் இல்லை'),
              body: tr('Events that people add show here first.', 'மக்கள் சேர்க்கும் நிகழ்வுகள் முதலில் இங்கே தெரியும்.'))
        else
          for (final e in _rows!)
            SalonBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SalonHead(e.title),
                Text(
                    '${eventKind(e.kind)}\n${e.when}\n${e.where}${e.price.isEmpty ? '' : '\n${e.price}'}${e.phone.isEmpty ? '' : '\n${e.phone}'}${e.link.isEmpty ? '' : '\n${e.link}'}\n\n${e.summary}',
                    style: const TextStyle(fontSize: 14.5, height: 1.5)),
                const SizedBox(height: 8),
                Text(tr('Call the organiser or check the link before you approve.', 'ஒப்புதல் தரும் முன் ஏற்பாட்டாளரை அழைக்கவும் அல்லது இணைப்பைப் பார்க்கவும்.'),
                    style: TextStyle(
                        fontSize: 13.5, fontWeight: FontWeight.w700, color: fore(Color(0xFF8A3208)))),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton(onPressed: () => _decide(e, true), child: Text(tr('Approve', 'ஒப்புதல்'))),
                  OutlinedButton(onPressed: () => _decide(e, false), child: Text(tr('Reject', 'நிராகரி'))),
                ]),
              ]),
            ),
      ]);
}

/// Home panel with the next few dates.
class EventsSection extends StatefulWidget {
  final List<CityEvent>? events;
  const EventsSection({super.key, this.events});
  @override
  State<EventsSection> createState() => _EventsSectionState();
}

class _EventsSectionState extends State<EventsSection> {
  static List<CityEvent>? _last;
  late List<CityEvent>? _events = widget.events ?? _last;

  @override
  void initState() {
    super.initState();
    if (widget.events == null) _load();
  }

  Future<void> _load() async {
    try {
      final rows = await ApiClient.instance.getCityEvents();
      _last = rows.map(CityEvent.fromJson).toList();
      if (mounted) setState(() => _events = _last);
    } catch (_) {
      // The button below still works.
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final next = [
            for (final e in _events ?? const <CityEvent>[])
              if (!e.cancelled) e
          ].take(3);
          return Material(
            color: _plum,
            borderRadius: BorderRadius.circular(30),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('Festivals and events', 'திருவிழா, நிகழ்ச்சிகள்'),
                      style: const TextStyle(
                          color: Colors.white, fontSize: 22, height: 1.25, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  if (next.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(tr('See what is coming up, or add your own event.', 'வரவிருப்பவற்றைப் பார்க்கவும், உங்கள் நிகழ்ச்சியைச் சேர்க்கவும்.'),
                          style: const TextStyle(color: Color(0xFFE9D5F2), fontSize: 14)),
                    ),
                  for (final e in next) EventCard(e),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: brand(salonLime), foregroundColor: salonInk),
                        onPressed: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const EventsScreen())),
                        child: Text(tr('See all events', 'அனைத்தும் பார்'))),
                  ]),
                ]),
              ),
            ),
          );
        },
      );
}
