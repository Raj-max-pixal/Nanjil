import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'core/api_client.dart';
import 'ui/gen_z.dart';
import 'theme.dart';

const cityTowns = [
  'Nagercoil',
  'Kanyakumari',
  'Suchindram',
  'Thuckalay',
  'Marthandam',
  'Colachel',
  'Muttom',
  'Padmanabhapuram',
  'Thirparappu',
  'Kuzhithurai',
];

/// Opens the 3D "Kumari People" map.
Future<void> openCityMap() {
  final uri = kIsWeb
      ? Uri.base.resolve('city/index.html')
      : Uri.parse('https://namma-kumari-web-2kf8.onrender.com/city/index.html');
  return launchUrl(uri,
      mode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
      webOnlyWindowName: '_self');
}

/// Lets a signed-in person put themselves on the 3D map. They choose a town,
/// never an address; the server places the pin a few hundred metres from the
/// town centre, and an admin approves every profile before it shows.
class JoinCityScreen extends StatefulWidget {
  const JoinCityScreen({super.key});
  @override
  State<JoinCityScreen> createState() => _JoinCityScreenState();
}

class _JoinCityScreenState extends State<JoinCityScreen> {
  final headline = TextEditingController();
  final building = TextEditingController();
  final link = TextEditingController();
  String town = 'Nagercoil';
  CityPin? pin;
  bool loading = true, busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    headline.dispose();
    building.dispose();
    link.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final mine = await ApiClient.instance.getMyCityPin();
      if (!mounted) return;
      setState(() {
        pin = mine;
        loading = false;
        if (mine != null) {
          headline.text = mine.headline;
          building.text = mine.building;
          link.text = mine.link ?? '';
          if (cityTowns.contains(mine.town)) town = mine.town;
        }
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = e.message;
      });
    }
  }

  Future<void> _save() async {
    final h = headline.text.trim(), b = building.text.trim(), l = link.text.trim();
    if (h.length < 3 || b.length < 3) {
      setState(() => error = 'Add a short headline and what you are building.');
      return;
    }
    if (l.isNotEmpty && !l.startsWith('https://')) {
      setState(() => error = 'Links must start with https://');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final saved = await ApiClient.instance.saveMyCityPin(
          headline: h, building: b, town: town, link: l.isEmpty ? null : l);
      if (!mounted) return;
      setState(() {
        pin = saved;
        busy = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = e.message;
      });
    }
  }

  Future<void> _remove() async {
    setState(() => busy = true);
    try {
      await ApiClient.instance.deleteMyCityPin();
      if (!mounted) return;
      setState(() {
        pin = null;
        busy = false;
        headline.clear();
        building.clear();
        link.clear();
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        error = e.message;
      });
    }
  }

  Widget _statusBanner() {
    final p = pin;
    if (p == null) return const SizedBox.shrink();
    final (color, text) = switch (p.status) {
      'approved' => (const Color(0xFF059669), 'You are on the map.'),
      'rejected' => (
          const Color(0xFFDC2626),
          'Not approved${p.reviewNote == null ? '' : ': ${p.reviewNote}'}. Edit and save to try again.'
        ),
      _ => (const Color(0xFFD97706), 'Waiting for review. You will appear once approved.'),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: color.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: .4))),
      child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Put me on the map')),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
                children: [
                  Reveal(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: genZGradient,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Text(
                          'Become a character in the 3D city. Share what you do and what you are building, so people in the district can find you and say hi.',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              height: 1.35)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                      'Privacy: you pick a town, never an address. Your pin sits a few hundred metres from the town centre. You can remove it any time.',
                      style: TextStyle(fontSize: 12, color: Colors.black54)),
                  const SizedBox(height: 14),
                  _statusBanner(),
                  TextField(
                    controller: headline,
                    maxLength: 80,
                    decoration: const InputDecoration(
                        labelText: 'Headline',
                        hintText: 'Product designer, Tailor, Student…'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: building,
                    maxLength: 240,
                    maxLines: 3,
                    decoration: const InputDecoration(
                        labelText: 'What are you building or working on?'),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: town,
                    decoration: const InputDecoration(labelText: 'Your town'),
                    items: [
                      for (final t in cityTowns)
                        DropdownMenuItem(value: t, child: Text(t))
                    ],
                    onChanged: (v) => setState(() => town = v ?? town),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: link,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                        labelText: 'Link for "Say hi" (optional)',
                        hintText: 'https://…'),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(error!,
                          style: TextStyle(color: fore(Color(0xFFDC2626)))),
                    ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: busy ? null : _save,
                    child: Text(busy
                        ? 'Saving…'
                        : pin == null
                            ? 'Submit for review'
                            : 'Save changes'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: openCityMap,
                    icon: const Icon(Icons.public),
                    label: const Text('See the 3D map'),
                  ),
                  if (pin != null)
                    TextButton(
                        onPressed: busy ? null : _remove,
                        child: const Text('Remove me from the map')),
                ],
              ),
      );
}
