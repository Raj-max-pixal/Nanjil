// Tour mode and the travel map: places turn green once you have been there.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'listen_button.dart';
import 'near_me.dart';
import 'shops_data.dart';
import 'spot_detail_screen.dart';
import 'tourism_data.dart';
import 'visits.dart';

final _places = [
  for (final s in tourSpots) VisitPlace('spot:${s.id}', s.name, LatLng(s.lat, s.lng)),
  for (final s in shops) VisitPlace('shop:${s.name}|${s.area}', s.name, LatLng(s.lat, s.lng)),
];

const _been = Color(0xFF16A34A);
const _notYet = Color(0xFF6B7280);

class TourModeScreen extends StatefulWidget {
  const TourModeScreen({super.key});
  @override
  State<TourModeScreen> createState() => _TourModeScreenState();
}

class _TourModeScreenState extends State<TourModeScreen> {
  final _map = MapController();
  final String _owner = ApiClient.instance.currentUser?.id ?? 'guest';
  Visits _visits = {};
  StreamSubscription<Position>? _watch;
  LatLng? _me;
  int? _year;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    loadVisits(_owner).then((v) {
      if (mounted) setState(() => _visits = v);
    });
  }

  @override
  void dispose() {
    _watch?.cancel();
    super.dispose();
  }

  void _say(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _tour(bool on) async {
    if (!on) {
      await _watch?.cancel();
      if (mounted) setState(() => _watch = null);
      return;
    }
    if (_starting) return;
    setState(() => _starting = true);
    final here = await findMe(context);
    if (!mounted) return;
    setState(() => _starting = false);
    if (here == null) return;
    _at(here);
    _map.move(here, 14);
    setState(() {
      _watch = Geolocator.getPositionStream(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 25)).listen(
          (p) => _at(LatLng(p.latitude, p.longitude)),
          onError: (_) {
            _say(tr('Your location was lost. Tour mode is off.', 'இருப்பிடம் கிடைக்கவில்லை. சுற்றுலா முறை நிறுத்தப்பட்டது.'));
            _tour(false);
          });
    });
  }

  void _at(LatLng here) {
    if (!mounted) return;
    final found = [for (final p in withinReach(here, _places)) if (addVisit(_visits, p.id, DateTime.now())) p];
    setState(() => _me = here);
    if (found.isNotEmpty) {
      saveVisits(_owner, _visits);
      _say(tr('You are at ${found.first.name}. Marked as visited.', '${found.first.name} — பார்த்ததாகக் குறிக்கப்பட்டது.'));
    }
  }

  /// The closest tourist spot not yet visited.
  TourSpot? get _next {
    if (_me == null) return null;
    final seen = visitedIn(_visits, null);
    const d = Distance();
    final left = [for (final s in tourSpots) if (!seen.contains('spot:${s.id}')) s]
      ..sort((a, b) => d(_me!, LatLng(a.lat, a.lng)).compareTo(d(_me!, LatLng(b.lat, b.lng))));
    return left.isEmpty ? null : left.first;
  }

  Future<void> _open(VisitPlace p) async {
    final spot = p.id.startsWith('spot:') ? tourSpots.where((s) => 'spot:${s.id}' == p.id).firstOrNull : null;
    final days = _visits[p.id] ?? const <String>[];
    final choice = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (c) => SafeArea(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(p.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                    child: Text(days.isEmpty ? tr('Not visited yet', 'இன்னும் பார்க்கவில்லை') : '${tr('Visited', 'பார்த்த நாள்')}: ${days.join(', ')}')),
                ListTile(leading: const Icon(Icons.check_circle_rounded), title: Text(tr('I have been here', 'நான் இங்கு வந்துள்ளேன்')), onTap: () => Navigator.pop(c, 'add')),
                if (days.isNotEmpty) ListTile(leading: const Icon(Icons.remove_circle_outline_rounded), title: Text(tr('Remove from my map', 'என் வரைபடத்திலிருந்து நீக்கு')), onTap: () => Navigator.pop(c, 'remove')),
                if (spot != null) ListTile(leading: const Icon(Icons.info_outline_rounded), title: Text(tr('About this place', 'இந்த இடம் பற்றி')), onTap: () => Navigator.pop(c, 'about')),
                ListTile(leading: const Icon(Icons.directions_rounded), title: Text(tr('Directions', 'வழி')), onTap: () => Navigator.pop(c, 'go')),
              ]),
            ));
    if (!mounted || choice == null) return;
    if (choice == 'add') {
      final day = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2000), lastDate: DateTime.now(), helpText: tr('When did you go?', 'எப்போது சென்றீர்கள்?'));
      if (day == null || !mounted) return;
      setState(() => addVisit(_visits, p.id, day));
      await saveVisits(_owner, _visits);
    } else if (choice == 'remove') {
      setState(() => _visits.remove(p.id));
      await saveVisits(_owner, _visits);
    } else if (choice == 'about' && spot != null) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => SpotDetailScreen(spot)));
    } else if (choice == 'go') {
      openLink('https://www.google.com/maps/dir/?api=1&destination=${p.at.latitude},${p.at.longitude}');
    }
  }

  Future<void> _clear() async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: Text(tr('Delete your travel map?', 'பயண வரைபடத்தை நீக்கவா?')),
              content: Text(tr('Every visit saved on this device is removed. This cannot be undone.', 'இந்த சாதனத்தில் உள்ள அனைத்தும் நீக்கப்படும்.')),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Cancel', 'ரத்து'))),
                FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Delete', 'நீக்கு'))),
              ],
            ));
    if (yes != true || !mounted) return;
    setState(() => _visits = {});
    await saveVisits(_owner, _visits);
  }

  @override
  Widget build(BuildContext context) {
    final seen = visitedIn(_visits, _year);
    final years = {DateTime.now().year, for (final days in _visits.values) for (final d in days) int.parse(d.substring(0, 4))}.toList()..sort();
    final next = _watch == null ? null : _next;
    final known = _places.where((p) => seen.contains(p.id)).length;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Tour mode', 'சுற்றுலா முறை')), actions: [
        if (_visits.isNotEmpty) IconButton(tooltip: tr('Delete my travel map', 'பயண வரைபடத்தை நீக்கு'), onPressed: _clear, icon: const Icon(Icons.delete_outline_rounded)),
      ]),
      body: Column(children: [
        SwitchListTile(
            value: _watch != null,
            onChanged: _starting ? null : _tour,
            title: Text(_watch != null ? tr('Tour mode is on', 'சுற்றுலா முறை இயக்கத்தில்') : tr('Start tour mode', 'சுற்றுலா முறையைத் தொடங்கு')),
            subtitle: Text(tr('Marks places as you reach them, while this page is open. Saved only on this device.', 'இந்தப் பக்கம் திறந்திருக்கும்போது மட்டும். இந்த சாதனத்தில் மட்டும் சேமிக்கப்படும்.'))),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            for (final y in [null, ...years])
              Padding(padding: const EdgeInsets.only(right: 6), child: ChoiceChip(label: Text(y == null ? tr('All', 'அனைத்தும்') : '$y'), selected: _year == y, onSelected: (_) => setState(() => _year = y))),
          ]),
        ),
        Padding(
            padding: const EdgeInsets.all(8),
            child: Text(tr('Visited $known of ${_places.length} places. Green: visited. Grey: not yet. Tap a pin to add a past visit.', '${_places.length} இடங்களில் $known பார்த்தது. பச்சை: பார்த்தவை.'), textAlign: TextAlign.center)),
        Expanded(
          child: FlutterMap(
            mapController: _map,
            options: const MapOptions(initialCenter: LatLng(8.1833, 77.4119), initialZoom: 11, minZoom: 7, maxZoom: 18),
            children: [
              TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'in.nammakumari.app'),
              MarkerLayer(markers: [
                for (final p in [..._places.where((p) => !seen.contains(p.id)), ..._places.where((p) => seen.contains(p.id))])
                  Marker(
                      point: p.at,
                      width: 36,
                      height: 36,
                      child: IconButton(padding: EdgeInsets.zero, tooltip: p.name, onPressed: () => _open(p), icon: Icon(Icons.location_on_rounded, size: seen.contains(p.id) ? 34 : 26, color: seen.contains(p.id) ? _been : _notYet))),
                if (_me != null) Marker(point: _me!, width: 30, height: 30, child: const Icon(Icons.my_location_rounded, color: Color(0xFF2563EB), size: 28)),
              ]),
              const Align(alignment: Alignment.bottomRight, child: ColoredBox(color: Colors.white70, child: Padding(padding: EdgeInsets.all(3), child: Text('© OpenStreetMap', style: TextStyle(fontSize: 11, color: Colors.black87))))),
            ],
          ),
        ),
        if (next != null)
          SafeArea(
            child: ListTile(
              title: Text('${tr('Next', 'அடுத்து')}: ${tr(next.name, spotInfo[next.id]?.ta ?? '')}', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${(const Distance()(_me!, LatLng(next.lat, next.lng)) / 1000).toStringAsFixed(1)} km'),
              trailing: ListenButton(tr(next.blurb, spotInfo[next.id]?.blurbTa ?? ''), tr('en-IN', 'ta-IN')),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SpotDetailScreen(next))),
            ),
          ),
      ]),
    );
  }
}
