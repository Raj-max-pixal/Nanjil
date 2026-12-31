import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ui/gen_z.dart';
import 'share_location.dart';
import 'theme.dart';
import 'city_prefs.dart';

class _Helpline {
  final String number;
  final String name;
  final String detail;
  final IconData icon;
  final Color color;
  const _Helpline(this.number, this.name, this.detail, this.icon, this.color);
}

// National Indian helpline numbers. They work from any phone in the district.
const _helplines = [
  _Helpline('112', 'Emergency (all services)',
      'Single national emergency number', Icons.sos_rounded, Color(0xFFDC2626)),
  _Helpline('100', 'Police', 'Crime, safety and threats',
      Icons.local_police_outlined, Color(0xFF2563EB)),
  _Helpline('101', 'Fire', 'Fires and rescue',
      Icons.local_fire_department_outlined, Color(0xFFEA580C)),
  _Helpline('108', 'Ambulance', 'Medical emergencies and accidents',
      Icons.medical_services_outlined, Color(0xFFE11D48)),
  _Helpline('181', 'Women helpline', 'Support for women in distress',
      Icons.volunteer_activism_outlined, Color(0xFF9333EA)),
  _Helpline('1098', 'Childline', 'Help for children in need',
      Icons.child_care_outlined, Color(0xFF0891B2)),
  _Helpline('1930', 'Cyber crime', 'Online fraud and scams',
      Icons.shield_outlined, Color(0xFF475569)),
  _Helpline('1363', 'Tourist helpline', 'Help for visitors in India',
      Icons.luggage_outlined, Color(0xFF059669)),
  _Helpline('1077', 'District control room', 'Flood, rain and disaster help in Kanniyakumari',
      Icons.account_balance_outlined, Color(0xFF7C2D12)),
  _Helpline('1093', 'Coastal helpline', 'Trouble at sea or on the beach',
      Icons.sailing_outlined, Color(0xFF0369A1)),
  _Helpline('104', 'Medical advice', 'Health information helpline',
      Icons.health_and_safety_outlined, Color(0xFF0D9488)),
  _Helpline('1512', 'Railway helpline', 'Safety on trains and at stations',
      Icons.train_outlined, Color(0xFF4338CA)),
  _Helpline('1906', 'Gas leak', 'LPG leak complaints',
      Icons.gas_meter_outlined, Color(0xFFB45309)),
  _Helpline('9498794987', 'Power cut', 'Minnagam electricity helpline, call or WhatsApp',
      Icons.bolt_outlined, Color(0xFFCA8A04)),
  _Helpline('1100', 'CM Helpline', 'Complaints about any state service',
      Icons.campaign_outlined, Color(0xFF7C3AED)),
];

/// One-tap emergency numbers. Calls open the phone's dialler.
class HelplinesScreen extends StatelessWidget {
  const HelplinesScreen({super.key});

  Future<void> _call(BuildContext context, String number) async {
    final ok = await launchUrl(Uri(scheme: 'tel', path: number));
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr('Could not open the dialler. Call $number manually.', 'அழைப்புத் திரையைத் திறக்க முடியவில்லை. $number எண்ணை நீங்களே அழையுங்கள்.'))));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(tr('Emergency helplines', 'அவசர உதவி எண்கள்'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 30),
          children: [
            Reveal(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                      colors: [Color(0xFFDC2626), genZPink, genZOrange]),
                  boxShadow: [
                    BoxShadow(
                        color: const Color(0xFFDC2626).withValues(alpha: .3),
                        blurRadius: 24,
                        offset: const Offset(0, 10)),
                  ],
                ),
                child: Row(children: [
                  const Icon(Icons.sos_rounded, color: Colors.white, size: 38),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                        tr('In danger? Call 112 first. It reaches police, fire and ambulance.', 'ஆபத்தில் உள்ளீர்களா? முதலில் 112 அழைக்கவும். காவல், தீயணைப்பு, ஆம்புலன்ஸ் அனைத்தையும் அடையும்.'),
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            height: 1.3)),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: paint(Colors.white),
                        foregroundColor: fore(Color(0xFFDC2626))),
                    onPressed: () => _call(context, '112'),
                    child: Text(tr('Call 112', '112 அழை')),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 14),
            const ShareMyLocation(),
            for (var i = 0; i < _helplines.length; i++)
              Reveal(
                index: i + 1,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Tilt3D(
                    radius: 18,
                    maxTilt: .08,
                    child: Material(
                      color: paint(Colors.white.withValues(alpha: .86)),
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => _call(context, _helplines[i].number),
                        child: Padding(
                          padding: const EdgeInsets.all(13),
                          child: Row(children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                  color: _helplines[i]
                                      .color
                                      .withValues(alpha: .12),
                                  borderRadius: BorderRadius.circular(14)),
                              child: Icon(_helplines[i].icon,
                                  color: fore(_helplines[i].color)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(_helplines[i].name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800)),
                                    Text(_helplines[i].detail,
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: fore(Colors.black54))),
                                  ]),
                            ),
                            Text(_helplines[i].number,
                                style: TextStyle(
                                    fontSize:
                                        _helplines[i].number.length > 5 ? 14 : 20,
                                    fontWeight: FontWeight.w900,
                                    color: fore(_helplines[i].color))),
                            const SizedBox(width: 6),
                            Icon(Icons.call_rounded,
                                color: fore(_helplines[i].color), size: 20),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                  tr('National, state and Kanniyakumari district numbers. Calls are placed by your phone, not by this app.', 'தேசிய, மாநில, கன்னியாகுமரி மாவட்ட எண்கள். அழைப்பு உங்கள் தொலைபேசி மூலமே செல்கிறது, செயலி மூலம் அல்ல.'),
                  style: TextStyle(fontSize: 12, color: fore(Colors.black54))),
            ),
          ],
        ),
      );
}
