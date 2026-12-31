import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'city_prefs.dart';
import 'salons.dart' show SalonBox, SalonHead, SalonPage, salonChip, salonMuted;
import 'spot_detail_screen.dart' show openLink;
import 'theme.dart';

TextStyle get _small => TextStyle(fontSize: 13.5, height: 1.45, color: fore(salonMuted));

/// Points just off each harbour, so the sea model has water under them.
const _harbours = <(String, String, double, double)>[
  ('Kanniyakumari', 'கன்னியாகுமரி', 8.05, 77.55),
  ('Muttom', 'முட்டம்', 8.10, 77.31),
  ('Colachel', 'குளச்சல்', 8.14, 77.23),
  ('Thengapattinam', 'தேங்காய்ப்பட்டணம்', 8.21, 77.15),
];

/// One day of forecast. A value is null when the model has none.
typedef SeaDay = ({String day, double? wave, double? wind, double? rain, int? chance});

/// Joins the sea and weather answers into days.
List<SeaDay> seaDays(Map<String, dynamic> sea, Map<String, dynamic> air) {
  final s = sea['daily'] as Map<String, dynamic>, a = air['daily'] as Map<String, dynamic>;
  num? at(Map<String, dynamic> m, String key, int i) {
    final list = m[key] as List?;
    return list == null || i >= list.length ? null : list[i] as num?;
  }

  final days = a['time'] as List;
  return [
    for (var i = 0; i < days.length; i++)
      (
        day: '${days[i]}',
        wave: at(s, 'wave_height_max', i)?.toDouble(),
        wind: at(a, 'wind_speed_10m_max', i)?.toDouble(),
        rain: at(a, 'precipitation_sum', i)?.toDouble(),
        chance: at(a, 'precipitation_probability_max', i)?.toInt(),
      )
  ];
}

class SeaScreen extends StatefulWidget {
  /// Used by tests instead of the network.
  final List<SeaDay>? loaded;
  const SeaScreen({super.key, this.loaded});
  @override
  State<SeaScreen> createState() => _SeaScreenState();
}

class _SeaScreenState extends State<SeaScreen> {
  int _at = 0, _ask = 0;
  List<SeaDay>? _days;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _days = widget.loaded;
    if (_days == null) _load();
  }

  Future<Map<String, dynamic>> _get(String host, String path, String daily) async {
    final (_, _, lat, lng) = _harbours[_at];
    final r = await http
        .get(Uri.https(host, path, {'latitude': '$lat', 'longitude': '$lng', 'daily': daily, 'timezone': 'Asia/Kolkata', 'forecast_days': '5'}))
        .timeout(const Duration(seconds: 15));
    if (r.statusCode != 200) throw Exception('forecast ${r.statusCode}');
    return jsonDecode(r.body) as Map<String, dynamic>;
  }

  Future<void> _load() async {
    final ask = ++_ask;
    setState(() {
      _days = null;
      _failed = false;
    });
    try {
      final both = await Future.wait([
        _get('marine-api.open-meteo.com', '/v1/marine', 'wave_height_max'),
        _get('api.open-meteo.com', '/v1/forecast', 'wind_speed_10m_max,precipitation_sum,precipitation_probability_max'),
      ]);
      if (mounted && ask == _ask) setState(() => _days = seaDays(both[0], both[1]));
    } catch (_) {
      if (mounted && ask == _ask) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => SalonPage(
          title: tr('Sea and rain', 'கடல், மழை'),
          children: [
            SalonBox(
                color: const Color(0xFFFFF4E5),
                child: Text(tr('This is a computer forecast, not a warning service. Before going to sea, follow the official fishermen advisory.',
                    'இது கணினி முன்னறிவிப்பு; எச்சரிக்கை சேவை அல்ல. கடலுக்குச் செல்லும் முன் அதிகாரப்பூர்வ மீனவர் அறிவுரையைப் பின்பற்றுங்கள்.'))),
            Wrap(spacing: 7, runSpacing: 7, children: [
              for (var i = 0; i < _harbours.length; i++)
                salonChip(tr(_harbours[i].$1, _harbours[i].$2), _at == i, () {
                  _at = i;
                  _load();
                }),
            ]),
            const SizedBox(height: 12),
            if (_failed) ...[
              Text(tr('The forecast did not load.', 'முன்னறிவிப்பு ஏற்றப்படவில்லை.')),
              TextButton(onPressed: _load, child: Text(tr('Try again', 'மீண்டும் முயல்க'))),
            ] else if (_days == null)
              const Center(child: CircularProgressIndicator())
            else
              for (final d in _days!)
                SalonBox(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(d.day, style: const TextStyle(fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    Text('${tr('Highest waves', 'அதிகபட்ச அலை')}: ${d.wave?.toStringAsFixed(1) ?? '–'} m'),
                    Text('${tr('Strongest wind', 'அதிகபட்ச காற்று')}: ${d.wind?.round() ?? '–'} km/h'),
                    Text('${tr('Rain', 'மழை')}: ${d.rain?.toStringAsFixed(1) ?? '–'} mm · ${tr('chance', 'வாய்ப்பு')} ${d.chance ?? '–'}%'),
                  ]),
                ),
            SalonHead(tr('Official advice', 'அதிகாரப்பூர்வ அறிவுரை')),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton(onPressed: () => openLink('https://incois.gov.in'), child: Text(tr('INCOIS ocean advisories', 'INCOIS கடல் அறிவுறுத்தல்கள்'))),
              OutlinedButton(onPressed: () => openLink('https://mausam.imd.gov.in'), child: Text(tr('IMD weather warnings', 'IMD வானிலை எச்சரிக்கைகள்'))),
            ]),
            const SizedBox(height: 10),
            Text(tr('Forecast data: Open-Meteo.com (CC BY 4.0).', 'முன்னறிவிப்புத் தரவு: Open-Meteo.com (CC BY 4.0).'), style: _small),
          ],
        ),
      );
}
