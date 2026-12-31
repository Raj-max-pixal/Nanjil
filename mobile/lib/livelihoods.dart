// Farmers, fishermen and volunteers: official numbers and sites, and the pages
// in this app that help them.
import 'package:flutter/material.dart';

import 'board.dart';
import 'charity.dart';
import 'city_prefs.dart';
import 'dams.dart';
import 'green.dart';
import 'salons.dart' show SalonBox, SalonPage;
import 'sea.dart';
import 'spot_detail_screen.dart' show openLink;

class LivelihoodsScreen extends StatelessWidget {
  const LivelihoodsScreen({super.key});

  Widget _link(IconData icon, String title, String detail, String url) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(detail),
      trailing: Icon(url.startsWith('tel:') ? Icons.call_rounded : Icons.open_in_new_rounded, size: 18),
      onTap: () => openLink(url));

  Widget _page(BuildContext context, IconData icon, String title, Widget Function() page) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page())));

  Widget _group(String title, List<Widget> rows) => SalonBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
        ...rows,
      ]));

  @override
  Widget build(BuildContext context) => SalonPage(title: tr('Farm, sea and volunteering', 'உழவு, கடல், தன்னார்வம்'), children: [
        _group(tr('Farmers', 'விவசாயிகள்'), [
          _link(Icons.support_agent_rounded, 'Kisan Call Centre', tr('Free farming advice: 1800-180-1551', 'இலவச வேளாண் ஆலோசனை: 1800-180-1551'), 'tel:18001801551'),
          _link(Icons.agriculture_rounded, tr('Uzhavan app', 'உழவன் செயலி'), tr('Tamil Nadu schemes, market prices and farm machines on hire', 'அரசுத் திட்டங்கள், சந்தை விலை, வாடகை இயந்திரங்கள்'), 'https://play.google.com/store/search?q=uzhavan&c=apps'),
          _link(Icons.currency_rupee_rounded, tr('Market prices', 'சந்தை விலை'), 'Agmarknet', 'https://agmarknet.gov.in/'),
          _link(Icons.savings_rounded, 'PM-Kisan', tr('Income support for farmers', 'விவசாயிகளுக்கான நிதி உதவி'), 'https://pmkisan.gov.in/'),
          _page(context, Icons.water_rounded, tr('Dam water levels', 'அணை நீர்மட்டம்'), () => const DamsScreen()),
        ]),
        _group(tr('Fishermen', 'மீனவர்கள்'), [
          _link(Icons.sos_rounded, tr('Coast Guard rescue at sea', 'கடலோரக் காவல் மீட்பு'), '1554', 'tel:1554'),
          _link(Icons.local_police_rounded, tr('Coastal police', 'கடலோரக் காவல்துறை'), '1093', 'tel:1093'),
          _link(Icons.tsunami_rounded, 'INCOIS', tr('Official ocean and fishing advisories', 'அதிகாரப்பூர்வ கடல் அறிவிப்புகள்'), 'https://incois.gov.in/'),
          _link(Icons.account_balance_rounded, tr('Fisheries department', 'மீன்வளத் துறை'), tr('Schemes and welfare', 'நலத் திட்டங்கள்'), 'https://fisheries.tn.gov.in/'),
          _page(context, Icons.waves_rounded, tr('Sea and rain today', 'இன்றைய கடல், மழை'), () => const SeaScreen()),
        ]),
        _group(tr('Volunteer', 'தன்னார்வம்'), [
          _link(Icons.how_to_reg_rounded, 'MY Bharat', tr('Government volunteering for young people', 'இளைஞர்களுக்கான அரசு தன்னார்வத் தளம்'), 'https://mybharat.gov.in/'),
          _page(context, Icons.volunteer_activism_rounded, tr('Charities and food giving', 'தொண்டு, உணவு வழங்கல்'), () => const CharityScreen()),
          _page(context, Icons.park_rounded, tr('Plant trees', 'மரம் நடுதல்'), () => const GreenScreen()),
          _page(context, Icons.bloodtype_rounded, tr('Give blood', 'இரத்த தானம்'), () => const BoardScreen(blood: true)),
        ]),
      ]);
}
