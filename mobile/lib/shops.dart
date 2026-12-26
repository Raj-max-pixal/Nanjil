import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'empty_state.dart';
import 'gov_services.dart' show dial;
import 'home_food.dart' show FoodTag;
import 'near_me.dart';
import 'photo_data.dart' show tilePhotos;
import 'salon_booking.dart';
import 'salon_owner.dart';
import 'salons.dart';
import 'spot_detail_screen.dart' show openLink;
import 'transit_data.dart';
import 'travel.dart' show ItemPhoto;
import 'ui/auth_prompt.dart';
import 'ui/photo_ui.dart' show PhotoFill;
import 'theme.dart';

/// Kinds of shop, in the order people look for them.
const shopKinds = <String, (String, String, IconData)>{
  'grocery': ('Supermarkets', 'சூப்பர் மார்க்கெட்', Icons.shopping_basket_rounded),
  'mall': ('Malls', 'மால்', Icons.local_mall_rounded),
  'clothes': ('Clothes and shoes', 'துணி, காலணி', Icons.checkroom_rounded),
  'food': ('Restaurants', 'உணவகங்கள்', Icons.restaurant_rounded),
  'bakery': ('Bakeries', 'பேக்கரிகள்', Icons.bakery_dining_rounded),
  'electronics': ('Phones and electronics', 'போன், மின்னணு', Icons.devices_rounded),
  'jewellery': ('Jewellery', 'நகைகள்', Icons.diamond_rounded),
  'market': ('Markets', 'சந்தைகள்', Icons.storefront_rounded),
  'home': ('Home and hardware', 'வீட்டுப் பொருட்கள்', Icons.home_repair_service_rounded),
  'books': ('Books', 'புத்தகங்கள்', Icons.menu_book_rounded),
  'craft': ('Crafts and local makers', 'கைவினை', Icons.palette_rounded),
  'print': ('Xerox, print and e-Sevai', 'ஜெராக்ஸ், பிரிண்ட், இ-சேவை', Icons.print_rounded),
  'laundry': ('Laundry', 'சலவை', Icons.local_laundry_service_rounded),
  'tailor': ('Tailors', 'தையல்', Icons.design_services_rounded),
  'repair': ('Phone and computer repair', 'போன், கணினி பழுது', Icons.phonelink_setup_rounded),
  'garage': ('Garages', 'மெக்கானிக்', Icons.car_repair_rounded),
  'medical': ('Medical shops', 'மருந்துக் கடைகள்', Icons.local_pharmacy_rounded),
  'optical': ('Opticians', 'கண் கண்ணாடி', Icons.visibility_rounded),
  'photo': ('Photo studios', 'ஸ்டுடியோ', Icons.photo_camera_rounded),
  'tuition': ('Tuition and classes', 'டியூஷன், வகுப்புகள்', Icons.school_rounded),
  'gym': ('Gyms', 'ஜிம்', Icons.fitness_center_rounded),
  'pet': ('Pets and vets', 'செல்லப் பிராணி', Icons.pets_rounded),
  'courier': ('Couriers', 'கூரியர்', Icons.local_shipping_rounded),
  'water': ('Water supply', 'தண்ணீர்', Icons.water_drop_rounded),
  'theatre': ('Cinema theatres', 'திரையரங்குகள்', Icons.theaters_rounded),
  'games': ('Games and turfs', 'விளையாட்டு, டர்ஃப்', Icons.sports_esports_rounded),
  'hospital': ('Hospitals', 'மருத்துவமனைகள்', Icons.local_hospital_rounded),
  'park': ('Parks and grounds', 'பூங்கா, மைதானம்', Icons.park_rounded),
  'other': ('Other shops', 'மற்ற கடைகள்', Icons.store_rounded),
};

/// Places that are booked by date, and food cooked at home.
const moreKinds = <String, (String, String, IconData)>{
  'homefood': ('Home food', 'வீட்டுச் சாப்பாடு', Icons.soup_kitchen_rounded),
  'stay': ('Places to stay', 'தங்குமிடம்', Icons.hotel_rounded),
  'school': ('School', 'பள்ளி', Icons.school_rounded),
  'college': ('College', 'கல்லூரி', Icons.account_balance_rounded),
  'vehicle': ('Vehicle rental', 'வாடகை வண்டி', Icons.directions_car_rounded),
};

(String, String, IconData)? _kindOf(String kind) =>
    shopKinds[kind] ?? moreKinds[kind];

IconData kindIcon(String kind) =>
    _kindOf(kind)?.$3 ?? Icons.content_cut_rounded;
String kindName(String kind) => kind == 'salon'
    ? tr('Salon', 'சலூன், பார்லர்')
    : tr(_kindOf(kind)?.$1 ?? 'Shop', _kindOf(kind)?.$2 ?? 'கடை');

/// Supermarkets, malls, clothes, restaurants and every other shop.
class ShopsScreen extends StatefulWidget {
  final List<Salon>? shops;
  final String kind, query;
  const ShopsScreen({super.key, this.shops, this.kind = '', this.query = ''});
  @override
  State<ShopsScreen> createState() => _ShopsScreenState();
}

class _ShopsScreenState extends State<ShopsScreen> {
  late List<Salon>? _all = widget.shops;
  late final _search = TextEditingController(text: widget.query);
  late String _kind = widget.kind;
  bool _failed = false, _order = false, _open = false;
  int _near = 0;
  LatLng? _here;

  @override
  void initState() {
    super.initState();
    if (_all == null) _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final rows = await ApiClient.instance.getShops();
      if (mounted) setState(() => _all = rows.map(Salon.fromJson).toList());
    } catch (_) {
      if (mounted) setState(() => _failed = _all == null);
    }
  }

  LatLng get _from =>
      _here ?? LatLng(transitTowns[_near].lat, transitTowns[_near].lng);

  List<Salon> get _shown {
    final q = _search.text.trim().toLowerCase();
    final rows = [
      for (final s in _all ?? const <Salon>[])
        if ((_kind.isEmpty || s.kind == _kind) &&
            (!_order || s.bookable) &&
            (!_open || s.openAt(istNow()) == true) &&
            '${s.name} ${s.area} ${s.address} ${shopKinds[s.kind]?.$1 ?? ''} ${shopKinds[s.kind]?.$2 ?? ''}'
                .toLowerCase()
                .contains(q))
          (s, salonDistance(s, _from).$1)
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    return [for (final r in rows) r.$1];
  }

  /// Opened for food: a food photo, then the places to eat, with nothing in between.
  bool get _food => widget.kind == 'food' && _kind == 'food';

  Widget _foodTop() {
    final photo = tilePhotos['food']!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: SizedBox(
          height: 230,
          child: Stack(fit: StackFit.expand, children: [
            PhotoFill(photo),
            const DecoratedBox(
                decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x22000000), Color(0xCC000000)]))),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(tr('Where to eat in Nagercoil', 'நாகர்கோவிலில் எங்கே சாப்பிடலாம்'),
                        style: const TextStyle(
                            color: Colors.white, fontSize: 24, height: 1.15, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                        style: FilledButton.styleFrom(
                            backgroundColor: brand(salonLime), foregroundColor: salonInk),
                        onPressed: () => _signedIn(const MySalonBookingsScreen()),
                        icon: const Icon(Icons.shopping_bag_rounded, size: 18),
                        label: Text(tr('My orders', 'என் ஆர்டர்கள்'))),
                    const SizedBox(height: 8),
                    Text('${tr('Photo', 'படம்')}: ${photo.credit}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white70, fontSize: 11)),
                  ]),
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _signedIn(Widget screen) async {
    if (!await ensureSignedIn(context) || !mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final shown = _shown, food = _food;
          return SalonPage(
            title: food ? tr('Food', 'உணவு') : tr('Shops and restaurants', 'கடைகள், உணவகங்கள்'),
            onRefresh: _load,
            children: [
              if (food)
                _foodTop()
              else
              SalonBox(
                color: salonInk,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr('Shop local, skip the queue', 'உள்ளூரில் வாங்குவோம்'),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              height: 1.2,
                              fontWeight: FontWeight.w900)),
                      const SizedBox(height: 6),
                      Text(
                          tr('Find a shop, check prices and reviews, order ahead and collect. You pay at the shop.',
                              'கடையைத் தேடி, விலை, விமர்சனம் பார்த்து, முன்கூட்டியே ஆர்டர் செய்து வாங்கிக்கொள்ளுங்கள். கடையில் பணம் செலுத்தலாம்.'),
                          style: const TextStyle(
                              color: Color(0xFFC9C4DA),
                              fontSize: 14,
                              height: 1.45)),
                      const SizedBox(height: 14),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        FilledButton.icon(
                            style: FilledButton.styleFrom(
                                backgroundColor: brand(salonLime),
                                foregroundColor: salonInk),
                            onPressed: () =>
                                _signedIn(const MySalonBookingsScreen()),
                            icon: const Icon(Icons.shopping_bag_rounded, size: 18),
                            label: Text(tr('My orders', 'என் ஆர்டர்கள்'))),
                        OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white54)),
                            onPressed: () => _signedIn(const SalonDeskScreen()),
                            icon: const Icon(Icons.storefront_rounded, size: 18),
                            label: Text(tr('I own a shop', 'நான் உரிமையாளர்'))),
                      ]),
                    ]),
              ),
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: tr('Search shop, type or town', 'கடை, வகை அல்லது ஊர்')),
              ),
              const SizedBox(height: 10),
              if (!food) Wrap(spacing: 7, runSpacing: 7, children: [
                salonChip(tr('All', 'அனைத்தும்'), _kind.isEmpty,
                    () => setState(() => _kind = '')),
                for (final k in shopKinds.entries)
                  if (_kind == k.key ||
                      (_all ?? const []).any((s) => s.kind == k.key))
                    salonChip(tr(k.value.$1, k.value.$2), _kind == k.key,
                        () => setState(() => _kind = k.key)),
              ]),
              const SizedBox(height: 8),
              Wrap(
                  spacing: 8,
                  runSpacing: 6,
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
                        here: _here,
                        onChanged: (v) => setState(() => _here = v)),
                    if (food)
                      salonChip(tr('All shops', 'அனைத்துக் கடைகள்'), false,
                          () => setState(() => _kind = '')),
                    salonChip(tr('Order in app', 'ஆப்பில் ஆர்டர்'), _order,
                        () => setState(() => _order = !_order)),
                    salonChip(tr('Open now', 'திறந்துள்ளது'), _open,
                        () => setState(() => _open = !_open)),
                  ]),
              const SizedBox(height: 10),
              if (_failed)
                EmptyNote(
                    icon: Icons.wifi_off_rounded,
                    title: tr('Shops did not load', 'பட்டியல் கிடைக்கவில்லை'),
                    body: tr('The server may be waking up. Try again in a minute.',
                        'சர்வர் தொடங்கிக்கொண்டிருக்கலாம். ஒரு நிமிடத்தில் முயலவும்.'),
                    actions: [(tr('Try again', 'மீண்டும் முயல்க'), _load)])
              else if (_all == null)
                const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(child: CircularProgressIndicator()))
              else if (shown.isEmpty)
                EmptyNote(
                    icon: Icons.storefront_rounded,
                    title: _order
                        ? tr('No shop takes orders here yet', 'இன்னும் எந்தக் கடையும் ஆர்டர் ஏற்கவில்லை')
                        : tr('No shop matches', 'பொருந்தும் கடை இல்லை'),
                    body: _order
                        ? tr('Owners are just starting to join. You can still see the shops and visit them.',
                            'உரிமையாளர்கள் இணையத் தொடங்கியுள்ளனர். கடைகளைப் பார்த்து நேரில் செல்லலாம்.')
                        : _open
                            ? tr('We only know the hours of some shops. Turn off Open now to see the rest.',
                                'சில கடைகளின் நேரம் மட்டுமே தெரியும். மற்றவற்றைப் பார்க்க "திறந்துள்ளது" அணைக்கவும்.')
                            : tr('Try another word or type.', 'வேறு சொல் அல்லது வகையை முயலவும்.'),
                    actions: [
                      (tr('Show all shops', 'அனைத்தும் காட்டு'),
                          () => setState(() {
                                _kind = '';
                                _order = _open = false;
                                _search.clear();
                              })),
                    ])
              else ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                      tr('${shown.length} places, nearest first', '${shown.length} இடங்கள், அருகிலுள்ளது முதலில்'),
                      style: TextStyle(fontSize: 13.5, color: fore(salonMuted))),
                ),
                for (final s in shown)
                  SalonCard(s, distance: salonDistance(s, _from), onBack: _load),
              ],
              const SizedBox(height: 6),
              Text(
                  tr('This is not a full list. Names and places are from © OpenStreetMap contributors and the chains\' own websites, checked 22 and 23 Dec 2026. Shops can move or close, so check before you go. Distances are straight-line.',
                      'இது முழுப் பட்டியல் அல்ல. பெயர், இடம்: © OpenStreetMap பங்களிப்பாளர்கள், நிறுவன இணையதளங்கள் (22, 23 டிச 2026). கடைகள் மாறலாம் அல்லது மூடப்படலாம்; செல்லும் முன் பார்க்கவும். தூரம் நேர்கோட்டில்.'),
                  style: TextStyle(
                      fontSize: 12.5, height: 1.5, color: fore(salonMuted))),
            ],
          );
        },
      );
}

/// Fills a basket from the shop's own price list, to collect and pay there.
class OrderScreen extends StatefulWidget {
  final Salon shop;
  final String? itemId;
  const OrderScreen(this.shop, {super.key, this.itemId});
  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  late Salon _shop = widget.shop;
  final _basket = <String, int>{};
  late DateTime _day = firstOpenDay(widget.shop.hours);
  String? _time;
  bool _failed = false, _busy = false;
  String _error = '', _q = '';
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
    _shop.services.isEmpty ? _load() : _start();
  }

  bool get _home => _shop.kind == 'homefood';

  /// Home food is cooked for one day, so only that day's dishes show.
  bool _onDay(SalonService v) => v.forDay == null || v.forDay == _day;

  void _start() {
    final n = istNow(), today = DateTime(n.year, n.month, n.day);
    final wanted = _shop.services.where((v) => v.id == widget.itemId).firstOrNull;
    final days = [
      for (final v in _shop.services)
        if (v.forDay != null && !v.forDay!.isBefore(today) && v.stock != 0) v.forDay!
    ]..sort();
    final day = wanted?.forDay ?? days.firstOrNull;
    if (day != null) _day = day;
    if (wanted != null && wanted.stock != 0) _basket[wanted.id] = 1;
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
      final s = Salon.fromJson(await ApiClient.instance.getSalon(_shop.id));
      if (mounted) {
        final first = _shop.services.isEmpty;
        setState(() {
          _shop = s;
          if (first) _start();
          _basket.removeWhere((id, _) => !s.services.any((v) => v.id == id));
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  int get _total => _shop.services
      .fold(0, (sum, v) => sum + v.price * (_basket[v.id] ?? 0));
  int get _count => _basket.values.fold(0, (a, b) => a + b);

  /// Half hours the shop is open, at least an hour from now.
  List<String> get _times {
    final h = _shop.hours?[_day.weekday - 1];
    if (h == null) return const [];
    final now = istNow();
    final today = _day == DateTime(now.year, now.month, now.day);
    return [
      for (var m = (minuteOf(h.$1) / 30).ceil() * 30; m < minuteOf(h.$2); m += 30)
        if (!today || m > now.hour * 60 + now.minute + (_home ? 30 : 60)) clockOf(m)
    ];
  }

  /// A print job can be hundreds of pages.
  int get _limit => _shop.kind == 'print' ? 1000 : 50;

  void _change(String id, int by) => setState(() {
        final n = (_basket[id] ?? 0) + by;
        n <= 0 ? _basket.remove(id) : _basket[id] = n.clamp(1, _limit);
      });

  Future<void> _send() async {
    final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    final ten = digits.length == 12 && digits.startsWith('91')
        ? digits.substring(2)
        : digits;
    final problem = _basket.isEmpty
        ? tr('Add something to your order.', 'ஆர்டரில் எதையாவது சேர்க்கவும்.')
        : _basket.length > 40
            ? tr('One order can have up to 40 different things.', 'ஒரு ஆர்டரில் 40 பொருட்கள் வரை.')
            : !_times.contains(_time)
                ? tr('Choose when you will collect it.', 'எப்போது வாங்குவீர்கள் எனத் தேர்ந்தெடுக்கவும்.')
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
          await ApiClient.instance.orderFromShop(_shop.id, {
        'items': [
          for (final e in _basket.entries) {'id': e.key, 'quantity': e.value}
        ],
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
      _load(); // prices may have changed
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final times = _times;
          final shown = _shop.services
              .where((v) => _onDay(v) && v.name.toLowerCase().contains(_q))
              .toList();
          return SalonPage(
            title: tr('Order to collect', 'ஆர்டர் செய்து வாங்க'),
            children: _shop.services.isEmpty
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
                    Text(_shop.name,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w900)),
                    Text(_shop.address,
                        style: TextStyle(
                            fontSize: 14, height: 1.45, color: fore(salonMuted))),
                    const SizedBox(height: 16),
                    if (_shop.services.length > 10) ...[
                      TextField(
                          onChanged: (v) =>
                              setState(() => _q = v.trim().toLowerCase()),
                          decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.search_rounded),
                              hintText: tr('Search this shop', 'இந்தக் கடையில் தேடு'))),
                      const SizedBox(height: 12),
                    ],
                    if (_home) ...[
                      SalonHead(tr('Day', 'நாள்')),
                      _days(),
                      const SizedBox(height: 14),
                    ],
                    SalonBox(
                      child: Column(children: [
                        if (shown.isEmpty)
                          Text(_home
                              ? tr('Nothing is cooked for this day. Choose another.',
                                  'இந்த நாளுக்கு உணவு இல்லை. வேறு நாளைத் தேர்ந்தெடுக்கவும்.')
                              : tr('Nothing matches.', 'பொருந்தவில்லை.')),
                        for (final v in shown) _item(v),
                      ]),
                    ),
                    SalonHead(tr('Collect on', 'வாங்கும் நாள்')),
                    _home
                        ? Text(niceDay(_day),
                            style: const TextStyle(fontWeight: FontWeight.w800))
                        : _days(),
                    const SizedBox(height: 14),
                    if (times.isEmpty)
                      Text(
                          tr('No time left on this day. Choose another.',
                              'இந்த நாளில் நேரம் இல்லை. வேறு நாளைத் தேர்ந்தெடுக்கவும்.'),
                          style: TextStyle(color: fore(salonMuted)))
                    else
                      Align(
                        alignment: Alignment.centerLeft,
                        child: SizedBox(
                          width: 240,
                          child: DropdownButtonFormField<String>(
                            key: ValueKey(_day),
                            value: times.contains(_time) ? _time : null,
                            isExpanded: true,
                            decoration: InputDecoration(labelText: tr('Time', 'நேரம்')),
                            items: [
                              for (final t in times)
                                DropdownMenuItem(value: t, child: Text(niceTime(t))),
                            ],
                            onChanged: (v) => setState(() => _time = v),
                          ),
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
                            labelText: _home
                                ? tr('Allergies, or a note for the cook (optional)',
                                    'ஒவ்வாமை அல்லது குறிப்பு (விருப்பம்)')
                                : tr('Note for the shop (optional)',
                                    'கடைக்குக் குறிப்பு (விருப்பம்)'))),
                    Text(
                        _home
                        ? tr('Your name, number and order go to this cook only. You get their address and number when they accept. You pay when you collect.',
                            'பெயர், எண், ஆர்டர் இந்தச் சமைப்பவருக்கு மட்டுமே செல்லும். அவர் ஏற்றதும் முகவரி, எண் கிடைக்கும். வாங்கும்போது பணம் செலுத்தலாம்.')
                        : tr('Your name, number and order go to this shop only. You pay when you collect. The shop may call you if something is out of stock.',
                            'பெயர், எண், ஆர்டர் இந்தக் கடைக்கு மட்டுமே செல்லும். வாங்கும்போது பணம் செலுத்தலாம். பொருள் இல்லையெனில் கடை அழைக்கலாம்.'),
                        style: TextStyle(
                            fontSize: 13, height: 1.45, color: fore(salonMuted))),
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
                        onPressed: _busy ? null : _send,
                        child: Text(_busy
                            ? tr('Sending…', 'அனுப்புகிறது…')
                            : _count == 0
                                ? tr('Add items to order', 'பொருட்களைச் சேர்க்கவும்')
                                : tr('Order $_count for ₹$_total', '$_count பொருட்கள், ₹$_total ஆர்டர்'))),
                  ],
          );
        },
      );

  Widget _days() => DayStrip(
      selected: _day,
      hours: _shop.hours,
      days: 7,
      onChanged: (d) => setState(() {
            _day = d;
            _basket.removeWhere(
                (id, _) => _shop.services.any((v) => v.id == id && !_onDay(v)));
          }));

  Widget _item(SalonService v) {
    final n = _basket[v.id] ?? 0;
    final most = v.stock == null || v.stock! > _limit ? _limit : v.stock!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        ItemPhoto(v.photoId, v.name, size: 60),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (v.food.isNotEmpty) FoodTag(v.food),
            Text(v.name,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            Text(
                '₹${v.price}${v.stock == null ? '' : ' · ${v.stock == 0 ? tr('Sold out', 'தீர்ந்தது') : tr('${v.stock} left', '${v.stock} உள்ளது')}'}',
                style: TextStyle(fontSize: 14, color: fore(salonMuted))),
            if (v.details.isNotEmpty)
              Text(v.details,
                  style: TextStyle(
                      fontSize: 13, height: 1.4, color: fore(salonMuted))),
          ]),
        ),
        if (n > 0) ...[
          IconButton(
              tooltip: tr('One less ${v.name}', '${v.name} ஒன்று குறை'),
              onPressed: () => _change(v.id, -1),
              icon: const Icon(Icons.remove_circle_outline_rounded)),
          Text('$n',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
        ],
        IconButton(
            tooltip: tr('Add ${v.name}', '${v.name} சேர்'),
            onPressed: n >= most ? null : () => _change(v.id, 1),
            icon: const Icon(Icons.add_circle_rounded, color: salonViolet)),
        if (_shop.kind == 'print')
          TextButton(
              onPressed: n >= most ? null : () => _change(v.id, 10),
              child: const Text('+10')),
      ]),
    );
  }
}

/// For shops that have not joined: prepares the call or message.
class AskShopScreen extends StatefulWidget {
  final Salon shop;
  const AskShopScreen(this.shop, {super.key});
  @override
  State<AskShopScreen> createState() => _AskShopScreenState();
}

class _AskShopScreenState extends State<AskShopScreen> {
  final _list = TextEditingController();

  @override
  void dispose() {
    _list.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final s = widget.shop;
          String text() => tr(
              'Hello ${s.name}, do you have these, and what do they cost?\n${_list.text.trim()}',
              'வணக்கம் ${s.name}, இவை கிடைக்குமா? விலை என்ன?\n${_list.text.trim()}');
          return SalonPage(title: tr('Ask the shop', 'கடையில் கேட்க'), children: [
            Text(s.name,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            SalonBox(
              color: const Color(0xFFFFF0C7),
              child: Text(
                  tr('This shop has not joined Naanjil yet, so it cannot get orders from the app. Write your list, then call or message them.',
                      'இந்தக் கடை இன்னும் நாஞ்சிலில் இணையவில்லை; ஆப் ஆர்டர் அவர்களுக்குச் செல்லாது. பட்டியலை எழுதி அழைக்கவும் அல்லது செய்தி அனுப்பவும்.'),
                  style: TextStyle(
                      fontSize: 14, height: 1.5, color: fore(Color(0xFF4A3200)))),
            ),
            TextField(
                controller: _list,
                minLines: 4,
                maxLines: 10,
                maxLength: 800,
                decoration: InputDecoration(
                    labelText: tr('What do you need?', 'என்ன வேண்டும்?'),
                    hintText: tr('Rice 5 kg\nMilk 1 litre', 'அரிசி 5 கிலோ\nபால் 1 லிட்டர்'))),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.icon(
                  onPressed: () => dial(s.phone),
                  icon: const Icon(Icons.call_rounded, size: 18),
                  label: Text(tr('Call ${s.phone}', 'அழை ${s.phone}'))),
              if (s.mobile)
                OutlinedButton.icon(
                    onPressed: () {
                      if (_list.text.trim().isEmpty) {
                        saySalon(context, tr('Write what you need first.', 'என்ன வேண்டும் என முதலில் எழுதவும்.'));
                      } else {
                        whatsApp(s.phone, text());
                      }
                    },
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

/// Home shortcuts to each kind of shop.
class ShopsSection extends StatelessWidget {
  const ShopsSection({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          void open(String kind) => Navigator.push(context,
              MaterialPageRoute(builder: (_) => ShopsScreen(kind: kind)));
          return Material(
            color: const Color(0xFF0F3D3E),
            borderRadius: BorderRadius.circular(30),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(tr('Shops and restaurants', 'கடைகள், உணவகங்கள்'),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                height: 1.25,
                                fontWeight: FontWeight.w900)),
                        TextButton(
                            style: TextButton.styleFrom(foregroundColor: salonLime),
                            onPressed: () => open(''),
                            child: Text(tr('See all shops →', 'அனைத்தும் →'))),
                      ]),
                ),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final k in ['grocery', 'mall', 'clothes', 'food', 'bakery', 'electronics', 'jewellery', 'market'])
                    ActionChip(
                        backgroundColor: const Color(0xFF1C5556),
                        side: BorderSide.none,
                        avatar: Icon(kindIcon(k), size: 18, color: salonLime),
                        label: Text(kindName(k)),
                        labelStyle: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800),
                        onPressed: () => open(k)),
                ]),
              ]),
            ),
          );
        },
      );
}
