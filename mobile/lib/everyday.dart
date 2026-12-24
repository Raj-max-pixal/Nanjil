import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'city_prefs.dart';
import 'city_guide.dart' show DirectoryScreen;
import 'core/api_client.dart';
import 'documents.dart' show DocumentsScreen;
import 'gov_services.dart' show GovServicesScreen, dial;
import 'main.dart' show ServicesScreen;
import 'platform/web_tools.dart';
import 'problems.dart' show ProblemsScreen;
import 'salon_owner.dart' show EditSalonScreen;
import 'salons.dart' show SalonBox, SalonHead, SalonPage, salonChip, salonInk, salonLime, salonMuted, saySalon;
import 'shops.dart' show ShopsScreen;
import 'spot_detail_screen.dart' show openLink;
import 'transit_data.dart';
import 'travel.dart' show TravelScreen;
import 'ui/auth_prompt.dart';
import 'theme.dart';

const _violet = Color(0xFF5B2BC4);
TextStyle get _small => TextStyle(fontSize: 13.5, height: 1.45, color: fore(salonMuted));
const _portal = 'https://www.tnesevai.tn.gov.in/';

/// One everyday need: how to find it, who to call and what to know.
class Daily {
  final String id, group, en, ta, tip, tipTa;
  final IconData icon;

  /// Words for the map search. Empty when a search would not help.
  final String find;

  /// The kind of shop in this app that offers it.
  final String kind;
  final List<(String, String)> links, calls;
  final String words;
  const Daily(this.id, this.group, this.icon, this.en, this.ta, this.tip, this.tipTa,
      {this.find = '', this.kind = '', this.links = const [], this.calls = const [], this.words = ''});
}

const dailyGroups = <String, (String, String)>{
  'papers': ('Papers and printing', 'ஆவணம், அச்சு'),
  'home': ('Home needs', 'வீட்டுத் தேவை'),
  'money': ('Money', 'பணம்'),
  'vehicle': ('Vehicle', 'வாகனம்'),
  'health': ('Health', 'உடல்நலம்'),
  'study': ('Study and leisure', 'படிப்பு, பொழுதுபோக்கு'),
  'city': ('City corporation', 'மாநகராட்சி'),
};

const dailies = <Daily>[
  Daily('esevai', 'papers', Icons.assignment_turned_in_rounded, 'e-Sevai centres', 'இ-சேவை மையங்கள்',
      'Income, community, nativity and 15 more certificates. See the papers you need before you go.',
      'வருமானம், சாதி, இருப்பிடம் உட்பட 18 சான்றிதழ்கள். செல்லும் முன் தேவையான ஆவணங்களைப் பாருங்கள்.',
      find: 'e-sevai centre', words: 'esevai e sevai certificate common service centre csc'),
  Daily('print', 'papers', Icons.print_rounded, 'Xerox and printing', 'ஜெராக்ஸ், பிரிண்ட்',
      'Copies, colour prints, binding, lamination and scans. Cover the numbers on ID copies you do not need to show.',
      'நகல், வண்ண அச்சு, பைண்டிங், லேமினேஷன், ஸ்கேன். தேவையில்லாத அட்டை எண்களை மறைக்கவும்.',
      find: 'xerox shop', kind: 'print', words: 'photocopy copy scan browsing centre internet cafe lamination spiral binding'),
  Daily('photo', 'papers', Icons.photo_camera_rounded, 'Passport photos and studios', 'பாஸ்போர்ட் படம், ஸ்டுடியோ',
      'Ask for the size your form wants, and for a digital copy too.', 'படிவம் கேட்கும் அளவைச் சொல்லுங்கள்; டிஜிட்டல் பிரதியும் கேளுங்கள்.',
      find: 'photo studio', kind: 'photo', words: 'photographer wedding album'),
  Daily('aadhaar', 'papers', Icons.fingerprint_rounded, 'Aadhaar centres', 'ஆதார் மையங்கள்',
      'New enrolment is free. Book a time on the official site if your centre offers it.',
      'புதிய பதிவு இலவசம். உங்கள் மையத்தில் வசதி இருந்தால் நேரம் பதிவு செய்யலாம்.',
      find: 'aadhaar enrolment centre', links: [('Book a time', 'https://bookappointment.uidai.gov.in')], calls: [('UIDAI', '1947')]),
  Daily('passport', 'papers', Icons.flight_takeoff_rounded, 'Passport office', 'பாஸ்போர்ட் அலுவலகம்',
      'Post Office Passport Seva Kendra, Head Post Office, 79 North Car Street, Nagercoil 629001. Book on the official site before you go.',
      'அஞ்சலக பாஸ்போர்ட் சேவை மையம், தலைமை அஞ்சலகம், 79 வடக்கு ரத வீதி, நாகர்கோவில் 629001. செல்லும் முன் அதிகாரப்பூர்வ தளத்தில் பதிவு செய்யவும்.',
      find: 'Post Office Passport Seva Kendra', links: [('Passport Seva', 'https://www.passportindia.gov.in/')], calls: [('Passport Seva', '18002581800')]),
  Daily('post', 'papers', Icons.local_post_office_rounded, 'Post offices', 'அஞ்சலகங்கள்',
      'Speed Post, savings and parcels. Track a parcel on the India Post site.', 'ஸ்பீட் போஸ்ட், சேமிப்பு, பார்சல். பார்சலை இந்திய அஞ்சல் தளத்தில் கண்காணிக்கலாம்.',
      find: 'post office', links: [('India Post', 'https://www.indiapost.gov.in/')]),
  Daily('courier', 'papers', Icons.local_shipping_rounded, 'Couriers', 'கூரியர்',
      'Keep the receipt until your parcel arrives.', 'பார்சல் சேரும் வரை ரசீதை வைத்திருக்கவும்.', find: 'courier service', kind: 'courier', words: 'parcel'),
  Daily('notary', 'papers', Icons.gavel_rounded, 'Notaries and document writers', 'நோட்டரி, பத்திர எழுத்தர்',
      'Take your original ID. Read every page before you sign.', 'அசல் அடையாள அட்டை எடுத்துச் செல்லவும். கையெழுத்திடும் முன் முழுவதும் படிக்கவும்.',
      find: 'notary public', words: 'lawyer advocate affidavit bond stamp paper'),
  Daily('gas', 'home', Icons.propane_tank_rounded, 'Book a gas cylinder', 'கேஸ் சிலிண்டர் பதிவு',
      'Call from the mobile number your gas agency has. For a gas leak, go outside and call 1906.',
      'கேஸ் ஏஜென்சியில் பதிவு செய்த எண்ணிலிருந்து அழைக்கவும். கேஸ் கசிந்தால் வெளியே சென்று 1906 அழைக்கவும்.',
      find: 'gas agency', calls: [('Indane', '7718955555'), ('HP Gas', '9493602222'), ('Bharat Gas', '7715012345')], words: 'lpg refill'),
  Daily('water', 'home', Icons.water_drop_rounded, 'Water cans and tankers', 'தண்ணீர் கேன், டேங்கர்',
      'Check the seal on the can.', 'கேனின் சீலைச் சரிபார்க்கவும்.', find: 'drinking water supplier', kind: 'water', words: 'water can lorry'),
  Daily('laundry', 'home', Icons.local_laundry_service_rounded, 'Laundry and ironing', 'சலவை, இஸ்திரி',
      'Count the clothes together before you leave them.', 'கொடுக்கும் முன் துணிகளைச் சேர்ந்து எண்ணவும்.', find: 'laundry', kind: 'laundry', words: 'dry cleaning iron'),
  Daily('tailor', 'home', Icons.design_services_rounded, 'Tailors', 'தையல் கடைகள்',
      'Ask for a trial date well before a festival.', 'பண்டிகைக்கு முன்பே அளவு பார்க்கும் நாளைக் கேளுங்கள்.', find: 'tailor', kind: 'tailor', words: 'stitching blouse alteration'),
  Daily('repair', 'home', Icons.phonelink_setup_rounded, 'Phone and computer repair', 'போன், கணினி பழுது',
      'Back up your data and sign out of your accounts first. Do not share your password.', 'முதலில் தரவைச் சேமித்து, கணக்குகளிலிருந்து வெளியேறவும். கடவுச்சொல்லைப் பகிர வேண்டாம்.',
      find: 'mobile repair shop', kind: 'repair', words: 'laptop screen service'),
  Daily('worker', 'home', Icons.plumbing_rounded, 'Electrician, plumber and more', 'எலக்ட்ரீஷியன், பிளம்பர்',
      'Agree the price before work starts.', 'வேலை தொடங்கும் முன் விலையைப் பேசவும்.', find: 'electrician plumber', words: 'carpenter ac mechanic painter worker'),
  Daily('hall', 'home', Icons.festival_rounded, 'Marriage halls', 'திருமண மண்டபங்கள்',
      'Ask what the rent covers: power, cleaning, kitchen and parking.', 'வாடகையில் மின்சாரம், சுத்தம், சமையலறை, பார்க்கிங் சேருமா எனக் கேளுங்கள்.',
      find: 'marriage hall', words: 'kalyana mandapam function wedding catering'),
  Daily('atm', 'money', Icons.atm_rounded, 'ATMs', 'ஏடிஎம்', 'Cover the keypad. If the machine keeps your card, call your bank at once.',
      'பின் எண்ணை மறைத்து அழுத்தவும். அட்டை சிக்கினால் உடனே வங்கியை அழைக்கவும்.', find: 'atm', words: 'cash money'),
  Daily('bank', 'money', Icons.account_balance_rounded, 'Banks', 'வங்கிகள்', 'Lost money to an online fraud? Call 1930 at once.',
      'ஆன்லைன் மோசடியில் பணம் இழந்தால் உடனே 1930 அழைக்கவும்.', find: 'bank branch', calls: [('Cyber fraud', '1930')]),
  Daily('fuel', 'vehicle', Icons.local_gas_station_rounded, 'Petrol and diesel', 'பெட்ரோல், டீசல்', 'Check that the meter starts at zero.',
      'மீட்டர் பூஜ்ஜியத்தில் தொடங்குகிறதா எனப் பார்க்கவும்.', find: 'petrol pump', words: 'bunk fuel cng'),
  Daily('ev', 'vehicle', Icons.ev_station_rounded, 'EV charging', 'மின் வாகன சார்ஜிங்', 'Call first to check that your plug type fits and the charger works.',
      'உங்கள் பிளக் பொருந்துமா, சார்ஜர் இயங்குகிறதா என முதலில் கேளுங்கள்.', find: 'ev charging station', words: 'electric car scooter'),
  Daily('garage', 'vehicle', Icons.car_repair_rounded, 'Garages and puncture shops', 'மெக்கானிக், பஞ்சர்', 'Ask for the price and the old parts.',
      'விலையையும் பழைய பாகங்களையும் கேளுங்கள்.', find: 'puncture shop', kind: 'garage', words: 'mechanic bike car service tyre wash'),
  Daily('parking', 'vehicle', Icons.local_parking_rounded, 'Parking', 'வாகன நிறுத்தம்', 'On festival days, park outside the car streets and walk in.',
      'திருவிழா நாட்களில் ரத வீதிகளுக்கு வெளியே நிறுத்தி நடந்து செல்லவும்.', find: 'parking'),
  Daily('rto', 'vehicle', Icons.badge_rounded, 'RTO offices', 'வட்டாரப் போக்குவரத்து அலுவலகம்',
      'TN 74 is Nagercoil, on Eathamozhi Road. TN 75 is Marthandam. Most licence and vehicle work starts online.',
      'TN 74 நாகர்கோவில், ஈத்தாமொழி சாலை. TN 75 மார்த்தாண்டம். பெரும்பாலான பணிகள் ஆன்லைனில் தொடங்கும்.',
      find: 'regional transport office', links: [('Parivahan', 'https://parivahan.gov.in/')], calls: [('RTO Nagercoil', '04652265056')], words: 'driving licence rc learner'),
  Daily('puc', 'vehicle', Icons.eco_rounded, 'Pollution test centres', 'புகைப் பரிசோதனை', 'Take your registration papers.', 'வாகனப் பதிவு ஆவணம் எடுத்துச் செல்லவும்.',
      find: 'pollution testing centre', words: 'puc emission certificate'),
  Daily('driving', 'vehicle', Icons.drive_eta_rounded, 'Driving schools', 'ஓட்டுநர் பள்ளிகள்', 'Ask how many classes the fee covers.', 'கட்டணத்தில் எத்தனை வகுப்புகள் எனக் கேளுங்கள்.',
      find: 'driving school'),
  Daily('medical', 'health', Icons.local_pharmacy_rounded, 'Medical shops', 'மருந்துக் கடைகள்', 'Take the prescription. Check the expiry date and ask for a bill.',
      'மருந்துச் சீட்டு எடுத்துச் செல்லவும். காலாவதி தேதி பார்த்து ரசீது கேளுங்கள்.', find: 'medical shop pharmacy', kind: 'medical', words: 'medicine tablet chemist'),
  Daily('jan', 'health', Icons.medication_rounded, 'Low-cost generic medicines', 'குறைந்த விலை மருந்துகள்', 'Jan Aushadhi and Mudhalvar Marundhagam shops sell generic medicines for less.',
      'மக்கள் மருந்தகம் (ஜன் ஔஷதி), முதல்வர் மருந்தகங்களில் குறைந்த விலை மருந்துகள் கிடைக்கும்.', find: 'jan aushadhi mudhalvar marundhagam', words: 'generic cheap medicine'),
  Daily('hospital', 'health', Icons.local_hospital_rounded, 'Hospitals', 'மருத்துவமனைகள்', 'In an emergency call 108.', 'அவசரத்தில் 108 அழைக்கவும்.',
      find: 'hospital', calls: [('Ambulance', '108'), ('Health advice', '104')], words: 'doctor clinic'),
  Daily('lab', 'health', Icons.biotech_rounded, 'Blood tests and scans', 'இரத்தப் பரிசோதனை, ஸ்கேன்', 'Ask if you must come without eating.', 'வெறும் வயிற்றில் வர வேண்டுமா எனக் கேளுங்கள்.',
      find: 'medical laboratory', words: 'lab test xray ecg'),
  Daily('optical', 'health', Icons.visibility_rounded, 'Opticians', 'கண் கண்ணாடி', 'Keep a copy of your eye test.', 'கண் பரிசோதனைச் சீட்டின் நகலை வைத்திருக்கவும்.', find: 'optical shop', kind: 'optical', words: 'glasses spectacles eye'),
  Daily('pet', 'health', Icons.pets_rounded, 'Vets and pet shops', 'கால்நடை, செல்லப் பிராணி', 'After any dog bite, wash the wound with soap and running water and go to a hospital at once.',
      'நாய் கடித்தால் சோப்பு, ஓடும் நீரில் கழுவி உடனே மருத்துவமனை செல்லவும்.', find: 'veterinary clinic', kind: 'pet', words: 'dog cat animal doctor'),
  Daily('library', 'study', Icons.local_library_rounded, 'Libraries', 'நூலகங்கள்', 'Ask about membership and exam books.', 'உறுப்பினர் சேர்க்கை, தேர்வு நூல்கள் பற்றிக் கேளுங்கள்.', find: 'public library', words: 'books reading'),
  Daily('tuition', 'study', Icons.school_rounded, 'Tuition and coaching', 'டியூஷன், பயிற்சி', 'Ask for a trial class before you pay.', 'பணம் கட்டும் முன் ஒரு வகுப்பு பார்க்கவும்.',
      find: 'tuition centre', kind: 'tuition', words: 'neet tnpsc spoken english computer class music dance'),
  Daily('gym', 'study', Icons.fitness_center_rounded, 'Gyms and sports', 'ஜிம், விளையாட்டு', 'Ask for a one-day visit first.', 'முதலில் ஒரு நாள் பார்க்கக் கேளுங்கள்.', find: 'gym', kind: 'gym', words: 'turf yoga swimming badminton'),
  Daily('cinema', 'study', Icons.movie_rounded, 'Cinemas', 'திரையரங்குகள்', 'Show times change every Friday, so check before you leave.', 'காட்சி நேரம் மாறும்; கிளம்பும் முன் பார்க்கவும்.', find: 'cinema theatre', words: 'movie film ticket'),
  Daily('park', 'study', Icons.park_rounded, 'Parks and playgrounds', 'பூங்காக்கள்', 'Carry water and take your litter home.', 'தண்ணீர் எடுத்துச் செல்லவும்; குப்பையைத் திரும்பக் கொண்டுவரவும்.', find: 'park playground', words: 'children walking'),
  Daily('corporation', 'city', Icons.location_city_rounded, 'Nagercoil Corporation', 'நாகர்கோவில் மாநகராட்சி',
      '166 Balamore Road, Nagercoil 629001. Call the control room about garbage, water, drains, streetlights and stray dogs.',
      '166 பாலமோர் சாலை, நாகர்கோவில் 629001. குப்பை, குடிநீர், வடிகால், தெருவிளக்கு, தெருநாய் பற்றிக் கட்டுப்பாட்டு அறையை அழைக்கவும்.',
      find: 'Nagercoil Corporation Office', links: [('Corporation site', 'https://www.tnurbantree.tn.gov.in/nagercoil/')],
      calls: [('Control room', '04652230984'), ('Commissioner office', '04652231516')], words: 'municipality ward garbage dog mosquito tree'),
  Daily('pay', 'city', Icons.receipt_long_rounded, 'Property tax and water bills', 'சொத்து வரி, குடிநீர்', 'Pay property tax and water charges on the state site.',
      'சொத்து வரி, குடிநீர்க் கட்டணத்தை அரசுத் தளத்தில் செலுத்தலாம்.', links: [('TN Urban ePay', 'https://tnurbanepay.tn.gov.in/')], words: 'house tax sewerage'),
  Daily('power', 'city', Icons.bolt_rounded, 'Power cut', 'மின்தடை', 'Minnagam answers day and night. Stay far away from a fallen wire.', 'மின்னகம் 24 மணி நேரமும் இயங்கும். அறுந்த கம்பியிலிருந்து விலகி நிற்கவும்.',
      calls: [('Minnagam', '9498794987')], words: 'electricity eb current tangedco'),
  Daily('problem', 'city', Icons.campaign_rounded, 'City problems', 'நகரப் பிரச்சனைகள்', 'Post garbage, stray dogs, mosquitoes, risky trees or a broken road for everyone to see.',
      'குப்பை, தெருநாய், கொசு, ஆபத்தான மரம், சேதமான சாலையைப் பொதுவில் பதிவிடவும்.', words: 'complaint'),
  Daily('toilet', 'city', Icons.wc_rounded, 'Public toilets', 'பொதுக் கழிப்பறைகள்', 'Found one broken or dirty? Post it in City problems.', 'பழுது அல்லது அசுத்தமா? நகரப் பிரச்சனைகளில் பதிவிடவும்.', find: 'public toilet', words: 'restroom bathroom'),
  Daily('farmers', 'city', Icons.agriculture_rounded, 'Farmers markets', 'உழவர் சந்தை', 'The district has two, near Vadasery bus stand and at Mylaudy. Go in the morning.',
      'மாவட்டத்தில் இரண்டு: வடசேரி பேருந்து நிலையம் அருகில், மயிலாடியில். காலையில் செல்லவும்.', find: 'uzhavar sandhai', links: [('Daily prices', 'https://agmarknet.gov.in/')], words: 'vegetable price'),
];

/// Opens the person's own map app. "Near me" is worked out there, not here.
String mapSearch(String what, String town) =>
    'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(town.isEmpty ? '$what near me' : '$what near $town, Kanniyakumari district')}';

class EverydayScreen extends StatefulWidget {
  final String query;

  /// How many places of each kind are in the app. Loaded when null.
  final Map<String, int>? listed;
  const EverydayScreen({super.key, this.query = '', this.listed});
  @override
  State<EverydayScreen> createState() => _EverydayScreenState();
}

class _EverydayScreenState extends State<EverydayScreen> {
  late final _q = TextEditingController(text: widget.query);
  late Map<String, int> _listed = widget.listed ?? const {};
  String _group = '', _town = '';

  @override
  void initState() {
    super.initState();
    if (widget.listed == null) _load();
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final counts = <String, int>{};
      for (final s in await ApiClient.instance.getShops()) {
        counts.update('${s['kind']}', (n) => n + 1, ifAbsent: () => 1);
      }
      if (mounted) setState(() => _listed = counts);
    } catch (_) {
      // Everything else here works without the list of shops.
    }
  }

  void _go(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  /// The page inside the app that covers this need best.
  (String, Widget)? _inside(Daily d) => switch (d.id) {
        'esevai' => (tr('Centres and papers you need', 'மையங்கள், தேவையான ஆவணங்கள்'), const ESevaiScreen()),
        'worker' => (tr('Workers in the app', 'ஆப்பில் உள்ள பணியாளர்கள்'), const ServicesScreen()),
        'hospital' => (tr('See the list', 'பட்டியல்'), const DirectoryScreen('hospital')),
        'problem' => (tr('Open City problems', 'நகரப் பிரச்சனைகள்'), const ProblemsScreen()),
        'pay' => (tr('More government services', 'மேலும் அரசு சேவைகள்'), const GovServicesScreen(group: 'tax')),
        _ when (_listed[d.kind] ?? 0) > 0 => (
            tr('${_listed[d.kind]} in the app', 'ஆப்பில் ${_listed[d.kind]}'),
            ShopsScreen(kind: d.kind)
          ),
        _ => null,
      };

  Widget _card(Daily d) {
    final inside = _inside(d);
    return SalonBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(d.icon, color: fore(_violet), size: 28),
          const SizedBox(width: 12),
          Expanded(
              child: Text(tr(d.en, d.ta),
                  style: const TextStyle(fontSize: 17, height: 1.25, fontWeight: FontWeight.w900))),
        ]),
        const SizedBox(height: 6),
        Text(tr(d.tip, d.tipTa), style: _small),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (inside != null)
            FilledButton(onPressed: () => _go(inside.$2), child: Text(inside.$1)),
          if (d.find.isNotEmpty)
            OutlinedButton.icon(
                onPressed: () => openLink(mapSearch(d.find, _town)),
                icon: const Icon(Icons.map_outlined, size: 18),
                label: Text(tr('Find on Google Maps', 'Google Maps-இல் தேடு'))),
          for (final c in d.calls)
            OutlinedButton.icon(
                onPressed: () => dial(c.$2),
                icon: const Icon(Icons.call_rounded, size: 18),
                label: Text('${c.$1} ${c.$2}')),
          for (final l in d.links)
            OutlinedButton(onPressed: () => openLink(l.$2), child: Text(l.$1)),
          if (d.kind.isNotEmpty)
            TextButton(
                onPressed: () async {
                  if (await ensureSignedIn(context) && mounted) {
                    _go(EditSalonScreen(null, kind: d.kind));
                  }
                },
                child: Text(tr('I own one, add it free', 'என் கடையை இலவசமாகச் சேர்'))),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final q = _q.text.trim().toLowerCase();
          final shown = [
            for (final d in dailies)
              if ((q.isNotEmpty || _group.isEmpty || d.group == _group) &&
                  '${d.en} ${d.ta} ${d.words} ${d.find}'.toLowerCase().contains(q))
                d
          ];
          return SalonPage(
            title: tr('Everyday services', 'அன்றாட சேவைகள்'),
            children: [
              TextField(
                  controller: _q,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      hintText: tr('Xerox, gas, ATM, tailor…', 'ஜெராக்ஸ், கேஸ், ஏடிஎம், தையல்…'))),
              const SizedBox(height: 10),
              Wrap(spacing: 7, runSpacing: 7, children: [
                salonChip(tr('All', 'அனைத்தும்'), _group.isEmpty, () => setState(() => _group = '')),
                for (final g in dailyGroups.entries)
                  salonChip(tr(g.value.$1, g.value.$2), _group == g.key,
                      () => setState(() => _group = g.key)),
              ]),
              SizedBox(
                width: 260,
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _town,
                  onChanged: (v) => setState(() => _town = v ?? ''),
                  items: [
                    DropdownMenuItem(value: '', child: Text(tr('Search near me', 'என் அருகில் தேடு'))),
                    for (final t in transitTowns)
                      DropdownMenuItem(
                          value: t.name,
                          child: Text(tr('Search near ${t.name}', '${t.ta} அருகில் தேடு'),
                              overflow: TextOverflow.ellipsis)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (shown.isEmpty)
                Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(tr('Nothing here matches that word.', 'பொருந்தும் சேவை இல்லை.')),
                      const SizedBox(height: 10),
                      OutlinedButton(
                          onPressed: () => openLink(mapSearch(_q.text.trim(), _town)),
                          child: Text(tr('Look for it on Google Maps', 'Google Maps-இல் தேடு'))),
                    ])),
              for (final g in dailyGroups.entries)
                if (shown.any((d) => d.group == g.key)) ...[
                  const SizedBox(height: 10),
                  SalonHead(tr(g.value.$1, g.value.$2)),
                  for (final d in shown)
                    if (d.group == g.key) _card(d),
                ],
              if (q.isEmpty && _group.isEmpty)
                SalonBox(
                  color: const Color(0xFFE6DFF6),
                  child: Wrap(spacing: 8, runSpacing: 8, children: [
                    OutlinedButton(
                        onPressed: () => _go(const ShopsScreen()),
                        child: Text(tr('All shops', 'அனைத்து கடைகள்'))),
                    OutlinedButton(
                        onPressed: () => _go(const TravelScreen()),
                        child: Text(tr('Stays and vehicle rental', 'தங்குமிடம், வாடகை வண்டி'))),
                    OutlinedButton(
                        onPressed: () => _go(const GovServicesScreen()),
                        child: Text(tr('Government services', 'அரசு சேவைகள்'))),
                  ]),
                ),
              Text(
                  tr('Google Maps shows its own results, and we have not checked those places. Phone numbers here were checked on 23 Dec 2026.',
                      'Google Maps தன் சொந்த முடிவுகளைக் காட்டும்; அவற்றை நாங்கள் சரிபார்க்கவில்லை. எண்கள் சரிபார்த்த நாள்: 23 டிச 2026.'),
                  style: TextStyle(fontSize: 12.5, height: 1.5, color: fore(salonMuted))),
            ],
          );
        },
      );
}

/// Government e-Sevai centres in the district, from the state list of April 2023.
const eSevaiCentres = <(String, String, String, String)>[
  ('Collector Office', 'ஆட்சியர் அலுவலகம்', 'Collector Office, Nagercoil 629001', 'Nagercoil'),
  ('Nagercoil Corporation', 'நாகர்கோவில் மாநகராட்சி', '166 Balamore Road, Nagercoil 629001', 'Nagercoil'),
  ('Kalkulam taluk office', 'கல்குளம் வட்ட அலுவலகம்', 'Taluk Office, Thuckalay 629175', 'Thuckalay'),
  ('Killiyoor taluk office', 'கிள்ளியூர் வட்ட அலுவலகம்', 'Taluk Office, Mullanginavilai, Killiyoor 629157', 'Killiyoor'),
  ('Kuzhithurai municipality', 'குழித்துறை நகராட்சி', 'Municipality Office, Kuzhithurai, Marthandam Post 629165', 'Kuzhithurai'),
  ('Thiruvattar', 'திருவட்டார்', 'VAO Office, Thiruvattar 629177', 'Thiruvattar'),
  ('Thovalai taluk office', 'தோவாளை வட்ட அலுவலகம்', 'Taluk Office, Boothapandi 629851', 'Boothapandi'),
  ('Vilavancode taluk office', 'விளவங்கோடு வட்ட அலுவலகம்', 'Taluk Office, Kuzhithurai 629163', 'Kuzhithurai'),
];

const _p = 'photo', _a = 'address', _s = 'self';

/// Papers that several certificates ask for.
const _papers = <String, (String, String)>{
  _p: ('Your photo', 'உங்கள் படம்'),
  _a: ('Address proof, such as ration card or Aadhaar', 'முகவரிச் சான்று: ரேஷன் அட்டை அல்லது ஆதார்'),
  _s: ('Signed self-declaration (form at the centre)', 'கையொப்பமிட்ட சுய உறுதிமொழி (படிவம் மையத்தில்)'),
  'family': ('Family (ration) card', 'குடும்ப (ரேஷன்) அட்டை'),
  'parentcc': ("Father's, mother's, brother's or sister's community certificate", 'தந்தை, தாய் அல்லது உடன்பிறந்தவரின் சாதிச் சான்றிதழ்'),
  'cc': ('Your community certificate', 'உங்கள் சாதிச் சான்றிதழ்'),
  'birth': ('Birth certificate', 'பிறப்புச் சான்றிதழ்'),
  'tc': ('Your transfer certificate', 'உங்கள் மாற்றுச் சான்றிதழ் (TC)'),
  'chitta': ('Chitta', 'சிட்டா'),
  'marriage': ('Marriage registration certificate', 'திருமணப் பதிவுச் சான்றிதழ்'),
  'income': ('Family income certificate', 'குடும்ப வருமானச் சான்றிதழ்'),
};

class Certificate {
  final String id, en, ta;

  /// Keys of [_papers], or the English and Tamil words of a paper split by "|".
  final List<String> must, maybe;
  const Certificate(this.id, this.en, this.ta, this.must, [this.maybe = const []]);
}

(String, String) paperName(String key) {
  if (_papers[key] case final p?) return p;
  final parts = key.split('|');
  return (parts.first, parts.last);
}

const certificates = <Certificate>[
  Certificate('community', 'Community certificate', 'சாதிச் சான்றிதழ்', [_p, _a, 'parentcc', _s]),
  Certificate('income', 'Income certificate', 'வருமானச் சான்றிதழ்', [_p, _a, 'family', _s],
      ['Latest salary certificate, if you have a salary|மாதச் சம்பளம் இருந்தால் சமீபத்திய சம்பளச் சான்று', 'parentcc']),
  Certificate('nativity', 'Nativity certificate', 'இருப்பிடச் சான்றிதழ் (Nativity)',
      [_p, _a, 'birth', 'Proof of living here for 5 years, such as school or job records|5 ஆண்டுகள் வசித்ததற்கான சான்று: பள்ளி அல்லது வேலை ஆவணம்', _s]),
  Certificate('graduate', 'First graduate certificate', 'முதல் பட்டதாரி சான்றிதழ்',
      [_p, _a, 'tc', "Father's transfer certificate|தந்தையின் மாற்றுச் சான்றிதழ்", "Mother's transfer certificate|தாயின் மாற்றுச் சான்றிதழ்", 'family', _s]),
  Certificate('heir', 'Legal heir certificate', 'வாரிசுச் சான்றிதழ்', [
    'Death certificate|இறப்புச் சான்றிதழ்',
    'Address where the person who died lived|இறந்தவர் வசித்த முகவரிச் சான்று',
    "Husband's or wife's signed list of all legal heirs|கணவர் அல்லது மனைவி கையொப்பமிட்ட வாரிசுப் பட்டியல்",
    'Proof of relationship: marriage certificate, passport or Aadhaar|உறவுச் சான்று: திருமணச் சான்றிதழ், பாஸ்போர்ட் அல்லது ஆதார்',
    'Birth or transfer certificate of every child|ஒவ்வொரு பிள்ளையின் பிறப்பு அல்லது மாற்றுச் சான்றிதழ்'
  ]),
  Certificate('obc', 'OBC certificate', 'ஓபிசி சான்றிதழ்', [_p, _a, 'cc', _s],
      ['Income proof, such as a payslip or income certificate|வருமானச் சான்று: சம்பளச் சீட்டு அல்லது வருமானச் சான்றிதழ்', 'Income tax return|வருமான வரிக் கணக்கு']),
  Certificate('residence', 'Residence certificate', 'வசிப்பிடச் சான்றிதழ்', [_p, _a, 'cc']),
  Certificate('widow', 'Widow certificate', 'விதவைச் சான்றிதழ்',
      [_p, _a, "Husband's death certificate|கணவரின் இறப்புச் சான்றிதழ்", 'Marriage certificate or other proof of marriage|திருமணச் சான்றிதழ் அல்லது வேறு திருமணச் சான்று', _s]),
  Certificate('deserted', 'Deserted woman certificate', 'கைவிடப்பட்ட பெண் சான்றிதழ்', [_p, _a, 'Proof of marriage|திருமணச் சான்று', _s],
      ['Proof of desertion, or FIR details|கைவிடப்பட்டதற்கான சான்று அல்லது FIR விவரம்']),
  Certificate('unmarried', 'Unmarried certificate', 'திருமணமாகாதவர் சான்றிதழ்', [_p, _a, 'Age proof|வயதுச் சான்று', _s]),
  Certificate('intercaste', 'Inter-caste marriage certificate', 'கலப்புத் திருமணச் சான்றிதழ்', [
    'Photo of both together|இருவரும் சேர்ந்த படம்',
    "Groom's community certificate|மணமகனின் சாதிச் சான்றிதழ்",
    "Bride's community certificate|மணமகளின் சாதிச் சான்றிதழ்",
    'marriage',
    _s
  ], [_a]),
  Certificate('unemployed', 'Unemployment certificate', 'வேலையில்லாதவர் சான்றிதழ்',
      [_p, _a, 'Education certificates|கல்விச் சான்றிதழ்கள்', 'tc', 'income', _s], ['Employment office card|வேலைவாய்ப்பு அலுவலக அட்டை']),
  Certificate('farmer', 'Small or marginal farmer', 'சிறு, குறு விவசாயி சான்றிதழ்', [_p, 'chitta', _s],
      ['Adangal|அடங்கல்', 'Encumbrance certificate|வில்லங்கச் சான்றிதழ்', _a, 'Sale deeds|கிரயப் பத்திரம்']),
  Certificate('agri', 'Agricultural income certificate', 'விவசாய வருமானச் சான்றிதழ்', [_p, _a, 'Adangal for the last year|கடந்த ஆண்டு அடங்கல்', 'chitta', _s],
      ['Lease paper or consent of the land owner|குத்தகை ஆவணம் அல்லது நில உரிமையாளர் ஒப்புதல்']),
  Certificate('migration', 'Family migration certificate', 'குடும்ப இடப்பெயர்வுச் சான்றிதழ்', [_p, _a, _s],
      ['Marriage certificate or invitation|திருமணச் சான்றிதழ் அல்லது அழைப்பிதழ்', 'Proof of your earlier address|முந்தைய முகவரிச் சான்று']),
  Certificate('nomale', 'No male child certificate', 'ஆண் குழந்தை இல்லாச் சான்றிதழ்', [
    'Photo of both parents together|பெற்றோர் இருவரும் சேர்ந்த படம்',
    _a,
    'Sterilisation certificate|குடும்ப நல அறுவைச் சான்றிதழ்',
    'Birth certificates of both children|இரு குழந்தைகளின் பிறப்புச் சான்றிதழ்',
    'family',
    _s
  ]),
  Certificate('records', 'School records lost in a disaster', 'பேரிடரில் தொலைந்த கல்விச் சான்று', [_p, _a, _s],
      ['Copy of the damaged certificate|சேதமான சான்றிதழின் நகல்']),
  Certificate('solvency', 'Solvency certificate', 'சொத்து மதிப்புச் சான்றிதழ்', [
    _p,
    'Solvency proof|சொத்து மதிப்புச் சான்று',
    'Encumbrance certificate|வில்லங்கச் சான்றிதழ்',
    'Latest guideline value|சமீபத்திய வழிகாட்டி மதிப்பு',
    'Liability certificate|கடன் பொறுப்புச் சான்று',
    'Mortgage certificate|அடமானச் சான்று',
    'Property tax receipt|சொத்து வரி ரசீது',
    'Chitta or patta|சிட்டா அல்லது பட்டா',
    'Building value|கட்டட மதிப்பு',
    _s
  ], ['Lease agreement|குத்தகை ஒப்பந்தம்']),
];

/// Charges that the Kanniyakumari and Thanjavur district pages both give.
const eSevaiCharges = <(String, String, String)>[
  ('Any certificate above', 'மேலே உள்ள எந்தச் சான்றிதழும்', '₹60'),
  ('Patta transfer application', 'பட்டா மாறுதல் விண்ணப்பம்', '₹60'),
  ('Chitta extract', 'சிட்டா நகல்', '₹20'),
  ('Online police complaint', 'ஆன்லைன் காவல் புகார்', '₹20'),
  ('Disability (UDID) card registration', 'மாற்றுத்திறனாளி (UDID) பதிவு', '₹20'),
  ('Marriage assistance schemes', 'திருமண உதவித் திட்டங்கள்', '₹120'),
  ('Electricity bill payment', 'மின் கட்டணம் செலுத்த', '₹15–60'),
  ('Pregnancy registration (PICME)', 'கர்ப்பப் பதிவு (PICME)', 'Free'),
];

class ESevaiScreen extends StatefulWidget {
  final String certificate;
  const ESevaiScreen({super.key, this.certificate = 'community'});
  @override
  State<ESevaiScreen> createState() => _ESevaiScreenState();
}

class _ESevaiScreenState extends State<ESevaiScreen> {
  late String _id = widget.certificate;
  final _have = <String>{};

  Certificate get _c => certificates.firstWhere((c) => c.id == _id);

  Future<void> _share() async {
    String names(List<String> keys) =>
        keys.map(paperName).map((p) => '• ${tr(p.$1, p.$2)}').join('\n');
    final need = [for (final k in _c.must) if (!_have.contains(k)) k];
    final text = [
      '${tr(_c.en, _c.ta)} (${tr('e-Sevai centre', 'இ-சேவை மையம்')}, ₹60)',
      if (need.isEmpty)
        tr('All papers are ready.', 'அனைத்து ஆவணங்களும் தயார்.')
      else
        '${tr('Still to get ready:', 'இன்னும் தேவை:')}\n${names(need)}',
      if (_c.maybe.isNotEmpty)
        '${tr('Take these if you have them:', 'இருந்தால் எடுத்துச் செல்லவும்:')}\n${names(_c.maybe)}',
    ].join('\n\n');
    const link = 'https://namma-kumari-web-2kf8.onrender.com/?go=esevai';
    if (await shareLink(text, link)) return;
    await Clipboard.setData(ClipboardData(text: '$text\n\n$link'));
    if (mounted) saySalon(context, tr('List copied. Paste it anywhere.', 'பட்டியல் நகலெடுக்கப்பட்டது. எங்கும் ஒட்டலாம்.'));
  }

  Widget _paper(String key) {
    final p = paperName(key);
    return CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        controlAffinity: ListTileControlAffinity.leading,
        value: _have.contains(key),
        onChanged: (v) => setState(() => v == true ? _have.add(key) : _have.remove(key)),
        title: Text(tr(p.$1, p.$2), style: const TextStyle(fontSize: 14.5, height: 1.4)));
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final c = _c, ready = c.must.where(_have.contains).length;
          return SalonPage(
            title: tr('e-Sevai', 'இ-சேவை'),
            children: [
              SalonBox(
                color: salonInk,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('Go once, with every paper ready', 'எல்லா ஆவணங்களுடனும் ஒரே முறை செல்லுங்கள்'),
                      style: const TextStyle(color: Colors.white, fontSize: 23, height: 1.2, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text(tr('Choose a certificate and tick what you have. You can also apply from home on the official site.',
                      'சான்றிதழைத் தேர்ந்தெடுத்து, இருப்பதைக் குறிக்கவும். அதிகாரப்பூர்வ தளத்தில் வீட்டிலிருந்தும் விண்ணப்பிக்கலாம்.'),
                      style: const TextStyle(color: Color(0xFFC9C4DA), fontSize: 14, height: 1.45)),
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: brand(salonLime), foregroundColor: salonInk),
                        onPressed: () => openLink(_portal),
                        child: Text(tr('Apply from home', 'வீட்டிலிருந்து விண்ணப்பி'))),
                    OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54)),
                        onPressed: () => dial('18004256000'),
                        child: Text(tr('Free helpline', 'இலவச உதவி எண்'))),
                  ]),
                ]),
              ),
              DropdownButtonFormField<String>(
                value: _id,
                isExpanded: true,
                decoration: InputDecoration(labelText: tr('Which certificate?', 'எந்தச் சான்றிதழ்?')),
                items: [
                  for (final x in certificates)
                    DropdownMenuItem(value: x.id, child: Text(tr(x.en, x.ta), overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => _id = v ?? _id),
              ),
              const SizedBox(height: 12),
              SalonBox(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SalonHead(tr(c.en, c.ta)),
                  Text(
                      ready == c.must.length
                          ? tr('All papers ready. Take the originals too.', 'அனைத்தும் தயார். அசல் ஆவணங்களையும் எடுத்துச் செல்லவும்.')
                          : tr('$ready of ${c.must.length} ready · charge ₹60', '${c.must.length}-இல் $ready தயார் · கட்டணம் ₹60'),
                      style: TextStyle(fontWeight: FontWeight.w800, color: fore(_violet))),
                  const SizedBox(height: 6),
                  for (final k in c.must) _paper(k),
                  if (c.maybe.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(tr('Take these if you have them', 'இருந்தால் எடுத்துச் செல்லவும்'),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    for (final k in c.maybe) _paper(k),
                  ],
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton.icon(
                        onPressed: _share,
                        icon: const Icon(Icons.share_rounded, size: 18),
                        label: Text(tr('Share this list', 'பட்டியலைப் பகிர்'))),
                    OutlinedButton(
                        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DocumentsScreen())),
                        child: Text(tr('My saved documents', 'என் ஆவணங்கள்'))),
                    OutlinedButton(
                        onPressed: () => openLink(mapSearch('xerox shop', '')),
                        child: Text(tr('Xerox shops near me', 'அருகில் ஜெராக்ஸ்'))),
                  ]),
                  const SizedBox(height: 10),
                  Text(tr('From a state district office page. A centre can ask for more, so call the helpline if you are unsure.',
                      'அரசு மாவட்ட அலுவலகப் பக்கத்திலிருந்து. மையம் கூடுதலாகக் கேட்கலாம்; சந்தேகம் இருந்தால் உதவி எண்ணை அழைக்கவும்.'), style: _small),
                ]),
              ),
              const SizedBox(height: 6),
              SalonHead(tr('Government centres', 'அரசு மையங்கள்')),
              for (final e in eSevaiCentres)
                SalonBox(
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(tr(e.$1, e.$2), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                        Text(e.$3, style: _small),
                      ]),
                    ),
                    IconButton(
                        tooltip: tr('Map of ${e.$1}', '${e.$2} வரைபடம்'),
                        onPressed: () => openLink(
                            'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('e-Sevai centre, ${e.$3}, Tamil Nadu')}'),
                        icon: Icon(Icons.directions_rounded, color: fore(_violet))),
                  ]),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                    onPressed: () => openLink(mapSearch('e-sevai centre', '')),
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: Text(tr('Private and other centres near me', 'அருகிலுள்ள மற்ற மையங்கள்'))),
              ),
              const SizedBox(height: 14),
              SalonBox(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SalonHead(tr('What a centre charges', 'மையத்தின் கட்டணம்')),
                  for (final x in eSevaiCharges)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(children: [
                        Expanded(child: Text(tr(x.$1, x.$2), style: const TextStyle(fontSize: 14.5))),
                        const SizedBox(width: 10),
                        Text(x.$3 == 'Free' ? tr('Free', 'இலவசம்') : x.$3,
                            style: const TextStyle(fontWeight: FontWeight.w900)),
                      ]),
                    ),
                  const SizedBox(height: 6),
                  Text(tr('Ask for a receipt. If a centre asks for more, call the free helpline.', 'ரசீது கேளுங்கள். கூடுதலாகக் கேட்டால் இலவச உதவி எண்ணை அழைக்கவும்.'),
                      style: _small),
                ]),
              ),
              Text(
                  tr('Centres are from the state list of April 2023 and charges from two district office pages. They can change, so check before you travel far. This is not a government app.',
                      'மையங்கள்: அரசுப் பட்டியல், ஏப்ரல் 2023. கட்டணம்: இரு மாவட்ட அலுவலகப் பக்கங்கள். மாறலாம்; தூரம் செல்லும் முன் சரிபார்க்கவும். இது அரசு செயலி அல்ல.'),
                  style: TextStyle(fontSize: 12.5, height: 1.5, color: fore(salonMuted))),
            ],
          );
        },
      );
}

/// Home shortcuts to the needs people look for most.
class EverydaySection extends StatelessWidget {
  const EverydaySection({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          void go(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));
          return Material(
            color: paint(Color(0xFFE6DFF6)),
            borderRadius: BorderRadius.circular(30),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('Everyday services', 'அன்றாட சேவைகள்'),
                      style: const TextStyle(fontSize: 22, height: 1.25, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(tr('From a xerox shop to a gas cylinder, all in one place.', 'ஜெராக்ஸ் முதல் கேஸ் சிலிண்டர் வரை ஒரே இடத்தில்.'),
                      style: TextStyle(fontSize: 14, color: fore(salonMuted))),
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final id in ['esevai', 'print', 'gas', 'atm', 'medical', 'garage', 'repair', 'corporation'])
                      if (dailies.where((d) => d.id == id).firstOrNull case final d?)
                        ActionChip(
                            avatar: Icon(d.icon, size: 18, color: fore(_violet)),
                            label: Text(tr(d.en, d.ta)),
                            onPressed: () => go(id == 'esevai' ? const ESevaiScreen() : EverydayScreen(query: tr(d.en, d.ta)))),
                  ]),
                  const SizedBox(height: 14),
                  FilledButton(
                      onPressed: () => go(const EverydayScreen()),
                      child: Text(tr('See all ${dailies.length} services', 'அனைத்து ${dailies.length} சேவைகளும்'))),
                ]),
              ),
            ),
          );
        },
      );
}
