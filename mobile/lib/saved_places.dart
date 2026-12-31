import 'package:flutter/material.dart';

import 'core/api_client.dart';
import 'empty_state.dart';
import 'search.dart';
import 'theme.dart';
import 'city_prefs.dart';

/// Ids of places saved on this device.
final savedPlaces = ValueNotifier<Set<String>>({});
bool _loaded = false;

Future<void> loadSavedPlaces() async {
  if (_loaded) return;
  _loaded = true;
  try {
    savedPlaces.value = {
      ...await ApiClient.instance.readSavedPlaces(),
      ...savedPlaces.value
    };
  } catch (_) {
    // Saving still works for this visit.
  }
}

class SavePlaceButton extends StatefulWidget {
  final String id;
  const SavePlaceButton(this.id, {super.key});
  @override
  State<SavePlaceButton> createState() => _SavePlaceButtonState();
}

class _SavePlaceButtonState extends State<SavePlaceButton> {
  @override
  void initState() {
    super.initState();
    loadSavedPlaces();
  }

  Future<void> _toggle() async {
    final next = {...savedPlaces.value};
    final added = next.add(widget.id);
    if (!added) next.remove(widget.id);
    savedPlaces.value = next;
    final messenger = ScaffoldMessenger.of(context);
    var text = added ? tr('Saved. Find it in your profile.', 'சேமிக்கப்பட்டது. உங்கள் சுயவிவரத்தில் பார்க்கலாம்.') : tr('Removed from saved.', 'சேமிப்பிலிருந்து நீக்கப்பட்டது.');
    try {
      await ApiClient.instance.writeSavedPlaces(next);
    } catch (_) {
      text = 'Saved for this visit only. This browser blocks storage.';
    }
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Set<String>>(
        valueListenable: savedPlaces,
        builder: (_, saved, __) {
          final on = saved.contains(widget.id);
          return OutlinedButton.icon(
              onPressed: _toggle,
              icon: Icon(on ? Icons.bookmark_rounded : Icons.bookmark_border_rounded),
              label: Text(on ? 'Saved' : 'Save'));
        },
      );
}

class SavedPlacesScreen extends StatefulWidget {
  /// Turns a saved id into something to show, or null if it no longer exists.
  final SearchItem? Function(String id) find;
  const SavedPlacesScreen({super.key, required this.find});
  @override
  State<SavedPlacesScreen> createState() => _SavedPlacesScreenState();
}

class _SavedPlacesScreenState extends State<SavedPlacesScreen> {
  @override
  void initState() {
    super.initState();
    loadSavedPlaces();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: paint(Color(0xFFF6F4FA)),
        appBar: AppBar(title: Text(tr('Saved places', 'சேமித்த இடங்கள்'))),
        body: ValueListenableBuilder<Set<String>>(
          valueListenable: savedPlaces,
          builder: (_, saved, __) {
            final items = [
              for (final id in saved)
                if (widget.find(id) case final item?) item
            ];
            return ListView(padding: const EdgeInsets.all(12), children: [
              if (items.isEmpty)
                EmptyNote(
                    icon: Icons.bookmark_border_rounded,
                    title: tr('No saved places yet', 'சேமித்த இடங்கள் இன்னும் இல்லை'),
                    body: tr('Open a place and tap Save. It stays on this device.', 'ஓர் இடத்தைத் திறந்து சேமி என்பதைத் தொடவும். இது இந்தச் சாதனத்தில் இருக்கும்.'))
              else
                SearchResults(items),
            ]);
          },
        ),
      );
}
