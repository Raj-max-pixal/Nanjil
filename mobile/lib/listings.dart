// Jobs and rentals that people post themselves. A moderator checks each one
// before it shows, and it drops off after 60 days.
import 'package:flutter/material.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'spot_detail_screen.dart' show openLink;
import 'salons.dart' show SalonBox, SalonPage, salonError, salonMuted, saySalon;
import 'theme.dart';
import 'ui/auth_prompt.dart';

TextStyle get _small => TextStyle(fontSize: 12.5, color: fore(salonMuted), height: 1.4);

/// Opens the form, after sign-in.
Future<void> postListing(BuildContext context, {required bool job}) async {
  if (!await ensureSignedIn(context) || !context.mounted) return;
  await Navigator.push(context, MaterialPageRoute(builder: (_) => PostListingScreen(job: job)));
}

/// Sends a phone number and a short note to the person who posted the job.
Future<void> applyForJob(BuildContext context, String jobId, String title) async {
  if (!await ensureSignedIn(context) || !context.mounted) return;
  final phone = TextEditingController();
  final note = TextEditingController();
  final send = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
            title: Text(title),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: phone, keyboardType: TextInputType.phone, maxLength: 20, decoration: InputDecoration(labelText: tr('Your phone number', 'உங்கள் எண்'))),
              TextField(controller: note, maxLength: 500, maxLines: 3, decoration: InputDecoration(labelText: tr('About you (optional)', 'உங்களைப் பற்றி'))),
              Text(tr('Only the person who posted this job sees these.', 'பதிவிட்டவர் மட்டுமே இதைப் பார்ப்பார்.'), style: _small),
            ]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Cancel', 'ரத்து'))),
              FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Apply', 'விண்ணப்பி'))),
            ],
          ));
  if (send != true || !context.mounted) return;
  try {
    await ApiClient.instance.applyToJob(jobId, phone.text.trim(), note.text.trim());
    if (context.mounted) saySalon(context, tr('Applied. See the answer under My posts.', 'விண்ணப்பிக்கப்பட்டது.'));
  } catch (e) {
    if (context.mounted) saySalon(context, salonError(e));
  }
}

/// Who applied to my jobs, and where my own applications stand.
class ApplicationsScreen extends StatefulWidget {
  const ApplicationsScreen({super.key});
  @override
  State<ApplicationsScreen> createState() => _ApplicationsScreenState();
}

class _ApplicationsScreenState extends State<ApplicationsScreen> {
  List<Map<String, dynamic>>? _received, _mine;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final received = await ApiClient.instance.applications(received: true);
      final mine = await ApiClient.instance.applications(received: false);
      if (mounted) {
        setState(() {
          _received = received;
          _mine = mine;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = salonError(e));
    }
  }

  Future<void> _answer(Map<String, dynamic> a, String status) async {
    try {
      await ApiClient.instance.answerApplication('${a['job_id']}', '${a['user_id']}', status);
      await _load();
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
  }

  String _state(Object? status) => switch (status) {
        'selected' => tr('Selected', 'தேர்வு'),
        'declined' => tr('Not selected', 'தேர்வாகவில்லை'),
        _ => tr('Sent', 'அனுப்பப்பட்டது'),
      };

  Widget _title(String text) => Padding(padding: const EdgeInsets.only(top: 8, bottom: 4), child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)));

  @override
  Widget build(BuildContext context) => SalonPage(
        title: tr('Job applications', 'விண்ணப்பங்கள்'),
        onRefresh: _load,
        children: [
          if (_error != null) SalonBox(child: Text(_error!)),
          if (_received == null && _error == null) const Center(child: CircularProgressIndicator()),
          if (_received != null) ...[
            _title(tr('People who applied to your jobs', 'உங்கள் வேலைக்கு விண்ணப்பித்தவர்கள்')),
            if (_received!.isEmpty) Text(tr('Nobody yet.', 'இன்னும் யாரும் இல்லை.'), style: _small),
            for (final a in _received!)
              SalonBox(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${a['name']} · ${a['job_title']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  if ('${a['note']}'.isNotEmpty) Text('${a['note']}'),
                  Text(_state(a['status']), style: _small),
                  Wrap(spacing: 8, children: [
                    TextButton.icon(onPressed: () => openLink('tel:${a['phone']}'), icon: const Icon(Icons.call_rounded), label: Text('${a['phone']}')),
                    TextButton(onPressed: () => _answer(a, 'selected'), child: Text(tr('Select', 'தேர்வு செய்'))),
                    TextButton(onPressed: () => _answer(a, 'declined'), child: Text(tr('Decline', 'நிராகரி'))),
                  ]),
                ]),
              ),
            _title(tr('Your applications', 'உங்கள் விண்ணப்பங்கள்')),
            if (_mine!.isEmpty) Text(tr('You have not applied to any job.', 'நீங்கள் விண்ணப்பிக்கவில்லை.'), style: _small),
            for (final a in _mine!) ListTile(title: Text('${a['job_title']}'), subtitle: Text(_state(a['status']))),
          ],
        ],
      );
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
          TextButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ApplicationsScreen())),
              icon: const Icon(Icons.how_to_reg_rounded),
              label: Text(tr('Job applications', 'விண்ணப்பங்கள்'))),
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
