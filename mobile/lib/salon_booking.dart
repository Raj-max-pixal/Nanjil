import 'package:flutter/material.dart';

import 'alerts.dart';
import 'city_prefs.dart';
import 'core/api_client.dart';
import 'empty_state.dart';
import 'gov_services.dart' show dial;
import 'salons.dart';
import 'shops.dart';
import 'travel.dart' show TravelScreen;
import 'spot_detail_screen.dart' show openLink;
import 'ui/auth_prompt.dart';
import 'theme.dart';

class SalonBooking {
  final String kind;

  /// Name, price and quantity of each thing ordered from a shop.
  final List<(String, int, int)> items;
  final String id, salonId, salonName, salonPhone, address;
  final String service, time, customer, customerPhone, note, status, reason;
  final double? lat, lng;
  final int price, minutes;
  final DateTime day;

  /// The last day of a stay or rental.
  final DateTime? endDay;
  final bool past;

  SalonBooking.fromJson(Map<String, dynamic> j)
      : kind = j['kind'] as String? ?? 'salon',
        items = [
          for (final i in j['items'] as List<dynamic>? ?? const [])
            ('${(i as Map)['name']}', i['price'] as int, i['quantity'] as int)
        ],
        id = j['id'] as String,
        salonId = j['salon_id'] as String,
        salonName = j['salon_name'] as String,
        salonPhone = j['salon_phone'] as String,
        address = j['address'] as String,
        lat = (j['latitude'] as num?)?.toDouble(),
        lng = (j['longitude'] as num?)?.toDouble(),
        service = j['service_name'] as String,
        price = j['price'] as int,
        minutes = j['minutes'] as int,
        day = DateTime.parse(j['day'] as String),
        endDay = DateTime.tryParse(j['end_day'] as String? ?? ''),
        time = j['time'] as String,
        customer = j['customer_name'] as String,
        customerPhone = j['customer_phone'] as String,
        note = j['note'] as String,
        status = j['status'] as String,
        reason = j['reason'] as String,
        past = j['past'] as bool;

  bool get isOrder => items.isNotEmpty;
  bool get active =>
      status == 'requested' || status == 'confirmed' || status == 'ready';

  /// What was booked, or each thing that was ordered.
  String get what => isOrder
      ? '${[for (final i in items) '${i.$3} × ${i.$1}, ₹${i.$2 * i.$3}'].join('\n')}\n${tr('Total ₹$price', 'மொத்தம் ₹$price')}'
      : '$service, ₹$price';
  bool get started => !day
      .add(Duration(minutes: minuteOf(time)))
      .isAfter(DateTime.parse(istNow().toIso8601String().replaceFirst('Z', '')));
  bool get isRent => endDay != null;

  /// A home cook shares the address only after accepting.
  bool get hidden => kind == 'homefood' && salonPhone.isEmpty;
  String get when => isRent
      ? tr('${niceDay(day)}, ${niceTime(time)}, to ${niceDay(endDay!)}',
          '${niceDay(day)}, ${niceTime(time)} முதல் ${niceDay(endDay!)} வரை')
      : '${niceDay(day)}, ${niceTime(time)}';
}

bool isMobile(String phone) => RegExp(r'^[6-9]\d{9}$').hasMatch(phone);

(String, Color, Color) bookingState(SalonBooking b) => switch (b.status) {
      'requested' when b.past => (tr('Not answered', 'பதில் இல்லை'), const Color(0xFFECE8F4), const Color(0xFF4B4458)),
      'ready' => (tr('Ready to collect', 'வாங்கத் தயார்'), const Color(0xFFC8FF4D), const Color(0xFF17121F)),
      'requested' => (tr('Waiting for their answer', 'பதிலுக்காகக் காத்திருக்கிறது'), const Color(0xFFFFF0C7), const Color(0xFF6B4700)),
      'confirmed' => (tr('Confirmed', 'உறுதியானது'), const Color(0xFFD5F5E3), const Color(0xFF0B5A35)),
      'declined' => (tr('Declined', 'ஏற்கப்படவில்லை'), const Color(0xFFFDE4D3), const Color(0xFF8A3208)),
      'cancelled' => (tr('Cancelled', 'ரத்தானது'), const Color(0xFFFDE4D3), const Color(0xFF8A3208)),
      'no_show' => (b.isOrder ? tr('Not collected', 'வாங்கவில்லை') : tr('Did not come', 'வரவில்லை'), const Color(0xFFECE8F4), const Color(0xFF4B4458)),
      _ => (tr('Done', 'முடிந்தது'), const Color(0xFFDDEEFF), const Color(0xFF0B4A80)),
    };

class BookingTag extends StatelessWidget {
  final SalonBooking b;
  const BookingTag(this.b, {super.key});
  @override
  Widget build(BuildContext context) {
    final (label, back, front) = bookingState(b);
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration:
            BoxDecoration(color: back, borderRadius: BorderRadius.circular(99)),
        child: Text(label,
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w800, color: front)));
  }
}

/// Two weeks of days to choose from.
class DayStrip extends StatelessWidget {
  final DateTime selected;
  final List<(String, String)?>? hours;
  final ValueChanged<DateTime> onChanged;
  final int days;
  const DayStrip(
      {super.key,
      this.days = 14,
      required this.selected,
      required this.onChanged,
      this.hours});

  @override
  Widget build(BuildContext context) {
    final now = istNow();
    final first = DateTime(now.year, now.month, now.day);
    return SizedBox(
      height: 20 + 34 * MediaQuery.textScalerOf(context).scale(1),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: days,
        separatorBuilder: (_, __) => const SizedBox(width: 7),
        itemBuilder: (_, i) {
          final d = DateTime(first.year, first.month, first.day + i);
          final shut = hours != null && hours![d.weekday - 1] == null;
          return salonChip(
              i == 0
                  ? tr('Today', 'இன்று')
                  : i == 1
                      ? tr('Tomorrow', 'நாளை')
                      : niceDay(d),
              d == selected,
              shut ? null : () => onChanged(d));
        },
      ),
    );
  }
}

DateTime firstOpenDay(List<(String, String)?>? hours) {
  final now = istNow();
  final today = DateTime(now.year, now.month, now.day);
  if (hours == null) return today;
  for (var i = 0; i < 7; i++) {
    final d = DateTime(today.year, today.month, today.day + i);
    final h = hours[d.weekday - 1];
    if (h == null) continue;
    if (i > 0 || clockOf(now.hour * 60 + now.minute + 60 > 1439 ? 1439 : now.hour * 60 + now.minute + 60).compareTo(h.$2) < 0) {
      return d;
    }
  }
  return today;
}

/// Books a real, free time with a salon whose owner has joined.
class BookSalonScreen extends StatefulWidget {
  final Salon salon;
  final String? serviceId;
  const BookSalonScreen(this.salon, {super.key, this.serviceId});
  @override
  State<BookSalonScreen> createState() => _BookSalonScreenState();
}

class _BookSalonScreenState extends State<BookSalonScreen> {
  late Salon _salon = widget.salon;
  late String? _service = widget.serviceId;
  late DateTime _day = firstOpenDay(widget.salon.hours);
  String? _time;
  List<(String, bool)>? _slots;
  bool _closed = false, _slotsFailed = false, _busy = false, _failed = false;
  int _ask = 0;
  String _error = '';
  final _name = TextEditingController(),
      _phone = TextEditingController(),
      _note = TextEditingController();

  @override
  void initState() {
    super.initState();
    _name.text = ApiClient.instance.currentUser?.fullName ?? '';
    ApiClient.instance.readMyPhone().then((p) {
      if (mounted && _phone.text.isEmpty) _phone.text = p;
    }, onError: (_) {});
    // The list does not carry prices, so read the whole salon.
    if (_salon.services.isEmpty) {
      _loadSalon();
    } else {
      _start();
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _loadSalon() async {
    setState(() => _failed = false);
    try {
      final s = Salon.fromJson(await ApiClient.instance.getSalon(_salon.id));
      if (!mounted) return;
      setState(() => _salon = s);
      _start();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _start() {
    if (!_salon.services.any((s) => s.id == _service)) {
      _service = _salon.services.firstOrNull?.id;
    }
    _loadSlots();
  }

  Future<void> _loadSlots() async {
    final service = _service;
    if (service == null) return;
    final ask = ++_ask;
    setState(() {
      _slots = null;
      _slotsFailed = false;
    });
    try {
      final r = await ApiClient.instance
          .getSalonSlots(_salon.id, service, isoDay(_day));
      if (!mounted || ask != _ask) return;
      setState(() {
        _closed = r['closed'] as bool;
        _slots = [
          for (final s in r['slots'] as List<dynamic>)
            ('${(s as Map)['time']}', s['free'] == true)
        ];
        if (!_slots!.any((s) => s.$1 == _time && s.$2)) _time = null;
      });
    } catch (_) {
      if (mounted && ask == _ask) setState(() => _slotsFailed = true);
    }
  }

  Future<void> _book() async {
    final phone = _phone.text.replaceAll(RegExp(r'\D'), '');
    final ten = phone.length == 12 && phone.startsWith('91') ? phone.substring(2) : phone;
    final problem = _time == null
        ? tr('Choose a time.', 'நேரத்தைத் தேர்ந்தெடுக்கவும்.')
        : _name.text.trim().length < 2
            ? tr('Enter your name.', 'உங்கள் பெயரை எழுதவும்.')
            : !isMobile(ten)
                ? tr('Enter a 10-digit mobile number.', '10 இலக்க கைப்பேசி எண்ணை எழுதவும்.')
                : '';
    setState(() => _error = problem);
    if (problem.isNotEmpty) return;
    if (!await ensureSignedIn(context) || !mounted) return;
    setState(() => _busy = true);
    try {
      final b = SalonBooking.fromJson(
          await ApiClient.instance.bookSalon(_salon.id, {
        'service_id': _service,
        'day': isoDay(_day),
        'time': _time,
        'name': _name.text.trim(),
        'phone': ten,
        'note': _note.text.trim(),
      }));
      ApiClient.instance.writeMyPhone(ten).then((_) {}, onError: (_) {});
      if (!mounted) return;
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => BookingDoneScreen(b)));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = salonError(e);
      });
      _loadSlots(); // someone else may have taken the time
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final chosen =
              _salon.services.where((s) => s.id == _service).firstOrNull;
          return SalonPage(
            title: tr('Book a time', 'நேரம் பதிவு'),
            children: _salon.services.isEmpty
                ? [
                    if (_failed)
                      EmptyNote(
                          icon: Icons.wifi_off_rounded,
                          title: tr('Prices did not load', 'விலைகள் கிடைக்கவில்லை'),
                          body: tr('Check your connection and try again.',
                              'இணைப்பைப் பார்த்து மீண்டும் முயலவும்.'),
                          actions: [(tr('Try again', 'மீண்டும் முயல்க'), _loadSalon)])
                    else
                      const Padding(
                          padding: EdgeInsets.all(40),
                          child: Center(child: CircularProgressIndicator())),
                  ]
                : [
                    Text(_salon.name,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w900)),
                    Text(_salon.address,
                        style: const TextStyle(
                            fontSize: 14, height: 1.45, color: salonMuted)),
                    const SizedBox(height: 18),
                    SalonHead(tr('Service', 'சேவை')),
                    for (final s in _salon.services)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: s.id == _service ? salonInk : paint(Colors.white),
                          borderRadius: BorderRadius.circular(18),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () {
                              setState(() => _service = s.id);
                              _loadSlots();
                            },
                            child: Semantics(
                              selected: s.id == _service,
                              child: Padding(
                                padding: const EdgeInsets.all(15),
                                child: Row(children: [
                                  Expanded(
                                      child: Text(
                                          '${s.name}\n${tr('${s.minutes} min', '${s.minutes} நிமிடம்')}',
                                          style: TextStyle(
                                              fontSize: 15,
                                              height: 1.4,
                                              fontWeight: FontWeight.w800,
                                              color: s.id == _service
                                                  ? Colors.white
                                                  : fore(salonInk)))),
                                  Text('₹${s.price}',
                                      style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w900,
                                          color: s.id == _service
                                              ? salonLime
                                              : salonInk)),
                                ]),
                              ),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    SalonHead(tr('Day', 'நாள்')),
                    DayStrip(
                        selected: _day,
                        hours: _salon.hours,
                        onChanged: (d) {
                          setState(() => _day = d);
                          _loadSlots();
                        }),
                    const SizedBox(height: 18),
                    SalonHead(tr('Time', 'நேரம்')),
                    _times(),
                    const SizedBox(height: 18),
                    SalonHead(tr('Your details', 'உங்கள் விவரம்')),
                    TextField(
                        controller: _name,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(labelText: tr('Name', 'பெயர்'))),
                    const SizedBox(height: 10),
                    TextField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                            labelText: tr('Mobile number', 'கைப்பேசி எண்'))),
                    const SizedBox(height: 10),
                    TextField(
                        controller: _note,
                        maxLength: 300,
                        decoration: InputDecoration(
                            labelText: tr('Note for the salon (optional)',
                                'கடைக்குக் குறிப்பு (விருப்பம்)'))),
                    Text(
                        tr('Your name, number and note go to this salon only. You pay at the salon.',
                            'பெயர், எண், குறிப்பு இந்தக் கடைக்கு மட்டுமே செல்லும். கடையில் பணம் செலுத்தலாம்.'),
                        style: const TextStyle(
                            fontSize: 13, height: 1.45, color: salonMuted)),
                    const SizedBox(height: 14),
                    if (_error.isNotEmpty)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(_error,
                              style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: fore(Color(0xFFB91C1C))))),
                    FilledButton(
                        onPressed: _busy ? null : _book,
                        child: Text(_busy
                            ? tr('Booking…', 'பதிவாகிறது…')
                            : _time == null || chosen == null
                                ? tr('Choose a time to book', 'நேரத்தைத் தேர்ந்தெடுக்கவும்')
                                : tr('Book ${niceTime(_time!)}, ₹${chosen.price}',
                                    '${niceTime(_time!)} பதிவு, ₹${chosen.price}'))),
                  ],
          );
        },
      );

  Widget _times() {
    if (_slotsFailed) {
      return Row(children: [
        Expanded(child: Text(tr('Times did not load.', 'நேரங்கள் கிடைக்கவில்லை.'))),
        TextButton(
            onPressed: _loadSlots,
            child: Text(tr('Try again', 'மீண்டும் முயல்க'))),
      ]);
    }
    final slots = _slots;
    if (slots == null) return const LinearProgressIndicator();
    if (_closed || !slots.any((s) => s.$2)) {
      return Text(
          _closed
              ? tr('Closed on this day. Choose another.', 'இந்த நாள் விடுமுறை. வேறு நாளைத் தேர்ந்தெடுக்கவும்.')
              : tr('No free time left on this day. Choose another.',
                  'இந்த நாளில் நேரம் காலியில்லை. வேறு நாளைத் தேர்ந்தெடுக்கவும்.'),
          style: TextStyle(fontSize: 14.5, color: fore(salonMuted)));
    }
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final s in slots)
        if (s.$2)
          salonChip(niceTime(s.$1), _time == s.$1,
              () => setState(() => _time = s.$1)),
    ]);
  }
}

class BookingDoneScreen extends StatelessWidget {
  final SalonBooking b;
  const BookingDoneScreen(this.b, {super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final sure = b.status == 'confirmed';
          return SalonPage(
              title: b.isOrder
                  ? tr('Your order', 'உங்கள் ஆர்டர்')
                  : tr('Your booking', 'உங்கள் முன்பதிவு'), children: [
            SalonBox(
              color: salonInk,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(sure ? Icons.check_circle_rounded : Icons.schedule_send_rounded,
                    size: 44, color: salonLime),
                const SizedBox(height: 12),
                Text(
                    sure
                        ? b.isOrder
                            ? tr('Order confirmed', 'ஆர்டர் உறுதியானது')
                            : tr('Booked. See you there!', 'பதிவானது. சந்திப்போம்!')
                        : tr(b.isOrder ? 'Order sent' : 'Request sent', 'கோரிக்கை அனுப்பப்பட்டது'),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Text(
                    '${b.salonName}\n${b.what}\n${b.isOrder ? tr('Collect ${b.when}', 'வாங்கும் நேரம்: ${b.when}') : b.when}',
                    style: const TextStyle(
                        color: Color(0xFFE6E1F2), fontSize: 15.5, height: 1.5)),
              ]),
            ),
            if (!sure)
              SalonBox(
                child: Text(
                    b.isOrder
                        ? tr('They still have to confirm it, so check My orders before you go. You pay when you collect.',
                            'அவர்கள் இன்னும் உறுதி செய்ய வேண்டும்; செல்லும் முன் ஆர்டர் நிலையைப் பார்க்கவும். வாங்கும்போது பணம் செலுத்தலாம்.')
                        : tr('It is held for you, but they still have to confirm it. Check My bookings before you go or pay anything.',
                        'உங்களுக்காக வைக்கப்பட்டுள்ளது; அவர்கள் இன்னும் உறுதி செய்ய வேண்டும். செல்லும் முன் அல்லது பணம் செலுத்தும் முன் "என் முன்பதிவுகள்" பார்க்கவும்.'),
                    style: const TextStyle(fontSize: 14.5, height: 1.5)),
              ),
            const AlertSwitch(),
            if (b.kind == 'print')
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                    tr('Now send your file to the shop on WhatsApp or bring it on a pen drive. This app does not see your file. For ID copies, ask the shop to delete it after printing.',
                        'இப்போது கோப்பை வாட்ஸ்அப்பில் கடைக்கு அனுப்பவும் அல்லது பென் டிரைவில் கொண்டு செல்லவும். இந்த ஆப் கோப்பைப் பார்க்காது. அடையாள அட்டை என்றால், அச்சிட்ட பின் நீக்கச் சொல்லவும்.'),
                    style: const TextStyle(fontSize: 14, height: 1.5)),
              ),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (isMobile(b.salonPhone))
                FilledButton.icon(
                    onPressed: () => whatsApp(b.salonPhone, bookingMessage(b)),
                    icon: const Icon(Icons.chat_rounded, size: 18),
                    label: Text(tr('Tell them on WhatsApp', 'வாட்ஸ்அப்பில் தெரிவி'))),
              if (b.salonPhone.isNotEmpty)
                OutlinedButton.icon(
                    onPressed: () => dial(b.salonPhone),
                    icon: const Icon(Icons.call_rounded, size: 18),
                    label: Text(tr('Call them', 'கடையை அழை'))),
              OutlinedButton.icon(
                  onPressed: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const MySalonBookingsScreen())),
                  icon: const Icon(Icons.event_available_rounded, size: 18),
                  label: Text(b.isOrder
                      ? tr('My orders', 'என் ஆர்டர்கள்')
                      : tr('My bookings', 'என் முன்பதிவுகள்'))),
            ]),
          ]);
        },
      );
}

String bookingMessage(SalonBooking b) => b.isOrder
    ? tr(
        'Hello ${b.salonName}, I ordered in the Namma Kumari app, to collect ${b.when}:\n${b.what}\n${b.customer}, ${b.customerPhone}',
        'வணக்கம் ${b.salonName}, நம்ம குமரி ஆப்பில் ஆர்டர் செய்துள்ளேன். வாங்கும் நேரம் ${b.when}:\n${b.what}\n${b.customer}, ${b.customerPhone}')
    : tr(
    'Hello, I booked ${b.service} at ${b.salonName} for ${b.when} in the Namma Kumari app. ${b.customer}, ${b.customerPhone}',
    'வணக்கம், நம்ம குமரி ஆப்பில் ${b.salonName}-இல் ${b.service} பதிவு செய்துள்ளேன்: ${b.when}. ${b.customer}, ${b.customerPhone}');

/// For salons that have not joined: prepares the call or message.
class AskSalonScreen extends StatefulWidget {
  final Salon salon;
  const AskSalonScreen(this.salon, {super.key});
  @override
  State<AskSalonScreen> createState() => _AskSalonScreenState();
}

class _AskSalonScreenState extends State<AskSalonScreen> {
  static const _services = [
    ('Haircut', 'முடி வெட்டுதல்'),
    ('Beard and shave', 'தாடி, ஷேவ்'),
    ('Haircut and beard', 'முடி, தாடி'),
    ('Hair colour', 'முடி நிறம்'),
    ('Hair spa', 'ஹேர் ஸ்பா'),
    ('Facial', 'ஃபேஷியல்'),
    ('Bridal make-up', 'மணப்பெண் அலங்காரம்'),
  ];
  int _service = 0;
  late DateTime _day = firstOpenDay(widget.salon.hours);
  String? _time;

  List<String> get _times {
    final h = widget.salon.hours?[_day.weekday - 1];
    final from = h == null ? 600 : minuteOf(h.$1);
    final to = h == null ? 1200 : minuteOf(h.$2);
    final now = istNow();
    final today = _day == DateTime(now.year, now.month, now.day);
    return [
      for (var m = (from / 60).ceil() * 60; m <= to - 60; m += 60)
        if (!today || m > now.hour * 60 + now.minute + 30) clockOf(m)
    ];
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final s = widget.salon;
          final service = tr(_services[_service].$1, _services[_service].$2);
          final times = _times;
          final time = times.contains(_time) ? _time : null;
          final when =
              '${niceDay(_day)}${time == null ? '' : ', ${niceTime(time)}'}';
          final text = tr(
              'Hello ${s.name}, do you have time for: $service, $when? Please tell me the price too.',
              'வணக்கம் ${s.name}, $service – $when நேரம் கிடைக்குமா? விலையும் சொல்லவும்.');
          return SalonPage(title: tr('Ask for a time', 'நேரம் கேட்க'), children: [
            Text(s.name,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            SalonBox(
              color: const Color(0xFFFFF0C7),
              child: Text(
                  tr('This salon has not joined Namma Kumari yet, so it cannot get bookings from the app. Choose what you need, then call or message them. Your time is fixed only when they say yes.',
                      'இந்தக் கடை இன்னும் நம்ம குமரியில் இணையவில்லை; ஆப் முன்பதிவு அவர்களுக்குச் செல்லாது. தேவையானதைத் தேர்ந்தெடுத்து அழைக்கவும் அல்லது செய்தி அனுப்பவும். அவர்கள் சம்மதித்த பிறகே நேரம் உறுதி.'),
                  style: TextStyle(
                      fontSize: 14, height: 1.5, color: fore(Color(0xFF4A3200)))),
            ),
            SalonHead(tr('What do you need?', 'என்ன வேண்டும்?')),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (i, v) in _services.indexed)
                salonChip(tr(v.$1, v.$2), _service == i,
                    () => setState(() => _service = i)),
            ]),
            const SizedBox(height: 18),
            SalonHead(tr('Day', 'நாள்')),
            DayStrip(
                selected: _day,
                hours: s.hours,
                onChanged: (d) => setState(() => _day = d)),
            const SizedBox(height: 18),
            SalonHead(tr('Best time for you', 'உங்களுக்கு ஏற்ற நேரம்')),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in times)
                salonChip(niceTime(t), time == t, () => setState(() => _time = t)),
            ]),
            const SizedBox(height: 18),
            SalonBox(
                child: Text(text,
                    style: const TextStyle(fontSize: 14.5, height: 1.5))),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.icon(
                  onPressed: () => dial(s.phone),
                  icon: const Icon(Icons.call_rounded, size: 18),
                  label: Text(tr('Call ${s.phone}', 'அழை ${s.phone}'))),
              if (s.mobile)
                OutlinedButton.icon(
                    onPressed: () => whatsApp(s.phone, text),
                    icon: const Icon(Icons.chat_rounded, size: 18),
                    label: Text(tr('Try WhatsApp', 'வாட்ஸ்அப் முயல்க'))),
              if (s.website.isNotEmpty)
                OutlinedButton.icon(
                    onPressed: () => openLink(s.website),
                    icon: const Icon(Icons.public_rounded, size: 18),
                    label: Text(tr('Their website', 'அவர்களின் இணையதளம்'))),
            ]),
            if (s.mobile)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                    tr('We do not know if this number is on WhatsApp. If it does not open, call instead.',
                        'இந்த எண்ணில் வாட்ஸ்அப் உள்ளதா எனத் தெரியாது. திறக்கவில்லை என்றால் அழைக்கவும்.'),
                    style: TextStyle(fontSize: 13, color: fore(salonMuted))),
              ),
          ]);
        },
      );
}

class MySalonBookingsScreen extends StatefulWidget {
  const MySalonBookingsScreen({super.key});
  @override
  State<MySalonBookingsScreen> createState() => _MySalonBookingsScreenState();
}

class _MySalonBookingsScreenState extends State<MySalonBookingsScreen> {
  List<SalonBooking>? _all;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = '');
    try {
      final rows = await ApiClient.instance.getSalonBookings();
      if (mounted) {
        setState(() => _all = rows.map(SalonBooking.fromJson).toList());
      }
    } catch (e) {
      if (mounted) setState(() => _error = salonError(e));
    }
  }

  Future<void> _cancel(SalonBooking b) async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: Text(b.isOrder
                  ? tr('Cancel this order?', 'ஆர்டரை ரத்து செய்யவா?')
                  : tr('Cancel this booking?', 'முன்பதிவை ரத்து செய்யவா?')),
              content: Text('${b.salonName}\n${b.when}'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(tr('Keep it', 'வைத்திரு'))),
                FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(tr(
                        b.isOrder ? 'Cancel order' : 'Cancel booking', 'ரத்து செய்'))),
              ],
            ));
    if (yes != true) return;
    try {
      await ApiClient.instance.changeSalonBooking(b.id, 'cancelled');
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final all = _all;
          return SalonPage(
              title: tr('My bookings and orders', 'முன்பதிவுகள், ஆர்டர்கள்'),
              onRefresh: _load,
              children: [
                if (_error.isNotEmpty)
                  EmptyNote(
                      icon: Icons.wifi_off_rounded,
                      title: tr('Bookings did not load', 'முன்பதிவுகள் கிடைக்கவில்லை'),
                      body: _error,
                      actions: [(tr('Try again', 'மீண்டும் முயல்க'), _load)])
                else if (all == null)
                  const Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(child: CircularProgressIndicator()))
                else if (all.isEmpty)
                  EmptyNote(
                      icon: Icons.event_available_rounded,
                      title: tr('Nothing booked or ordered yet', 'முன்பதிவு, ஆர்டர் எதுவும் இல்லை'),
                      body: tr('Bookings and orders you make in the app will show here with their status.',
                          'ஆப்பில் செய்யும் முன்பதிவுகளும் ஆர்டர்களும் இங்கே தோன்றும்.'),
                      actions: [
                        (tr('Find a shop', 'கடைகளைப் பார்'),
                            () => Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const ShopsScreen()))),
                        (tr('Find a stay or vehicle', 'தங்குமிடம், வண்டி'),
                            () => Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const TravelScreen()))),
                        (tr('Find a salon', 'சலூனைத் தேடு'),
                            () => Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const SalonsScreen()))),
                      ])
                else
                  for (final b in all) _card(b),
              ]);
        },
      );

  Widget _card(SalonBooking b) => SalonBox(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          BookingTag(b),
          const SizedBox(height: 10),
          Text(b.when,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          Text(
              '${b.salonName}\n${b.what}${b.kind == 'homefood' && b.active ? '\n${b.hidden ? tr('The address shows here after the cook accepts.', 'சமைப்பவர் ஏற்றதும் முகவரி இங்கே தெரியும்.') : b.address}' : ''}',
              style: const TextStyle(fontSize: 14.5, height: 1.5)),
          if (b.reason.isNotEmpty)
            Text(tr('Reason: ${b.reason}', 'காரணம்: ${b.reason}'),
                style: TextStyle(fontSize: 14, color: fore(salonMuted))),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (b.active && !b.past) ...[
              if (!b.hidden)
                OutlinedButton.icon(
                  onPressed: () => openLink(b.lat != null && b.lng != null
                      ? 'https://www.google.com/maps/dir/?api=1&destination=${b.lat},${b.lng}'
                      : 'https://www.google.com/maps/dir/?api=1&destination=${Uri.encodeComponent('${b.salonName}, ${b.address}')}'),
                  icon: const Icon(Icons.directions_rounded, size: 18),
                  label: Text(tr('Route', 'வழி'))),
              if (b.salonPhone.isNotEmpty)
                OutlinedButton.icon(
                    onPressed: () => dial(b.salonPhone),
                    icon: const Icon(Icons.call_rounded, size: 18),
                    label: Text(tr('Call', 'அழை'))),
              if (b.isOrder ? b.status != 'ready' : !b.started)
                TextButton(
                    onPressed: () => _cancel(b),
                    child: Text(tr(
                        b.isOrder ? 'Cancel order' : 'Cancel booking', 'ரத்து செய்'))),
            ] else
              OutlinedButton(
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => SalonDetailScreen(b.salonId))),
                  child: Text(b.status == 'completed'
                      ? tr('Review or visit again', 'விமர்சனம் / மீண்டும் செல்')
                      : tr('Open the page', 'பக்கத்தைத் திற'))),
          ]),
        ]),
      );
}
