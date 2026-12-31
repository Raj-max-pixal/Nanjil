// When someone opens a shop's page while standing at it, ask for a photo.
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'city_prefs.dart';
import 'community_photos.dart';
import 'salons.dart' show SalonBox;

/// GPS indoors wanders, so allow a little distance.
const atShopMetres = 100.0;

bool isAt(LatLng me, double lat, double lng) => const Distance()(me, LatLng(lat, lng)) <= atShopMetres;

/// Never asks for location permission: it only looks when the person has
/// already allowed it somewhere else in the app.
class HerePhotoPrompt extends StatefulWidget {
  final String spotId;
  final double lat, lng;
  const HerePhotoPrompt({super.key, required this.spotId, required this.lat, required this.lng});
  @override
  State<HerePhotoPrompt> createState() => _HerePhotoPromptState();
}

class _HerePhotoPromptState extends State<HerePhotoPrompt> {
  bool _here = false;

  @override
  void initState() {
    super.initState();
    _look();
  }

  Future<void> _look() async {
    try {
      final allowed = await Geolocator.checkPermission();
      if (allowed != LocationPermission.always && allowed != LocationPermission.whileInUse) return;
      final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 10)));
      if (mounted && isAt(LatLng(p.latitude, p.longitude), widget.lat, widget.lng)) setState(() => _here = true);
    } catch (_) {
      // No position, no prompt.
    }
  }

  @override
  Widget build(BuildContext context) => !_here
      ? const SizedBox.shrink()
      : SalonBox(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tr('You seem to be here. Add a photo to help others?', 'நீங்கள் இங்கே இருக்கிறீர்கள். ஒரு படம் சேர்ப்பீர்களா?'), style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          FilledButton.icon(onPressed: () => openSharePhoto(context, spotId: widget.spotId), icon: const Icon(Icons.add_a_photo_rounded), label: Text(tr('Add a photo', 'படம் சேர்'))),
        ]));
}
