import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import 'city_prefs.dart';
import 'gov_services.dart' show dial;
import 'listings_data.dart';
import 'near_me.dart';
import 'salon_owner.dart' show SalonDeskScreen;
import 'shops.dart' show ShopsScreen;
import 'travel.dart' show TravelScreen;
import 'shops_data.dart';
import 'spot_detail_screen.dart' show openLink;
import 'transit_data.dart';
import 'transit_matrix.dart';
import 'ui/auth_prompt.dart' show ensureSignedIn;
import 'ui/photo_ui.dart' show NightPanel, nightCard;
import 'theme.dart';

const _ink = Color(0xFF17121F);
const _muted = Color(0xFF5B5468);
const _lime = Color(0xFFC8FF4D);
const _violet = Color(0xFF7C3AED);

const _kinds = <String, (String, String, IconData)>{
  '': ('All', 'அனைத்தும்', Icons.apps_rounded),
  'market': ('Markets', 'சந்தைகள்', Icons.storefront_rounded),
  'craft': ('Crafts and local makers', 'கைவினை, உள்ளூர் தயாரிப்பு', Icons.palette_rounded),
  'jewel': ('Jewellery', 'நகைகள்', Icons.diamond_rounded),
  'cloth': ('Clothes and footwear', 'துணி, காலணி', Icons.checkroom_rounded),
  'daily': ('Daily needs', 'அன்றாடத் தேவை', Icons.shopping_basket_rounded),
  'bake': ('Bakeries', 'பேக்கரிகள்', Icons.bakery_dining_rounded),
  'tech': ('Electronics', 'மின்னணுப் பொருட்கள்', Icons.devices_rounded),
};

/// Products with a registered geographical indication from this district.
const _madeHere = <(String, String, String, String, IconData)>[
  ('Temple jewellery', 'கோயில் நகைகள்', 'Made in Nagercoil, worn by Bharatanatyam dancers',
      'நாகர்கோவிலில் தயாராகும் பரதநாட்டிய நகைகள்', Icons.diamond_rounded),
  ('Matti banana', 'மட்டி வாழை', 'Small, sweet banana grown in the district',
      'மாவட்டத்தில் விளையும் சிறிய இனிப்பு வாழை', Icons.eco_rounded),
  ('Marthandam honey', 'மார்த்தாண்டம் தேன்', 'From beekeepers around Marthandam',
      'மார்த்தாண்டம் தேனீ வளர்ப்போரிடமிருந்து', Icons.hive_rounded),
  ('Eathamozhy coconut', 'ஈத்தாமொழி தேங்காய்', 'The tall coconut of Eathamozhy',
      'ஈத்தாமொழி நெட்டைத் தென்னை', Icons.park_rounded),
  ('Kanniyakumari clove', 'கன்னியாகுமரி கிராம்பு', 'Clove grown in the district',
      'மாவட்டத்தில் விளையும் கிராம்பு', Icons.spa_rounded),
];

double _km(double a, double b, double c, double d) {
  final x = (d - b) * math.cos((a + c) / 2 * math.pi / 180);
  return 111.2 * math.sqrt(x * x + (c - a) * (c - a));
}

void _map(double lat, double lng) => openLink(
    'https://www.google.com/maps/search/?api=1&query=$lat,$lng');

/// Shop, Stay and Grow in one place.
class LocalEconomyScreen extends StatefulWidget {
  final int tab;
  const LocalEconomyScreen({super.key, this.tab = 0});
  @override
  State<LocalEconomyScreen> createState() => _LocalEconomyScreenState();
}

class _LocalEconomyScreenState extends State<LocalEconomyScreen> {
  late int _tab = widget.tab;
  int _near = 0;
  LatLng? _here;
  String _kind = '', _q = '';

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => Scaffold(
          backgroundColor: paint(Color(0xFFF6F4FA)),
          appBar: AppBar(
              title: Text(tr('Local economy', 'உள்ளூர் பொருளாதாரம்')),
              actions: const [
                Padding(
                    padding: EdgeInsets.only(right: 12),
                    child: Center(child: LangToggle()))
              ]),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: ListView(
                key: ValueKey(_tab),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
                children: [
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final t in [
                      (0, tr('Shop', 'வாங்க')),
                      (1, tr('Stay', 'தங்க')),
                      (2, tr('Grow', 'வளர')),
                    ])
                      _chip(t.$2, _tab == t.$1,
                          () => setState(() => _tab = t.$1)),
                  ]),
                  const SizedBox(height: 14),
                  ...switch (_tab) {
                    1 => _stay(),
                    2 => _grow(),
                    _ => _shop(),
                  },
                ],
              ),
            ),
          ),
        ),
      );

  Widget _chip(String label, bool on, VoidCallback tap) => ChoiceChip(
        label: Text(label),
        selected: on,
        labelStyle: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: on ? _lime : fore(Color(0xFF4B4458))),
        onSelected: (_) => tap(),
      );

  Widget _head(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 14, 2, 10),
        child: Text(t,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
      );

  Widget _nearPicker() => Wrap(
          spacing: 10,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 230,
              child: Row(children: [
        Text(tr('Nearest to', 'அருகில்'),
            style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(width: 10),
        Flexible(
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
                    child: Text(tr(transitTowns[i].name, transitTowns[i].ta))),
            ],
          ),
        ),
              ]),
            ),
        NearMeChip(here: _here, onChanged: (v) => setState(() => _here = v)),
      ]);

  double _dist(double lat, double lng) {
    final t = transitTowns[_near];
    return _km(
        lat, lng, _here?.latitude ?? t.lat, _here?.longitude ?? t.lng);
  }

  Widget _row(IconData icon, String title, String sub, List<Widget> actions,
          {VoidCallback? onTap}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Material(
          color: paint(Colors.white),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Icon(icon, color: fore(_violet)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(sub,
                            style: TextStyle(
                                fontSize: 13, height: 1.45, color: fore(_muted))),
                      ]),
                ),
                ...actions,
              ]),
            ),
          ),
        ),
      );

  Widget _mapButton(double lat, double lng) => IconButton(
      tooltip: tr('Open in Maps', 'வரைபடத்தில் திற'),
      onPressed: () => _map(lat, lng),
      icon: Icon(Icons.directions_rounded, color: fore(_ink)));

  Widget _cta(String title, String sub, String button, VoidCallback go) =>
      Container(
        margin: const EdgeInsets.only(top: 12, bottom: 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: _ink, borderRadius: BorderRadius.circular(24)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text(sub,
              style: const TextStyle(
                  color: Color(0xFFC9C4DA), fontSize: 13.5, height: 1.45)),
          const SizedBox(height: 14),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: brand(_lime), foregroundColor: _ink),
              onPressed: go,
              child: Text(button)),
        ]),
      );

  Widget _source() => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
            tr('Places © OpenStreetMap contributors. This is not a full list, and distances are straight-line. Check that a place is open before you go.',
                'இடங்கள் © OpenStreetMap பங்களிப்பாளர்கள். இது முழுப் பட்டியல் அல்ல; தூரம் நேர்கோட்டில். செல்லும் முன் திறந்துள்ளதா எனப் பார்க்கவும்.'),
            style: TextStyle(fontSize: 12.5, height: 1.5, color: fore(_muted))),
      );

  List<Widget> _shop() {
    final q = _q.toLowerCase();
    final rows = [
      for (final s in shops)
        if ((_kind.isEmpty || s.kind == _kind) &&
            '${s.name} ${s.area}'.toLowerCase().contains(q))
          (s, _dist(s.lat, s.lng))
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    return [
      _head(tr('Made in Kumari', 'குமரியின் தயாரிப்புகள்')),
      SizedBox(
        height: 30 + 122 * MediaQuery.textScalerOf(context).scale(1),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _madeHere.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, i) {
            final m = _madeHere[i];
            return Container(
              width: 190,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: _ink, borderRadius: BorderRadius.circular(20)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(m.$5, color: _lime),
                    const Spacer(),
                    Text(tr(m.$1, m.$2),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(tr(m.$3, m.$4),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Color(0xFFC9C4DA),
                            fontSize: 12.5,
                            height: 1.35)),
                  ]),
            );
          },
        ),
      ),
      const SizedBox(height: 8),
      Text(
          tr('All five have a geographical indication (GI) tag. Ask the seller for proof of origin.',
              'ஐந்தும் புவிசார் குறியீடு (GI) பெற்றவை. வாங்கும்போது அசல் சான்றைக் கேட்கவும்.'),
          style: TextStyle(fontSize: 13, color: fore(_muted))),
      _cta(
          tr('Prices, reviews and orders', 'விலை, விமர்சனம், ஆர்டர்'),
          tr('Every shop and restaurant has its own page with route and photos.',
              'ஒவ்வொரு கடைக்கும் உணவகத்துக்கும் தனிப் பக்கம், வழி, படங்கள்.'),
          tr('Open all shops', 'அனைத்து கடைகளும்'),
          () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const ShopsScreen()))),
      _head(tr('Shops and markets', 'கடைகள், சந்தைகள்')),
      TextField(
        onChanged: (v) => setState(() => _q = v.trim()),
        decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search_rounded),
            hintText: tr('Search shop or area', 'கடை அல்லது பகுதியைத் தேடுக')),
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 7, runSpacing: 7, children: [
        for (final k in _kinds.entries)
          _chip(tr(k.value.$1, k.value.$2), _kind == k.key,
              () => setState(() => _kind = k.key)),
      ]),
      const SizedBox(height: 6),
      _nearPicker(),
      const SizedBox(height: 8),
      if (rows.isEmpty)
        Text(tr('No shop matches. Try another word or type.',
            'பொருந்தும் கடை இல்லை. வேறு சொல்லை முயலவும்.')),
      for (final r in rows)
        _row(_kinds[r.$1.kind]!.$3, r.$1.name,
            '${r.$1.area} · ${r.$2.toStringAsFixed(1)} km',
            [_mapButton(r.$1.lat, r.$1.lng)],
            onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        ShopsScreen(query: r.$1.name.split(' (').first)))),
      _cta(
          tr('Own a shop here?', 'இங்கு கடை வைத்துள்ளீர்களா?'),
          tr('Add it for free. It goes on the map after a quick review.',
              'இலவசமாகச் சேர்க்கவும். சரிபார்த்த பின் வரைபடத்தில் வரும்.'),
          tr('Add my shop', 'என் கடையைச் சேர்'),
          () async {
            if (!await ensureSignedIn(context) || !mounted) return;
            await Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SalonDeskScreen()));
          }),
      _source(),
    ];
  }

  List<Widget> _stay() {
    final hotels = [
      for (final l in listings)
        if (l.cat == 'hotel') (l, _dist(l.lat, l.lng))
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    return [
      _head(tr('Hotels and lodges', 'விடுதிகள்')),
      _nearPicker(),
      const SizedBox(height: 8),
      for (final h in hotels.take(10))
        _row(Icons.hotel_rounded, h.$1.name, '${h.$2.toStringAsFixed(1)} km', [
          if (h.$1.phone.isNotEmpty)
            IconButton(
                tooltip: tr('Call', 'அழைக்க'),
                onPressed: () => dial(h.$1.phone),
                icon: Icon(Icons.call_rounded, color: fore(_ink))),
          _mapButton(h.$1.lat, h.$1.lng),
        ]),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const TravelScreen())),
            child: Text(tr('See all stays, prices and rental vehicles',
                'அனைத்து விடுதி, விலை, வாடகை வண்டி'))),
      ),
      _cta(
          tr('Host visitors at home', 'வீட்டில் விருந்தினரைத் தங்க வைக்க'),
          tr('Register with Tamil Nadu Tourism. One to three rooms count as a homestay, and four to six as bed and breakfast. Read the current rules on the site before you apply.',
              'தமிழ்நாடு சுற்றுலாத் துறையில் பதிவு செய்யவும். 1 முதல் 3 அறைகள் ஹோம்ஸ்டே, 4 முதல் 6 அறைகள் பெட் அண்ட் பிரேக்ஃபாஸ்ட். விண்ணப்பிக்கும் முன் தற்போதைய விதிகளைப் படிக்கவும்.'),
          tr('Open official site', 'அதிகாரப்பூர்வ தளம்'),
          () => openLink('https://www.tntourismtors.com/')),
      _source(),
    ];
  }

  List<Widget> _grow() => [
        _head(tr('Start or grow a business', 'தொழில் தொடங்க, வளர')),
        _row(
            Icons.verified_outlined,
            tr('Register your business: Udyam', 'தொழில் பதிவு: உத்யம்'),
            tr('Free on this government site. Do not pay any agent or other site.',
                'இந்த அரசுத் தளத்தில் இலவசம். முகவர் அல்லது வேறு தளத்திற்குப் பணம் கொடுக்க வேண்டாம்.'),
            const [Icon(Icons.open_in_new_rounded, size: 18)],
            onTap: () => openLink('https://udyamregistration.gov.in/')),
        _row(
            Icons.savings_rounded,
            tr('Tamil Nadu loans with subsidy', 'மானியத்துடன் தமிழ்நாடு கடன்'),
            tr('UYEGP, NEEDS, AABCS and Kalaignar Kaivinai Thittam. One login for all.',
                'UYEGP, NEEDS, AABCS, கலைஞர் கைவினைத் திட்டம். ஒரே உள்நுழைவு.'),
            const [Icon(Icons.open_in_new_rounded, size: 18)],
            onTap: () =>
                openLink('https://www.msmeonline.tn.gov.in/registration.php')),
        _row(
            Icons.account_balance_rounded,
            tr('Central government loans: JanSamarth', 'மத்திய அரசுக் கடன்: ஜன்சமர்த்'),
            tr('Check which schemes you qualify for. The site takes no payment.',
                'எந்தத் திட்டத்திற்குத் தகுதி என்று பார்க்கவும். தளம் பணம் கேட்பதில்லை.'),
            const [Icon(Icons.open_in_new_rounded, size: 18)],
            onTap: () => openLink('https://www.jansamarth.in/')),
        _row(
            Icons.handyman_rounded,
            tr('Craft workers: PM Vishwakarma', 'கைவினைஞர்கள்: பிஎம் விஸ்வகர்மா'),
            tr('For goldsmiths, carpenters, potters and other hand trades.',
                'பொற்கொல்லர், தச்சர், குயவர் மற்றும் கைத்தொழில் செய்வோருக்கு.'),
            const [Icon(Icons.open_in_new_rounded, size: 18)],
            onTap: () => openLink('https://pmvishwakarma.gov.in/')),
        _head(tr('Get help in person', 'நேரில் உதவி')),
        _row(
            Icons.apartment_rounded,
            tr('District Industries Centre', 'மாவட்டத் தொழில் மையம்'),
            tr('Konam, Nagercoil 629004. Ask here about loans, subsidies and papers.',
                'கோணம், நாகர்கோவில் 629004. கடன், மானியம், ஆவணங்கள் பற்றிக் கேட்கலாம்.'),
            [
              IconButton(
                  tooltip: tr('Call', 'அழைக்க'),
                  onPressed: () => dial('+914652260008'),
                  icon: Icon(Icons.call_rounded, color: fore(_ink))),
            ]),
        _head(tr('Find work or staff', 'வேலை அல்லது பணியாளர்')),
        _row(
            Icons.work_rounded,
            tr('Tamil Nadu employment office', 'தமிழ்நாடு வேலைவாய்ப்பு அலுவலகம்'),
            tr('Register, renew and see official job news.',
                'பதிவு, புதுப்பித்தல், அதிகாரப்பூர்வ வேலைச் செய்திகள்.'),
            const [Icon(Icons.open_in_new_rounded, size: 18)],
            onTap: () => openLink('https://www.tnvelaivaaippu.gov.in/')),
        _row(
            Icons.badge_rounded,
            tr('National Career Service', 'தேசிய வேலைவாய்ப்புச் சேவை'),
            tr('Government job site for workers and employers. Helpline 1514.',
                'பணியாளர், முதலாளிகளுக்கான அரசுத் தளம். உதவி எண் 1514.'),
            const [Icon(Icons.open_in_new_rounded, size: 18)],
            onTap: () => openLink('https://www.ncs.gov.in/')),
        const SizedBox(height: 8),
        Text(
            tr('Scheme rules and amounts change, so check them on the official site.',
                'திட்ட விதிகளும் தொகைகளும் மாறும்; அதிகாரப்பூர்வ தளத்தில் பார்க்கவும்.'),
            style: TextStyle(fontSize: 12.5, color: fore(_muted))),
      ];
}

/// Home entrance to Shop, Stay and Grow.
class LocalEconomySection extends StatelessWidget {
  const LocalEconomySection({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => NightPanel(
          title: tr('Local economy', 'உள்ளூர் பொருளாதாரம்'),
          sub: tr('Spend here, stay here, build something here.',
              'இங்கே வாங்குங்கள், தங்குங்கள், தொழில் தொடங்குங்கள்.'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: LayoutBuilder(builder: (context, box) {
              final wide = box.maxWidth > 620;
              final cards = [
                for (final c in [
                  (0, tr('Shop', 'வாங்க'),
                    tr('Markets, crafts and GI-tagged products',
                        'சந்தைகள், கைவினை, GI பொருட்கள்'),
                    Icons.shopping_bag_rounded),
                  (1, tr('Stay', 'தங்க'),
                    tr('Hotels near you, or host at home',
                        'அருகிலுள்ள விடுதிகள், ஹோம்ஸ்டே'),
                    Icons.night_shelter_rounded),
                  (2, tr('Grow', 'வளர'),
                    tr('Business registration, loans and jobs',
                        'தொழில் பதிவு, கடன், வேலை'),
                    Icons.trending_up_rounded),
                ])
                  Material(
                    color: nightCard,
                    borderRadius: BorderRadius.circular(22),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => LocalEconomyScreen(tab: c.$1))),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(children: [
                          Icon(c.$4, color: _lime, size: 30),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(c.$2,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 19,
                                          fontWeight: FontWeight.w800)),
                                  const SizedBox(height: 2),
                                  Text(c.$3,
                                      style: const TextStyle(
                                          color: Color(0xFFC9C4DA),
                                          fontSize: 13,
                                          height: 1.35)),
                                ]),
                          ),
                        ]),
                      ),
                    ),
                  ),
              ];
              if (!wide) {
                return Column(children: [
                  for (final c in cards)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 10), child: c)
                ]);
              }
              return Row(children: [
                for (var i = 0; i < cards.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(child: cards[i]),
                ]
              ]);
            }),
          ),
        ),
      );
}

/// Quick From/To finder for Home, opening the full transit matrix.
class TransitSection extends StatefulWidget {
  const TransitSection({super.key});
  @override
  State<TransitSection> createState() => _TransitSectionState();
}

class _TransitSectionState extends State<TransitSection> {
  int _from = 0, _to = 1;

  void _open() => Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => TransitMatrixScreen(from: _from, to: _to)));

  Widget _pick(String label, int value, ValueChanged<int> change) => Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 12, 4),
        decoration: BoxDecoration(
            color: nightCard, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(color: Color(0xFFC9C4DA), fontSize: 12.5)),
          DropdownButton<int>(
            value: value,
            isExpanded: true,
            underline: const SizedBox.shrink(),
            dropdownColor: nightCard,
            iconEnabledColor: _lime,
            style: const TextStyle(
                color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
            onChanged: (v) => setState(() => change(v ?? value)),
            items: [
              for (var i = 0; i < transitTowns.length; i++)
                DropdownMenuItem(
                    value: i,
                    child: Text(tr(transitTowns[i].name, transitTowns[i].ta),
                        maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => NightPanel(
          title: tr('Transit matrix', 'போக்குவரத்து அட்டவணை'),
          sub: tr('Distance, time and bus numbers across the district.',
              'மாவட்டம் முழுவதும் தூரம், நேரம், பேருந்து எண்கள்.'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(
                        child: _pick(tr('From', 'எங்கிருந்து'), _from,
                            (v) => _from = v)),
                    const SizedBox(width: 10),
                    Expanded(
                        child:
                            _pick(tr('To', 'எங்கே'), _to, (v) => _to = v)),
                  ]),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 18,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                          _from == _to
                              ? tr('Choose two different towns',
                                  'இரண்டு வெவ்வேறு ஊர்களைத் தேர்ந்தெடுக்கவும்')
                              : tr('${roadKm[_from][_to]} km, about ${roadMin[_from][_to]} min by car',
                                  '${roadKm[_from][_to]} கி.மீ, காரில் சுமார் ${roadMin[_from][_to]} நிமிடம்'),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800)),
                      FilledButton.icon(
                          style: FilledButton.styleFrom(
                              backgroundColor: brand(_lime), foregroundColor: _ink),
                          onPressed: _open,
                          icon: const Icon(Icons.grid_on_rounded, size: 18),
                          label: Text(tr('Open the matrix', 'அட்டவணையைத் திற'))),
                    ],
                  ),
                ]),
          ),
        ),
      );
}
