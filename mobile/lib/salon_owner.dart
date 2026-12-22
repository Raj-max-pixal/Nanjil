import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'city_prefs.dart';
import 'community_photos.dart';
import 'core/api_client.dart';
import 'empty_state.dart';
import 'gov_services.dart' show dial;
import 'salon_booking.dart';
import 'salons.dart';
import 'shops.dart';

Future<String?> _askReason(BuildContext context, List<String> reasons) =>
    showDialog<String>(
        context: context,
        builder: (c) => SimpleDialog(
              title: Text(tr('Why?', 'ஏன்?')),
              children: [
                for (final r in reasons)
                  SimpleDialogOption(
                      onPressed: () => Navigator.pop(c, r),
                      child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Text(r, style: const TextStyle(fontSize: 15)))),
              ],
            ));

/// Someone asks to manage a salon that is already listed.
class ClaimSalonScreen extends StatefulWidget {
  final Salon salon;
  const ClaimSalonScreen(this.salon, {super.key});
  @override
  State<ClaimSalonScreen> createState() => _ClaimSalonScreenState();
}

class _ClaimSalonScreenState extends State<ClaimSalonScreen> {
  final _phone = TextEditingController(), _why = TextEditingController();
  bool _busy = false, _sent = false;
  String _error = '';

  @override
  void dispose() {
    _phone.dispose();
    _why.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_why.text.trim().length < 10) {
      setState(() => _error = tr('Write a little about how we can check, at least 10 letters.',
          'எப்படிச் சரிபார்க்கலாம் எனச் சிறிது எழுதவும் (10 எழுத்துகள்).'));
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      await ApiClient.instance
          .claimSalon(widget.salon.id, _phone.text, _why.text.trim());
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) setState(() => _error = salonError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => SalonPage(
          title: tr(widget.salon.isShop ? 'This is my shop' : 'This is my salon', 'இது என் கடை'),
          children: _sent
              ? [
                  EmptyNote(
                      icon: Icons.mark_email_read_rounded,
                      title: tr('Request sent', 'கோரிக்கை அனுப்பப்பட்டது'),
                      body: tr(
                          'A moderator will contact the ${widget.salon.isShop ? 'shop' : 'salon'} to check. Then you can add prices, hours and photos in My shop desk.',
                          'சரிபார்க்க ஒருவர் கடையைத் தொடர்பு கொள்வார். பிறகு விலை, நேரம், படங்களைச் சேர்க்கலாம்.'),
                      actions: [
                        (tr('Back', 'திரும்பு'), () => Navigator.pop(context)),
                      ]),
                ]
              : [
                  Text(widget.salon.name,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Text(
                      tr('We check every owner so nobody else can take your customers.',
                          'வேறு யாரும் உங்கள் முன்பதிவுகளை எடுக்காதபடி ஒவ்வொரு உரிமையாளரையும் சரிபார்க்கிறோம்.'),
                      style: const TextStyle(fontSize: 14.5, height: 1.5)),
                  const SizedBox(height: 16),
                  TextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                          labelText: tr('Your mobile number', 'உங்கள் கைப்பேசி எண்'))),
                  const SizedBox(height: 10),
                  TextField(
                      controller: _why,
                      maxLength: 400,
                      minLines: 3,
                      maxLines: 6,
                      decoration: InputDecoration(
                          labelText: tr('Your role, and how we can check it',
                              'உங்கள் பொறுப்பு, எப்படிச் சரிபார்க்கலாம்'),
                          hintText: tr('Example: I am the owner. Call the shop number and ask for Kumar.',
                              'எ.கா: நான் உரிமையாளர். கடை எண்ணுக்கு அழைத்து குமார் எனக் கேட்கவும்.'))),
                  Text(tr('Only moderators see this.', 'இதை மதிப்பாய்வாளர்கள் மட்டுமே பார்ப்பார்கள்.'),
                      style: const TextStyle(fontSize: 13, color: salonMuted)),
                  if (_error.isNotEmpty)
                    Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(_error,
                            style: const TextStyle(color: Color(0xFFB91C1C)))),
                  const SizedBox(height: 14),
                  FilledButton(
                      onPressed: _busy ? null : _send,
                      child: Text(tr('Send request', 'கோரிக்கை அனுப்பு'))),
                ],
        ),
      );
}

/// Where an owner sees bookings and edits the salon.
class SalonDeskScreen extends StatefulWidget {
  const SalonDeskScreen({super.key});
  @override
  State<SalonDeskScreen> createState() => _SalonDeskScreenState();
}

class _SalonDeskScreenState extends State<SalonDeskScreen> {
  List<Salon>? _salons;
  List<Map<String, dynamic>> _claims = const [];
  final _diaries = <String, List<SalonBooking>>{};
  String _error = '';
  bool _showOld = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = '');
    try {
      final r = await ApiClient.instance.getMySalons();
      final salons = [
        for (final s in r['salons'] as List<dynamic>)
          Salon.fromJson(s as Map<String, dynamic>)
      ];
      for (final s in salons.where((s) => s.status == 'approved')) {
        salonNames[s.id] = s.name;
        _diaries[s.id] =
            (await ApiClient.instance.getSalonBookings(salonId: s.id))
                .map(SalonBooking.fromJson)
                .toList();
      }
      if (mounted) {
        setState(() {
          _salons = salons;
          _claims = (r['claims'] as List<dynamic>).cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = salonError(e));
    }
  }

  Future<void> _edit([Salon? s]) async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => EditSalonScreen(s)));
    if (mounted) _load();
  }

  Future<void> _set(SalonBooking b, String status) async {
    var reason = '';
    if (status == 'declined' || status == 'cancelled') {
      final r = await _askReason(context, [
        tr('That time is not free', 'அந்த நேரம் காலியில்லை'),
        tr('We are closed then', 'அப்போது விடுமுறை'),
        b.isOrder
            ? tr('Something is out of stock', 'ஒரு பொருள் இருப்பில் இல்லை')
            : tr('We do not do this service now', 'இந்தச் சேவை இப்போது இல்லை'),
        tr('Please call us', 'தயவுசெய்து எங்களை அழைக்கவும்'),
      ]);
      if (r == null) return;
      reason = r;
    }
    try {
      await ApiClient.instance.changeSalonBooking(b.id, status, reason);
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final salons = _salons;
          return SalonPage(
            title: tr('My shop desk', 'என் கடைப் பக்கம்'),
            onRefresh: _load,
            children: [
              if (_error.isNotEmpty)
                EmptyNote(
                    icon: Icons.wifi_off_rounded,
                    title: tr('This did not load', 'கிடைக்கவில்லை'),
                    body: _error,
                    actions: [(tr('Try again', 'மீண்டும் முயல்க'), _load)])
              else if (salons == null)
                const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()))
              else ...[
                for (final c in _claims)
                  SalonBox(
                    color: const Color(0xFFFFF0C7),
                    child: Text(
                        c['status'] == 'pending'
                            ? tr('${c['salon_name']}: a moderator is checking your request.',
                                '${c['salon_name']}: உங்கள் கோரிக்கை சரிபார்க்கப்படுகிறது.')
                            : tr('${c['salon_name']}: not approved. ${c['review_note']}',
                                '${c['salon_name']}: ஏற்கப்படவில்லை. ${c['review_note']}'),
                        style: const TextStyle(
                            fontSize: 14.5,
                            height: 1.45,
                            color: Color(0xFF4A3200))),
                  ),
                for (final s in salons) ..._desk(s),
                if (salons.isEmpty)
                  EmptyNote(
                      icon: Icons.storefront_rounded,
                      title: tr('Bring your shop or salon to Namma Kumari',
                          'உங்கள் கடையை நம்ம குமரியில் சேர்க்கவும்'),
                      body: tr(
                          'It is free. Add your prices, hours and photos, and take bookings or orders here. If you are already in the list, open your page and tap "This is my shop" or "This is my salon". Otherwise add it.',
                          'இலவசம். விலை, நேரம், படங்கள் சேர்த்து முன்பதிவு பெறுங்கள். கடை பட்டியலில் இருந்தால் திறந்து "இது என் கடை" தட்டவும். இல்லையெனில் சேர்க்கவும்.'),
                      actions: [
                        (tr('Add mine', 'என் கடையைச் சேர்'), _edit),
                        (tr('Look in shops', 'கடைகளில் தேடு'),
                            () => Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const ShopsScreen()))),
                        (tr('Look in salons', 'சலூன்களில் தேடு'),
                            () => Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const SalonsScreen()))),
                      ])
                else
                  TextButton.icon(
                      onPressed: _edit,
                      icon: const Icon(Icons.add_rounded),
                      label: Text(tr('Add another', 'மற்றொரு கடையைச் சேர்'))),
              ],
            ],
          );
        },
      );

  List<Widget> _desk(Salon s) {
    final all = _diaries[s.id] ?? const <SalonBooking>[];
    final next = all.where((b) => b.active && !b.past).toList().reversed.toList();
    final finish = all
        .where((b) =>
            b.past && (b.status == 'confirmed' || b.status == 'ready'))
        .toList();
    final old = all.where((b) => !next.contains(b) && !finish.contains(b)).toList();
    return [
      SalonBox(
        color: salonInk,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.name,
              style: const TextStyle(
                  color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text(
              switch (s.status) {
                'pending' => tr('A moderator is checking this. It is not public yet.',
                    'உங்கள் கடை சரிபார்க்கப்படுகிறது. இன்னும் பொதுவில் இல்லை.'),
                'rejected' => tr('Not approved: ${s.reviewNote}. Edit it to send it again.',
                    'ஏற்கப்படவில்லை: ${s.reviewNote}. திருத்தி மீண்டும் அனுப்பவும்.'),
                _ when s.visitOnly => tr('People can find you here and visit.',
                    'மக்கள் உங்களைக் கண்டு நேரில் வரலாம்.'),
                _ when s.isShop => s.takingBookings
                    ? tr('Taking orders in the app', 'ஆப்பில் ஆர்டர் ஏற்கிறது')
                    : tr('Not taking orders yet. Add your products and hours, then switch it on.',
                        'இன்னும் ஆர்டர் இல்லை. பொருட்கள், நேரம் சேர்த்து இயக்கவும்.'),
                _ => s.takingBookings
                    ? tr('Taking bookings in the app', 'ஆப்பில் முன்பதிவு ஏற்கிறது')
                    : tr('Not taking bookings yet. Add your services and hours, then switch it on.',
                        'இன்னும் முன்பதிவு இல்லை. சேவை, நேரம் சேர்த்து இயக்கவும்.'),
              },
              style: const TextStyle(
                  color: Color(0xFFC9C4DA), fontSize: 14, height: 1.45)),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: salonLime, foregroundColor: salonInk),
                onPressed: () => _edit(s),
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: Text(tr('Prices, hours, details', 'விலை, நேரம், விவரம்'))),
            OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54)),
                onPressed: () {
                  salonNames[s.id] = s.name;
                  openSharePhoto(context, spotId: 'salon:${s.id}');
                },
                icon: const Icon(Icons.add_a_photo_rounded, size: 18),
                label: Text(tr('Add photos', 'படங்கள் சேர்'))),
          ]),
        ]),
      ),
      if (s.status == 'approved' && !s.visitOnly) ...[
        if (finish.isNotEmpty) ...[
          SalonHead(s.isShop
              ? tr('Were these collected?', 'இவை வாங்கப்பட்டதா?')
              : tr('Did they come?', 'அவர்கள் வந்தார்களா?')),
          for (final b in finish) _card(b),
        ],
        SalonHead(tr('Coming up', 'வரவிருப்பவை')),
        if (next.isEmpty)
          SalonBox(
              child: Text(
                  tr('Nothing yet. New ones show here. The app does not send alerts yet, so look in a few times a day.',
                      'முன்பதிவு இல்லை. புதியவை இங்கே தோன்றும். ஆப் இன்னும் அறிவிப்பு அனுப்பாது; தினமும் சில முறை பார்க்கவும்.'),
                  style: const TextStyle(fontSize: 14.5, height: 1.5))),
        for (final b in next) _card(b),
        if (old.isNotEmpty) ...[
          TextButton(
              onPressed: () => setState(() => _showOld = !_showOld),
              child: Text(_showOld
                  ? tr('Hide older ones', 'பழையவற்றை மறை')
                  : tr('Show ${old.length} older', 'பழையவை ${old.length}'))),
          if (_showOld)
            for (final b in old) _card(b),
        ],
      ],
    ];
  }

  Widget _card(SalonBooking b) => SalonBox(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          BookingTag(b),
          const SizedBox(height: 10),
          Text(b.when,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          Text(
              '${b.customer}\n${b.isOrder ? b.what : '${b.service}, ${tr('${b.minutes} min', '${b.minutes} நிமிடம்')}, ₹${b.price}'}${b.note.isEmpty ? '' : '\n“${b.note}”'}',
              style: const TextStyle(fontSize: 14.5, height: 1.5)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (b.status == 'requested' &&
                (b.isOrder ? !b.past : !b.started)) ...[
              FilledButton(
                  onPressed: () => _set(b, 'confirmed'),
                  child: Text(tr('Confirm', 'உறுதி செய்'))),
              OutlinedButton(
                  onPressed: () => _set(b, 'declined'),
                  child: Text(tr('Decline', 'மறு'))),
            ],
            if (b.isOrder && b.status == 'confirmed' && !b.past)
              FilledButton(
                  onPressed: () => _set(b, 'ready'),
                  child: Text(tr('It is ready', 'தயார்'))),
            if (b.isOrder
                ? b.status == 'ready' || (b.status == 'confirmed' && b.past)
                : b.status == 'confirmed' && b.started) ...[
              FilledButton(
                  onPressed: () => _set(b, 'completed'),
                  child: Text(b.isOrder
                      ? tr('Collected', 'வாங்கினார்')
                      : tr('They came', 'வந்தார்'))),
              OutlinedButton(
                  onPressed: () => _set(b, 'no_show'),
                  child: Text(b.isOrder
                      ? tr('Not collected', 'வாங்கவில்லை')
                      : tr('Did not come', 'வரவில்லை'))),
            ],
            if (b.active) ...[
              OutlinedButton.icon(
                  onPressed: () => dial(b.customerPhone),
                  icon: const Icon(Icons.call_rounded, size: 18),
                  label: Text(tr('Call', 'அழை'))),
              if (!b.past)
                OutlinedButton.icon(
                    onPressed: () => whatsApp(
                        b.customerPhone,
                        b.isOrder
                            ? b.status == 'ready'
                                ? tr('Hello ${b.customer}, your order from ${b.salonName} is ready. Total ₹${b.price}.',
                                    'வணக்கம் ${b.customer}, ${b.salonName} ஆர்டர் தயார். மொத்தம் ₹${b.price}.')
                                : tr('Hello ${b.customer}, about your order from ${b.salonName} for ${b.when}:',
                                    'வணக்கம் ${b.customer}, ${b.salonName} ஆர்டர் (${b.when}) பற்றி:')
                            : b.status == 'confirmed'
                            ? tr('Hello ${b.customer}, your ${b.service} at ${b.salonName} is confirmed for ${b.when}.',
                                'வணக்கம் ${b.customer}, ${b.salonName}-இல் உங்கள் ${b.service} உறுதி: ${b.when}.')
                            : tr('Hello ${b.customer}, about your booking at ${b.salonName} for ${b.when}:',
                                'வணக்கம் ${b.customer}, ${b.salonName} முன்பதிவு (${b.when}) பற்றி:')),
                    icon: const Icon(Icons.chat_rounded, size: 18),
                    label: const Text('WhatsApp')),
            ],
            if (b.isOrder
                ? !b.past && (b.status == 'confirmed' || b.status == 'ready')
                : b.status == 'confirmed' && !b.started)
              TextButton(
                  onPressed: () => _set(b, 'cancelled'),
                  child: Text(tr(
                      b.isOrder ? 'Cancel order' : 'Cancel booking', 'ரத்து செய்'))),
          ]),
        ]),
      );
}

class _ServiceRow {
  final name = TextEditingController(), price = TextEditingController();
  int minutes;
  _ServiceRow([SalonService? s])
      : minutes = s == null || s.minutes == 0 ? 30 : s.minutes {
    name.text = s?.name ?? '';
    price.text = s == null ? '' : '${s.price}';
  }
  void dispose() {
    name.dispose();
    price.dispose();
  }
}

/// Adds a salon, or edits one the person owns.
class EditSalonScreen extends StatefulWidget {
  final Salon? salon;
  const EditSalonScreen(this.salon, {super.key});
  @override
  State<EditSalonScreen> createState() => _EditSalonScreenState();
}

class _EditSalonScreenState extends State<EditSalonScreen> {
  static const _lengths = [15, 30, 45, 60, 90, 120, 180, 240];
  late final _s = widget.salon;
  late final _name = TextEditingController(text: _s?.name);
  late final _area = TextEditingController(text: _s?.area ?? 'Nagercoil');
  late final _address = TextEditingController(text: _s?.address);
  late final _phone = TextEditingController(text: _s?.phone);
  late final _about = TextEditingController(text: _s?.about);
  late String _kind = _s?.kind ?? '';
  bool get _shop => _kind.isNotEmpty && _kind != 'salon';
  bool get _visit => _kind == 'mall' || _kind == 'market';
  late String _serves = _s?.serves ?? '';
  late final List<(String, String)?> _week =
      _s?.hours?.toList() ?? List.filled(7, ('09:00', '20:00'), growable: true);
  late final List<_ServiceRow> _rows = _s == null || _s.services.isEmpty
      ? [_ServiceRow()]
      : [for (final v in _s.services) _ServiceRow(v)];
  late bool _taking = _s?.takingBookings ?? true;
  late bool _auto = _s?.autoConfirm ?? false;
  late int _chairs = _s?.chairs ?? 1;
  LatLng? _point;
  bool _busy = false;
  String _error = '';

  @override
  void dispose() {
    for (final c in [_name, _area, _address, _phone, _about]) {
      c.dispose();
    }
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  Future<void> _pickTime(int day, bool opening) async {
    final now = _week[day]!;
    final m = minuteOf(opening ? now.$1 : now.$2);
    final t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60));
    if (t == null || !mounted) return;
    final clock = clockOf(t.hour * 60 + t.minute);
    setState(() => _week[day] = opening ? (clock, now.$2) : (now.$1, clock));
  }

  Future<void> _save() async {
    final rows = _rows
        .where((r) => r.name.text.trim().isNotEmpty || r.price.text.trim().isNotEmpty)
        .toList();
    final taking = _taking && !_visit;
    final String problem;
    if (_kind.isEmpty) {
      problem = tr('Choose what kind of place it is.',
          'எந்த வகைக் கடை எனத் தேர்ந்தெடுக்கவும்.');
    } else if (_s == null && _name.text.trim().length < 2) {
      problem = tr('Enter the name.', 'கடையின் பெயரை எழுதவும்.');
    } else if (_s == null && _area.text.trim().length < 2) {
      problem = tr('Enter the town.', 'ஊரை எழுதவும்.');
    } else if (_address.text.trim().length < 5) {
      problem = tr('Enter the address.', 'முகவரியை எழுதவும்.');
    } else if (!_shop && _serves.isEmpty) {
      problem = tr('Choose who you serve.', 'யாருக்கான கடை எனத் தேர்ந்தெடுக்கவும்.');
    } else if (_s == null && _point == null) {
      problem = tr('Tap the map to mark the place.', 'வரைபடத்தில் கடையைக் குறிக்கவும்.');
    } else if (rows.any((r) =>
        r.name.text.trim().length < 2 || int.tryParse(r.price.text.trim()) == null)) {
      problem = tr('Give each one a name and a price in whole rupees.',
          'ஒவ்வொன்றுக்கும் பெயரும் முழு ரூபாய் விலையும் எழுதவும்.');
    } else if (_week.any((d) => d != null && d.$1.compareTo(d.$2) >= 0)) {
      problem = tr('Closing time must be later than opening time.',
          'மூடும் நேரம் திறக்கும் நேரத்துக்குப் பிறகு இருக்க வேண்டும்.');
    } else if (taking && (rows.isEmpty || _week.every((d) => d == null))) {
      problem = tr(
          _shop
              ? 'To take orders, add a product and at least one open day.'
              : 'To take bookings, add a service and at least one open day.',
          'ஆப்பில் ஏற்க, விலைப் பட்டியலும் ஒரு திறந்த நாளும் சேர்க்கவும்.');
    } else {
      problem = '';
    }
    setState(() => _error = problem);
    if (problem.isNotEmpty) return;
    setState(() => _busy = true);
    try {
      await ApiClient.instance.saveSalon(_s?.id, {
        if (_s == null) ...{
          'kind': _kind,
          'name': _name.text.trim(),
          'area': _area.text.trim(),
          'latitude': _point!.latitude,
          'longitude': _point!.longitude,
        },
        'address': _address.text.trim(),
        'phone': _phone.text.trim(),
        'serves': _shop ? '' : _serves,
        'about': _about.text.trim(),
        'hours': [
          for (final d in _week) d == null ? null : [d.$1, d.$2]
        ],
        'services': [
          for (final r in rows)
            {
              'name': r.name.text.trim(),
              'price': int.parse(r.price.text.trim()),
              'minutes': _shop ? 0 : r.minutes,
            }
        ],
        'taking_bookings': taking,
        'auto_confirm': _auto,
        'chairs': _chairs,
      });
      if (!mounted) return;
      saySalon(
          context,
          _s == null
              ? tr('Sent. It will be public after a check.', 'அனுப்பப்பட்டது. சரிபார்த்த பின் பொதுவில் வரும்.')
              : tr('Saved.', 'சேமிக்கப்பட்டது.'));
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = salonError(e);
        });
      }
    }
  }

  Widget _field(TextEditingController c, String label,
          {int? max, int lines = 1, TextInputType? type}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
            controller: c,
            maxLength: max,
            maxLines: lines,
            keyboardType: type,
            decoration: InputDecoration(labelText: label, counterText: '')),
      );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => SalonPage(
          title: _s?.name ?? tr('Add my shop or salon', 'என் கடையைச் சேர்'),
          children: [
            if (_s == null) ...[
              SalonHead(tr('What kind of place is it?', 'எந்த வகைக் கடை?')),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in ['salon', ...shopKinds.keys])
                  salonChip(kindName(k), _kind == k,
                      () => setState(() => _kind = k)),
              ]),
              const SizedBox(height: 18),
              _field(_name, tr('Name', 'கடையின் பெயர்'), max: 120),
              _field(_area, tr('Town', 'ஊர்'), max: 80),
            ],
            _field(_address, tr('Address', 'முகவரி'), max: 240, lines: 2),
            _field(_phone, tr('Phone', 'கடை தொலைபேசி'),
                type: TextInputType.phone),
            _field(_about, tr('About (optional)', 'கடையைப் பற்றி (விருப்பம்)'),
                max: 600, lines: 3),
            if (!_shop) ...[
              SalonHead(tr('Who do you serve?', 'யாருக்கான கடை?')),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final v in ['men', 'women', 'all'])
                  salonChip(servesText(v), _serves == v,
                      () => setState(() => _serves = v)),
              ]),
            ],
            if (_s == null) ...[
              const SizedBox(height: 18),
              SalonHead(tr('Tap the map to mark the place',
                  'வரைபடத்தில் கடையைத் தட்டிக் குறிக்கவும்')),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(
                  height: 260,
                  child: FlutterMap(
                    options: MapOptions(
                        initialCenter: const LatLng(8.1833, 77.4119),
                        initialZoom: 13,
                        minZoom: 9,
                        maxZoom: 18,
                        onTap: (_, p) => setState(() => _point = p)),
                    children: [
                      TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.nammakumari.app'),
                      if (_point != null)
                        MarkerLayer(markers: [
                          Marker(
                              point: _point!,
                              width: 44,
                              height: 44,
                              child: const Icon(Icons.location_on_rounded,
                                  size: 44, color: Color(0xFFC2185B))),
                        ]),
                    ],
                  ),
                ),
              ),
              const Text('© OpenStreetMap contributors',
                  style: TextStyle(fontSize: 11.5, color: salonMuted)),
            ],
            const SizedBox(height: 20),
            SalonHead(_shop
                ? tr('Products and prices', 'பொருட்களும் விலைகளும்')
                : tr('Services and prices', 'சேவைகளும் விலைகளும்')),
            for (final (i, r) in _rows.indexed) _service(i, r),
            if (_rows.length < (_shop ? 300 : 40))
              TextButton.icon(
                  onPressed: () => setState(() => _rows.add(_ServiceRow())),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(_shop
                      ? tr('Add a product', 'பொருள் சேர்')
                      : tr('Add a service', 'சேவை சேர்'))),
            const SizedBox(height: 14),
            SalonHead(tr('Opening hours', 'திறந்திருக்கும் நேரம்')),
            SalonBox(child: Column(children: [for (var i = 0; i < 7; i++) _day(i)])),
            if (!_visit)
              SalonBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_shop
                        ? tr('Take orders in the app', 'ஆப்பில் ஆர்டர் ஏற்கவும்')
                        : tr('Take bookings in the app', 'ஆப்பில் முன்பதிவு ஏற்கவும்')),
                    value: _taking,
                    onChanged: (v) => setState(() => _taking = v)),
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_shop
                        ? tr('Accept every order by itself', 'எல்லா ஆர்டரையும் தானாக ஏற்கவும்')
                        : tr('Confirm free times by itself', 'காலி நேரத்தைத் தானாக உறுதி செய்')),
                    subtitle: Text(tr('Off means you confirm each one.', 'அணைத்தால் ஒவ்வொன்றையும் நீங்கள் உறுதி செய்ய வேண்டும்.')),
                    value: _auto,
                    onChanged: (v) => setState(() => _auto = v)),
                if (!_shop)
                  Row(children: [
                  Expanded(
                      child: Text(tr('Customers you can serve at the same time',
                          'ஒரே நேரத்தில் எத்தனை பேர்'))),
                  IconButton(
                      tooltip: tr('Fewer', 'குறை'),
                      onPressed: _chairs > 1 ? () => setState(() => _chairs--) : null,
                      icon: const Icon(Icons.remove_circle_outline_rounded)),
                  Text('$_chairs',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  IconButton(
                      tooltip: tr('More', 'கூட்டு'),
                      onPressed: _chairs < 20 ? () => setState(() => _chairs++) : null,
                      icon: const Icon(Icons.add_circle_outline_rounded)),
                ]),
              ]),
            ),
            if (_error.isNotEmpty)
              Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(_error,
                      style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFB91C1C)))),
            FilledButton(
                onPressed: _busy ? null : _save,
                child: Text(_busy
                    ? tr('Saving…', 'சேமிக்கிறது…')
                    : _s == null
                        ? tr('Send for a check', 'சரிபார்க்க அனுப்பு')
                        : tr('Save', 'சேமி'))),
          ],
        ),
      );

  Widget _service(int i, _ServiceRow r) => SalonBox(
        key: ObjectKey(r),
        child: Column(children: [
          _field(
              r.name,
              _shop
                  ? tr('Product and size, such as Rice 5 kg', 'பொருள், அளவு, எ.கா. அரிசி 5 கிலோ')
                  : tr('Service, such as Haircut', 'சேவை, எ.கா. முடி வெட்டுதல்'),
              max: 80),
          Row(children: [
            Expanded(
                child: _field(r.price, tr('Price ₹', 'விலை ₹'),
                    max: 6, type: TextInputType.number)),
            if (!_shop) const SizedBox(width: 10),
            if (!_shop)
              Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: DropdownButtonFormField<int>(
                  value: r.minutes,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: tr('Minutes', 'நிமிடம்')),
                  items: [
                    for (final m in {..._lengths, r.minutes}.toList()..sort())
                      DropdownMenuItem(value: m, child: Text('$m')),
                  ],
                  onChanged: (v) => r.minutes = v ?? r.minutes,
                ),
              ),
            ),
            IconButton(
                tooltip: tr('Remove', 'நீக்கு'),
                onPressed: () => setState(() {
                      _rows.removeAt(i);
                      WidgetsBinding.instance
                          .addPostFrameCallback((_) => r.dispose());
                    }),
                icon: const Icon(Icons.delete_outline_rounded)),
          ]),
        ]),
      );

  Widget _day(int i) {
    final d = _week[i];
    return Row(children: [
      SizedBox(
          width: 44,
          child: Text(weekdayName(i),
              style: const TextStyle(fontWeight: FontWeight.w800))),
      Expanded(
        child: d == null
            ? Text(tr('Closed', 'விடுமுறை'), style: const TextStyle(color: salonMuted))
            : Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                TextButton(
                    onPressed: () => _pickTime(i, true),
                    child: Text(niceTime(d.$1))),
                const Text('–'),
                TextButton(
                    onPressed: () => _pickTime(i, false),
                    child: Text(niceTime(d.$2))),
              ]),
      ),
      Semantics(
        label: tr('${weekdayName(i)} open', '${weekdayName(i)} திறப்பு'),
        child: Switch(
            value: d != null,
            onChanged: (v) => setState(() => _week[i] = v
                ? _week.firstWhere((x) => x != null, orElse: () => null) ??
                    ('09:00', '20:00')
                : null)),
      ),
    ]);
  }
}

/// Moderators check new salons and people who say they own one.
class ReviewSalonsScreen extends StatefulWidget {
  const ReviewSalonsScreen({super.key});
  @override
  State<ReviewSalonsScreen> createState() => _ReviewSalonsScreenState();
}

class _ReviewSalonsScreenState extends State<ReviewSalonsScreen> {
  List<Salon>? _salons;
  List<Map<String, dynamic>> _claims = const [];
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = '');
    try {
      final r = await ApiClient.instance.getSalonQueue();
      if (!mounted) return;
      setState(() {
        _salons = [
          for (final s in r['salons'] as List<dynamic>)
            Salon.fromJson(s as Map<String, dynamic>)
        ];
        _claims = (r['claims'] as List<dynamic>).cast<Map<String, dynamic>>();
      });
    } catch (e) {
      if (mounted) setState(() => _error = salonError(e));
    }
  }

  Future<void> _decide(String kind, String id, bool approve) async {
    String? note;
    if (!approve) {
      note = await _askReason(context, const [
        'We could not reach the shop to check',
        'The shop says this is not the owner',
        'This is already listed',
        'The details do not look right',
      ]);
      if (note == null) return;
    }
    try {
      await ApiClient.instance.decideSalon(kind, id, approve, note);
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
    if (mounted) _load();
  }

  Widget _buttons(String kind, String id) =>
      Wrap(spacing: 8, runSpacing: 8, children: [
        FilledButton(
            onPressed: () => _decide(kind, id, true), child: const Text('Approve')),
        OutlinedButton(
            onPressed: () => _decide(kind, id, false), child: const Text('Reject')),
      ]);

  @override
  Widget build(BuildContext context) {
    final salons = _salons;
    return SalonPage(title: 'Review shops', onRefresh: _load, children: [
      if (_error.isNotEmpty)
        EmptyNote(
            icon: Icons.wifi_off_rounded,
            title: 'This did not load',
            body: _error,
            actions: [('Try again', _load)])
      else if (salons == null)
        const Center(child: CircularProgressIndicator())
      else ...[
        if (salons.isEmpty && _claims.isEmpty)
          const EmptyNote(
              icon: Icons.fact_check_rounded,
              title: 'Nothing is waiting',
              body: 'New shops, salons and owner requests will show here.'),
        for (final c in _claims)
          SalonBox(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SalonHead('Owner request: ${c['salon_name']}'),
              Text(
                  '${c['person']} (@${c['username']}), ${c['phone']}\n\n${c['message']}',
                  style: const TextStyle(fontSize: 14.5, height: 1.5)),
              const SizedBox(height: 10),
              Text(
                  '${c['salon_phone']}'.isEmpty
                      ? 'There is no listed number. Visit it, or check another way, before you approve.'
                      : 'Call the listed number, ${c['salon_phone']}, and ask if this person owns it. Do not rely on the number they gave.',
                  style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF8A3208))),
              const SizedBox(height: 10),
              if ('${c['salon_phone']}'.isNotEmpty)
                TextButton.icon(
                    onPressed: () => dial('${c['salon_phone']}'),
                    icon: const Icon(Icons.call_rounded, size: 18),
                    label: const Text('Call the listed number')),
              _buttons('salon-claims', '${c['id']}'),
            ]),
          ),
        for (final s in salons)
          SalonBox(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SalonHead('New ${s.isShop ? 'shop' : 'salon'}: ${s.name}'),
              Text(
                  '${kindName(s.kind)}\n${s.address}, ${s.area}\n${s.phone}${s.about.isEmpty ? '' : '\n\n${s.about}'}\n\n${s.services.map((v) => '${v.name} ₹${v.price}').join(', ')}',
                  style: const TextStyle(fontSize: 14.5, height: 1.5)),
              Wrap(children: [
                TextButton(
                    onPressed: () => salonRoute(s), child: const Text('See on map')),
                TextButton(
                    onPressed: () => dial(s.phone), child: const Text('Call')),
              ]),
              _buttons('salons', s.id),
            ]),
          ),
      ],
    ]);
  }
}
