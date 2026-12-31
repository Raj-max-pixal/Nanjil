import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'city_prefs.dart';
import 'community_photos.dart';
import 'here_photo.dart';
import 'core/api_client.dart';
import 'empty_state.dart';
import 'education.dart' show EduFactsBox;
import 'gov_services.dart' show dial;
import 'home_food.dart' show FoodTag;
import 'near_me.dart';
import 'photo_data.dart' show listedPhotos;
import 'salon_booking.dart';
import 'salon_owner.dart';
import 'shops.dart';
import 'spot_detail_screen.dart' show openLink;
import 'transit_data.dart';
import 'travel.dart';
import 'ui/auth_prompt.dart';
import 'ui/photo_ui.dart' show PhotoFill, PhotoGallery;
import 'theme.dart';

const salonInk = Color(0xFF17121F);
const salonMuted = Color(0xFF5B5468);
const salonLime = Color(0xFFC8FF4D);
const salonPage = Color(0xFFF6F4FA);
const salonViolet = Color(0xFF7C3AED);

class SalonService {
  final String id, name;
  final int price, minutes, days;
  final String details, unit, food;

  /// Rooms, vehicles or portions. Null means no limit.
  final int? stock;
  final DateTime? forDay;
  final String? photoId;
  SalonService.fromJson(Map<String, dynamic> j)
      : details = j['details'] as String? ?? '',
        unit = j['unit'] as String? ?? '',
        food = j['food'] as String? ?? '',
        days = j['days'] as int? ?? 1,
        stock = j['stock'] as int?,
        forDay = DateTime.tryParse(j['for_day'] as String? ?? ''),
        photoId = j['photo_id'] as String?,
        id = j['id'] as String,
        name = j['name'] as String,
        price = j['price'] as int,
        minutes = j['minutes'] as int;
}

class SalonReview {
  final String name, body;
  final int rating;
  final bool bookedHere, mine;
  final DateTime at;
  final String role;

  SalonReview.fromJson(Map<String, dynamic> j)
      : name = j['name'] as String,
        body = j['body'] as String,
        rating = j['rating'] as int,
        role = j['role'] as String? ?? '',
        bookedHere = j['booked_here'] as bool,
        mine = j['mine'] as bool,
        at = DateTime.parse(j['created_at'] as String);
}

Map<String, String> _words(Object? m) =>
    {for (final e in (m as Map? ?? const {}).entries) '${e.key}': '${e.value}'};

class Salon {
  final String id, kind, name, area, address, phone, serves, hoursNote;

  /// Social pages, and what each photo shows.
  final Map<String, String> links, photoNotes;

  /// Schools and colleges: board or type, facts by topic, and their sources.
  final String stream;
  final Map<String, String> eduItems;
  final List<(String, String)> eduSources;
  final String about, website, sourceUrl, status, reviewNote, fssai;
  final DateTime? pricesFrom;
  final double? lat, lng;
  final double rating;
  final int reviewCount, chairs, waiting;
  final int? fromPrice;
  final String? photoId;
  final bool bookable, joined, isOwner, takingBookings, autoConfirm;
  final List<(String, String)?>? hours;
  final List<SalonService> services;
  final List<SalonReview> reviews;
  final List<String> photoIds;

  Salon.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        kind = j['kind'] as String? ?? 'salon',
        name = j['name'] as String,
        area = j['area'] as String,
        address = j['address'] as String,
        phone = j['phone'] as String,
        serves = j['serves'] as String,
        hoursNote = j['hours_note'] as String,
        links = _words(j['links']),
        photoNotes = _words(j['photo_notes']),
        stream = '${(j['facts'] as Map?)?['stream'] ?? ''}',
        eduItems = _words((j['facts'] as Map?)?['items']),
        eduSources = [
          for (final x in (j['facts'] as Map?)?['sources'] as List<dynamic>? ?? const [])
            ('${(x as List)[0]}', '${x[1]}')
        ],
        lat = (j['latitude'] as num?)?.toDouble(),
        lng = (j['longitude'] as num?)?.toDouble(),
        rating = (j['rating'] as num).toDouble(),
        reviewCount = j['review_count'] as int,
        fromPrice = j['from_price'] as int?,
        photoId = j['photo_id'] as String?,
        bookable = j['bookable'] as bool,
        about = j['about'] as String? ?? '',
        fssai = j['fssai'] as String? ?? '',
        pricesFrom = DateTime.tryParse(j['prices_from'] as String? ?? ''),
        website = j['website'] as String? ?? '',
        sourceUrl = j['source_url'] as String? ?? '',
        status = j['status'] as String? ?? 'approved',
        reviewNote = j['review_note'] as String? ?? '',
        joined = j['joined'] == true,
        isOwner = j['is_owner'] == true,
        takingBookings = j['taking_bookings'] == true,
        autoConfirm = j['auto_confirm'] == true,
        chairs = j['chairs'] as int? ?? 1,
        waiting = j['waiting'] as int? ?? 0,
        hours = (j['hours'] as List<dynamic>?)
            ?.map((d) => d is List ? ('${d[0]}', '${d[1]}') : null)
            .toList(),
        services = [
          for (final s in j['services'] as List<dynamic>? ?? const [])
            SalonService.fromJson(s as Map<String, dynamic>)
        ],
        reviews = [
          for (final r in j['reviews'] as List<dynamic>? ?? const [])
            SalonReview.fromJson(r as Map<String, dynamic>)
        ],
        photoIds = [
          for (final p in j['photo_ids'] as List<dynamic>? ?? const []) '$p'
        ];

  /// Anything that sells things to take away, rather than appointments.
  bool get isShop => kind != 'salon';

  /// A mall or market has many sellers, so there is nobody to ask.
  bool get visitOnly => visitOnlyKinds.contains(kind);

  /// Booked by date: a room, a vehicle or a package.
  bool get isRent => kind == 'stay' || kind == 'vehicle';

  /// Someone cooking at home. Their address is not public.
  bool get isHome => kind == 'homefood';
  bool get isEducation => kind == 'school' || kind == 'college';
  bool get canAsk =>
      bookable ||
      (!visitOnly &&
          !isHome &&
          (phone.isNotEmpty || (isRent && website.isNotEmpty)));
  String get noun => switch (kind) {
        'salon' => 'salon',
        'stay' => 'place',
        'vehicle' => 'business',
        'homefood' => 'kitchen',
        'school' => 'school',
        'college' => 'college',
        _ => 'shop',
      };
  String get nounTa => switch (kind) {
        'stay' => 'விடுதி',
        'vehicle' => 'நிறுவனம்',
        'homefood' => 'சமையலறை',
        'school' => 'பள்ளி',
        'college' => 'கல்லூரி',
        _ => 'கடை',
      };
  String get askLabel => isRent
      ? bookable
          ? tr('Choose dates', 'தேதி தேர்வு')
          : tr('Ask for dates', 'தேதி கேட்க')
      : isShop
      ? bookable
          ? tr('Order to collect', 'ஆர்டர் செய்து வாங்க')
          : tr('Ask the shop', 'கடையில் கேட்க')
      : bookable
          ? tr('Book a time', 'நேரம் பதிவு')
          : tr('Ask for a time', 'நேரம் கேட்க');

  bool get hasPoint => lat != null && lng != null;

  /// Indian mobile numbers start with 6 to 9. Others cannot use WhatsApp here.
  bool get mobile => RegExp(r'^[6-9]\d{9}$').hasMatch(phone);

  /// True or false when the opening hours are known.
  bool? openAt(DateTime t) {
    final h = hours;
    if (h == null) return null;
    final day = h[t.weekday - 1];
    if (day == null) return false;
    final now = clockOf(t.hour * 60 + t.minute);
    return now.compareTo(day.$1) >= 0 && now.compareTo(day.$2) < 0;
  }
}

/// The time in Kanyakumari, whatever the phone is set to.
DateTime istNow() =>
    DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));

String clockOf(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

int minuteOf(String clock) =>
    int.parse(clock.substring(0, 2)) * 60 + int.parse(clock.substring(3));

/// 14:30 becomes 2:30 pm.
String niceTime(String clock) {
  final m = minuteOf(clock), h = m ~/ 60;
  return '${h % 12 == 0 ? 12 : h % 12}:${(m % 60).toString().padLeft(2, '0')} ${h < 12 ? 'am' : 'pm'}';
}

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _daysTa = ['திங்', 'செவ்', 'புத', 'வியா', 'வெள்', 'சனி', 'ஞாயி'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _monthsTa = [
  'ஜன', 'பிப்', 'மார்', 'ஏப்', 'மே', 'ஜூன்', //
  'ஜூலை', 'ஆக', 'செப்', 'அக்', 'நவ', 'டிச',
];

String monthName(int m) => tr(_months[m - 1], _monthsTa[m - 1]);
String weekdayName(int i) => tr(_days[i], _daysTa[i]);
String niceDay(DateTime d) =>
    '${weekdayName(d.weekday - 1)}, ${d.day} ${tr(_months[d.month - 1], _monthsTa[d.month - 1])}';
String isoDay(DateTime d) => d.toIso8601String().substring(0, 10);

String servesText(String s) => switch (s) {
      'men' => tr('Men', 'ஆண்கள்'),
      'women' => tr('Women', 'பெண்கள்'),
      'all' => tr('Men and women', 'ஆண்கள், பெண்கள்'),
      _ => '',
    };

/// A search on Google Maps for this place, where its photos and ratings live.
String googleMapsSearch(Salon s) =>
    'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('${s.name}, ${s.address.isEmpty ? s.area : s.address}, Kanyakumari district')}';

void salonRoute(Salon s) => openLink(s.hasPoint
    ? 'https://www.google.com/maps/dir/?api=1&destination=${s.lat},${s.lng}'
    : 'https://www.google.com/maps/dir/?api=1&destination=${Uri.encodeComponent('${s.name}, ${s.address}')}');

void whatsApp(String phone, String text) => openLink(
    'https://wa.me/91$phone?text=${Uri.encodeComponent(text)}');

void saySalon(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

String salonError(Object e) => e is ApiException
    ? e.message
    : tr('Something went wrong. Try again.', 'பிழை ஏற்பட்டது. மீண்டும் முயலவும்.');

/// Many sellers, medicines, or classes: nothing to order and collect.
const visitOnlyKinds = {'mall', 'market', 'medical', 'tuition', 'gym', 'theatre', 'games', 'hospital', 'park', 'school', 'college'};

/// Page frame shared by the salon screens.
class SalonPage extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final Widget? bottom;
  const SalonPage(
      {super.key,
      required this.title,
      required this.children,
      this.onRefresh,
      this.bottom});

  @override
  Widget build(BuildContext context) {
    final list = ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
        children: children);
    return Scaffold(
      backgroundColor: paint(salonPage),
      appBar: AppBar(title: Text(title), actions: const [
        Padding(
            padding: EdgeInsets.only(right: 12),
            child: Center(child: LangToggle()))
      ]),
      bottomNavigationBar: bottom,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: onRefresh == null
              ? list
              : RefreshIndicator(onRefresh: onRefresh!, child: list),
        ),
      ),
    );
  }
}

class SalonBox extends StatelessWidget {
  final Widget child;
  final Color color;
  const SalonBox({super.key, required this.child, this.color = Colors.white});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: paint(color),
          borderRadius: BorderRadius.circular(24),
          child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              child: child),
        ),
      );
}

class SalonHead extends StatelessWidget {
  final String text;
  const SalonHead(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text,
          style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w900)));
}

Widget salonChip(String label, bool on, VoidCallback? tap) => ChoiceChip(
      label: Text(label),
      selected: on,
      showCheckmark: false,
      labelStyle: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          color: on ? salonLime : fore(const Color(0xFF4B4458))),
      onSelected: tap == null ? null : (_) => tap(),
    );

/// The salon's own photo, or a plain cover when nobody has shared one.
class SalonCover extends StatelessWidget {
  final String? photoId;
  final String name, kind;
  final bool thumb;
  const SalonCover(this.photoId, this.name,
      {super.key, this.thumb = true, this.kind = 'salon'});

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        DecoratedBox(
            decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: kind == 'salon'
                        ? const [Color(0xFF3B1D6E), Color(0xFF9D2F6B)]
                        : const [Color(0xFF0F3D3E), Color(0xFF1E7A6B)]))),
        Center(
            child: Icon(kindIcon(kind),
                size: 34, color: const Color(0xCCFFFFFF))),
        if (photoId != null)
          Image.network(
              '${ApiClient.instance.baseUrl}/spot-photos/$photoId/image${thumb ? '?size=thumb' : ''}',
              fit: BoxFit.cover,
              semanticLabel: name,
              errorBuilder: (_, __, ___) => const SizedBox.shrink()),
      ]);
}

class SalonStars extends StatelessWidget {
  final double rating;
  final double size;
  const SalonStars(this.rating, {super.key, this.size = 18});
  @override
  Widget build(BuildContext context) => Semantics(
        label: tr('$rating out of 5', '5-இல் $rating'),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 1; i <= 5; i++)
            Icon(
                rating >= i - .25
                    ? Icons.star_rounded
                    : rating >= i - .75
                        ? Icons.star_half_rounded
                        : Icons.star_outline_rounded,
                size: size,
                color: fore(Color(0xFFB45309))),
        ]),
      );
}

String _ratingText(Salon s) => s.reviewCount == 0
    ? tr('No reviews yet', 'விமர்சனம் இல்லை')
    : '${s.rating} (${s.reviewCount})';

class _OpenTag extends StatelessWidget {
  final Salon s;
  const _OpenTag(this.s);
  @override
  Widget build(BuildContext context) {
    final open = s.openAt(istNow());
    if (open == null) {
      return Text(s.hoursNote.isEmpty ? tr('Hours not known', 'நேரம் தெரியவில்லை') : s.hoursNote,
          style: TextStyle(fontSize: 13, color: fore(salonMuted)));
    }
    return Text(open ? tr('Open now', 'திறந்துள்ளது') : tr('Closed now', 'மூடப்பட்டுள்ளது'),
        style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: open ? fore(Color(0xFF0B6B3A)) : fore(Color(0xFFA3300B))));
  }
}

/// Starts a booking, or explains how to reach a salon that has not joined.
void openSalonBooking(BuildContext context, Salon s, [String? serviceId]) =>
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => s.isRent
                ? (s.bookable
                    ? RentScreen(s, itemId: serviceId)
                    : AskRentScreen(s, itemId: serviceId))
                : s.isShop
                ? (s.bookable ? OrderScreen(s) : AskShopScreen(s))
                : s.bookable
                    ? BookSalonScreen(s, serviceId: serviceId)
                    : AskSalonScreen(s)));

/// Distance, and whether it is to the place itself or only to its town.
(double, bool) salonDistance(Salon s, LatLng from) {
  const d = Distance();
  if (s.hasPoint) {
    return (d.as(LengthUnit.Meter, from, LatLng(s.lat!, s.lng!)) / 1000, true);
  }
  final town = transitTowns.where((t) => t.name == s.area).firstOrNull;
  return town == null
      ? (999, false)
      : (d.as(LengthUnit.Meter, from, LatLng(town.lat, town.lng)) / 1000, false);
}

class SalonsScreen extends StatefulWidget {
  final List<Salon>? salons;
  const SalonsScreen({super.key, this.salons});
  @override
  State<SalonsScreen> createState() => _SalonsScreenState();
}

class _SalonsScreenState extends State<SalonsScreen> {
  late List<Salon>? _all = widget.salons;
  bool _failed = false;
  String _q = '', _filter = '';
  int _near = 0;
  LatLng? _here;

  @override
  void initState() {
    super.initState();
    if (_all == null) _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final rows = await ApiClient.instance.getSalons();
      if (mounted) setState(() => _all = rows.map(Salon.fromJson).toList());
    } catch (_) {
      if (mounted) setState(() => _failed = _all == null);
    }
  }

  /// Distance, and whether it is to the salon itself or only to its town.
  (double, bool) _distance(Salon s) {
    final t = transitTowns[_near];
    return salonDistance(s, _here ?? LatLng(t.lat, t.lng));
  }

  List<Salon> get _shown {
    final q = _q.toLowerCase();
    final rows = [
      for (final s in _all ?? const <Salon>[])
        if ('${s.name} ${s.area} ${s.address}'.toLowerCase().contains(q) &&
            switch (_filter) {
              'men' => s.serves == 'men' || s.serves == 'all',
              'women' => s.serves == 'women' || s.serves == 'all',
              'book' => s.bookable,
              'open' => s.openAt(istNow()) == true,
              _ => true,
            })
          (s, _distance(s).$1)
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    return [for (final r in rows) r.$1];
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
          final shown = _shown;
          return SalonPage(
            title: tr('Salons and stylists', 'முடி திருத்தகம், அழகு நிலையம்'),
            onRefresh: _load,
            children: [
              SalonBox(
                color: salonInk,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr('Book your next haircut', 'அடுத்த ஹேர்கட் முன்பதிவு'),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              height: 1.2,
                              fontWeight: FontWeight.w900)),
                      const SizedBox(height: 6),
                      Text(
                          tr('See prices, hours, photos and reviews, then pick a time. You pay at the salon.',
                              'விலை, நேரம், படங்கள், விமர்சனங்கள் பார்த்து நேரத்தைத் தேர்வு செய்யுங்கள். கடையில் பணம் செலுத்தலாம்.'),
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
                            icon: const Icon(Icons.event_available_rounded, size: 18),
                            label: Text(tr('My bookings', 'என் முன்பதிவுகள்'))),
                        OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white54)),
                            onPressed: () => _signedIn(const SalonDeskScreen()),
                            icon: const Icon(Icons.storefront_rounded, size: 18),
                            label: Text(tr('I own a salon', 'நான் உரிமையாளர்'))),
                      ]),
                    ]),
              ),
              TextField(
                onChanged: (v) => setState(() => _q = v.trim()),
                decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText: tr('Search salon or town', 'கடை அல்லது ஊரைத் தேடுக')),
              ),
              const SizedBox(height: 10),
              Wrap(spacing: 7, runSpacing: 7, children: [
                for (final f in [
                  ('', tr('All', 'அனைத்தும்')),
                  ('book', tr('Book in app', 'ஆப்பில் முன்பதிவு')),
                  ('open', tr('Open now', 'திறந்துள்ளது')),
                  ('men', tr('Men', 'ஆண்கள்')),
                  ('women', tr('Women', 'பெண்கள்')),
                ])
                  salonChip(f.$2, _filter == f.$1,
                      () => setState(() => _filter = f.$1)),
              ]),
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
                        here: _here,
                        onChanged: (v) => setState(() => _here = v)),
                  ]),
              const SizedBox(height: 10),
              if (_failed)
                EmptyNote(
                    icon: Icons.wifi_off_rounded,
                    title: tr('Salons did not load', 'பட்டியல் கிடைக்கவில்லை'),
                    body: tr('The server may be waking up. Try again in a minute.',
                        'சர்வர் தொடங்கிக்கொண்டிருக்கலாம். ஒரு நிமிடத்தில் முயலவும்.'),
                    actions: [(tr('Try again', 'மீண்டும் முயல்க'), _load)])
              else if (_all == null)
                const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(child: CircularProgressIndicator()))
              else if (shown.isEmpty)
                EmptyNote(
                    icon: Icons.content_cut_rounded,
                    title: _filter == 'book'
                        ? tr('No salon takes bookings here yet',
                            'இன்னும் எந்தக் கடையும் முன்பதிவு ஏற்கவில்லை')
                        : tr('No salon matches', 'பொருந்தும் கடை இல்லை'),
                    body: _filter == 'book'
                        ? tr('Owners are just starting to join. You can still call or message the others from their page.',
                            'உரிமையாளர்கள் இணையத் தொடங்கியுள்ளனர். மற்றவர்களை அவர்களின் பக்கத்திலிருந்து அழைக்கலாம்.')
                        : tr('Try another word or filter.', 'வேறு சொல் அல்லது வடிகட்டியை முயலவும்.'),
                    actions: [
                      (tr('Show all salons', 'அனைத்தும் காட்டு'),
                          () => setState(() => _filter = '')),
                    ])
              else
                for (final s in shown)
                  SalonCard(s, distance: _distance(s), onBack: _load),
              const SizedBox(height: 6),
              Text(
                  tr('This is not a full list. Details come from the salons\' own websites and © OpenStreetMap contributors, checked 23 Dec 2026. Reviews here are written by people in this app. Distances are straight-line.',
                      'இது முழுப் பட்டியல் அல்ல. விவரங்கள் கடைகளின் இணையதளங்கள், © OpenStreetMap பங்களிப்பாளர்களிடமிருந்து; 23 டிச 2026 அன்று பார்க்கப்பட்டது. விமர்சனங்கள் இந்த ஆப் பயனர்களுடையவை. தூரம் நேர்கோட்டில்.'),
                  style: TextStyle(
                      fontSize: 12.5, height: 1.5, color: fore(salonMuted))),
            ],
          );
        },
      );
}

class SalonCard extends StatelessWidget {
  final Salon s;
  final (double, bool) distance;
  final VoidCallback? onBack;
  const SalonCard(this.s, {super.key, required this.distance, this.onBack});

  @override
  Widget build(BuildContext context) {
    final km = distance.$2 ? ' · ${distance.$1.toStringAsFixed(1)} km' : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: paint(Colors.white),
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () async {
            await Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => SalonDetailScreen(s.id, preview: s)));
            onBack?.call();
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: SizedBox(
                            width: 92,
                            height: 104,
                            child: s.photoId == null && listedPhotos[s.id] != null
                                ? PhotoFill(listedPhotos[s.id], size: 330)
                                : SalonCover(s.photoId, s.name, kind: s.kind))),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.name,
                                style: const TextStyle(
                                    fontSize: 16.5,
                                    height: 1.25,
                                    fontWeight: FontWeight.w900)),
                            const SizedBox(height: 3),
                            Text(
                                s.isShop
                                    ? '${kindName(s.kind)} · ${s.address.isEmpty || s.address.length > 48 ? s.area : s.address}$km'
                                    : '${s.area}$km',
                                style: TextStyle(
                                    fontSize: 13.5, color: fore(salonMuted))),
                            const SizedBox(height: 5),
                            Wrap(
                                spacing: 10,
                                runSpacing: 3,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Row(mainAxisSize: MainAxisSize.min, children: [
                                    Icon(
                                        s.reviewCount == 0
                                            ? Icons.star_outline_rounded
                                            : Icons.star_rounded,
                                        size: 17,
                                        color: fore(Color(0xFFB45309))),
                                    const SizedBox(width: 3),
                                    Flexible(
                                        child: Text(_ratingText(s),
                                            style: const TextStyle(fontSize: 13))),
                                  ]),
                                  _OpenTag(s),
                                ]),
                            if (s.fromPrice != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                  tr('From ₹${s.fromPrice}', '₹${s.fromPrice} முதல்'),
                                  style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w900)),
                            ],
                          ]),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    if (s.canAsk)
                      FilledButton.icon(
                          onPressed: () => openSalonBooking(context, s),
                          icon: Icon(
                              s.isShop && !s.isRent
                                  ? Icons.shopping_bag_rounded
                                  : Icons.event_rounded,
                              size: 18),
                          label: Text(s.askLabel)),
                    // Only real photos of this place, sent by people who took them.
                    if (s.photoId == null)
                      OutlinedButton.icon(
                          onPressed: () => openSharePhoto(context, spotId: 'salon:${s.id}'),
                          icon: const Icon(Icons.add_a_photo_rounded, size: 18),
                          label: Text(tr('Add a photo', 'படம் சேர்'))),
                    if (!s.isHome)
                      OutlinedButton.icon(
                        onPressed: () => salonRoute(s),
                        icon: const Icon(Icons.directions_rounded, size: 18),
                        label: Text(tr('Route', 'வழி'))),
                  ]),
                ]),
          ),
        ),
      ),
    );
  }
}

class SalonDetailScreen extends StatefulWidget {
  final String id;
  final Salon? preview;
  final Salon? loaded;
  const SalonDetailScreen(this.id, {super.key, this.preview, this.loaded});
  @override
  State<SalonDetailScreen> createState() => _SalonDetailScreenState();
}

class _SalonDetailScreenState extends State<SalonDetailScreen> {
  late Salon? _s = widget.loaded;
  bool _failed = false, _allPrices = false;

  @override
  void initState() {
    super.initState();
    if (_s == null) _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final s = Salon.fromJson(await ApiClient.instance.getSalon(widget.id));
      salonNames[s.id] = s.name;
      if (mounted) setState(() => _s = s);
    } catch (_) {
      if (mounted) setState(() => _failed = _s == null);
    }
  }

  Future<void> _review(Salon s) async {
    if (!await ensureSignedIn(context) || !mounted) return;
    final mine = s.reviews.where((r) => r.mine).firstOrNull;
    final next = await showModalBottomSheet<Salon>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => _ReviewSheet(s, mine));
    if (next != null && mounted) setState(() => _s = next);
  }

  Future<void> _removeReview(Salon s) async {
    try {
      await ApiClient.instance.deleteSalonReview(s.id);
      await _load();
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final s = _s;
          return SalonPage(
            title: s?.name ?? widget.preview?.name ?? tr('Details', 'விவரம்'),
            onRefresh: _load,
            bottom: s == null || !s.canAsk
                ? null
                : SafeArea(
                    child: Center(
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 820),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                          child: SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                                onPressed: () => openSalonBooking(context, s),
                                icon: Icon(
                                    s.isShop
                                        ? Icons.shopping_bag_rounded
                                        : Icons.event_rounded,
                                    size: 20),
                                label: Text(s.askLabel)),
                          ),
                        ),
                      ),
                    ),
                  ),
            children: s == null
                ? [
                    if (_failed)
                      EmptyNote(
                          icon: Icons.wifi_off_rounded,
                          title: tr('This page did not load', 'பக்கம் கிடைக்கவில்லை'),
                          body: tr('Check your connection and try again.',
                              'இணைப்பைப் பார்த்து மீண்டும் முயலவும்.'),
                          actions: [(tr('Try again', 'மீண்டும் முயல்க'), _load)])
                    else
                      const Padding(
                          padding: EdgeInsets.all(40),
                          child: Center(child: CircularProgressIndicator())),
                  ]
                : _content(s),
          );
        },
      );

  List<Widget> _content(Salon s) => [
        _photos(s),
        // Google's photos and ratings may not be copied into the app, so open them on Google.
        Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
                onPressed: () => openLink(googleMapsSearch(s)),
                icon: const Icon(Icons.star_rounded, size: 18),
                label: Text(tr('Photos and ratings on Google Maps', 'Google Maps-இல் படங்கள், மதிப்பீடு')))),
        if (s.isEducation)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
                tr('Share your own photos of the campus and its events, and write the event and year. No close-ups of children.',
                    'வளாகம், நிகழ்ச்சிகளின் உங்கள் சொந்தப் படங்களைப் பகிருங்கள்; நிகழ்ச்சி, ஆண்டு எழுதுங்கள். குழந்தைகளின் முகம் தெரியும் நெருக்கப் படங்கள் வேண்டாம்.'),
                style: TextStyle(fontSize: 13, height: 1.45, color: fore(salonMuted))),
          ),
        const SizedBox(height: 14),
        Text(s.name,
            style: const TextStyle(
                fontSize: 24, height: 1.2, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Wrap(
            spacing: 12,
            runSpacing: 5,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (s.reviewCount > 0) SalonStars(s.rating),
              Text(_ratingText(s), style: const TextStyle(fontSize: 14)),
              _OpenTag(s),
              if (s.isShop)
                Text(kindName(s.kind), style: const TextStyle(fontSize: 14)),
              if (s.serves.isNotEmpty)
                Text(servesText(s.serves), style: const TextStyle(fontSize: 14)),
            ]),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (!s.isHome)
            OutlinedButton.icon(
              onPressed: () => salonRoute(s),
              icon: const Icon(Icons.directions_rounded, size: 18),
              label: Text(tr('Route', 'வழி'))),
          if (s.phone.isNotEmpty)
            OutlinedButton.icon(
                onPressed: () => dial(s.phone),
                icon: const Icon(Icons.call_rounded, size: 18),
                label: Text(tr('Call ${s.phone}', 'அழை ${s.phone}'))),
          if (s.website.isNotEmpty)
            OutlinedButton.icon(
                onPressed: () => openLink(s.website),
                icon: const Icon(Icons.public_rounded, size: 18),
                label: Text(tr('Website', 'இணையதளம்'))),
          OutlinedButton.icon(
              onPressed: () => openLink(
                  'https://wa.me/?text=${Uri.encodeComponent('${s.name}, ${s.address.isEmpty ? s.area : s.address}${s.phone.isEmpty ? '' : '\n${s.phone}'}\nhttps://namma-kumari-web-2kf8.onrender.com')}'),
              icon: const Icon(Icons.share_rounded, size: 18),
              label: Text(tr('Share', 'பகிர்'))),
        ]),
        const SizedBox(height: 16),
        if (s.about.isNotEmpty)
          SalonBox(
              child: Text(s.about,
                  style: const TextStyle(fontSize: 14.5, height: 1.5))),
        if (s.isEducation) EduFactsBox(s),
        SocialLinks(s.links),
        if (!s.isEducation || s.services.isNotEmpty) _prices(s),
        if (!s.isEducation || s.hours != null) _hours(s),
        _place(s),
        _reviews(s),
        if (s.isOwner)
          SalonBox(
            color: const Color(0xFFE6DFF6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SalonHead(tr('This is your ${s.noun}', 'இது உங்கள் ${s.nounTa}')),
              FilledButton(
                  onPressed: () async {
                    await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const SalonDeskScreen()));
                    if (mounted) _load();
                  },
                  child: Text(tr('Open my shop desk', 'என் கடைப் பக்கம்'))),
            ]),
          )
        else if (!s.joined && s.kind != 'market')
          SalonBox(
            color: const Color(0xFFE6DFF6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SalonHead(tr('Is this your ${s.noun}?', 'உங்கள் ${s.nounTa} தானா?')),
              Text(
                  s.isEducation
                      ? tr('Join free to add your courses, fees, results, events and photos.', 'இலவசமாக இணைந்து பாடப்பிரிவு, கட்டணம், தேர்ச்சி, நிகழ்ச்சி, படங்களைச் சேருங்கள்.')
                      : tr('Join free to add your prices and photos and take ${s.isShop && !s.isRent ? 'orders' : 'bookings'} here.',
                      'இலவசமாக இணைந்து விலை, படங்கள் சேர்த்து முன்பதிவுகளைப் பெறுங்கள்.'),
                  style: const TextStyle(fontSize: 14, height: 1.45)),
              const SizedBox(height: 10),
              FilledButton(
                  onPressed: () async {
                    if (!await ensureSignedIn(context) || !mounted) return;
                    await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => ClaimSalonScreen(s)));
                  },
                  child: Text(tr('This is my ${s.noun}', 'இது என் ${s.nounTa}'))),
            ]),
          ),
        if (s.lat != null && s.lng != null && !s.isHome) HerePhotoPrompt(spotId: 'salon:${s.id}', lat: s.lat!, lng: s.lng!),
        if (s.sourceUrl.isNotEmpty)
          TextButton(
              onPressed: () => openLink(s.sourceUrl),
              child: Text(s.sourceUrl.contains('openstreetmap.org')
                  ? tr('Listed from © OpenStreetMap contributors', 'ஆதாரம்: © OpenStreetMap பங்களிப்பாளர்கள்')
                  : tr('Where these details come from', 'இந்த விவரங்களின் ஆதாரம்'))),
      ];

  Widget _photos(Salon s) {
    Future<void> add() => openSharePhoto(context, spotId: 'salon:${s.id}');
    final button = FilledButton.icon(
        style: FilledButton.styleFrom(
            backgroundColor: brand(salonLime), foregroundColor: salonInk),
        onPressed: add,
        icon: const Icon(Icons.add_a_photo_rounded, size: 18),
        label: Text(tr('Add a photo', 'படம் சேர்')));
    final free = listedPhotos[s.id];
    if (s.photoIds.isEmpty && free != null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        PhotoGallery([free], s.name),
        const SizedBox(height: 6),
        button,
      ]);
    }
    if (s.photoIds.isEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: SizedBox(
          height: 190,
          child: Stack(fit: StackFit.expand, children: [
            SalonCover(null, s.name, kind: s.kind),
            Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                    padding: const EdgeInsets.all(14), child: button)),
          ]),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        height: 230,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: s.photoIds.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, i) => ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
                width: 300,
                child: Stack(fit: StackFit.expand, children: [
                  SalonCover(s.photoIds[i], s.name, thumb: false),
                  if (s.photoNotes[s.photoIds[i]] case final note?)
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                          width: double.infinity,
                          color: const Color(0xB3000000),
                          padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                          child: Text(note,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 13))),
                    ),
                ])),
          ),
        ),
      ),
      const SizedBox(height: 10),
      button,
    ]);
  }

  Widget _prices(Salon s) => SalonBox(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SalonHead(s.kind == 'stay'
              ? tr('Rooms, packages and prices', 'அறைகள், பேக்கேஜ்கள், விலை')
              : s.kind == 'vehicle'
              ? tr('Vehicles and prices', 'வண்டிகளும் விலைகளும்')
              : s.isHome
              ? tr('Dishes and prices', 'உணவுகளும் விலைகளும்')
              : s.isEducation
              ? tr('Courses and yearly fees', 'பாடப்பிரிவுகள், ஆண்டுக் கட்டணம்')
              : s.isShop
              ? tr('Products and prices', 'பொருட்களும் விலைகளும்')
              : tr('Services and prices', 'சேவைகளும் விலைகளும்')),
          PriceDate(s),
          if (s.services.isEmpty)
            Text(
                s.isShop
                    ? tr('No prices here yet. The owner can add them after joining.',
                        'விலைகள் இன்னும் இல்லை. உரிமையாளர் இணைந்த பின் சேர்க்கலாம்.')
                    : tr('This salon has not shared its prices here yet. Ask when you call.',
                    'விலைகள் இன்னும் சேர்க்கப்படவில்லை. அழைக்கும்போது கேட்கவும்.'),
                style: TextStyle(
                    fontSize: 14, height: 1.45, color: fore(salonMuted))),
          for (final v in _allPrices ? s.services : s.services.take(12))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                ItemPhoto(v.photoId, v.name),
                Expanded(
                  child: s.isRent ? RentLine(v) : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (v.food.isNotEmpty) FoodTag(v.food),
                        Text(v.name,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w800)),
                        Text(
                            v.minutes == 0
                                ? '₹${v.price}'
                                : '₹${v.price} · ${tr('${v.minutes} min', '${v.minutes} நிமிடம்')}',
                            style: TextStyle(
                                fontSize: 13.5, color: fore(salonMuted))),
                        if (v.details.isNotEmpty || v.forDay != null)
                          Text(
                              [
                                if (v.forDay != null) niceDay(v.forDay!),
                                if (v.details.isNotEmpty) v.details,
                              ].join('. '),
                              style: TextStyle(
                                  fontSize: 13, height: 1.4, color: fore(salonMuted))),
                      ]),
                ),
                if (s.isRent ? s.canAsk : s.bookable && !s.isShop)
                  OutlinedButton(
                      onPressed: () => openSalonBooking(context, s, v.id),
                      child: Text(s.bookable ? tr('Book', 'பதிவு') : tr('Ask', 'கேட்க'))),
              ]),
            ),
          if (!_allPrices && s.services.length > 12)
            TextButton(
                onPressed: () => setState(() => _allPrices = true),
                child: Text(tr('Show all ${s.services.length}',
                    'அனைத்தும் காட்டு (${s.services.length})'))),
        ]),
      );

  Widget _hours(Salon s) {
    final h = s.hours, today = istNow().weekday - 1;
    return SalonBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SalonHead(s.isHome
            ? tr('When you can collect', 'வாங்கும் நேரம்')
            : tr('Opening hours', 'திறந்திருக்கும் நேரம்')),
        if (h == null)
          Text(
              s.hoursNote.isEmpty
                  ? tr('Not known yet. Check before you go.',
                      'இன்னும் தெரியவில்லை. செல்லும் முன் கேட்கவும்.')
                  : tr('${s.hoursNote}. Closing time is not published.',
                      '${s.hoursNote}. மூடும் நேரம் வெளியிடப்படவில்லை.'),
              style: TextStyle(fontSize: 14, color: fore(salonMuted)))
        else
          for (var i = 0; i < 7; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                SizedBox(
                    width: 76,
                    child: Text(weekdayName(i),
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight:
                                i == today ? FontWeight.w900 : FontWeight.w500))),
                Expanded(
                    child: Text(
                        h[i] == null
                            ? tr('Closed', 'விடுமுறை')
                            : '${niceTime(h[i]!.$1)} – ${niceTime(h[i]!.$2)}',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: i == today
                                ? FontWeight.w900
                                : FontWeight.w500))),
              ]),
            ),
      ]),
    );
  }

  Widget _place(Salon s) => SalonBox(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SalonHead(tr('Where it is', 'இடம்')),
          Text(
              s.isHome
                  ? tr('${s.area}. This is a home, so the exact address and phone number show only after the cook accepts your order.',
                      '${s.area}. இது ஒரு வீடு; சமைப்பவர் ஆர்டரை ஏற்ற பிறகே முகவரி, எண் தெரியும்.')
                  : s.address.isEmpty ? s.area : s.address,
              style: const TextStyle(fontSize: 14.5, height: 1.45)),
          if (s.isHome && s.fssai.isNotEmpty)
            Text(tr('FSSAI number ${s.fssai}', 'FSSAI எண் ${s.fssai}'),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          if (s.hasPoint && !s.isHome) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 190,
                child: FlutterMap(
                  options: MapOptions(
                      initialCenter: LatLng(s.lat!, s.lng!),
                      initialZoom: 16,
                      interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.pinchZoom |
                              InteractiveFlag.doubleTapZoom)),
                  children: [
                    TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.nammakumari.app'),
                    MarkerLayer(markers: [
                      Marker(
                          point: LatLng(s.lat!, s.lng!),
                          width: 44,
                          height: 44,
                          child: Icon(Icons.location_on_rounded,
                              size: 44, color: fore(Color(0xFFC2185B)))),
                    ]),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text('© OpenStreetMap contributors',
                style: TextStyle(fontSize: 11.5, color: fore(salonMuted))),
          ],
          const SizedBox(height: 8),
          if (!s.isHome)
            FilledButton.icon(
              onPressed: () => salonRoute(s),
              icon: const Icon(Icons.directions_rounded, size: 18),
              label: Text(tr('Show the route', 'வழியைக் காட்டு'))),
        ]),
      );

  Widget _reviews(Salon s) {
    final mine = s.reviews.any((r) => r.mine);
    return SalonBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SalonHead(tr('Reviews', 'விமர்சனங்கள்')),
        if (s.reviews.isEmpty)
          Text(
              tr('No reviews yet. Been here? Be the first.',
                  'இன்னும் விமர்சனம் இல்லை. சென்றதுண்டா? முதலில் எழுதுங்கள்.'),
              style: TextStyle(fontSize: 14, color: fore(salonMuted))),
        for (final r in s.reviews)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(r.name,
                        style: const TextStyle(
                            fontSize: 14.5, fontWeight: FontWeight.w800)),
                    SalonStars(r.rating.toDouble(), size: 15),
                    if (reviewRoles[r.role] case final role?)
                      Text(tr(role.$1, role.$2),
                          style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: fore(Color(0xFF0B4F3F)))),
                    if (r.bookedHere)
                      Text(tr('Used the app here', 'ஆப் மூலம் வந்தவர்'),
                          style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: fore(Color(0xFF0B6B3A)))),
                  ]),
              if (r.body.isNotEmpty)
                Text(r.body, style: const TextStyle(fontSize: 14, height: 1.45)),
              Text(niceDay(r.at.toLocal()),
                  style: TextStyle(fontSize: 12.5, color: fore(salonMuted))),
              if (r.mine)
                TextButton(
                    onPressed: () => _removeReview(s),
                    child: Text(tr('Delete my review', 'என் விமர்சனத்தை நீக்கு'))),
            ]),
          ),
        if (!s.isOwner) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
              onPressed: () => _review(s),
              icon: const Icon(Icons.rate_review_outlined, size: 18),
              label: Text(mine
                  ? tr('Change my review', 'என் விமர்சனத்தை மாற்று')
                  : tr('Write a review', 'விமர்சனம் எழுது'))),
        ],
      ]),
    );
  }
}

/// How a reviewer knows a school or college.
const reviewRoles = <String, (String, String)>{
  'student': ('Student', 'மாணவர்'),
  'parent': ('Parent', 'பெற்றோர்'),
  'alumni': ('Studied there', 'முன்னாள் மாணவர்'),
  'staff': ('Works there', 'பணிபுரிபவர்'),
};

/// Social pages a place can add. The key is what the server keeps.
const socialNames = <String, (String, IconData)>{
  'instagram': ('Instagram', Icons.camera_alt_outlined),
  'facebook': ('Facebook', Icons.facebook_rounded),
  'youtube': ('YouTube', Icons.smart_display_outlined),
  'linkedin': ('LinkedIn', Icons.business_center_outlined),
  'x': ('X', Icons.alternate_email_rounded),
  'whatsapp': ('WhatsApp', Icons.chat_rounded),
};

class SocialLinks extends StatelessWidget {
  final Map<String, String> links;
  const SocialLinks(this.links, {super.key});
  @override
  Widget build(BuildContext context) => links.isEmpty
      ? const SizedBox.shrink()
      : SalonBox(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SalonHead(tr('Follow them', 'பின்தொடர')),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final n in socialNames.entries)
                if (links[n.key] case final link?)
                  OutlinedButton.icon(
                      onPressed: () => openLink(link),
                      icon: Icon(n.value.$2, size: 18),
                      label: Text(n.value.$1)),
            ]),
          ]),
        );
}

class _ReviewSheet extends StatefulWidget {
  final Salon salon;
  final SalonReview? mine;
  const _ReviewSheet(this.salon, this.mine);
  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  late int _stars = widget.mine?.rating ?? 0;
  late String _role = widget.mine?.role ?? '';
  late final _text = TextEditingController(text: widget.mine?.body);
  bool _busy = false;
  String _error = '';

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_stars == 0) {
      setState(() => _error = tr('Tap a star first.', 'முதலில் நட்சத்திரத்தைத் தட்டவும்.'));
      return;
    }
    if (widget.salon.isEducation && _role.isEmpty) {
      setState(() => _error = tr('Say how you know this place.', 'உங்களுக்கும் இதற்குமான தொடர்பைச் சொல்லவும்.'));
      return;
    }
    setState(() => _busy = true);
    try {
      final s = Salon.fromJson(await ApiClient.instance
          .reviewSalon(widget.salon.id, _stars, _text.text.trim(), role: _role));
      if (mounted) Navigator.pop(context, s);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = salonError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SalonHead(widget.salon.name),
          Row(children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                  tooltip: tr('$i stars', '$i நட்சத்திரம்'),
                  onPressed: () => setState(() => _stars = i),
                  icon: Icon(
                      i <= _stars ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 32,
                      color: fore(Color(0xFFB45309)))),
          ]),
          if (widget.salon.isEducation)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Wrap(spacing: 7, runSpacing: 7, children: [
                for (final e in reviewRoles.entries)
                  salonChip(tr(e.value.$1, e.value.$2), _role == e.key,
                      () => setState(() => _role = e.key)),
              ]),
            ),
          TextField(
              controller: _text,
              maxLength: 800,
              minLines: 2,
              maxLines: 5,
              decoration: InputDecoration(
                  labelText: _role == 'alumni'
                      ? tr('What do you do now, and how did it help?', 'இப்போது என்ன செய்கிறீர்கள்? எப்படி உதவியது?')
                      : tr('How was it? (optional)', 'எப்படி இருந்தது? (விருப்பம்)'))),
          if (widget.salon.isEducation)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                  tr('Write about teaching, cost and care. Do not name teachers or students.',
                      'கற்பித்தல், செலவு, கவனிப்பு பற்றி எழுதவும். ஆசிரியர், மாணவர் பெயர் வேண்டாம்.'),
                  style: TextStyle(fontSize: 12.5, color: fore(salonMuted))),
            ),
          Text(tr('Your name is shown with your review.', 'உங்கள் பெயர் விமர்சனத்துடன் காட்டப்படும்.'),
              style: TextStyle(fontSize: 12.5, color: fore(salonMuted))),
          if (_error.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error, style: TextStyle(color: fore(Color(0xFFB91C1C))))),
          const SizedBox(height: 14),
          FilledButton(
              onPressed: _busy ? null : _send,
              child: Text(_busy ? tr('Posting…', 'அனுப்புகிறது…') : tr('Post review', 'விமர்சனத்தைப் பதிவிடு'))),
        ]),
      );
}

/// Home shortcut to the salons page.
class SalonsBanner extends StatelessWidget {
  const SalonsBanner({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => Material(
          color: const Color(0xFF3B1D6E),
          borderRadius: BorderRadius.circular(30),
          child: InkWell(
            borderRadius: BorderRadius.circular(30),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SalonsScreen())),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(children: [
                Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                        color: brand(salonLime),
                        borderRadius: BorderRadius.circular(18)),
                    child: const Icon(Icons.content_cut_rounded,
                        size: 26, color: salonInk)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('Salons and stylists', 'முடி திருத்தகம், அழகு நிலையம்'),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                height: 1.25,
                                fontWeight: FontWeight.w900)),
                        const SizedBox(height: 3),
                        Text(
                            tr('Prices, reviews, routes and booking',
                                'விலை, விமர்சனம், வழி, முன்பதிவு'),
                            style: const TextStyle(
                                color: Color(0xFFDDD3F2), fontSize: 13.5)),
                      ]),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.white),
              ]),
            ),
          ),
        ),
      );
}
