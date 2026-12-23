import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'city_prefs.dart';
import 'near_me.dart';

String locationMessage(double lat, double lng) =>
    'I need you to know where I am: https://maps.google.com/?q=${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}';

/// Finds this phone once, then the person chooses who to send it to. Nothing is stored or sent by the app.
class ShareMyLocation extends StatefulWidget {
  const ShareMyLocation({super.key});
  @override
  State<ShareMyLocation> createState() => _ShareMyLocationState();
}

class _ShareMyLocationState extends State<ShareMyLocation> {
  String? _message;
  bool _busy = false;

  Future<void> _find() async {
    setState(() => _busy = true);
    final here = await findMe(context);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (here != null) _message = locationMessage(here.latitude, here.longitude);
    });
  }

  Future<void> _open(String url) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!opened) messenger.showSnackBar(SnackBar(content: Text(tr('That did not open. Copy the message instead.', 'திறக்கவில்லை. செய்தியை நகலெடுக்கவும்.'))));
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: _message == null
            ? OutlinedButton.icon(
                onPressed: _busy ? null : _find,
                icon: const Icon(Icons.share_location_rounded),
                label: Text(_busy ? tr('Finding you…', 'தேடுகிறது…') : tr('Share where I am with family', 'என் இருப்பிடத்தைக் குடும்பத்துடன் பகிர்')))
            : Wrap(spacing: 8, runSpacing: 8, children: [
                FilledButton(onPressed: () => _open('https://wa.me/?text=${Uri.encodeComponent(_message!)}'), child: const Text('WhatsApp')),
                FilledButton(onPressed: () => _open('sms:?body=${Uri.encodeComponent(_message!)}'), child: const Text('SMS')),
                OutlinedButton(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      await Clipboard.setData(ClipboardData(text: _message!));
                      messenger.showSnackBar(SnackBar(content: Text(tr('Copied', 'நகலெடுக்கப்பட்டது'))));
                    },
                    child: Text(tr('Copy', 'நகலெடு'))),
              ]),
      );
}
