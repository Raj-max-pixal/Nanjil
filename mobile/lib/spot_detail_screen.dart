import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'city_prefs.dart';
import 'community_photos.dart';
import 'dams.dart';
import 'listen_button.dart';
import 'near_this.dart';
import 'photo_data.dart';
import 'tourism_data.dart';
import 'ui/photo_ui.dart';
import 'theme.dart';

const ferryUrl = 'https://psckfs.tn.gov.in/';
const _walk = 'https://namma-kumari-web-2kf8.onrender.com/walk/index.html';

Future<void> openLink(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

class WikiSummary {
  final String text, image, url;
  const WikiSummary(this.text, this.image, this.url);
}

final _wikiCache = <String, WikiSummary>{};

/// Reads the introduction of a Wikipedia article in the given language.
Future<WikiSummary> fetchWiki(String lang, String title) async {
  final key = '$lang:$title';
  final hit = _wikiCache[key];
  if (hit != null) return hit;
  final res = await http.get(Uri.https('$lang.wikipedia.org', '/w/api.php', {
    'action': 'query',
    'format': 'json',
    'formatversion': '2',
    'origin': '*',
    'redirects': '1',
    'prop': 'extracts|pageimages',
    'exintro': '1',
    'explaintext': '1',
    'piprop': 'thumbnail',
    'pithumbsize': '800',
    'titles': title,
  })).timeout(const Duration(seconds: 12));
  if (res.statusCode != 200) throw Exception('Wikipedia ${res.statusCode}');
  final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  final page = ((body['query'] as Map)['pages'] as List).first as Map;
  final text = (page['extract'] ?? '').toString().trim();
  if (text.isEmpty) throw Exception('No article text');
  final thumb = page['thumbnail'] as Map?;
  final s = WikiSummary(
      text,
      (thumb?['source'] ?? '').toString(),
      Uri.https('$lang.wikipedia.org',
              '/wiki/${title.replaceAll(' ', '_')}')
          .toString());
  _wikiCache[key] = s;
  return s;
}

class SpotDetailScreen extends StatefulWidget {
  final TourSpot spot;
  const SpotDetailScreen(this.spot, {super.key});
  @override
  State<SpotDetailScreen> createState() => _SpotDetailScreenState();
}

class _SpotDetailScreenState extends State<SpotDetailScreen> {
  Future<WikiSummary>? _en, _ta;
  bool _full = false;

  SpotInfo? get _info => spotInfo[widget.spot.id];

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final i = _info;
    if (i == null) return;
    if (i.wikiEn.isNotEmpty) _en = fetchWiki('en', i.wikiEn);
    if (i.wikiTa.isNotEmpty) _ta = fetchWiki('ta', i.wikiTa);
    // Errors are shown by the FutureBuilders; this avoids unhandled ones.
    _en?.then((_) {}, onError: (_) {});
    _ta?.then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, ta, _) {
          final s = widget.spot;
          final i = _info;
          final ferry = s.id == 'vivekananda-rock' || s.id == 'thiruvalluvar-statue';
          return Scaffold(
            backgroundColor: paint(Color(0xFFF6F4FA)),
            appBar: AppBar(
              title: Text(tr(s.name, i?.ta ?? '')),
              actions: const [
                Padding(
                    padding: EdgeInsets.only(right: 12),
                    child: Center(child: LangToggle()))
              ],
            ),
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
                  children: [
                    if (spotPhotos[s.id] != null)
                      PhotoGallery(spotPhotos[s.id]!, s.name)
                    else
                      _photo(),
                    Text(tr(s.name, i?.ta ?? ''),
                        style: const TextStyle(
                            fontSize: 25,
                            height: 1.2,
                            fontWeight: FontWeight.w900)),
                    if (i != null)
                      Text(ta ? s.name : i.ta,
                          style: TextStyle(
                              fontSize: 14, color: fore(Color(0xFF5B5468)))),
                    const SizedBox(height: 8),
                    Text(tr(s.blurb, i?.blurbTa ?? ''),
                        style: const TextStyle(fontSize: 15, height: 1.5)),
                    const SizedBox(height: 14),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      FilledButton.icon(
                          onPressed: () => openLink(
                              '$_walk?lat=${s.lat}&lng=${s.lng}&spot=${s.id}'),
                          icon: const Icon(Icons.directions_walk_rounded, size: 18),
                          label: Text(tr('Walk there in 3D', '3D-யில் நடக்க'))),
                      OutlinedButton.icon(
                          onPressed: () => openLink(
                              'https://www.google.com/maps/dir/?api=1&destination=${s.lat},${s.lng}'),
                          icon: const Icon(Icons.directions_rounded, size: 18),
                          label: Text(tr('Directions', 'வழி'))),
                      ListenButton('${tr(s.name, i?.ta ?? '')}. ${tr(s.blurb, i?.blurbTa ?? '')}', tr('en-IN', 'ta-IN')),
                      if (s.kind == 'Dam')
                        OutlinedButton.icon(
                            onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const DamsScreen())),
                            icon: const Icon(Icons.water_rounded, size: 18),
                            label: Text(tr('Water levels of all dams', 'அணைகளின் நீர்மட்டம்'))),
                      if (ferry)
                        OutlinedButton.icon(
                            onPressed: () => openLink(ferryUrl),
                            icon: const Icon(Icons.directions_boat_rounded, size: 18),
                            label: Text(tr('Official ferry tickets', 'படகு டிக்கெட்'))),
                    ]),
                    NearThisSpot(s),
                    const SizedBox(height: 16),
                    if (i != null) ...[
                      _card(
                          Icons.schedule_rounded,
                          tr('Timings', 'நேரம்'),
                          tr(i.hours, i.hoursTa),
                          i.source.isEmpty
                              ? null
                              : TextButton(
                                  onPressed: () => openLink('https://${i.source}'),
                                  child: Text(tr('Source: ${i.source.split('/').first}, checked 22 Dec 2026',
                                      'ஆதாரம்: ${i.source.split('/').first}, 22 டிச 2026')))),
                      if (spotTickets[s.id] != null) ...[
                        Text(tr('Tickets', 'டிக்கெட்'),
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 8),
                        Wrap(spacing: 10, runSpacing: 10, children: [
                          for (final k in spotTickets[s.id]!)
                            SizedBox(
                                width: 290,
                                height: 190 +
                                    86 * MediaQuery.textScalerOf(context).scale(1),
                                child: TicketCard(k)),
                        ]),
                        const SizedBox(height: 12),
                      ],
                      _card(Icons.wb_sunny_outlined,
                          tr('Best time to visit', 'செல்ல ஏற்ற நேரம்'),
                          tr(i.best, i.bestTa)),
                      if (i.bus.isNotEmpty)
                        _card(
                            Icons.directions_bus_rounded,
                            tr('Bus routes', 'பேருந்து எண்கள்'),
                            i.bus,
                            Text(
                                tr('Route numbers from the district website. Ask the conductor before you board.',
                                    'மாவட்ட இணையதளத்தில் உள்ள எண்கள். ஏறும் முன் நடத்துநரிடம் கேட்கவும்.'),
                                style: TextStyle(
                                    fontSize: 12, color: fore(Color(0xFF5B5468))))),
                      _wiki(i, ta),
                      const SizedBox(height: 16),
                      SpotCommunityPhotos(s.id),
                      const SizedBox(height: 16),
                      Text(tr('See what people are posting', 'மக்கள் பகிர்பவை'),
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 8),
                      SocialLinks('${s.name} Kanyakumari'),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      );

  Widget _photo() {
    final f = _en ?? _ta;
    if (f == null) return const SizedBox.shrink();
    return FutureBuilder<WikiSummary>(
      future: f,
      builder: (_, snap) {
        final img = snap.data?.image ?? '';
        // Some spots only have an article about their town; skip its picture.
        final townOnly = _info?.wikiEn == 'Kanyakumari' || _info?.wikiEn == 'Anjugramam';
        if (img.isEmpty || townOnly) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.network(img,
                height: 230,
                width: double.infinity,
                fit: BoxFit.cover,
                semanticLabel: widget.spot.name,
                errorBuilder: (_, __, ___) => const SizedBox.shrink()),
          ),
        );
      },
    );
  }

  Widget _card(IconData icon, String title, String body, [Widget? foot]) =>
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
            color: paint(Colors.white), borderRadius: BorderRadius.circular(18)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: fore(Color(0xFF7C3AED))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(body, style: const TextStyle(fontSize: 14, height: 1.5)),
                  if (foot != null) foot,
                ]),
          ),
        ]),
      );

  Widget _wiki(SpotInfo i, bool ta) {
    if (_en == null && _ta == null) return const SizedBox.shrink();
    final useTa = ta && _ta != null;
    final future = useTa ? _ta! : (_en ?? _ta!);
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
          color: paint(Colors.white), borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('More from Wikipedia', 'விக்கிப்பீடியாவில் இருந்து'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        FutureBuilder<WikiSummary>(
          key: ValueKey(useTa),
          future: future,
          builder: (_, snap) {
            if (snap.hasError) {
              return Row(children: [
                Expanded(
                    child: Text(tr('Wikipedia did not load.',
                        'விக்கிப்பீடியா திறக்கவில்லை.'))),
                TextButton(
                    onPressed: () => setState(_load),
                    child: Text(tr('Try again', 'மீண்டும் முயல்க'))),
              ]);
            }
            final w = snap.data;
            if (w == null) return const LinearProgressIndicator();
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (ta && !useTa)
                Padding(
                  padding: EdgeInsets.only(bottom: 6),
                  child: Text('தமிழ் கட்டுரை இல்லை; ஆங்கிலத்தில் காட்டப்படுகிறது.',
                      style: TextStyle(fontSize: 12, color: fore(Color(0xFF5B5468)))),
                ),
              Text(w.text,
                  maxLines: _full ? null : 7,
                  overflow: _full ? null : TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, height: 1.6)),
              Wrap(spacing: 4, children: [
                TextButton(
                    onPressed: () => setState(() => _full = !_full),
                    child: Text(_full
                        ? tr('Show less', 'சுருக்கு')
                        : tr('Read more', 'மேலும் படிக்க'))),
                TextButton(
                    onPressed: () => openLink(w.url),
                    child: Text(tr('Open full article', 'முழுக் கட்டுரை'))),
                if (ta && !useTa)
                  TextButton(
                      onPressed: () => openLink(
                          'https://translate.google.com/translate?sl=en&tl=ta&u=${Uri.encodeComponent(w.url)}'),
                      child: const Text('தமிழில் மொழிபெயர்')),
              ]),
              Text(
                  tr('Text from Wikipedia, CC BY-SA 4.0. Photo via Wikimedia Commons.',
                      'உரை: விக்கிப்பீடியா, CC BY-SA 4.0. படம்: விக்கிமீடியா காமன்ஸ்.'),
                  style: TextStyle(fontSize: 11, color: fore(Color(0xFF5B5468)))),
            ]);
          },
        ),
      ]),
    );
  }
}
