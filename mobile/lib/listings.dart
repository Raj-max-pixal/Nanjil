// Jobs and rentals that people post themselves. A moderator checks each one
// before it shows, and it drops off after 60 days.
import 'package:flutter/material.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'salons.dart' show SalonBox, SalonPage, salonError, salonMuted, saySalon;
import 'theme.dart';
import 'ui/auth_prompt.dart';

TextStyle get _small => TextStyle(fontSize: 12.5, color: fore(salonMuted), height: 1.4);

/// Opens the form, after sign-in.
Future<void> postListing(BuildContext context, {required bool job}) async {
  if (!await ensureSignedIn(context) || !context.mounted) return;
  await Navigator.push(context, MaterialPageRoute(builder: (_) => PostListingScreen(job: job)));
}

class PostListingScreen extends StatefulWidget {
  final bool job;
  const PostListingScreen({super.key, required this.job});
  @override
  State<PostListingScreen> createState() => _PostListingScreenState();
}

class _PostListingScreenState extends State<PostListingScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _company = TextEditingController();
  final _locality = TextEditingController();
  final _money = TextEditingController();
  final _about = TextEditingController();
  final _phone = TextEditingController();
  late String _type = widget.job ? 'Jobs' : 'Homes';
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_title, _company, _locality, _money, _about, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ApiClient.instance.postListing(job: widget.job, fields: {
        'title': _title.text.trim(),
        'locality': _locality.text.trim(),
        'phone': _phone.text.trim(),
        if (widget.job) ...{
          'company': _company.text.trim(),
          'category': _type,
          'pay': _money.text.trim(),
          'description': _about.text.trim(),
        } else ...{
          'rental_type': _type,
          'price': _money.text.trim(),
          'details': _about.text.trim(),
        },
      });
      if (!mounted) return;
      saySalon(context, tr('Sent. It shows after we check it.', 'அனுப்பப்பட்டது. சரிபார்த்த பின் தெரியும்.'));
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        saySalon(context, salonError(e));
      }
    }
  }

  Widget _field(TextEditingController c, String label, {int min = 2, int max = 100, int lines = 1, TextInputType? keys}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: c,
          maxLength: max,
          minLines: lines,
          maxLines: lines == 1 ? 1 : 6,
          keyboardType: keys,
          decoration: InputDecoration(labelText: label, counterText: ''),
          validator: (v) => (v ?? '').trim().length < min ? tr('Please fill this in', 'இதை நிரப்பவும்') : null,
        ),
      );

  @override
  Widget build(BuildContext context) => SalonPage(
        title: widget.job ? tr('Post a job', 'வேலை பதிவிடு') : tr('List a place for rent', 'வாடகைக்கு இடம் பதிவிடு'),
        children: [
          Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Wrap(spacing: 8, children: [
                for (final t in widget.job ? const ['Jobs', 'Part-time', 'Services'] : const ['Homes', 'PG', 'Shops'])
                  ChoiceChip(label: Text(t), selected: _type == t, onSelected: (_) => setState(() => _type = t)),
              ]),
              const SizedBox(height: 12),
              _field(_title, widget.job ? tr('Job title', 'வேலையின் பெயர்') : tr('Title, for example 2 room house', 'தலைப்பு'), min: 4, max: 140),
              if (widget.job) _field(_company, tr('Shop or company name', 'கடை / நிறுவனப் பெயர்'), max: 140),
              _field(_locality, tr('Area', 'பகுதி')),
              _field(_money, widget.job ? tr('Pay, for example ₹400 a day', 'சம்பளம்') : tr('Rent, for example ₹6,000 a month', 'வாடகை'), max: 80),
              _field(_about, tr('Details', 'விவரங்கள்'), min: 10, max: 1200, lines: 3),
              _field(_phone, tr('Phone number people can call', 'அழைக்க வேண்டிய எண்'), min: 10, max: 20, keys: TextInputType.phone),
              Text(tr('Everyone can see this number once your post is approved.', 'ஒப்புதலுக்குப் பின் இந்த எண் அனைவருக்கும் தெரியும்.'), style: _small),
              const SizedBox(height: 12),
              FilledButton(onPressed: _busy ? null : _send, child: Text(tr('Send for checking', 'சரிபார்க்க அனுப்பு'))),
            ]),
          ),
        ],
      );
}

class MyListingsScreen extends StatefulWidget {
  const MyListingsScreen({super.key});
  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen> {
  List<Map<String, dynamic>>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await ApiClient.instance.myListings();
      if (mounted) {
        setState(() {
          _items = items;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = salonError(e));
    }
  }

  Future<void> _remove(Map<String, dynamic> item) async {
    try {
      await ApiClient.instance.removeListing('${item['kind']}', '${item['id']}');
      await _load();
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
  }

  String _state(Object? status) => switch (status) {
        'approved' => tr('Live', 'வெளியானது'),
        'rejected' => tr('Not approved', 'ஏற்கப்படவில்லை'),
        _ => tr('Waiting to be checked', 'சரிபார்க்கக் காத்திருக்கிறது'),
      };

  @override
  Widget build(BuildContext context) => SalonPage(
        title: tr('My posts', 'என் பதிவுகள்'),
        onRefresh: _load,
        children: [
          if (_error != null) SalonBox(child: Text(_error!)),
          if (_items == null && _error == null) const Center(child: CircularProgressIndicator()),
          if (_items != null && _items!.isEmpty) Text(tr('You have not posted any jobs or rentals.', 'நீங்கள் இன்னும் எதுவும் பதிவிடவில்லை.'), style: _small),
          for (final item in _items ?? const <Map<String, dynamic>>[])
            ListTile(
              title: Text('${item['title']}', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${item['locality']} · ${_state(item['status'])}'),
              trailing: IconButton(tooltip: tr('Remove', 'நீக்கு'), onPressed: () => _remove(item), icon: const Icon(Icons.delete_outline_rounded)),
            ),
        ],
      );
}
