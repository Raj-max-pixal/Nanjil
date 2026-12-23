import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'city_prefs.dart';
import 'theme.dart';

/// Asks for the location once. Returns null and says why if there is none.
Future<LatLng?> findMe(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  void say(String en, String ta) =>
      messenger.showSnackBar(SnackBar(content: Text(tr(en, ta))));
  try {
    var allowed = await Geolocator.checkPermission();
    if (allowed == LocationPermission.denied) {
      allowed = await Geolocator.requestPermission();
    }
    if (allowed == LocationPermission.denied ||
        allowed == LocationPermission.deniedForever) {
      say('Location is blocked. Allow it in your browser or phone settings, or choose a town.',
          'இருப்பிடம் தடுக்கப்பட்டுள்ளது. அமைப்புகளில் அனுமதிக்கவும், அல்லது ஊரைத் தேர்ந்தெடுக்கவும்.');
      return null;
    }
    final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)));
    return LatLng(p.latitude, p.longitude);
  } catch (_) {
    say('Your location could not be found. Turn on GPS, or choose a town.',
        'உங்கள் இருப்பிடம் கிடைக்கவில்லை. GPS-ஐ இயக்கவும், அல்லது ஊரைத் தேர்ந்தெடுக்கவும்.');
    return null;
  }
}

/// "Near me" switch used next to the town picker.
class NearMeChip extends StatefulWidget {
  final LatLng? here;
  final ValueChanged<LatLng?> onChanged;
  const NearMeChip({super.key, required this.here, required this.onChanged});
  @override
  State<NearMeChip> createState() => _NearMeChipState();
}

class _NearMeChipState extends State<NearMeChip> {
  bool _busy = false;

  Future<void> _tap(bool on) async {
    if (!on) return widget.onChanged(null);
    setState(() => _busy = true);
    final here = await findMe(context);
    if (!mounted) return;
    setState(() => _busy = false);
    if (here != null) widget.onChanged(here);
  }

  @override
  Widget build(BuildContext context) => FilterChip(
        avatar: Icon(Icons.my_location_rounded,
            size: 17,
            color: widget.here != null
                ? const Color(0xFFC8FF4D)
                : fore(Color(0xFF4B4458))),
        label: Text(_busy
            ? tr('Finding you…', 'தேடுகிறது…')
            : tr('Near me', 'என் அருகில்')),
        selected: widget.here != null,
        showCheckmark: false,
        labelStyle: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: widget.here != null
                ? const Color(0xFFC8FF4D)
                : fore(Color(0xFF4B4458))),
        onSelected: _busy ? null : _tap,
      );
}
