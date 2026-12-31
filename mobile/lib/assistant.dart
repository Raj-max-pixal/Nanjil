import 'package:flutter/material.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'listen_button.dart';
import 'salons.dart' show SalonDetailScreen;
import 'events.dart' show EventScreen;
import 'search.dart';
import 'theme.dart';

/// What the assistant says, and the pages it points to.
class Answer {
  final String text;
  final List<SearchItem> found;
  const Answer(this.text, [this.found = const []]);
}

const _filler = {
  'what', 'whats', "what's", 'which', 'who', 'how', 'do', 'does', 'did', 'can',
  'could', 'is', 'there', 'any', 'some', 'get', 'give', 'tell', 'about', 'with',
  'number', 'phone', 'contact', 'call', 'best', 'good', 'from', 'this', 'it',
  'எப்படி', 'என்ன', 'எது', 'எண்',
};

const _emergencies = [
  (['ambulance', 'accident', 'ஆம்புலன்ஸ்', 'விபத்து'], 'Ambulance: 108', 'ஆம்புலன்ஸ்: 108'),
  (['police', 'theft', 'thief', 'போலீஸ்', 'காவல்', 'திருட்டு'], 'Police: 100', 'காவல்துறை: 100'),
  (['fire', 'தீ'], 'Fire: 101', 'தீயணைப்பு: 101'),
  (['emergency', 'sos', 'அவசரம்'], 'Any emergency: 112', 'அவசர உதவி: 112'),
];

final _split = RegExp(r'[\s,.!?;:()]+');

/// Answers only from what the app holds. It does not make anything up.
Answer answerQuestion(String question, List<SearchItem> items, {bool tamil = false}) {
  final words = [for (final w in question.toLowerCase().split(_split)) if (w.isNotEmpty) w];
  if (words.isEmpty) return Answer(tamil ? 'ஒரு கேள்வியைக் கேளுங்கள்.' : 'Ask me a question.');
  final useful = [for (final w in words) if (!_filler.contains(w)) w];
  final found = searchItems(items, useful.join(' '), limit: 5);
  final urgent = [
    for (final e in _emergencies)
      if (e.$1.any(words.contains)) tamil ? e.$3 : e.$2
  ];
  if (urgent.isNotEmpty) return Answer(urgent.join('\n'), found);
  if (found.isEmpty) {
    return Answer(tamil
        ? 'இதற்கான தகவல் செயலியில் இல்லை. ஒரு சிறிய சொல்லை முயலவும்.'
        : 'I could not find that in the app. Try a shorter word, or the name of a town.');
  }
  final first = found.first;
  final about = first.sub.isEmpty ? '' : '\n${first.sub}';
  final more = found.length > 1
      ? (tamil ? '\n\nமேலும் பொருத்தங்கள் கீழே.' : '\n\nMore matches are below.')
      : '';
  return Answer('${first.title}$about$more', found);
}

/// Shops and events that are on the server, so the assistant can name them.
Future<List<SearchItem>> liveItems() async {
  final api = ApiClient.instance;
  void go(BuildContext c, Widget page) => Navigator.push(c, MaterialPageRoute(builder: (_) => page));
  Future<List<Map<String, dynamic>>> safe(Future<List<Map<String, dynamic>>> list) =>
      list.catchError((Object _) => <Map<String, dynamic>>[]);
  final all = await Future.wait([safe(api.getSalons()), safe(api.getShops()), safe(api.getCityEvents())]);
  return [
    for (final s in [...all[0], ...all[1]])
      SearchItem(
          '${s['name']}',
          [s['area'], s['phone']].where((v) => '${v ?? ''}'.isNotEmpty).join(' · '),
          Icons.storefront_rounded,
          (c) => go(c, SalonDetailScreen('${s['id']}')),
          words: '${s['kind']} ${s['address']}',
          weight: 6),
    for (final e in all[2])
      SearchItem('${e['title']}', '${e['day']} · ${e['place']}, ${e['town']}', Icons.event_rounded,
          (c) => go(c, EventScreen('${e['id']}')),
          words: 'event festival ${e['kind']} ${e['title_ta']}', weight: 7),
  ];
}

class AssistantScreen extends StatefulWidget {
  final List<SearchItem> items;

  /// Tests pass their own so nothing is fetched.
  final Future<List<SearchItem>> Function() live;
  const AssistantScreen({super.key, required this.items, this.live = liveItems});
  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _box = TextEditingController();
  final _talk = <(String, Answer)>[];
  late final Future<List<SearchItem>> _live = widget.live().catchError((Object _) => <SearchItem>[]);
  bool _busy = false;

  @override
  void dispose() {
    _box.dispose();
    super.dispose();
  }

  Future<void> _ask([String? example]) async {
    final question = (example ?? _box.text).trim();
    if (question.isEmpty || _busy) return;
    setState(() => _busy = true);
    // The free server can take a while to wake, so do not wait for long.
    final live = await _live.timeout(const Duration(seconds: 6), onTimeout: () => <SearchItem>[]);
    if (!mounted) return;
    setState(() {
      _talk.insert(0, (question, answerQuestion(question, [...widget.items, ...live], tamil: tr('en', 'ta') == 'ta')));
      _box.clear();
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: paint(const Color(0xFFF6F4FA)),
        appBar: AppBar(title: Text(tr('Ask Kumari', 'குமரியிடம் கேளுங்கள்'))),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 40), children: [
              TextField(
                controller: _box,
                onSubmitted: (_) => _ask(),
                decoration: InputDecoration(
                    hintText: tr('Ask about places, shops, events, services…', 'இடங்கள், கடைகள், நிகழ்வுகள் பற்றிக் கேளுங்கள்…'),
                    suffixIcon: IconButton(tooltip: tr('Ask', 'கேள்'), icon: const Icon(Icons.send_rounded), onPressed: _ask)),
              ),
              const SizedBox(height: 10),
              Text(
                  tr('I search what is in this app. I am not a chatbot and I can miss things.',
                      'இந்தச் செயலியில் உள்ளதை மட்டுமே தேடுகிறேன். சிலவற்றைத் தவறவிடலாம்.'),
                  style: TextStyle(fontSize: 13, color: fore(const Color(0xFF5B5468)))),
              const SizedBox(height: 10),
              if (_busy) const LinearProgressIndicator(),
              if (_talk.isEmpty)
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final e in ['Ambulance number', 'Birth certificate', 'Hotels', 'Dam water level'])
                    ActionChip(label: Text(e), onPressed: () => _ask(e)),
                ]),
              for (final (question, reply) in _talk) ...[
                const SizedBox(height: 14),
                Text(question, style: TextStyle(fontWeight: FontWeight.w800, color: fore(const Color(0xFF17121F)))),
                const SizedBox(height: 6),
                Text(reply.text, style: TextStyle(height: 1.5, color: fore(const Color(0xFF17121F)))),
                Align(alignment: Alignment.centerLeft, child: ListenButton(reply.text, tr('en-IN', 'ta-IN'))),
                SearchResults(reply.found),
              ],
            ]),
          ),
        ),
      );
}
