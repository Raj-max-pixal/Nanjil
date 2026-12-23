import 'package:flutter/material.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'events.dart';
import 'problems.dart';
import 'salons.dart' show SalonBox, SalonHead, SalonPage, salonChip, salonError, salonInk, salonLime, salonMuted, saySalon;
import 'spot_detail_screen.dart' show openLink;
import 'transit_data.dart';
import 'ui/auth_prompt.dart';
import 'theme.dart';

const _leaf = Color(0xFF166534);
TextStyle get _small => TextStyle(fontSize: 13.5, height: 1.45, color: fore(salonMuted));
const _manjappai = 'https://tnpcb.gov.in/meendummanjappai/';

/// The key is what the server keeps: English name, Tamil name, a planting tip in both.
const treeKinds = <String, (String, String, String, String)>{
  'neem': ('Neem', 'வேம்பு', 'Hardy shade tree for roadsides and school grounds.', 'சாலையோரம், பள்ளி வளாகத்திற்கு ஏற்ற நிழல் மரம்.'),
  'pungai': ('Pungai', 'புங்கை', 'Dense shade, good beside roads and ponds.', 'அடர்ந்த நிழல்; சாலை, குளக்கரைக்கு ஏற்றது.'),
  'naval': ('Jamun', 'நாவல்', 'Fruit for people and birds. Likes moist soil.', 'மக்களுக்கும் பறவைகளுக்கும் பழம். ஈர மண் ஏற்றது.'),
  'tamarind': ('Tamarind', 'புளி', 'Long living. Needs plenty of room.', 'நீண்ட ஆயுள். நிறைய இடம் தேவை.'),
  'jackfruit': ('Jackfruit', 'பலா', 'Good for home gardens with drained soil.', 'நீர் தேங்காத வீட்டுத் தோட்டத்திற்கு ஏற்றது.'),
  'palmyra': ('Palmyra', 'பனை', 'The state tree. Holds soil on pond and canal banks.', 'மாநில மரம். குளம், கால்வாய்க் கரைக்கு ஏற்றது.'),
  'banyan': ('Banyan', 'ஆல்', 'Very large. Only in open land, far from walls.', 'மிகப் பெரியது. சுவர்களிலிருந்து தள்ளி, திறந்த நிலத்தில் மட்டும்.'),
  'peepal': ('Peepal', 'அரசு', 'Very large. Only in open land, far from walls.', 'மிகப் பெரியது. சுவர்களிலிருந்து தள்ளி, திறந்த நிலத்தில் மட்டும்.'),
  'moringa': ('Drumstick', 'முருங்கை', 'Fast, small, and useful at home.', 'விரைவாக வளரும்; வீட்டிற்குப் பயன்.'),
  'mango': ('Mango', 'மா', 'For gardens with space and sun.', 'இடமும் வெயிலும் உள்ள தோட்டத்திற்கு.'),
  'other': ('Other', 'மற்றவை', 'Choose a native tree that suits the spot.', 'இடத்திற்கு ஏற்ற நாட்டு மரத்தைத் தேர்ந்தெடுக்கவும்.'),
};

const _swaps = <(String, String)>[
  ('Carry a cloth bag (manjappai)', 'துணிப்பை (மஞ்சப்பை) எடுத்துச் செல்லுங்கள்'),
  ('Take your own vessel for parcel food', 'பார்சல் உணவுக்குப் பாத்திரம் எடுத்துச் செல்லுங்கள்'),
  ('Serve on banana leaves or steel plates', 'வாழை இலை அல்லது எவர்சில்வர் தட்டில் பரிமாறுங்கள்'),
  ('Keep steel or clay cups for functions', 'விழாக்களில் எவர்சில்வர் அல்லது மண் குவளை'),
  ('Fill your own water bottle', 'சொந்தத் தண்ணீர் பாட்டிலை நிரப்புங்கள்'),
  ('Say no to straws and plastic flags', 'உறிஞ்சுகுழல், பிளாஸ்டிக் கொடி வேண்டாம்'),
];

String _tree(String k) => tr(treeKinds[k]?.$1 ?? k, treeKinds[k]?.$2 ?? k);

class GreenScreen extends StatefulWidget {
  final Map<String, dynamic>? loaded;
  const GreenScreen({super.key, this.loaded});
  @override
  State<GreenScreen> createState() => _GreenScreenState();
}

class _GreenScreenState extends State<GreenScreen> {
  late Map<String, dynamic>? _data = widget.loaded;
  final _place = TextEditingController();
  String _species = 'neem', _town = transitTowns.first.name;
  int _count = 1;
  bool _busy = false, _failed = false;

  @override
  void initState() {
    super.initState();
    if (_data == null) _run(ApiClient.instance.getGreen, signIn: false);
  }

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }

  Future<bool> _run(Future<Map<String, dynamic>> Function() work, {bool signIn = true}) async {
    if (signIn && (!await ensureSignedIn(context) || !mounted)) return false;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final data = await work();
      if (mounted) setState(() => _data = data);
      return true;
    } catch (e) {
      if (mounted) {
        if (signIn) saySalon(context, salonError(e));
        setState(() => _failed = _data == null);
      }
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _plant() async {
    final place = _place.text.trim();
    if (place.length < 3) return saySalon(context, tr('Write where you planted.', 'எங்கே நட்டீர்கள் என எழுதவும்.'));
    final done = await _run(() => ApiClient.instance.addTrees({'species': _species, 'count': _count, 'town': _town, 'place': place}));
    if (done && mounted) {
      _place.clear();
      saySalon(context, tr('Added. Water it until the rains take over.', 'சேர்க்கப்பட்டது. மழை வரும் வரை தண்ணீர் ஊற்றுங்கள்.'));
    }
  }

  void _go(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  Widget _total(String number, String label) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(number, style: const TextStyle(color: salonLime, fontSize: 34, fontWeight: FontWeight.w900)),
          Text(label, style: const TextStyle(color: Color(0xFFE7F5EC), fontSize: 13.5)),
        ]),
      );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final recent = [for (final x in (_data?['recent'] as List? ?? const [])) Map<String, dynamic>.from(x as Map)];
          final pledged = _data?['pledged'] == true;
          return SalonPage(
            title: tr('Green Kumari', 'பசுமைக் குமரி'),
            onRefresh: () async => _run(ApiClient.instance.getGreen, signIn: false),
            children: [
              SalonBox(
                color: _leaf,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('Plant a tree. Skip the plastic.', 'மரம் நடுங்கள். பிளாஸ்டிக் தவிருங்கள்.'),
                      style: const TextStyle(color: Colors.white, fontSize: 23, height: 1.2, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  Row(children: [
                    _total('${_data?['trees'] ?? '–'}', tr('trees planted', 'நட்ட மரங்கள்')),
                    _total('${_data?['pledges'] ?? '–'}', tr('plastic-free promises', 'பிளாஸ்டிக் தவிர்ப்பு உறுதி')),
                  ]),
                ]),
              ),
              if (_failed)
                SalonBox(
                    child: Text(tr('The numbers did not load. Pull down to try again.', 'ஏற்ற முடியவில்லை. கீழே இழுத்து மீண்டும் முயலவும்.'))),
              SalonHead(tr('I planted a tree', 'நான் மரம் நட்டேன்')),
              Wrap(spacing: 7, runSpacing: 7, children: [
                for (final k in treeKinds.keys) salonChip(_tree(k), _species == k, () => setState(() => _species = k)),
              ]),
              const SizedBox(height: 8),
              Text(tr(treeKinds[_species]!.$3, treeKinds[_species]!.$4), style: _small),
              Row(children: [
                Expanded(child: Text(tr('How many?', 'எத்தனை?'), style: const TextStyle(fontWeight: FontWeight.w800))),
                IconButton(
                    tooltip: tr('Fewer', 'குறை'),
                    onPressed: _count > 1 ? () => setState(() => _count--) : null,
                    icon: const Icon(Icons.remove_circle_outline_rounded)),
                Text('$_count', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                IconButton(
                    tooltip: tr('More', 'கூட்டு'),
                    onPressed: _count < 100 ? () => setState(() => _count++) : null,
                    icon: const Icon(Icons.add_circle_outline_rounded)),
              ]),
              TextField(
                  controller: _place,
                  maxLength: 120,
                  decoration: InputDecoration(
                      labelText: tr('Where? (school, road, pond, temple)', 'எங்கே? (பள்ளி, சாலை, குளம், கோவில்)'),
                      helperText: tr('Everyone can see this. Do not write a home address.', 'அனைவருக்கும் தெரியும். வீட்டு முகவரி வேண்டாம்.'))),
              DropdownButtonFormField<String>(
                value: _town,
                isExpanded: true,
                decoration: InputDecoration(labelText: tr('Town', 'ஊர்')),
                items: [for (final t in transitTowns) DropdownMenuItem(value: t.name, child: Text(townName(t.name)))],
                onChanged: (v) => setState(() => _town = v ?? _town),
              ),
              const SizedBox(height: 10),
              FilledButton(onPressed: _busy ? null : _plant, child: Text(tr('Add my trees', 'என் மரங்களைச் சேர்'))),
              const SizedBox(height: 18),
              SalonHead(tr('No plastic', 'பிளாஸ்டிக் வேண்டாம்')),
              SalonBox(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                      tr('Tamil Nadu has banned many use-and-throw plastics since January 2019. Some, such as milk and oil pouches, are exempt.',
                          'ஜனவரி 2019 முதல் தமிழ்நாட்டில் பல ஒருமுறை பயன்படுத்தும் பிளாஸ்டிக் பொருட்களுக்குத் தடை. பால், எண்ணெய்ப் பைகள் போன்ற சிலவற்றுக்கு விலக்கு.'),
                      style: _small),
                  const SizedBox(height: 8),
                  for (final (en, ta) in _swaps)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Icon(Icons.eco_rounded, size: 18, color: _leaf),
                        const SizedBox(width: 8),
                        Expanded(child: Text(tr(en, ta), style: const TextStyle(fontSize: 14.5, height: 1.35))),
                      ]),
                    ),
                  const SizedBox(height: 6),
                  FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: pledged ? salonLime : _leaf, foregroundColor: pledged ? salonInk : Colors.white),
                      onPressed: _busy ? null : () => _run(() => ApiClient.instance.setPledge(!pledged)),
                      child: Text(pledged
                          ? tr('You promised. Tap to take it back.', 'உறுதி அளித்தீர்கள். திரும்பப் பெற தட்டவும்.')
                          : tr('I promise to avoid throwaway plastic', 'ஒருமுறை பிளாஸ்டிக்கைத் தவிர்ப்பேன்'))),
                  TextButton(onPressed: () => openLink(_manjappai), child: const Text('Meendum Manjappai (tnpcb.gov.in)')),
                ]),
              ),
              Wrap(spacing: 8, runSpacing: 8, children: [
                OutlinedButton.icon(
                    onPressed: () => _go(const ProblemsScreen()),
                    icon: const Icon(Icons.campaign_rounded, size: 18),
                    label: Text(tr('Report plastic waste or tree cutting', 'குப்பை, மரம் வெட்டுதல் புகார்'))),
                OutlinedButton.icon(
                    onPressed: () => _go(const EventsScreen()),
                    icon: const Icon(Icons.celebration_rounded, size: 18),
                    label: Text(tr('Planting drives and clean-ups', 'மரம் நடுதல், தூய்மைப் பணி'))),
              ]),
              const SizedBox(height: 18),
              if (recent.isNotEmpty) SalonHead(tr('Recently planted', 'சமீபத்தில் நட்டவை')),
              for (final t in recent)
                SalonBox(
                  child: Row(children: [
                    const Icon(Icons.park_rounded, color: _leaf),
                    const SizedBox(width: 10),
                    Expanded(child: Text('${t['count']} × ${_tree('${t['species']}')}\n${t['place']}, ${townName('${t['town']}')}')),
                    if (t['mine'] == true)
                      IconButton(
                          tooltip: tr('Remove', 'நீக்கு'),
                          onPressed: () => _run(() => ApiClient.instance.removeTrees('${t['id']}')),
                          icon: const Icon(Icons.delete_outline_rounded)),
                  ]),
                ),
            ],
          );
        },
      );
}
