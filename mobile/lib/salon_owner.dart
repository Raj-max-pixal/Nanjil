import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'alerts.dart';
import 'city_prefs.dart';
import 'community_photos.dart';
import 'core/api_client.dart';
import 'empty_state.dart';
import 'education.dart' show eduFacts, streamName, streams;
import 'gov_services.dart' show dial;
import 'home_food.dart' show foodMark, foodSafetySite;
import 'salon_booking.dart';
import 'salons.dart';
import 'shops.dart';
import 'spot_detail_screen.dart' show openLink;
import 'theme.dart';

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
          title: tr('This is my ${widget.salon.noun}', 'இது என் ${widget.salon.nounTa}'),
          children: _sent
              ? [
                  EmptyNote(
                      icon: Icons.mark_email_read_rounded,
                      title: tr('Request sent', 'கோரிக்கை அனுப்பப்பட்டது'),
                      body: tr(
                          'A moderator will contact the ${widget.salon.noun} to check. Then you can add prices, hours and photos in My shop desk.',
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
                      style: TextStyle(fontSize: 13, color: fore(salonMuted))),
                  if (_error.isNotEmpty)
                    Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(_error,
                            style: TextStyle(color: fore(Color(0xFFB91C1C))))),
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
                if (salons.isNotEmpty) const AlertSwitch(),
                for (final c in _claims)
                  SalonBox(
                    color: const Color(0xFFFFF0C7),
                    child: Text(
                        c['status'] == 'pending'
                            ? tr('${c['salon_name']}: a moderator is checking your request.',
                                '${c['salon_name']}: உங்கள் கோரிக்கை சரிபார்க்கப்படுகிறது.')
                            : tr('${c['salon_name']}: not approved. ${c['review_note']}',
                                '${c['salon_name']}: ஏற்கப்படவில்லை. ${c['review_note']}'),
                        style: TextStyle(
                            fontSize: 14.5,
                            height: 1.45,
                            color: fore(Color(0xFF4A3200)))),
                  ),
                for (final s in salons) ..._desk(s),
                if (salons.isEmpty)
                  EmptyNote(
                      icon: Icons.storefront_rounded,
                      title: tr('Bring your business to Naanjil',
                          'உங்கள் தொழிலை நாஞ்சிலில் சேர்க்கவும்'),
                      body: tr(
                          'Shops, salons, rooms, rental vehicles and home-cooked food. It is free. If you are already in a list, open your page and say it is yours. Otherwise add it here.',
                          'கடை, சலூன், அறை, வாடகை வண்டி, வீட்டுச் சாப்பாடு: அனைத்தும் இலவசம். ஏற்கெனவே பட்டியலில் இருந்தால் அந்தப் பக்கத்தில் உங்களுடையது எனத் தெரிவிக்கவும். இல்லையெனில் இங்கே சேர்க்கவும்.'),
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
                _ when s.isShop && !s.isRent => s.takingBookings
                    ? tr('Taking orders in the app', 'ஆப்பில் ஆர்டர் ஏற்கிறது')
                    : tr('Not taking orders yet. Add your products and hours, then switch it on.',
                        'இன்னும் ஆர்டர் இல்லை. பொருட்கள், நேரம் சேர்த்து இயக்கவும்.'),
                _ => s.takingBookings
                    ? tr('Taking bookings in the app', 'ஆப்பில் முன்பதிவு ஏற்கிறது')
                    : tr('Not taking bookings yet. Add your prices and hours, then switch it on.',
                        'இன்னும் முன்பதிவு இல்லை. விலை, நேரம் சேர்த்து இயக்கவும்.'),
              },
              style: const TextStyle(
                  color: Color(0xFFC9C4DA), fontSize: 14, height: 1.45)),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: brand(salonLime), foregroundColor: salonInk),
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
          SalonHead(s.isShop && !s.isRent
              ? tr('Were these collected?', 'இவை வாங்கப்பட்டதா?')
              : tr('Did they come?', 'அவர்கள் வந்தார்களா?')),
          for (final b in finish) _card(b),
        ],
        SalonHead(tr('Coming up', 'வரவிருப்பவை')),
        if (next.isEmpty)
          SalonBox(
              child: Text(
                  tr('Nothing yet. New ones show here and under the bell.',
                      'இன்னும் எதுவும் இல்லை. புதியவை இங்கேயும் மணிக் குறியிலும் தோன்றும்.'),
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
              '${b.customer}\n${b.isOrder || b.isRent ? b.what : '${b.service}, ${tr('${b.minutes} min', '${b.minutes} நிமிடம்')}, ₹${b.price}'}${b.note.isEmpty ? '' : '\n“${b.note}”'}',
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
  final name = TextEditingController(),
      price = TextEditingController(),
      details = TextEditingController(),
      stock = TextEditingController(),
      days = TextEditingController();
  final String? id;
  String unit, food;
  DateTime? forDay;
  int minutes;
  _ServiceRow([SalonService? s])
      : id = s?.id,
        unit = s?.unit ?? '',
        food = s?.food ?? '',
        forDay = s?.forDay,
        minutes = s == null || s.minutes == 0 ? 30 : s.minutes {
    name.text = s?.name ?? '';
    price.text = s == null ? '' : '${s.price}';
    details.text = s?.details ?? '';
    stock.text = s?.stock == null ? '' : '${s!.stock}';
    days.text = s?.unit == 'package' ? '${s!.days}' : '2';
  }
  void dispose() {
    for (final c in [name, price, details, stock, days]) {
      c.dispose();
    }
  }
}

/// What most xerox shops sell. The owner adds the prices.
const usualPrints = [
  'A4 black and white, one page',
  'A4 colour, one page',
  'A4 both sides, black and white',
  'A3 black and white, one page',
  'Scan to PDF, one page',
  'Lamination, A4',
  'Spiral binding',
  'Passport photos, 8 copies',
];

/// Adds a salon, or edits one the person owns.
class EditSalonScreen extends StatefulWidget {
  final Salon? salon;

  /// The kind chosen beforehand for a new place.
  final String kind;
  const EditSalonScreen(this.salon, {super.key, this.kind = ''});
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
  late final _fssai = TextEditingController(text: _s?.fssai);
  late String _kind = _s?.kind ?? widget.kind;
  bool get _rent => _kind == 'stay' || _kind == 'vehicle';
  bool get _home => _kind == 'homefood';

  /// The unit a price uses unless it is a package.
  String get _unit => _kind == 'stay' ? 'night' : 'day';
  bool get _shop => _kind.isNotEmpty && _kind != 'salon';
  bool get _edu => _kind == 'school' || _kind == 'college';
  late String _stream = _s?.stream ?? '';
  late final _facts = {
    for (final k in eduFacts.keys) k: TextEditingController(text: _s?.eduItems[k])
  };
  late final _links = {
    for (final k in socialNames.keys) k: TextEditingController(text: _s?.links[k])
  };
  late final _website = TextEditingController(text: _s?.website);
  bool get _visit => visitOnlyKinds.contains(_kind);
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
    for (final c in [_website, ..._facts.values, ..._links.values]) {
      c.dispose();
    }
    for (final c in [_name, _area, _address, _phone, _about, _fssai]) {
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
    } else if (_rent &&
        rows.any((r) => (int.tryParse(r.stock.text.trim()) ?? 0) < 1)) {
      problem = tr('Say how many you have of each, at least 1.',
          'ஒவ்வொன்றும் எத்தனை உள்ளது என எழுதவும் (குறைந்தது 1).');
    } else if (_rent &&
        rows.any((r) =>
            r.unit == 'package' &&
            !((int.tryParse(r.days.text.trim()) ?? 0) >= 1 &&
                int.parse(r.days.text.trim()) <= 30))) {
      problem = tr('A package can last 1 to 30 days.', 'பேக்கேஜ் 1 முதல் 30 நாள் வரை.');
    } else if (_home &&
        rows.any((r) =>
            r.food.isEmpty ||
            r.forDay == null ||
            int.tryParse(r.stock.text.trim()) == null ||
            r.details.text.trim().length < 3)) {
      problem = tr('For each dish, add the main ingredients, veg or non-veg, the day and how many portions.',
          'ஒவ்வொரு உணவுக்கும் பொருட்கள், சைவம்/அசைவம், நாள், எத்தனை பங்கு எனச் சேர்க்கவும்.');
    } else if (_home &&
        !(_fssai.text.trim().isEmpty && !taking) &&
        !RegExp(r'^\d{14}$').hasMatch(_fssai.text.trim())) {
      problem = tr('Enter your 14-digit FSSAI number. You cannot sell food without it.',
          '14 இலக்க FSSAI எண்ணை எழுதவும். அது இல்லாமல் உணவு விற்க முடியாது.');
    } else if (_edu && _stream.isEmpty) {
      problem = tr('Choose the board or type.', 'பாடத்திட்டம் அல்லது வகையைத் தேர்ந்தெடுக்கவும்.');
    } else if (_week.any((d) => d != null && d.$1.compareTo(d.$2) >= 0)) {
      problem = tr('Closing time must be later than opening time.',
          'மூடும் நேரம் திறக்கும் நேரத்துக்குப் பிறகு இருக்க வேண்டும்.');
    } else if (taking && (rows.isEmpty || _week.every((d) => d == null))) {
      problem = tr(
          _shop
              ? tr('To take orders or bookings, add a price and at least one open day.', 'ஆர்டர் அல்லது முன்பதிவு பெற, விலையும் குறைந்தது ஒரு திறந்த நாளும் சேர்க்கவும்.')
              : tr('To take bookings, add a service and at least one open day.', 'முன்பதிவு பெற, ஒரு சேவையும் குறைந்தது ஒரு திறந்த நாளும் சேர்க்கவும்.'),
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
              if (r.id != null) 'id': r.id,
              'details': r.details.text.trim(),
              if (_rent) ...{
                'unit': r.unit == 'package' ? 'package' : _unit,
                'days': r.unit == 'package' ? int.parse(r.days.text.trim()) : 1,
                'stock': int.parse(r.stock.text.trim()),
              },
              if (_home) ...{
                'food': r.food,
                'for_day': isoDay(r.forDay!),
                'stock': int.parse(r.stock.text.trim()),
              },
            }
        ],
        'taking_bookings': taking,
        'auto_confirm': _auto,
        'chairs': _chairs,
        'fssai': _home ? _fssai.text.trim() : '',
        if (!_home) ...{
          'website': _website.text.trim(),
          'links': {for (final e in _links.entries) e.key: e.value.text.trim()},
        },
        if (_edu) ...{
          'stream': _stream,
          'facts': {for (final e in _facts.entries) e.key: e.value.text.trim()},
        },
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
          title: _s?.name ??
              (_home
                  ? tr('Add my kitchen', 'என் சமையலறையைச் சேர்')
                  : tr('Add my place', 'என் இடத்தைச் சேர்')),
          children: [
            if (_s == null) ...[
              SalonHead(tr('What kind of place is it?', 'எந்த வகைக் கடை?')),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in ['salon', ...moreKinds.keys, ...shopKinds.keys])
                  salonChip(kindName(k), _kind == k,
                      () => setState(() {
                            if (_kind != k) _stream = '';
                            _kind = k;
                          })),
              ]),
              const SizedBox(height: 18),
              _field(_name, tr('Name', 'கடையின் பெயர்'), max: 120),
              _field(_area, tr('Town', 'ஊர்'), max: 80),
            ],
            _field(_address, tr('Address', 'முகவரி'), max: 240, lines: 2),
            _field(_phone, tr('Phone', 'கடை தொலைபேசி'),
                type: TextInputType.phone),
            if (_home) ...[
              Text(
                  tr('Your address and phone number stay hidden. A customer sees them only after you accept their order.',
                      'உங்கள் முகவரியும் எண்ணும் மறைவாக இருக்கும். நீங்கள் ஆர்டரை ஏற்ற பிறகே அந்த வாடிக்கையாளர் பார்ப்பார்.'),
                  style: TextStyle(
                      fontSize: 13.5, height: 1.45, color: fore(salonMuted))),
              const SizedBox(height: 12),
              _field(_fssai, tr('FSSAI number, 14 digits', 'FSSAI எண், 14 இலக்கம்'),
                  max: 14, type: TextInputType.number),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                    onPressed: () => openLink(foodSafetySite),
                    child: Text(tr('Get one on the official site',
                        'அதிகாரப்பூர்வ தளத்தில் பெறுக'))),
              ),
            ],
            _field(_about, tr('About (optional)', 'கடையைப் பற்றி (விருப்பம்)'),
                max: 600, lines: 3),
            if (_edu) ...[
              SalonHead(tr('Board or type', 'பாடத்திட்டம் அல்லது வகை')),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final x in streams[_kind]!.keys)
                  salonChip(streamName(_kind, x), _stream == x,
                      () => setState(() => _stream = x)),
              ]),
              const SizedBox(height: 14),
              Text(
                  tr('Write only what you can show on paper. People see that you wrote it yourself. Leave out names of students.',
                      'ஆவணத்துடன் நிரூபிக்கக் கூடியதை மட்டும் எழுதவும். நீங்களே எழுதியது எனத் தெரியும். மாணவர் பெயர் வேண்டாம்.'),
                  style: TextStyle(fontSize: 13.5, height: 1.45, color: fore(salonMuted))),
              const SizedBox(height: 10),
              for (final f in eduFacts.entries)
                _field(_facts[f.key]!, tr(f.value.$1, f.value.$2), max: 600, lines: 2),
            ],
            if (!_home) ...[
              const SizedBox(height: 8),
              SalonHead(tr('Website and social pages (optional)', 'இணையதளம், சமூக ஊடகம் (விருப்பம்)')),
              _field(_website, tr('Website', 'இணையதளம்'), max: 300, type: TextInputType.url),
              for (final n in socialNames.entries)
                _field(_links[n.key]!, tr('${n.value.$1} link', '${n.value.$1} இணைப்பு'), max: 300, type: TextInputType.url),
            ],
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
                              child: Icon(Icons.location_on_rounded,
                                  size: 44, color: fore(Color(0xFFC2185B)))),
                        ]),
                    ],
                  ),
                ),
              ),
              Text('© OpenStreetMap contributors',
                  style: TextStyle(fontSize: 11.5, color: fore(salonMuted))),
            ],
            const SizedBox(height: 20),
            SalonHead(_rent
                ? _kind == 'stay'
                    ? tr('Rooms, packages and prices', 'அறைகள், பேக்கேஜ்கள், விலை')
                    : tr('Vehicles and prices', 'வண்டிகளும் விலைகளும்')
                : _home
                ? tr('Dishes and prices', 'உணவுகளும் விலைகளும்')
                : _edu
                ? tr('Courses and yearly fees (optional)', 'பாடப்பிரிவுகள், ஆண்டுக் கட்டணம் (விருப்பம்)')
                : _shop
                ? tr('Products and prices', 'பொருட்களும் விலைகளும்')
                : tr('Services and prices', 'சேவைகளும் விலைகளும்')),
            if (_kind == 'print' && _rows.every((r) => r.name.text.trim().isEmpty))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: OutlinedButton.icon(
                    onPressed: () => setState(() {
                          _rows
                            ..clear()
                            ..addAll([
                              for (final n in usualPrints) _ServiceRow()..name.text = n
                            ]);
                        }),
                    icon: const Icon(Icons.playlist_add_rounded, size: 18),
                    label: Text(tr('Fill in the usual items', 'வழக்கமானவற்றைச் சேர்'))),
              ),
            for (final (i, r) in _rows.indexed) _service(i, r),
            if (_rows.length < (_shop ? 300 : 40))
              TextButton.icon(
                  onPressed: () => setState(() => _rows.add(_ServiceRow())),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(_rent || _home
                      ? tr('Add another', 'மேலும் சேர்')
                      : _shop
                      ? _edu ? tr('Add a course', 'பாடம் சேர்') : tr('Add a product', 'பொருள் சேர்')
                      : tr('Add a service', 'சேவை சேர்'))),
            const SizedBox(height: 14),
            SalonHead(_home
                ? tr('When people can collect', 'வாங்கும் நேரம்')
                : tr('Opening hours', 'திறந்திருக்கும் நேரம்')),
            SalonBox(child: Column(children: [for (var i = 0; i < 7; i++) _day(i)])),
            if (!_visit)
              SalonBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_shop && !_rent
                        ? tr('Take orders in the app', 'ஆப்பில் ஆர்டர் ஏற்கவும்')
                        : tr('Take bookings in the app', 'ஆப்பில் முன்பதிவு ஏற்கவும்')),
                    value: _taking,
                    onChanged: (v) => setState(() => _taking = v)),
                SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_shop && !_rent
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
                      style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: fore(Color(0xFFB91C1C))))),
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
              _kind == 'stay'
                  ? tr('Room or package, such as AC double room', 'அறை அல்லது பேக்கேஜ், எ.கா. ஏசி டபுள் ரூம்')
                  : _kind == 'vehicle'
                  ? tr('Vehicle, such as Maruti Swift', 'வண்டி, எ.கா. மாருதி ஸ்விஃப்ட்')
                  : _home
                  ? tr('Dish, such as Fish curry meal', 'உணவு, எ.கா. மீன் குழம்பு சாப்பாடு')
                  : _shop
                  ? tr('Product and size, such as Rice 5 kg', 'பொருள், அளவு, எ.கா. அரிசி 5 கிலோ')
                  : tr('Service, such as Haircut', 'சேவை, எ.கா. முடி வெட்டுதல்'),
              max: 80),
          if (_shop)
            _field(
                r.details,
                _home
                    ? tr('Main ingredients, and anything people may be allergic to',
                        'முக்கியப் பொருட்கள், ஒவ்வாமை தரக்கூடியவை')
                    : _rent
                        ? tr('Details: guests or seats, what is included, deposit, km limit',
                            'விவரம்: எத்தனை பேர், என்ன அடங்கும், முன்பணம், கி.மீ. வரம்பு')
                        : tr('Details (optional)', 'விவரம் (விருப்பம்)'),
                max: 240,
                lines: _rent || _home ? 2 : 1),
          if (_rent) _rentFields(r),
          if (_home) _dishFields(r),
          if (_shop && r.id != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                  onPressed: () {
                    salonNames['item:${r.id}'] = r.name.text.trim();
                    openSharePhoto(context, spotId: 'item:${r.id}');
                  },
                  icon: const Icon(Icons.add_a_photo_rounded, size: 18),
                  label: Text(tr('Add its photo', 'இதன் படம் சேர்'))),
            )
          else if (_rent || _home)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(tr('Save first, then you can add its photo here.',
                  'முதலில் சேமிக்கவும்; பிறகு இங்கே படம் சேர்க்கலாம்.'),
                  style: TextStyle(fontSize: 13, color: fore(salonMuted))),
            ),
          Row(children: [
            Expanded(
                child: _field(r.price, _rent && r.unit == 'package' ? tr('Price of the package ₹', 'பேக்கேஜ் விலை ₹') : _kind == 'stay' ? tr('Price a night ₹', 'ஒரு இரவு விலை ₹') : _kind == 'vehicle' ? tr('Price a day ₹', 'ஒரு நாள் விலை ₹') : _edu ? tr('Fee a year ₹', 'ஆண்டுக் கட்டணம் ₹') : tr('Price ₹', 'விலை ₹'),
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

  Widget _rentFields(_ServiceRow r) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          salonChip(
              _kind == 'stay'
                  ? tr('Price by the night', 'இரவுக்கு விலை')
                  : tr('Price by the day', 'நாளுக்கு விலை'),
              r.unit != 'package',
              () => setState(() => r.unit = _unit)),
          salonChip(tr('Whole package', 'முழு பேக்கேஜ்'), r.unit == 'package',
              () => setState(() => r.unit = 'package')),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
              child: _field(r.stock, tr('How many you have', 'எத்தனை உள்ளது'),
                  max: 3, type: TextInputType.number)),
          if (r.unit == 'package') ...[
            const SizedBox(width: 10),
            Expanded(
                child: _field(r.days, tr('Package days', 'பேக்கேஜ் நாட்கள்'),
                    max: 2, type: TextInputType.number)),
          ],
        ]),
      ]);

  Widget _dishFields(_ServiceRow r) {
    final n = istNow(), today = DateTime(n.year, n.month, n.day);
    final tomorrow = DateTime(n.year, n.month, n.day + 1);
    final other =
        r.forDay != null && r.forDay != today && r.forDay != tomorrow;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final f in ['veg', 'egg', 'nonveg'])
          salonChip(foodMark(f).$1, r.food == f, () => setState(() => r.food = f)),
      ]),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        salonChip(tr('Today', 'இன்று'), r.forDay == today,
            () => setState(() => r.forDay = today)),
        salonChip(tr('Tomorrow', 'நாளை'), r.forDay == tomorrow,
            () => setState(() => r.forDay = tomorrow)),
        salonChip(other ? niceDay(r.forDay!) : tr('Another day', 'வேறு நாள்'), other,
            () async {
          final d = await showDatePicker(
              context: context,
              firstDate: today,
              lastDate: today.add(const Duration(days: 7)),
              initialDate: tomorrow);
          if (d != null && mounted) setState(() => r.forDay = d);
        }),
      ]),
      if (r.forDay != null && r.forDay!.isBefore(today))
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(tr('That day has passed. Choose a new day to sell it again.',
              'அந்த நாள் முடிந்தது. மீண்டும் விற்கப் புதிய நாளைத் தேர்ந்தெடுக்கவும்.'),
              style: TextStyle(fontSize: 13, color: fore(Color(0xFFA3300B)))),
        ),
      const SizedBox(height: 12),
      _field(r.stock, tr('Portions left to sell', 'விற்க உள்ள பங்குகள்'),
          max: 3, type: TextInputType.number),
    ]);
  }

  Widget _day(int i) {
    final d = _week[i];
    return Row(children: [
      SizedBox(
          width: 44,
          child: Text(weekdayName(i),
              style: const TextStyle(fontWeight: FontWeight.w800))),
      Expanded(
        child: d == null
            ? Text(tr('Closed', 'விடுமுறை'), style: TextStyle(color: fore(salonMuted)))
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
        'The food safety number does not match',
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
            onPressed: () => _decide(kind, id, true), child: Text(tr('Approve', 'ஒப்புதல்'))),
        OutlinedButton(
            onPressed: () => _decide(kind, id, false), child: Text(tr('Reject', 'நிராகரி'))),
      ]);

  @override
  Widget build(BuildContext context) {
    final salons = _salons;
    return SalonPage(title: tr('Review shops', 'கடைகளைச் சரிபார்'), onRefresh: _load, children: [
      if (_error.isNotEmpty)
        EmptyNote(
            icon: Icons.wifi_off_rounded,
            title: tr('This did not load', 'இது ஏற்றப்படவில்லை'),
            body: _error,
            actions: [('Try again', _load)])
      else if (salons == null)
        const Center(child: CircularProgressIndicator())
      else ...[
        if (salons.isEmpty && _claims.isEmpty)
          EmptyNote(
              icon: Icons.fact_check_rounded,
              title: tr('Nothing is waiting', 'காத்திருப்பவை எதுவும் இல்லை'),
              body: tr('New shops, salons and owner requests will show here.', 'புதிய கடைகள், முடிதிருத்தகங்கள், உரிமையாளர் கோரிக்கைகள் இங்கே தெரியும்.')),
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
                      ? tr('There is no listed number. Visit it, or check another way, before you approve.', 'பட்டியலில் எண் இல்லை. ஒப்புதல் தரும் முன் நேரில் செல்லவும் அல்லது வேறு வழியில் சரிபார்க்கவும்.')
                      : 'Call the listed number, ${c['salon_phone']}, and ask if this person owns it. Do not rely on the number they gave.',
                  style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      fontWeight: FontWeight.w700,
                      color: fore(Color(0xFF8A3208)))),
              const SizedBox(height: 10),
              if ('${c['salon_phone']}'.isNotEmpty)
                TextButton.icon(
                    onPressed: () => dial('${c['salon_phone']}'),
                    icon: const Icon(Icons.call_rounded, size: 18),
                    label: Text(tr('Call the listed number', 'பட்டியலில் உள்ள எண்ணை அழை'))),
              _buttons('salon-claims', '${c['id']}'),
            ]),
          ),
        for (final s in salons)
          SalonBox(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SalonHead('New ${s.noun}: ${s.name}'),
              if (s.isHome) ...[
                Text(
                    'FSSAI number: ${s.fssai.isEmpty ? 'none given' : s.fssai}\nCheck it on the official site first. The name and address must match this person.',
                    style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        fontWeight: FontWeight.w700,
                        color: fore(Color(0xFF8A3208)))),
                TextButton(
                    onPressed: () => openLink(foodSafetySite),
                    child: Text(tr('Open the official site (FoSCoS)', 'அதிகாரப்பூர்வ தளத்தைத் திற (FoSCoS)'))),
              ],
              Text(
                  '${kindName(s.kind)}\n${s.address}, ${s.area}\n${s.phone}${s.about.isEmpty ? '' : '\n\n${s.about}'}\n\n${s.services.map((v) => '${v.name} ₹${v.price}').join(', ')}',
                  style: const TextStyle(fontSize: 14.5, height: 1.5)),
              Wrap(children: [
                TextButton(
                    onPressed: () => salonRoute(s), child: Text(tr('See on map', 'வரைபடத்தில் பார்'))),
                TextButton(
                    onPressed: () => dial(s.phone), child: Text(tr('Call', 'அழை'))),
              ]),
              _buttons('salons', s.id),
            ]),
          ),
      ],
    ]);
  }
}
