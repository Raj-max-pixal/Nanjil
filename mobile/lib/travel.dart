import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'empty_state.dart';
import 'gov_services.dart' show dial;
import 'near_me.dart';
import 'salon_booking.dart';
import 'salon_owner.dart';
import 'salons.dart';
import 'shops.dart';
import 'spot_detail_screen.dart' show openLink;
import 'transit_data.dart';
import 'ui/auth_prompt.dart';
import 'theme.dart';

/// What a price is for: a night, a day, or a package of several.
String unitText(SalonService v) => switch (v.unit) {
      'night' => tr('a night', 'ஒரு இரவு'),
      'day' => tr('a day', 'ஒரு நாள்'),
      'package' => v.days == 1
          ? tr('1-day package', '1 நாள் பேக்கேஜ்')
          : tr('${v.days}-day package', '${v.days} நாள் பேக்கேஜ்'),
      _ => '',
    };

/// The owner's photo of one room, vehicle or dish. Nothing when there is none.
class ItemPhoto extends StatelessWidget {
  final String? photoId;
  final String name;
  final double size;
  const ItemPhoto(this.photoId, this.name, {super.key, this.size = 72});
  @override
  Widget build(BuildContext context) => photoId == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(right: 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
                '${ApiClient.instance.baseUrl}/spot-photos/$photoId/image?size=thumb',
                width: size,
                height: size,
                fit: BoxFit.cover,
                semanticLabel: name,
                errorBuilder: (_, __, ___) => const SizedBox.shrink()),
          ),
        );
}

/// Hotels, lodges and vehicle rental.
class TravelScreen extends StatefulWidget {
  final String kind;
  final List<Salon>? places;
  const TravelScreen({super.key, this.kind = 'stay', this.places});
  @override
  State<TravelScreen> createState() => _TravelScreenState();
}

class _TravelScreenState extends State<TravelScreen> {
  late String _kind = widget.kind;
  late final _lists = <String, List<Salon>>{
    if (widget.places != null)
      for (final k in ['stay', 'vehicle'])
        k: widget.places!.where((s) => s.kind == k).toList(),
  };
  bool _failed = false, _book = false, _priced = false;
  String _q = '';
  // Most visitors stay near the cape.
  int _near = 0;
  LatLng? _here;

  @override
  void initState() {
    super.initState();
    if (widget.kind == 'stay') {
      final i = transitTowns.indexWhere((t) => t.name == 'Kanyakumari');
      if (i > 0) _near = i;
    }
    if (_lists.isEmpty) _load();
  }

  Future<void> _load() async {
    final kind = _kind;
    setState(() => _failed = false);
    try {
      final rows = await ApiClient.instance.getShops(kind);
      if (mounted) {
        setState(() => _lists[kind] = rows.map(Salon.fromJson).toList());
      }
    } catch (_) {
      if (mounted) setState(() => _failed = _lists[kind] == null);
    }
  }

  void _show(String kind) {
    setState(() {
      _kind = kind;
      _failed = false;
    });
    if (_lists[kind] == null) _load();
  }

  LatLng get _from =>
      _here ?? LatLng(transitTowns[_near].lat, transitTowns[_near].lng);

  Future<void> _signedIn(Widget screen) async {
    if (!await ensureSignedIn(context) || !mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final all = _lists[_kind];
          final stay = _kind == 'stay';
          final q = _q.toLowerCase();
          final shown = [
            for (final s in all ?? const <Salon>[])
              if ((!_book || s.bookable) &&
                  (!_priced || s.fromPrice != null) &&
                  '${s.name} ${s.area} ${s.address}'.toLowerCase().contains(q))
                (s, salonDistance(s, _from))
          ]..sort((a, b) => a.$2.$1.compareTo(b.$2.$1));
          return SalonPage(
            title: tr('Stays and vehicle rental', 'தங்குமிடம், வாடகை வண்டி'),
            onRefresh: _load,
            children: [
              SalonBox(
                color: const Color(0xFF12305C),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                      stay
                          ? tr('A room, or a whole package', 'அறை அல்லது முழு பேக்கேஜ்')
                          : tr('A car or bike for your trip', 'பயணத்துக்கு கார் அல்லது பைக்'),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          height: 1.2,
                          fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text(
                      tr('Compare prices, details and photos, then choose your dates. You pay the owner directly.',
                          'விலை, விவரம், படங்களை ஒப்பிட்டு தேதிகளைத் தேர்ந்தெடுங்கள். உரிமையாளரிடம் நேரடியாகப் பணம் செலுத்தலாம்.'),
                      style: const TextStyle(
                          color: Color(0xFFC9D6EE), fontSize: 14, height: 1.45)),
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton.icon(
                        style: FilledButton.styleFrom(
                            backgroundColor: brand(salonLime), foregroundColor: salonInk),
                        onPressed: () => _signedIn(const MySalonBookingsScreen()),
                        icon: const Icon(Icons.event_available_rounded, size: 18),
                        label: Text(tr('My bookings', 'என் முன்பதிவுகள்'))),
                    OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54)),
                        onPressed: () => _signedIn(EditSalonScreen(null, kind: _kind)),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text(stay
                            ? tr('List my rooms', 'என் அறைகளைச் சேர்')
                            : tr('List my vehicles', 'என் வண்டிகளைச் சேர்'))),
                  ]),
                ]),
              ),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in ['stay', 'vehicle'])
                  salonChip(kindName(k), _kind == k, () => _show(k)),
                salonChip(tr('Book in app', 'ஆப்பில் முன்பதிவு'), _book,
                    () => setState(() => _book = !_book)),
                salonChip(tr('Prices shown', 'விலை உள்ளவை'), _priced,
                    () => setState(() => _priced = !_priced)),
              ]),
              const SizedBox(height: 10),
              TextField(
                onChanged: (v) => setState(() => _q = v.trim()),
                decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: tr('Search name or town', 'பெயர் அல்லது ஊர்')),
              ),
              const SizedBox(height: 6),
              Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 210,
                      child: DropdownButton<int>(
                        isExpanded: true,
                        value: _near,
                        onChanged: (v) => setState(() {
                          _near = v ?? 0;
                          _here = null;
                        }),
                        items: [
                          for (var i = 0; i < transitTowns.length; i++)
                            DropdownMenuItem(
                                value: i,
                                child: Text(
                                    tr('Near ${transitTowns[i].name}',
                                        '${transitTowns[i].ta} அருகில்'),
                                    overflow: TextOverflow.ellipsis)),
                        ],
                      ),
                    ),
                    NearMeChip(
                        here: _here, onChanged: (v) => setState(() => _here = v)),
                  ]),
              const SizedBox(height: 10),
              if (_failed)
                EmptyNote(
                    icon: Icons.wifi_off_rounded,
                    title: tr('This list did not load', 'பட்டியல் கிடைக்கவில்லை'),
                    body: tr('The server may be waking up. Try again in a minute.',
                        'சர்வர் தொடங்கிக்கொண்டிருக்கலாம். ஒரு நிமிடத்தில் முயலவும்.'),
                    actions: [(tr('Try again', 'மீண்டும் முயல்க'), _load)])
              else if (all == null)
                const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(child: CircularProgressIndicator()))
              else if (shown.isEmpty)
                EmptyNote(
                    icon: kindIcon(_kind),
                    title: _book
                        ? tr('Nobody takes bookings here yet', 'இன்னும் யாரும் முன்பதிவு ஏற்கவில்லை')
                        : tr('Nothing matches', 'பொருந்தவில்லை'),
                    body: _book
                        ? tr('Owners are just starting to join. You can still call the others from their page.',
                            'உரிமையாளர்கள் இணையத் தொடங்கியுள்ளனர். மற்றவர்களை அவர்களின் பக்கத்திலிருந்து அழைக்கலாம்.')
                        : tr('Try another word or filter.', 'வேறு சொல் அல்லது வடிகட்டியை முயலவும்.'),
                    actions: [
                      (tr('Show all', 'அனைத்தும் காட்டு'),
                          () => setState(() => _book = _priced = false)),
                    ])
              else
                for (final (s, d) in shown)
                  SalonCard(s, distance: d, onBack: _load),
              const SizedBox(height: 6),
              if (!stay) const RentTips(),
              Text(
                  stay
                      ? tr('This is not a full list. Hotel names, places and numbers are from © OpenStreetMap contributors. Distances are straight-line.',
                          'இது முழுப் பட்டியல் அல்ல. விடுதிகளின் பெயர், இடம், எண்: © OpenStreetMap பங்களிப்பாளர்கள். தூரம் நேர்கோட்டில்.')
                      : tr('This is not a full list, and we have not checked these firms. Details are from their own websites, read 23 Dec 2026.',
                          'இது முழுப் பட்டியல் அல்ல; இந்த நிறுவனங்களை நாங்கள் சரிபார்க்கவில்லை. விவரங்கள் அவர்களின் இணையதளங்களிலிருந்து, 23 டிச 2026.'),
                  style: TextStyle(
                      fontSize: 12.5, height: 1.5, color: fore(salonMuted))),
            ],
          );
        },
      );
}

class RentTips extends StatelessWidget {
  const RentTips({super.key});
  @override
  Widget build(BuildContext context) => SalonBox(
        color: const Color(0xFFFFF0C7),
        child: Text(
            tr('Before you drive away: see the registration, insurance and rental permit, photograph any damage, and get the deposit, km limit and fuel rule in writing. Carry your licence.',
                'வண்டியை எடுக்கும் முன்: பதிவு, காப்பீடு, வாடகை அனுமதி ஆகியவற்றைப் பார்க்கவும். சேதங்களைப் படம் எடுக்கவும். முன்பணம், கி.மீ. வரம்பு, எரிபொருள் விதியை எழுத்தில் பெறவும். உரிமம் வைத்திருக்கவும்.'),
            style: TextStyle(
                fontSize: 14, height: 1.5, color: fore(Color(0xFF4A3200)))),
      );
}

DateTime _today() {
  final n = istNow();
  return DateTime(n.year, n.month, n.day);
}

/// Chooses a room, vehicle or package, and the dates.
mixin _RentChoice<T extends StatefulWidget> on State<T> {
  String? itemId;
  late DateTime from = _today().add(const Duration(days: 1));
  late DateTime to = _today().add(const Duration(days: 2));
  void changed() {}

  int nights(SalonService? v) =>
      v?.unit == 'package' ? v!.days : (to.difference(from).inHours / 24).round();

  Future<void> pickDates(SalonService? v) async {
    final first = _today(), last = first.add(const Duration(days: 180));
    if (v?.unit == 'package') {
      final d = await showDatePicker(
          context: context, firstDate: first, lastDate: last, initialDate: from);
      if (d == null || !mounted) return;
      setState(() => from = d);
    } else {
      final r = await showDateRangePicker(
          context: context,
          firstDate: first,
          lastDate: last.add(const Duration(days: 30)),
          initialDateRange: DateTimeRange(start: from, end: to));
      if (r == null || !mounted) return;
      setState(() {
        from = r.start;
        to = r.end.isAfter(r.start)
            ? r.end
            : DateTime(r.start.year, r.start.month, r.start.day + 1);
      });
    }
    changed();
  }

  Widget items(Salon s) => Column(children: [
        for (final v in s.services)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: v.id == itemId ? salonInk : paint(Colors.white),
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  setState(() => itemId = v.id);
                  changed();
                },
                child: Semantics(
                  selected: v.id == itemId,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(children: [
                      ItemPhoto(v.photoId, v.name),
                      Expanded(child: RentLine(v, dark: v.id == itemId)),
                    ]),
                  ),
                ),
              ),
            ),
          ),
      ]);

  Widget dates(Salon s, SalonService? v) {
    final n = nights(v);
    return SalonBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
            v?.unit == 'package'
                ? tr('From ${niceDay(from)}, for $n days', '${niceDay(from)} முதல் $n நாள்')
                : '${niceDay(from)} – ${niceDay(to)}',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
        if (v?.unit != 'package')
          Text(
              s.kind == 'stay'
                  ? tr('$n ${n == 1 ? 'night' : 'nights'}', '$n இரவு')
                  : tr('$n ${n == 1 ? 'day' : 'days'}, returned on the last date',
                      '$n நாள், கடைசி தேதியில் திருப்பித் தரவும்'),
              style: TextStyle(fontSize: 14, color: fore(salonMuted))),
        const SizedBox(height: 10),
        OutlinedButton.icon(
            onPressed: () => pickDates(v),
            icon: const Icon(Icons.date_range_rounded, size: 18),
            label: Text(tr('Change dates', 'தேதியை மாற்று'))),
      ]),
    );
  }
}

/// Name, price, what it is for and the details of one thing to rent.
class RentLine extends StatelessWidget {
  final SalonService v;
  final bool dark;
  const RentLine(this.v, {super.key, this.dark = false});
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(v.name,
            style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: dark ? Colors.white : fore(salonInk))),
        Text('₹${v.price} ${unitText(v)}',
            style: TextStyle(
                fontSize: 15,
                height: 1.5,
                fontWeight: FontWeight.w900,
                color: dark ? salonLime : salonViolet)),
        if (v.details.isNotEmpty)
          Text(v.details,
              style: TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: dark ? const Color(0xFFD9D4E8) : fore(salonMuted))),
      ]);
}

/// Books dates with an owner who has joined.
class RentScreen extends StatefulWidget {
  final Salon place;
  final String? itemId;
  const RentScreen(this.place, {super.key, this.itemId});
  @override
  State<RentScreen> createState() => _RentScreenState();
}

class _RentScreenState extends State<RentScreen> with _RentChoice<RentScreen> {
  late Salon _place = widget.place;
  String _time = '12:00', _error = '';
  int _units = 1, _ask = 0;
  int? _price, _free;
  bool _failed = false, _busy = false, _quoteFailed = false;
  final _name = TextEditingController(),
      _phone = TextEditingController(),
      _note = TextEditingController();

  SalonService? get _item =>
      _place.services.where((v) => v.id == itemId).firstOrNull;

  @override
  void initState() {
    super.initState();
    itemId = widget.itemId;
    _name.text = ApiClient.instance.currentUser?.fullName ?? '';
    ApiClient.instance.readMyPhone().then((p) {
      if (mounted && _phone.text.isEmpty) _phone.text = p;
    }, onError: (_) {});
    _place.services.isEmpty ? _load() : _start();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final s = Salon.fromJson(await ApiClient.instance.getSalon(_place.id));
      if (!mounted) return;
      setState(() => _place = s);
      _start();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _start() {
    if (_item == null) itemId = _place.services.firstOrNull?.id;
    changed();
  }

  @override
  Future<void> changed() async {
    final item = _item;
    if (item == null) return;
    final ask = ++_ask;
    setState(() {
      _price = _free = null;
      _quoteFailed = false;
      _error = '';
    });
    try {
      final q = await ApiClient.instance
          .rentQuote(_place.id, item.id, isoDay(from), isoDay(to), _units);
      if (!mounted || ask != _ask) return;
      setState(() {
        _price = q['price'] as int;
        _free = q['free'] as int;
      });
    } catch (e) {
      if (mounted && ask == _ask) {
        setState(() {
          _quoteFailed = true;
          _error = salonError(e);
        });
      }
    }
  }

  Future<void> _book() async {
    final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    final ten = digits.length == 12 && digits.startsWith('91')
        ? digits.substring(2)
        : digits;
    final problem = _name.text.trim().length < 2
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
          await ApiClient.instance.rentPlace(_place.id, {
        'item_id': itemId,
        'start': isoDay(from),
        'end': isoDay(to),
        'units': _units,
        'time': _time,
        'name': _name.text.trim(),
        'phone': ten,
        'note': _note.text.trim(),
      }));
      ApiClient.instance.writeMyPhone(ten).then((_) {}, onError: (_) {});
      if (!mounted) return;
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => BookingDoneScreen(b)));
    } catch (e) {
      if (!mounted) return;
      await changed(); // someone else may have taken it
      if (mounted) {
        setState(() {
          _busy = false;
          _error = salonError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final item = _item, free = _free;
          final stay = _place.kind == 'stay';
          final able = free != null && free >= _units && !_busy;
          return SalonPage(
            title: tr('Book your dates', 'தேதி முன்பதிவு'),
            children: item == null
                ? [
                    if (_failed)
                      EmptyNote(
                          icon: Icons.wifi_off_rounded,
                          title: tr('Prices did not load', 'விலைகள் கிடைக்கவில்லை'),
                          body: tr('Check your connection and try again.',
                              'இணைப்பைப் பார்த்து மீண்டும் முயலவும்.'),
                          actions: [(tr('Try again', 'மீண்டும் முயல்க'), _load)])
                    else
                      const Padding(
                          padding: EdgeInsets.all(40),
                          child: Center(child: CircularProgressIndicator())),
                  ]
                : [
                    Text(_place.name,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w900)),
                    Text(_place.address,
                        style: TextStyle(
                            fontSize: 14, height: 1.45, color: fore(salonMuted))),
                    const SizedBox(height: 16),
                    SalonHead(tr('Choose one', 'ஒன்றைத் தேர்ந்தெடுக்கவும்')),
                    items(_place),
                    const SizedBox(height: 10),
                    SalonHead(tr('Dates', 'தேதிகள்')),
                    dates(_place, item),
                    Row(children: [
                      Expanded(
                          child: Text(
                              stay
                                  ? tr('How many of this?', 'எத்தனை வேண்டும்?')
                                  : tr('How many vehicles?', 'எத்தனை வண்டிகள்?'),
                              style: const TextStyle(fontWeight: FontWeight.w800))),
                      IconButton(
                          tooltip: tr('Fewer', 'குறை'),
                          onPressed: _units > 1
                              ? () {
                                  _units--;
                                  changed();
                                }
                              : null,
                          icon: const Icon(Icons.remove_circle_outline_rounded)),
                      Text('$_units',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w900)),
                      IconButton(
                          tooltip: tr('More', 'கூட்டு'),
                          onPressed: _units < 20
                              ? () {
                                  _units++;
                                  changed();
                                }
                              : null,
                          icon: const Icon(Icons.add_circle_outline_rounded)),
                    ]),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: 260,
                      child: DropdownButtonFormField<String>(
                        value: _time,
                        isExpanded: true,
                        decoration: InputDecoration(
                            labelText: stay
                                ? tr('When you arrive', 'வரும் நேரம்')
                                : tr('When you collect it', 'எடுக்கும் நேரம்')),
                        items: [
                          for (var m = 360; m <= 1320; m += 60)
                            DropdownMenuItem(
                                value: clockOf(m),
                                child: Text(niceTime(clockOf(m)))),
                        ],
                        onChanged: (v) => setState(() => _time = v ?? _time),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SalonHead(tr('Your details', 'உங்கள் விவரம்')),
                    TextField(
                        controller: _name,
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
                            labelText: stay
                                ? tr('Guests, or anything they should know (optional)',
                                    'எத்தனை பேர், வேறு குறிப்பு (விருப்பம்)')
                                : tr('Trip plan, or anything they should know (optional)',
                                    'பயணத் திட்டம், வேறு குறிப்பு (விருப்பம்)'))),
                    if (!stay) const RentTips(),
                    if (free != null)
                      SalonBox(
                        color: free >= _units
                            ? const Color(0xFFD5F5E3)
                            : const Color(0xFFFDE4D3),
                        child: Text(
                            free >= _units
                                ? tr('Total ₹$_price. You pay the owner directly. Ask about tax, deposit and cancelling before you pay.',
                                    'மொத்தம் ₹$_price. உரிமையாளரிடம் நேரடியாகப் பணம் செலுத்தவும். வரி, முன்பணம், ரத்து விதிகளை முதலில் கேட்கவும்.')
                                : free == 0
                                    ? tr('None are free for all of these days. Try other dates.',
                                        'இந்த நாட்களுக்கு எதுவும் காலியில்லை. வேறு தேதியை முயலவும்.')
                                    : tr('Only $free free for these days.',
                                        'இந்த நாட்களுக்கு $free மட்டுமே உள்ளது.'),
                            style: const TextStyle(
                                fontSize: 14.5,
                                height: 1.45,
                                fontWeight: FontWeight.w700)),
                      ),
                    if (_error.isNotEmpty)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(_error,
                              style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: fore(Color(0xFFB91C1C))))),
                    if (_quoteFailed)
                      TextButton(
                          onPressed: changed,
                          child: Text(tr('Check again', 'மீண்டும் பார்'))),
                    FilledButton(
                        onPressed: able ? _book : null,
                        child: Text(_busy
                            ? tr('Booking…', 'பதிவாகிறது…')
                            : _price == null
                                ? tr('Checking dates…', 'தேதி பார்க்கிறது…')
                                : tr('Book for ₹$_price', '₹$_price பதிவு'))),
                  ],
          );
        },
      );
}

/// For places that have not joined: prepares the call or message.
class AskRentScreen extends StatefulWidget {
  final Salon place;
  final String? itemId;
  const AskRentScreen(this.place, {super.key, this.itemId});
  @override
  State<AskRentScreen> createState() => _AskRentScreenState();
}

class _AskRentScreenState extends State<AskRentScreen>
    with _RentChoice<AskRentScreen> {
  late Salon _place = widget.place;

  @override
  void initState() {
    super.initState();
    itemId = widget.itemId;
    if (_place.services.isEmpty && _place.fromPrice != null) _load();
  }

  Future<void> _load() async {
    try {
      final s = Salon.fromJson(await ApiClient.instance.getSalon(_place.id));
      if (mounted) setState(() => _place = s);
    } catch (_) {
      // The dates and the phone number are enough to ask.
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final s = _place;
          final item = s.services.where((v) => v.id == itemId).firstOrNull;
          final what = item?.name ??
              (s.kind == 'stay' ? tr('a room', 'ஒரு அறை') : tr('a vehicle', 'ஒரு வண்டி'));
          final text = tr(
              'Hello ${s.name}, is $what free from ${niceDay(from)} to ${niceDay(to)}? Please tell me the full price, the deposit and your cancellation rule.',
              'வணக்கம் ${s.name}, ${niceDay(from)} முதல் ${niceDay(to)} வரை $what கிடைக்குமா? மொத்த விலை, முன்பணம், ரத்து விதி சொல்லவும்.');
          return SalonPage(title: tr('Ask for your dates', 'தேதி கேட்க'), children: [
            Text(s.name,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            SalonBox(
              color: const Color(0xFFFFF0C7),
              child: Text(
                  tr('They have not joined Namma Kumari yet, so they cannot get bookings from the app. Choose your dates, then contact them. Nothing is booked until they say yes.',
                      'இவர்கள் இன்னும் நம்ம குமரியில் இணையவில்லை; ஆப் முன்பதிவு செல்லாது. தேதியைத் தேர்ந்தெடுத்துத் தொடர்பு கொள்ளவும். அவர்கள் சம்மதித்த பிறகே உறுதி.'),
                  style: TextStyle(
                      fontSize: 14, height: 1.5, color: fore(Color(0xFF4A3200)))),
            ),
            if (s.services.isNotEmpty) ...[
              SalonHead(tr('What do you need?', 'என்ன வேண்டும்?')),
              PriceDate(s),
              items(s),
              const SizedBox(height: 10),
            ],
            SalonHead(tr('Dates', 'தேதிகள்')),
            dates(s, item),
            SalonBox(
                child: Text(text,
                    style: const TextStyle(fontSize: 14.5, height: 1.5))),
            if (s.kind == 'vehicle') const RentTips(),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (s.phone.isNotEmpty)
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
          ]);
        },
      );
}

/// Says where prices came from, until an owner joins and sets their own.
class PriceDate extends StatelessWidget {
  final Salon s;
  const PriceDate(this.s, {super.key});
  @override
  Widget build(BuildContext context) {
    final d = s.pricesFrom;
    if (d == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
          tr('From their own website, read ${niceDay(d)} ${d.year}. Prices can change, so confirm before you go.',
              'அவர்களின் இணையதளத்தில் ${niceDay(d)} ${d.year} அன்று பார்த்தது. விலை மாறலாம்; முதலில் உறுதி செய்யவும்.'),
          style: TextStyle(fontSize: 13, height: 1.45, color: fore(salonMuted))),
    );
  }
}

/// Home panel for stays and vehicles.
class TravelSection extends StatelessWidget {
  const TravelSection({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => Material(
          color: const Color(0xFF12305C),
          borderRadius: BorderRadius.circular(30),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('Stays and vehicle rental', 'தங்குமிடம், வாடகை வண்டி'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      height: 1.25,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(
                  tr('Rooms, packages, cars and bikes with prices and dates',
                      'அறை, பேக்கேஜ், கார், பைக்: விலையும் தேதியும்'),
                  style: const TextStyle(color: Color(0xFFC9D6EE), fontSize: 14)),
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in ['stay', 'vehicle'])
                  FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: brand(salonLime), foregroundColor: salonInk),
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => TravelScreen(kind: k))),
                      icon: Icon(kindIcon(k), size: 18),
                      label: Text(kindName(k))),
              ]),
            ]),
          ),
        ),
      );
}
