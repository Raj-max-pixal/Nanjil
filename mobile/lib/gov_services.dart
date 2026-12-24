import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'city_prefs.dart';
import 'documents.dart';
import 'helplines_screen.dart';
import 'spot_detail_screen.dart' show openLink;
import 'ui/photo_ui.dart' show NightPanel, night, nightCard;
import 'theme.dart';

const _bg = Color(0xFFF6F4FA);
const _muted = Color(0xFF5B5468);
const _lime = Color(0xFFC8FF4D);
const _red = Color(0xFFDC2626);

void dial(String n) => launchUrl(Uri(scheme: 'tel', path: n));

class GovLink {
  final String en, ta, url;
  const GovLink(this.en, this.ta, this.url);
}

class GovService {
  final String group, title, titleTa, need, needTa, phone;
  final IconData icon;
  final List<GovLink> links;
  const GovService(this.group, this.icon, this.title, this.titleTa, this.need,
      this.needTa, this.links,
      {this.phone = ''});
}

const _groups = {
  'cert': ('Certificates', 'சான்றிதழ்கள்'),
  'tax': ('Property tax and utilities', 'சொத்து வரி மற்றும் கட்டணங்கள்'),
  'district': ('District and land records', 'மாவட்டம் மற்றும் நில ஆவணங்கள்'),
  'id': ('ID, vehicle and ration', 'அடையாள அட்டை, வாகனம், ரேஷன்'),
  'help': ('Grievance desk', 'குறைதீர்க்கும் மையம்'),
};

// Every address here was opened and checked on 22 Dec 2026.
const govServices = [
  GovService(
      'cert', Icons.child_friendly_rounded,
      'Birth certificate', 'பிறப்புச் சான்றிதழ்',
      'Choose Certificate Download, then Birth. Keep the RCH ID ready, or the child\'s date of birth and place. You need a mobile number for the OTP. Online copies cover births registered from 2018; for older ones, ask the local body where the birth was registered. Register a birth within 21 days.',
      'Certificate Download, பிறகு Birth என்பதைத் தேர்ந்தெடுக்கவும். RCH எண் அல்லது குழந்தையின் பிறந்த தேதி, இடம் தேவை. OTP-க்கு கைப்பேசி எண் தேவை. 2018 முதல் பதிவானவை ஆன்லைனில் கிடைக்கும்; பழையவற்றுக்குப் பதிவு செய்த உள்ளாட்சி அலுவலகத்தை அணுகவும். பிறப்பை 21 நாட்களுக்குள் பதிவு செய்யவும்.',
      [GovLink('Get birth certificate', 'சான்றிதழ் பெற', 'https://www.crstn.org/birth_death_tn/')]),
  GovService(
      'cert', Icons.description_rounded,
      'Death certificate', 'இறப்புச் சான்றிதழ்',
      'Same official site. Choose Certificate Download, then Death.',
      'அதே அதிகாரப்பூர்வ தளம். Certificate Download, பிறகு Death என்பதைத் தேர்ந்தெடுக்கவும்.',
      [GovLink('Get death certificate', 'சான்றிதழ் பெற', 'https://www.crstn.org/birth_death_tn/')]),
  GovService(
      'cert', Icons.workspace_premium_rounded,
      'Income, community and nativity', 'வருமானம், சாதி, இருப்பிடச் சான்றிதழ்',
      'Apply on Tamil Nadu e-Sevai, or visit a nearby e-Sevai centre with your ID and documents.',
      'தமிழ்நாடு இ-சேவை தளத்தில் விண்ணப்பிக்கவும், அல்லது ஆவணங்களுடன் அருகிலுள்ள இ-சேவை மையத்திற்குச் செல்லவும்.',
      [
        GovLink('Apply on e-Sevai', 'இ-சேவையில் விண்ணப்பிக்க', 'https://www.tnesevai.tn.gov.in/'),
      ],
      phone: '18004256000'),
  GovService(
      'tax', Icons.home_work_rounded,
      'Property tax: town or city', 'சொத்து வரி: நகரம்',
      'For Nagercoil Corporation, municipalities and town panchayats. Use Quick Payment and keep the assessment number from your last receipt.',
      'நாகர்கோவில் மாநகராட்சி, நகராட்சிகள், பேரூராட்சிகளுக்கு. Quick Payment பயன்படுத்தவும்; பழைய ரசீதில் உள்ள வரிவிதிப்பு எண் தேவை.',
      [GovLink('Pay town property tax', 'வரி செலுத்த', 'https://tnurbanepay.tn.gov.in/')]),
  GovService(
      'tax', Icons.cottage_rounded,
      'House tax: village panchayat', 'வீட்டு வரி: கிராம ஊராட்சி',
      'For homes under a village panchayat. Register with your mobile number, then find your house by assessment number.',
      'கிராம ஊராட்சி வீடுகளுக்கு. கைப்பேசி எண்ணால் பதிவு செய்து, வரிவிதிப்பு எண் மூலம் வீட்டைத் தேடவும்.',
      [GovLink('Pay village house tax', 'வரி செலுத்த', 'https://vptax.tnrd.tn.gov.in/')]),
  GovService(
      'tax', Icons.water_drop_rounded,
      'Water charges', 'குடிநீர்க் கட்டணம்',
      'Town water charges are paid on the same TN Urban site as property tax. For village water charges, ask your panchayat.',
      'நகரக் குடிநீர்க் கட்டணத்தைச் சொத்து வரித் தளத்திலேயே செலுத்தலாம். கிராமங்களுக்கு ஊராட்சி அலுவலகத்தைக் கேட்கவும்.',
      [GovLink('Pay water charges', 'கட்டணம் செலுத்த', 'https://tnurbanepay.tn.gov.in/')]),
  GovService(
      'tax', Icons.bolt_rounded,
      'Electricity bill and power cut', 'மின் கட்டணம் மற்றும் மின்தடை',
      'Quick Pay needs only your consumer number. For a power cut, call or WhatsApp Minnagam on 94987 94987, any time.',
      'Quick Pay-க்கு மின் இணைப்பு எண் மட்டும் போதும். மின்தடைக்கு மின்னகம் 94987 94987 எண்ணில் எப்போதும் அழைக்கலாம் அல்லது வாட்ஸ்அப் செய்யலாம்.',
      [
        GovLink('Pay electricity bill', 'மின் கட்டணம் செலுத்த', 'https://www.tnebnet.org/qwp/qpay'),
        GovLink('Report a problem', 'புகார் செய்ய', 'https://ccms.tangedco.org/tangedco-public/'),
      ],
      phone: '9498794987'),
  GovService(
      'district', Icons.account_balance_rounded,
      'District administration', 'மாவட்ட நிர்வாகம்',
      'Collectorate, Nagercoil 629001. The official site has departments, notices and officer contacts.',
      'மாவட்ட ஆட்சியர் அலுவலகம், நாகர்கோவில் 629001. துறைகள், அறிவிப்புகள், அலுவலர் தொடர்புகள் தளத்தில் உள்ளன.',
      [
        GovLink('Open district website', 'மாவட்ட இணையதளம்', 'https://kanniyakumari.nic.in/'),
        GovLink('Departments', 'துறைகள்', 'https://kanniyakumari.nic.in/departments/'),
      ],
      phone: '04652279090'),
  GovService(
      'district', Icons.map_rounded,
      'Patta, chitta and land records', 'பட்டா, சிட்டா, நில ஆவணங்கள்',
      'View or verify patta, chitta and A-register details. You need the taluk, village and survey or patta number.',
      'பட்டா, சிட்டா, அ-பதிவேடு விவரங்களைப் பார்க்க. வட்டம், கிராமம், புல எண் அல்லது பட்டா எண் தேவை.',
      [GovLink('Open land records', 'நில ஆவணங்கள்', 'https://eservices.tn.gov.in/')]),
  GovService(
      'id', Icons.fingerprint_rounded,
      'Aadhaar', 'ஆதார்',
      'Download Aadhaar, check an update or change your address on the UIDAI site. Never share your OTP with anyone.',
      'ஆதார் பதிவிறக்கம், முகவரி மாற்றம் UIDAI தளத்தில். OTP-ஐ யாரிடமும் பகிர வேண்டாம்.',
      [GovLink('Open myAadhaar', 'myAadhaar திறக்க', 'https://myaadhaar.uidai.gov.in/')],
      phone: '1947'),
  GovService(
      'id', Icons.shopping_basket_rounded,
      'Ration card', 'ரேஷன் அட்டை',
      'Apply for a smart ration card, change members or check your shop\'s status.',
      'புதிய மின்னணு அட்டை, உறுப்பினர் மாற்றம், கடை விவரம் அறிய.',
      [GovLink('Open TNPDS', 'TNPDS திறக்க', 'https://www.tnpds.gov.in/')],
      phone: '1967'),
  GovService(
      'id', Icons.how_to_vote_rounded,
      'Voter ID', 'வாக்காளர் அட்டை',
      'Register as a voter, correct details or download your e-EPIC.',
      'வாக்காளராகப் பதிவு, திருத்தம், e-EPIC பதிவிறக்கம்.',
      [GovLink('Open voter services', 'வாக்காளர் சேவை', 'https://voters.eci.gov.in/')],
      phone: '1950'),
  GovService(
      'id', Icons.directions_car_rounded,
      'Driving licence and vehicle', 'ஓட்டுநர் உரிமம் மற்றும் வாகனம்',
      'Licence, registration and e-challan services from the transport ministry.',
      'ஓட்டுநர் உரிமம், வாகனப் பதிவு, இ-சலான் சேவைகள்.',
      [GovLink('Open Parivahan', 'பரிவாஹன் திறக்க', 'https://parivahan.gov.in/')]),
  GovService(
      'help', Icons.campaign_rounded,
      'CM Helpline: any Tamil Nadu office', 'முதல்வரின் முகவரி: அனைத்து துறைகள்',
      'File a complaint about roads, water, street lights, pensions or any state service. Sign in with your mobile number, then save the grievance ID to track it. Or call 1100.',
      'சாலை, குடிநீர், தெருவிளக்கு, ஓய்வூதியம் உள்ளிட்ட அனைத்துப் புகார்களுக்கும். கைப்பேசி எண்ணால் உள்நுழைந்து புகார் எண்ணைச் சேமிக்கவும். அல்லது 1100 அழைக்கவும்.',
      [GovLink('File or track a complaint', 'புகார் அளிக்க / நிலை அறிய', 'https://cmhelpline.tnega.org/portal/en/home')],
      phone: '1100'),
  GovService(
      'help', Icons.gavel_rounded,
      'Central government offices', 'மத்திய அரசு அலுவலகங்கள்',
      'For railways, banks, post, passport and other central departments, use CPGRAMS.',
      'ரயில்வே, வங்கி, அஞ்சல், பாஸ்போர்ட் போன்ற மத்திய துறைகளுக்கு CPGRAMS.',
      [GovLink('Open CPGRAMS', 'CPGRAMS திறக்க', 'https://pgportal.gov.in/')]),
  GovService(
      'help', Icons.security_rounded,
      'Cyber fraud', 'இணைய மோசடி',
      'Lost money online? Call 1930 at once, then file the report on the national portal.',
      'ஆன்லைனில் பணம் இழந்தீர்களா? உடனே 1930 அழைத்து, பிறகு தளத்தில் புகார் அளிக்கவும்.',
      [GovLink('Report cyber crime', 'புகார் அளிக்க', 'https://cybercrime.gov.in/')],
      phone: '1930'),
];

class GovServicesScreen extends StatefulWidget {
  final String group;
  const GovServicesScreen({super.key, this.group = ''});
  @override
  State<GovServicesScreen> createState() => _GovServicesScreenState();
}

class _GovServicesScreenState extends State<GovServicesScreen> {
  late String _g = widget.group;
  String _q = '';

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final q = _q.toLowerCase();
          final hits = [
            for (final s in govServices)
              if ((_g.isEmpty || s.group == _g || q.isNotEmpty) &&
                  '${s.title} ${s.titleTa} ${s.need}'.toLowerCase().contains(q))
                s
          ];
          return Scaffold(
            backgroundColor: paint(_bg),
            appBar: AppBar(
                title: Text(tr('Government services', 'அரசு சேவைகள்')),
                actions: const [
                  Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: Center(child: LangToggle()))
                ]),
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
                  children: [
                    const SosBar(),
                    const SizedBox(height: 12),
                    TextField(
                      onChanged: (v) => setState(() => _q = v.trim()),
                      decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search_rounded),
                          hintText: tr('Search: birth, tax, patta, ration…',
                              'தேடுக: பிறப்பு, வரி, பட்டா, ரேஷன்…')),
                    ),
                    const SizedBox(height: 10),
                    Wrap(spacing: 7, runSpacing: 7, children: [
                      _chip('', tr('All', 'அனைத்தும்')),
                      for (final g in _groups.entries)
                        _chip(g.key, tr(g.value.$1, g.value.$2)),
                    ]),
                    if (hits.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Text(tr('No service matches that. Try another word.',
                            'பொருந்தும் சேவை இல்லை. வேறு சொல்லை முயலவும்.')),
                      ),
                    for (final g in _groups.entries)
                      if (hits.any((s) => s.group == g.key)) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(2, 20, 2, 9),
                          child: Text(tr(g.value.$1, g.value.$2),
                              style: const TextStyle(
                                  fontSize: 19, fontWeight: FontWeight.w800)),
                        ),
                        for (final s in hits)
                          if (s.group == g.key) _ServiceCard(s),
                        if (g.key == 'help') const _ComplaintWriter(),
                      ],
                    const SizedBox(height: 12),
                    const DigiLockerCard(),
                    const SizedBox(height: 14),
                    Text(
                        tr('These buttons open official government sites. This app is not a government app, never asks for your OTP or Aadhaar number, and takes no payment. Links checked on 22 Dec 2026.',
                            'இவை அரசின் அதிகாரப்பூர்வ தளங்களைத் திறக்கும். இது அரசு செயலி அல்ல; OTP அல்லது ஆதார் எண்ணைக் கேட்காது; பணம் பெறாது. சரிபார்த்த நாள்: 22 டிச 2026.'),
                        style: TextStyle(
                            fontSize: 12.5, height: 1.5, color: fore(_muted))),
                  ],
                ),
              ),
            ),
          );
        },
      );

  Widget _chip(String id, String label) => ChoiceChip(
        label: Text(label),
        selected: _g == id,
        labelStyle: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 12.5,
            color: _g == id ? _lime : fore(Color(0xFF4B4458))),
        onSelected: (_) => setState(() => _g = id),
      );
}

class _ServiceCard extends StatelessWidget {
  final GovService s;
  const _ServiceCard(this.s);

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: paint(Colors.white), borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(s.icon, color: fore(Color(0xFF7C3AED)), size: 26),
            const SizedBox(width: 12),
            Expanded(
                child: Text(tr(s.title, s.titleTa),
                    style: const TextStyle(
                        fontSize: 16, height: 1.25, fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 8),
          Text(tr(s.need, s.needTa),
              style: const TextStyle(fontSize: 13.5, height: 1.5)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < s.links.length; i++)
              i == 0
                  ? FilledButton.icon(
                      onPressed: () => openLink(s.links[i].url),
                      icon: const Icon(Icons.open_in_new_rounded, size: 17),
                      label: Text(tr(s.links[i].en, s.links[i].ta)))
                  : OutlinedButton(
                      onPressed: () => openLink(s.links[i].url),
                      child: Text(tr(s.links[i].en, s.links[i].ta))),
            if (s.phone.isNotEmpty)
              OutlinedButton.icon(
                  onPressed: () => dial(s.phone),
                  icon: const Icon(Icons.call_rounded, size: 17),
                  label: Text('${tr('Call', 'அழை')} ${s.phone}')),
          ]),
          const SizedBox(height: 8),
          Text(Uri.parse(s.links.first.url).host,
              style: TextStyle(fontSize: 12, color: fore(_muted))),
        ]),
      );
}

/// Builds a clear complaint the person can paste into the CM Helpline.
class _ComplaintWriter extends StatefulWidget {
  const _ComplaintWriter();
  @override
  State<_ComplaintWriter> createState() => _ComplaintWriterState();
}

class _ComplaintWriterState extends State<_ComplaintWriter> {
  final _what = TextEditingController();
  final _where = TextEditingController();
  final _since = TextEditingController();

  @override
  void dispose() {
    _what.dispose();
    _where.dispose();
    _since.dispose();
    super.dispose();
  }

  Future<void> _copy() async {
    final what = _what.text.trim(), where = _where.text.trim();
    final m = ScaffoldMessenger.of(context);
    if (what.isEmpty || where.isEmpty) {
      m.showSnackBar(SnackBar(
          content: Text(tr('Add the problem and the place first.',
              'பிரச்சனையையும் இடத்தையும் முதலில் எழுதவும்.'))));
      return;
    }
    final since = _since.text.trim();
    final text = tamilOn.value
        ? 'மாவட்டம்: கன்னியாகுமரி\nஇடம்: $where\nபிரச்சனை: $what\n${since.isEmpty ? '' : 'எப்போது முதல்: $since\n'}\nஇதை ஆய்வு செய்து விரைவில் நடவடிக்கை எடுக்குமாறு கேட்டுக்கொள்கிறேன்.'
        : 'District: Kanniyakumari\nPlace: $where\nProblem: $what\n${since.isEmpty ? '' : 'Since: $since\n'}\nPlease inspect this and take action soon.';
    await Clipboard.setData(ClipboardData(text: text));
    m.showSnackBar(SnackBar(
        content: Text(tr('Complaint copied. Paste it in the CM Helpline.',
            'புகார் நகலெடுக்கப்பட்டது. முதல்வர் உதவி தளத்தில் ஒட்டவும்.')),
        action: SnackBarAction(
            label: tr('Open', 'திற'),
            onPressed: () =>
                openLink('https://cmhelpline.tnega.org/portal/en/home'))));
  }

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: paint(Color(0xFFEDE7FB)),
            borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Write my complaint', 'என் புகாரை எழுத உதவி'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          TextField(
              controller: _what,
              maxLines: 2,
              decoration: InputDecoration(
                  labelText: tr('What is wrong?', 'என்ன பிரச்சனை?'))),
          const SizedBox(height: 8),
          TextField(
              controller: _where,
              decoration: InputDecoration(
                  labelText: tr('Street, ward and town', 'தெரு, வார்டு, ஊர்'))),
          const SizedBox(height: 8),
          TextField(
              controller: _since,
              decoration: InputDecoration(
                  labelText: tr('Since when? (optional)',
                      'எப்போது முதல்? (விருப்பம்)'))),
          const SizedBox(height: 12),
          FilledButton.icon(
              onPressed: _copy,
              icon: const Icon(Icons.copy_rounded, size: 17),
              label: Text(tr('Copy my complaint', 'புகாரை நகலெடு'))),
          const SizedBox(height: 6),
          Text(
              tr('This only prepares the text. You file it yourself on the official site.',
                  'இது உரையை மட்டும் தயாரிக்கும். அதிகாரப்பூர்வ தளத்தில் நீங்களே பதிவு செய்ய வேண்டும்.'),
              style: TextStyle(fontSize: 12, color: fore(_muted))),
        ]),
      );
}

class DigiLockerCard extends StatelessWidget {
  const DigiLockerCard({super.key});

  @override
  Widget build(BuildContext context) {
    final docs = [
      tr('Aadhaar', 'ஆதார்'),
      'PAN',
      tr('Driving licence', 'ஓட்டுநர் உரிமம்'),
      tr('Vehicle RC', 'வாகன RC'),
      tr('Class X and XII marksheets', '10, 12-ம் வகுப்பு மதிப்பெண் பட்டியல்'),
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: const Color(0xFF14235E),
          borderRadius: BorderRadius.circular(26)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.folder_shared_rounded, color: Colors.white, size: 30),
          const SizedBox(width: 12),
          Expanded(
              child: Text(tr('Your documents in DigiLocker',
                      'டிஜிலாக்கரில் உங்கள் ஆவணங்கள்'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      height: 1.2,
                      fontWeight: FontWeight.w800))),
        ]),
        const SizedBox(height: 10),
        Text(
            tr('Get your official documents on your phone from the Government of India\'s own locker. Sign in there with your mobile number and OTP.',
                'இந்திய அரசின் டிஜிட்டல் பெட்டகத்தில் உங்கள் அதிகாரப்பூர்வ ஆவணங்களைப் பெறலாம். கைப்பேசி எண் மற்றும் OTP மூலம் அங்கு உள்நுழையவும்.'),
            style: const TextStyle(
                color: Color(0xFFD5DBF5), fontSize: 13.5, height: 1.5)),
        const SizedBox(height: 12),
        Wrap(spacing: 7, runSpacing: 7, children: [
          for (final d in docs)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                  color: const Color(0xFF24367F),
                  borderRadius: BorderRadius.circular(99)),
              child: Text(d,
                  style: const TextStyle(color: Colors.white, fontSize: 12.5)),
            ),
        ]),
        const SizedBox(height: 14),
        FilledButton.icon(
            onPressed: () => openLink('https://www.digilocker.gov.in/'),
            style: FilledButton.styleFrom(
                backgroundColor: brand(_lime), foregroundColor: night),
            icon: const Icon(Icons.lock_open_rounded, size: 18),
            label: Text(tr('Open DigiLocker', 'டிஜிலாக்கர் திறக்க'))),
        const SizedBox(height: 8),
        TextButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const DocumentsScreen())),
            style: TextButton.styleFrom(
                foregroundColor: Colors.white, padding: EdgeInsets.zero),
            icon: const Icon(Icons.lock_person_rounded, size: 18),
            label: Text(tr('Keep your own copy in My documents',
                'என் ஆவணங்களில் நகலை வைத்திருக்க'))),
      ]),
    );
  }
}

/// Always-visible emergency strip.
class SosBar extends StatelessWidget {
  const SosBar({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: _red, borderRadius: BorderRadius.circular(24)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.sos_rounded, color: Colors.white, size: 30),
            const SizedBox(width: 10),
            Expanded(
                child: Text(tr('Emergency help, 24/7', 'அவசர உதவி, 24 மணி நேரமும்'),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 11),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _num(tr('Any emergency', 'அவசரம்'), '112', true),
            _num(tr('Ambulance', 'ஆம்புலன்ஸ்'), '108'),
            _num(tr('Police', 'காவல்'), '100'),
            _num(tr('Fire', 'தீயணைப்பு'), '101'),
            _num(tr('District control room', 'மாவட்டக் கட்டுப்பாட்டு அறை'), '1077'),
          ]),
          TextButton(
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HelplinesScreen())),
              style: TextButton.styleFrom(
                  foregroundColor: Colors.white, padding: EdgeInsets.zero),
              child: Text(tr('All helplines →', 'அனைத்து உதவி எண்கள் →'))),
        ]),
      );

  Widget _num(String label, String n, [bool main = false]) => Material(
        color: main ? paint(Colors.white) : const Color(0xFFB01919),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => dial(n),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(n,
                  style: TextStyle(
                      color: main ? _red : Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800)),
              Text(label,
                  style: TextStyle(
                      color: main ? _red : Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      );
}

class GovSection extends StatelessWidget {
  const GovSection({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          void go(String g) => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => GovServicesScreen(group: g)));
          final tiles = <(String, String, IconData, VoidCallback)>[
            (tr('Birth certificate', 'பிறப்புச் சான்றிதழ்'),
              tr('Download your copy', 'நகலைப் பதிவிறக்க'),
              Icons.child_friendly_rounded, () => go('cert')),
            (tr('Property tax and bills', 'சொத்து வரி, கட்டணங்கள்'),
              tr('House, water, electricity', 'வீடு, குடிநீர், மின்சாரம்'),
              Icons.home_work_rounded, () => go('tax')),
            (tr('District and land', 'மாவட்டம், நிலம்'),
              tr('Collectorate, patta', 'ஆட்சியர் அலுவலகம், பட்டா'),
              Icons.account_balance_rounded, () => go('district')),
            (tr('Grievance desk', 'குறைதீர்க்கும் மையம்'),
              tr('File and track complaints', 'புகார் அளிக்க, நிலை அறிய'),
              Icons.campaign_rounded, () => go('help')),
            (tr('ID, ration, vehicle', 'அடையாளம், ரேஷன், வாகனம்'),
              tr('Aadhaar, voter ID, licence', 'ஆதார், வாக்காளர், உரிமம்'),
              Icons.badge_rounded, () => go('id')),
            (tr('My documents', 'என் ஆவணங்கள்'),
              tr('Keep your papers here, locked', 'ஆவணங்களைப் பூட்டி வைக்க'),
              Icons.lock_person_rounded,
              () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const DocumentsScreen()))),
            ('DigiLocker', tr('Your official documents', 'உங்கள் ஆவணங்கள்'),
              Icons.folder_shared_rounded,
              () => openLink('https://www.digilocker.gov.in/')),
          ];
          return Column(children: [
            const SosBar(),
            const SizedBox(height: 12),
            NightPanel(
              title: tr('Government services', 'அரசு சேவைகள்'),
              sub: tr('Official links, with what you need to keep ready.',
                  'அதிகாரப்பூர்வ இணைப்புகள், தேவையான விவரங்களுடன்.'),
              trailing: TextButton(
                  onPressed: () => go(''),
                  style: TextButton.styleFrom(foregroundColor: _lime),
                  child: Text(tr('See all →', 'அனைத்தும் →'))),
              child: GridView(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 260,
                    mainAxisExtent:
                        44 + 88 * MediaQuery.textScalerOf(context).scale(1),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10),
                children: [
                  for (final t in tiles)
                    Material(
                      color: nightCard,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: t.$4,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(t.$3, color: _lime, size: 26),
                                const Spacer(),
                                Text(t.$1,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14.5,
                                        height: 1.2,
                                        fontWeight: FontWeight.w800)),
                                const SizedBox(height: 3),
                                Text(t.$2,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: Color(0xFFC9C4DA),
                                        fontSize: 12)),
                              ]),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ]);
        },
      );
}
