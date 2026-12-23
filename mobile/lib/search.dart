import 'package:flutter/material.dart';

import 'city_prefs.dart';
import 'empty_state.dart';
import 'theme.dart';

/// One thing people can find: a place, a service or a page of the app.
class SearchItem {
  final String title, sub, words;
  final IconData icon;
  final int weight;
  final void Function(BuildContext) open;
  const SearchItem(this.title, this.sub, this.icon, this.open,
      {this.words = '', this.weight = 1});
}

const _skip = {
  'a', 'an', 'the', 'in', 'on', 'at', 'to', 'of', 'for', 'is', 'are', 'my',
  'me', 'i', 'near', 'nearest', 'nearby', 'find', 'show', 'open', 'where',
  'want', 'need', 'now', 'available', 'please', 'and', 'our', 'area',
  'எங்கள்', 'பகுதியில்', 'அருகில்', 'அருகிலுள்ள', 'எங்கே', 'வேண்டும்',
  'காட்டு', 'உள்ள', 'எனக்கு', 'എനിക്ക്', 'അടുത്തുള്ള', 'എവിടെ', 'വേണം',
  'കണ്ടെത്തൂ',
};

final _split = RegExp(r'[\s,.;:!?"“”()/&·|-]+');

List<String> _words(String text) => [
      for (final w in text.toLowerCase().split(_split))
        if (w.isNotEmpty) w
    ];

bool _latin(String w) => RegExp(r'^[a-z0-9]').hasMatch(w);

int _match(String token, String word) {
  if (token == word || '${token}s' == word) return 4;
  if (_latin(token)) {
    if (token.length > 1 && word.startsWith(token)) return 3;
    // "electricians" still finds "electrician".
    return word.length > 3 && token.startsWith(word) ? 2 : 0;
  }
  // Tamil and Malayalam add endings to words, so compare the stems.
  final short = token.length < word.length ? token : word;
  final long = token.length < word.length ? word : token;
  if (short.length > 2 && long.startsWith(short)) return 3;
  var same = 0;
  while (same < short.length && short[same] == long[same]) {
    same++;
  }
  return same > 4 && same * 4 >= short.length * 3 ? 2 : 0;
}

/// Best matches first. Every item must match at least half of the words.
List<SearchItem> searchItems(List<SearchItem> items, String query,
    {int limit = 40}) {
  final all = _words(query);
  final useful = [for (final w in all) if (!_skip.contains(w)) w];
  final tokens = useful.isEmpty ? all : useful;
  if (tokens.isEmpty) return const [];
  final scored = <(SearchItem, int, int)>[];
  for (var i = 0; i < items.length; i++) {
    final title = _words(items[i].title);
    final rest = _words('${items[i].sub} ${items[i].words}');
    var hits = 0, score = 0;
    for (final t in tokens) {
      var best = 0;
      for (final w in title) {
        final m = _match(t, w) * 2;
        if (m > best) best = m;
      }
      for (final w in rest) {
        final m = _match(t, w);
        if (m > best) best = m;
      }
      if (best > 0) hits++;
      score += best;
    }
    if (hits > 0 && hits * 2 >= tokens.length) {
      scored.add((items[i], score * 10 + hits * 20 + items[i].weight, i));
    }
  }
  scored.sort((a, b) =>
      a.$2 == b.$2 ? a.$3.compareTo(b.$3) : b.$2.compareTo(a.$2));
  return [for (final s in scored.take(limit)) s.$1];
}

/// The result rows, shared by the search page and Kumari Voice.
class SearchResults extends StatelessWidget {
  final List<SearchItem> results;
  final bool dark;
  const SearchResults(this.results, {super.key, this.dark = false});

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final r in results)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: dark ? const Color(0xFF241C36) : paint(Colors.white),
              borderRadius: BorderRadius.circular(18),
              child: ListTile(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18)),
                leading: Icon(r.icon,
                    color:
                        dark ? const Color(0xFFC8FF4D) : fore(Color(0xFF7C3AED))),
                title: Text(r.title,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: dark ? Colors.white : fore(Color(0xFF17121F)))),
                subtitle: r.sub.isEmpty
                    ? null
                    : Text(r.sub,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 13,
                            color: dark
                                ? const Color(0xFFC9C4DA)
                                : fore(Color(0xFF5B5468)))),
                onTap: () => r.open(context),
              ),
            ),
          ),
      ]);
}

class SearchScreen extends StatefulWidget {
  final List<SearchItem> items;
  final VoidCallback? onVoice;
  const SearchScreen({super.key, required this.items, this.onVoice});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final results = searchItems(widget.items, _q);
    return Scaffold(
      backgroundColor: paint(Color(0xFFF6F4FA)),
      appBar: AppBar(title: Text(tr('Search', 'தேடல்'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            children: [
              TextField(
                autofocus: true,
                onChanged: (v) => setState(() => _q = v),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: tr('Beach, hospital, birth certificate…',
                      'கடற்கரை, மருத்துவமனை, பிறப்புச் சான்றிதழ்…'),
                  suffixIcon: widget.onVoice == null
                      ? null
                      : IconButton(
                          tooltip: tr('Search by voice', 'குரல் தேடல்'),
                          onPressed: widget.onVoice,
                          icon: const Icon(Icons.mic_rounded)),
                ),
              ),
              const SizedBox(height: 14),
              if (_q.trim().isEmpty)
                Text(
                    tr('Search places, shops, hospitals, government services and everything in the app, in Tamil or English.',
                        'இடங்கள், கடைகள், மருத்துவமனைகள், அரசு சேவைகள் அனைத்தையும் தமிழிலும் ஆங்கிலத்திலும் தேடலாம்.'),
                    style: TextStyle(
                        fontSize: 14, height: 1.5, color: fore(Color(0xFF5B5468))))
              else if (results.isEmpty)
                EmptyNote(
                    icon: Icons.search_off_rounded,
                    title: tr('Nothing found', 'எதுவும் கிடைக்கவில்லை'),
                    body: tr('Try a shorter word, or the name of a town.',
                        'சிறிய சொல்லை அல்லது ஊர்ப் பெயரை முயலவும்.'))
              else
                SearchResults(results),
            ],
          ),
        ),
      ),
    );
  }
}
