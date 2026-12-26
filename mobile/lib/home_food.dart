import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'empty_state.dart';
import 'near_me.dart';
import 'salon_booking.dart';
import 'salon_owner.dart';
import 'salons.dart';
import 'shops.dart';
import 'spot_detail_screen.dart' show openLink;
import 'transit_data.dart';
import 'travel.dart';
import 'ui/auth_prompt.dart';
import 'theme.dart';

const foodSafetySite = 'https://foscos.fssai.gov.in/';

/// Veg, egg or non-veg: the word, and the colour used on Indian food packs.
(String, Color) foodMark(String food) => switch (food) {
      'veg' => (tr('Veg', 'சைவம்'), const Color(0xFF0B7A3B)),
      'egg' => (tr('Has egg', 'முட்டை உண்டு'), const Color(0xFF9A6700)),
      _ => (tr('Non-veg', 'அசைவம்'), const Color(0xFF9F2D0D)),
    };

class FoodTag extends StatelessWidget {
  final String food;
  const FoodTag(this.food, {super.key});
  @override
  Widget build(BuildContext context) {
    final (label, color) = foodMark(food);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(border: Border.all(color: color, width: 1.6)),
          child: Icon(Icons.circle, size: 8, color: color)),
      const SizedBox(width: 6),
      Text(label,
          style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.w800, color: color)),
    ]);
  }
}

class Dish {
  final String id, name, details, food, cookId, cook, area;
  final int price, left, reviewCount;
  final double rating;
  final double? lat, lng;
  final DateTime day;
  final String? photoId;
  final (String, String) hours;
  Dish.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        name = j['name'] as String,
        details = j['details'] as String,
        food = j['food'] as String,
        cookId = j['cook_id'] as String,
        cook = j['cook'] as String,
        area = j['area'] as String,
        price = j['price'] as int,
        left = j['left'] as int,
        reviewCount = j['review_count'] as int,
        rating = (j['rating'] as num).toDouble(),
        lat = (j['latitude'] as num?)?.toDouble(),
        lng = (j['longitude'] as num?)?.toDouble(),
        day = DateTime.parse(j['day'] as String),
        photoId = j['photo_id'] as String?,
        hours = ('${(j['hours'] as List)[0]}', '${(j['hours'] as List)[1]}');
}

/// Food people cook at home and sell to neighbours.
class HomeFoodScreen extends StatefulWidget {
  final List<Dish>? dishes;
  const HomeFoodScreen({super.key, this.dishes});
  @override
  State<HomeFoodScreen> createState() => _HomeFoodScreenState();
}

class _HomeFoodScreenState extends State<HomeFoodScreen> {
  late List<Dish>? _all = widget.dishes;
  bool _failed = false, _veg = false, _today = false;
  String _q = '';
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
      final rows = await ApiClient.instance.getHomeFood();
      if (mounted) setState(() => _all = rows.map(Dish.fromJson).toList());
    } catch (_) {
      if (mounted) setState(() => _failed = _all == null);
    }
  }

  Future<void> _signedIn(Widget screen) async {
    if (!await ensureSignedIn(context) || !mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    if (mounted) _load();
  }

  double _km(Dish d) {
    final from = _here ?? LatLng(transitTowns[_near].lat, transitTowns[_near].lng);
    return d.lat == null || d.lng == null
        ? 999
        : const Distance().as(LengthUnit.Meter, from, LatLng(d.lat!, d.lng!)) / 1000;
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final n = istNow(), today = DateTime(n.year, n.month, n.day);
          final q = _q.toLowerCase();
          final shown = [
            for (final d in _all ?? const <Dish>[])
              if ((!_veg || d.food == 'veg') &&
                  (!_today || d.day == today) &&
                  '${d.name} ${d.cook} ${d.area} ${d.details}'.toLowerCase().contains(q))
                d
          ]..sort((a, b) {
              final byDay = a.day.compareTo(b.day);
              return byDay != 0 ? byDay : _km(a).compareTo(_km(b));
            });
          return SalonPage(
            title: tr('Home food', 'வீட்டுச் சாப்பாடு'),
            onRefresh: _load,
            children: [
              SalonBox(
                color: const Color(0xFF6B2A0B),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('Cooked at home, close to you', 'உங்கள் அருகில், வீட்டில் சமைத்தது'),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          height: 1.2,
                          fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text(
                      tr('Order a few portions from a neighbour, collect and pay there. Or cook a little extra and earn.',
                          'அக்கம்பக்கத்தில் சமைத்ததை ஆர்டர் செய்து, நேரில் வாங்கிப் பணம் செலுத்துங்கள். அல்லது கொஞ்சம் கூடுதலாகச் சமைத்துச் சம்பாதியுங்கள்.'),
                      style: const TextStyle(
                          color: Color(0xFFF6DCCB), fontSize: 14, height: 1.45)),
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton.icon(
                        style: FilledButton.styleFrom(
                            backgroundColor: brand(salonLime), foregroundColor: salonInk),
                        onPressed: () => _signedIn(const SellFoodScreen()),
                        icon: const Icon(Icons.soup_kitchen_rounded, size: 18),
                        label: Text(tr('Sell my home food', 'என் சமையலை விற்க'))),
                    OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54)),
                        onPressed: () => _signedIn(const MySalonBookingsScreen()),
                        icon: const Icon(Icons.shopping_bag_rounded, size: 18),
                        label: Text(tr('My orders', 'என் ஆர்டர்கள்'))),
                  ]),
                ]),
              ),
              if ((_all ?? const []).isNotEmpty) ...[
                TextField(
                  onChanged: (v) => setState(() => _q = v.trim()),
                  decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      hintText: tr('Search dish, cook or area', 'உணவு, சமைப்பவர், பகுதி')),
                ),
                const SizedBox(height: 10),
                Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      salonChip(tr('Today', 'இன்று'), _today,
                          () => setState(() => _today = !_today)),
                      salonChip(tr('Veg only', 'சைவம் மட்டும்'), _veg,
                          () => setState(() => _veg = !_veg)),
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
              ],
              if (_failed)
                EmptyNote(
                    icon: Icons.wifi_off_rounded,
                    title: tr('Home food did not load', 'பட்டியல் கிடைக்கவில்லை'),
                    body: tr('The server may be waking up. Try again in a minute.',
                        'சர்வர் தொடங்கிக்கொண்டிருக்கலாம். ஒரு நிமிடத்தில் முயலவும்.'),
                    actions: [(tr('Try again', 'மீண்டும் முயல்க'), _load)])
              else if (_all == null)
                const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(child: CircularProgressIndicator()))
              else if (_all!.isEmpty)
                EmptyNote(
                    icon: Icons.soup_kitchen_rounded,
                    title: tr('No home cook is selling yet', 'இன்னும் யாரும் விற்கவில்லை'),
                    body: tr('This is new. Be the first in your area: add a dish, a price and how many portions.',
                        'இது புதியது. உங்கள் பகுதியில் முதலாவதாக இருங்கள்: உணவு, விலை, எத்தனை பேருக்கு எனச் சேர்க்கவும்.'),
                    actions: [
                      (tr('How to start', 'எப்படித் தொடங்குவது'),
                          () => _signedIn(const SellFoodScreen())),
                    ])
              else if (shown.isEmpty)
                EmptyNote(
                    icon: Icons.search_off_rounded,
                    title: tr('Nothing matches', 'பொருந்தவில்லை'),
                    body: tr('Try another word or filter.', 'வேறு சொல் அல்லது வடிகட்டியை முயலவும்.'),
                    actions: const [])
              else
                for (final d in shown) _card(d, today),
              const SizedBox(height: 6),
              Text(
                  tr('Cooks must give a food safety (FSSAI) registration number, and a moderator checks it before they can sell. We do not inspect kitchens. If you have an allergy, ask the cook before you order.',
                      'சமைப்பவர்கள் உணவுப் பாதுகாப்பு (FSSAI) பதிவு எண் தர வேண்டும்; விற்கும் முன் அது சரிபார்க்கப்படும். சமையலறைகளை நாங்கள் ஆய்வு செய்வதில்லை. ஒவ்வாமை இருந்தால் ஆர்டர் செய்யும் முன் கேட்கவும்.'),
                  style: TextStyle(
                      fontSize: 13, height: 1.5, color: fore(salonMuted))),
            ],
          );
        },
      );

  Widget _card(Dish d, DateTime today) {
    final km = _km(d);
    return SalonBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ItemPhoto(d.photoId, d.name, size: 92),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FoodTag(d.food),
              const SizedBox(height: 4),
              Text(d.name,
                  style: const TextStyle(
                      fontSize: 17.5, height: 1.25, fontWeight: FontWeight.w900)),
              Text(
                  '${d.cook} · ${d.area}${km < 200 ? tr(', about ${km.round()} km', ', சுமார் ${km.round()} கி.மீ.') : ''}',
                  style: TextStyle(fontSize: 13.5, color: fore(salonMuted))),
              if (d.reviewCount > 0)
                Text('${d.rating} / 5 (${d.reviewCount})',
                    style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w800, color: fore(Color(0xFFB45309)))),
            ]),
          ),
          const SizedBox(width: 8),
          Text('₹${d.price}',
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 8),
        Text(tr('Made with: ${d.details}', 'சேர்ப்பவை: ${d.details}'),
            style: const TextStyle(fontSize: 14, height: 1.45)),
        const SizedBox(height: 4),
        Text(
            '${d.day == today ? tr('Today', 'இன்று') : niceDay(d.day)}, ${niceTime(d.hours.$1)} – ${niceTime(d.hours.$2)} · ${tr('${d.left} left', '${d.left} உள்ளது')}',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(
              onPressed: () => _order(d),
              icon: const Icon(Icons.shopping_bag_rounded, size: 18),
              label: Text(tr('Order', 'ஆர்டர்'))),
          OutlinedButton(
              onPressed: () async {
                await Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => SalonDetailScreen(d.cookId)));
                if (mounted) _load();
              },
              child: Text(tr('About the cook', 'சமைப்பவர் பற்றி'))),
        ]),
      ]),
    );
  }

  Future<void> _order(Dish d) async {
    try {
      final cook = Salon.fromJson(await ApiClient.instance.getSalon(d.cookId));
      if (!mounted) return;
      await Navigator.push(context,
          MaterialPageRoute(builder: (_) => OrderScreen(cook, itemId: d.id)));
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
    if (mounted) _load();
  }
}

/// Explains the steps before someone sells food from home.
class SellFoodScreen extends StatelessWidget {
  const SellFoodScreen({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => SalonPage(
          title: tr('Sell my home food', 'என் சமையலை விற்க'),
          children: [
            for (final (i, step) in [
              (
                tr('Register for food safety', 'உணவுப் பாதுகாப்புப் பதிவு'),
                tr('Anyone who sells food in India needs an FSSAI number. Small home kitchens use the basic registration. The government fee is ₹100 a year, on the official site only.',
                    'இந்தியாவில் உணவு விற்கும் அனைவருக்கும் FSSAI எண் தேவை. சிறிய வீட்டுச் சமையலறைக்கு அடிப்படைப் பதிவு போதும். அரசுக் கட்டணம் ஆண்டுக்கு ₹100; அதிகாரப்பூர்வ தளத்தில் மட்டும் செய்யவும்.')
              ),
              (
                tr('Add your kitchen', 'உங்கள் சமையலறையைச் சேர்க்கவும்'),
                tr('Give your area, collection hours and first dishes. Your street address and phone number stay hidden. A customer sees them only after you accept their order.',
                    'பகுதி, வாங்கும் நேரம், முதல் உணவுகளைச் சேர்க்கவும். தெரு முகவரியும் தொலைபேசி எண்ணும் மறைவாக இருக்கும்; நீங்கள் ஆர்டரை ஏற்ற பிறகே அந்த வாடிக்கையாளர் பார்ப்பார்.')
              ),
              (
                tr('We check, then you sell', 'சரிபார்ப்பு, பிறகு விற்பனை'),
                tr('A moderator checks your number. After that, change the dishes, prices, portions and photos yourself any time. Customers pay you directly.',
                    'உங்கள் எண்ணைச் சரிபார்ப்போம். பிறகு உணவு, விலை, அளவு, படங்களை நீங்களே எப்போதும் மாற்றலாம். பணம் நேரடியாக உங்களுக்கே.')
              ),
            ].indexed)
              SalonBox(
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  CircleAvatar(
                      radius: 16,
                      backgroundColor: const Color(0xFF6B2A0B),
                      child: Text('${i + 1}',
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w900))),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SalonHead(step.$1),
                          Text(step.$2,
                              style: const TextStyle(fontSize: 14.5, height: 1.5)),
                          if (i == 0)
                            TextButton(
                                onPressed: () => openLink(foodSafetySite),
                                child: Text(tr('Open the official site (FoSCoS)',
                                    'அதிகாரப்பூர்வ தளம் (FoSCoS)'))),
                        ]),
                  ),
                ]),
              ),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.icon(
                  onPressed: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              const EditSalonScreen(null, kind: 'homefood'))),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(tr('Add my kitchen', 'என் சமையலறையைச் சேர்'))),
              OutlinedButton(
                  onPressed: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SalonDeskScreen())),
                  child: Text(tr('I already added it', 'ஏற்கெனவே சேர்த்துள்ளேன்'))),
            ]),
          ],
        ),
      );
}

/// Home shortcut to food cooked at home.
class HomeFoodBanner extends StatelessWidget {
  const HomeFoodBanner({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => Material(
          color: const Color(0xFF6B2A0B),
          borderRadius: BorderRadius.circular(30),
          child: InkWell(
            borderRadius: BorderRadius.circular(30),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const HomeFoodScreen())),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(children: [
                Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                        color: brand(salonLime),
                        borderRadius: BorderRadius.circular(18)),
                    child: const Icon(Icons.soup_kitchen_rounded,
                        size: 26, color: salonInk)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('Home food', 'வீட்டுச் சாப்பாடு'),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                height: 1.25,
                                fontWeight: FontWeight.w900)),
                        const SizedBox(height: 3),
                        Text(
                            tr('Buy from neighbours, or cook extra and earn',
                                'அக்கம்பக்கத்தில் வாங்குங்கள், அல்லது சமைத்துச் சம்பாதியுங்கள்'),
                            style: const TextStyle(
                                color: Color(0xFFF6DCCB), fontSize: 13.5)),
                      ]),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.white),
              ]),
            ),
          ),
        ),
      );
}
