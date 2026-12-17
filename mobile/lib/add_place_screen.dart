import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'core/api_client.dart';

const placeCategoryChoices = [
  'Places',
  'Shops',
  'Markets',
  'Schools',
  'Colleges',
  'Hospitals',
  'Offices',
  'Restaurants',
  'Banks',
  'Worship',
  'Transport',
  'Hotels',
];

/// Lets a signed-in person suggest a place. It stays hidden until an admin approves it.
class AddPlaceScreen extends StatefulWidget {
  const AddPlaceScreen({super.key});

  @override
  State<AddPlaceScreen> createState() => _AddPlaceScreenState();
}

class _AddPlaceScreenState extends State<AddPlaceScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _locality = TextEditingController(text: 'Nagercoil');
  final _summary = TextEditingController();
  final _phone = TextEditingController();
  final _hours = TextEditingController();
  final _website = TextEditingController();
  final _video = TextEditingController();
  String _category = 'Shops';
  LatLng? _picked;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _locality,
      _summary,
      _phone,
      _hours,
      _website,
      _video
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _httpsOrEmpty(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty || text.startsWith('https://')) return null;
    return 'Link must start with https://';
  }

  String? _optional(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_picked == null) {
      setState(() => _error = 'Tap the map to mark the exact spot.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!await ApiClient.instance.hasSession()) {
        throw const ApiException('Please sign in to add a place.');
      }
      await ApiClient.instance.submitPlace(
        name: _name.text,
        category: _category,
        locality: _locality.text,
        summary: _summary.text,
        latitude: _picked!.latitude,
        longitude: _picked!.longitude,
        phone: _optional(_phone),
        hours: _optional(_hours),
        website: _optional(_website),
        videoUrl: _optional(_video),
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Thank you!'),
          content: const Text(
              'Your place was sent for review. It will appear on the map once an admin approves it.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'))
          ],
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Add a place')),
        body: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (v) => (v ?? '').trim().length < 2
                    ? 'Enter the place name'
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  for (final item in placeCategoryChoices)
                    DropdownMenuItem(value: item, child: Text(item))
                ],
                onChanged: (value) =>
                    setState(() => _category = value ?? _category),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _locality,
                decoration:
                    const InputDecoration(labelText: 'Area / town'),
                validator: (v) =>
                    (v ?? '').trim().length < 2 ? 'Enter the area' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _summary,
                maxLines: 3,
                maxLength: 600,
                decoration: const InputDecoration(
                    labelText: 'What is it? (at least 10 characters)'),
                validator: (v) => (v ?? '').trim().length < 10
                    ? 'Add a short description'
                    : null,
              ),
              const SizedBox(height: 8),
              const Text('Tap the map to mark the exact spot',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SizedBox(
                height: 240,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: const LatLng(8.1833, 77.4119),
                      initialZoom: 12,
                      minZoom: 8,
                      maxZoom: 18,
                      onTap: (_, point) => setState(() => _picked = point),
                    ),
                    children: [
                      TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.nammakumari.app'),
                      if (_picked != null)
                        MarkerLayer(markers: [
                          Marker(
                            point: _picked!,
                            width: 40,
                            height: 40,
                            child: const Icon(Icons.location_on,
                                color: Colors.redAccent, size: 40),
                          ),
                        ]),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration:
                    const InputDecoration(labelText: 'Phone (optional)'),
                validator: (v) {
                  final text = (v ?? '').trim();
                  if (text.isEmpty) return null;
                  return RegExp(r'^[0-9+()\-\s]{6,25}$').hasMatch(text)
                      ? null
                      : 'Enter a valid phone number';
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _hours,
                decoration: const InputDecoration(
                    labelText: 'Opening hours (optional)',
                    hintText: 'Mon-Sat 9am-8pm'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _website,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                    labelText: 'Website (optional, https://)'),
                validator: _httpsOrEmpty,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _video,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                    labelText: 'Video link (optional, https://)'),
                validator: _httpsOrEmpty,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!,
                    style: const TextStyle(color: Colors.redAccent)),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy ? null : _submit,
                icon: _busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send),
                label: const Text('Send for review'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      );
}
