import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import 'core/api_client.dart';
import 'empty_state.dart';
import 'near_me.dart';
import 'spot_detail_screen.dart' show openLink;
import 'transit_data.dart';
import 'ui/auth_prompt.dart';

const _ink = Color(0xFF17121F);
const _muted = Color(0xFF5B5468);
const _lime = Color(0xFFC8FF4D);

/// Bumped after a post so the feed reloads.
final feedChanged = ValueNotifier<int>(0);

void _say(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

/// Sends the photo after its post or report exists. Returns a line to show.
Future<String> _sendPhoto(String target, String caption, Uint8List? bytes) async {
  if (bytes == null) return '';
  try {
    await ApiClient.instance.uploadSpotPhoto(
        spotId: target,
        caption: caption.length > 200 ? caption.substring(0, 200) : caption,
        bytes: bytes);
    return ' Your photo shows after a quick check.';
  } on ApiException catch (e) {
    return ' The photo was not sent: ${e.message}';
  }
}

/// Pick, preview and confirm one photo.
class PhotoBox extends StatelessWidget {
  final Uint8List? bytes;
  final bool confirmed, enabled;
  final void Function(Uint8List? bytes, bool confirmed) onChanged;
  const PhotoBox(
      {super.key,
      required this.bytes,
      required this.confirmed,
      required this.onChanged,
      this.enabled = true});

  Future<void> _pick(BuildContext context) async {
    try {
      final f = await ImagePicker().pickImage(
          source: ImageSource.gallery, maxWidth: 2400, imageQuality: 88);
      if (f != null) onChanged(await f.readAsBytes(), false);
    } catch (_) {
      if (context.mounted) _say(context, 'That photo could not be opened.');
    }
  }

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Material(
          color: const Color(0xFFE6DFF6),
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? () => _pick(context) : null,
            child: SizedBox(
              width: double.infinity,
              height: bytes == null ? 96 : 240,
              child: bytes != null
                  ? Image.memory(bytes!, fit: BoxFit.cover)
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                          Icon(Icons.add_a_photo_rounded,
                              size: 28, color: Color(0xFF4C1D95)),
                          SizedBox(width: 12),
                          Flexible(
                            child: Text('Add a photo (optional)',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800)),
                          ),
                        ]),
            ),
          ),
        ),
        if (bytes != null) ...[
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: confirmed,
            onChanged: enabled ? (v) => onChanged(bytes, v ?? false) : null,
            title: const Text(
                'I took this photo, and anyone recognisable in it agreed.',
                style: TextStyle(fontSize: 14, height: 1.4)),
          ),
          TextButton(
              onPressed: enabled ? () => onChanged(null, false) : null,
              child: const Text('Remove photo')),
        ],
      ]);
}

class _TownField extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const _TownField(this.value, this.onChanged);
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        value: value,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Nearest town'),
        items: [
          for (final t in transitTowns)
            DropdownMenuItem(value: t.name, child: Text(t.name)),
        ],
        onChanged: (v) => onChanged(v ?? value),
      );
}

Widget _busyOr(bool busy, String text) => busy
    ? const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(color: _lime, strokeWidth: 2))
    : Text(text);

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});
  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _caption = TextEditingController();
  String _category = 'Community', _town = transitTowns.first.name;
  Uint8List? _photo;
  bool _own = false, _busy = false;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _share() async {
    final body = _caption.text.trim();
    if (body.isEmpty) return _say(context, 'Write something first.');
    if (_photo != null && !_own) {
      return _say(context, 'Confirm that you took this photo.');
    }
    if (!await ensureSignedIn(context) || !mounted) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final post = await ApiClient.instance
          .createPost(body: body, category: _category, location: _town);
      final note = await _sendPhoto('post:${post['id']}', body, _photo);
      feedChanged.value++;
      messenger.showSnackBar(SnackBar(content: Text('Posted.$note')));
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF6F4FA),
        appBar: AppBar(title: const Text('New post')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                children: [
                  TextField(
                      controller: _caption,
                      minLines: 4,
                      maxLines: 8,
                      maxLength: 2000,
                      decoration: const InputDecoration(
                          hintText: 'What is happening near you?')),
                  const SizedBox(height: 8),
                  PhotoBox(
                      bytes: _photo,
                      confirmed: _own,
                      enabled: !_busy,
                      onChanged: (b, ok) => setState(() {
                            _photo = b;
                            _own = ok;
                          })),
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final c in const [
                      'Community',
                      'Tourism',
                      'Local news',
                      'Events'
                    ])
                      ChoiceChip(
                          label: Text(c),
                          selected: _category == c,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: _category == c
                                  ? _lime
                                  : const Color(0xFF4B4458)),
                          onSelected: (_) => setState(() => _category = c)),
                  ]),
                  const SizedBox(height: 14),
                  _TownField(_town, (v) => setState(() => _town = v)),
                  const SizedBox(height: 18),
                  FilledButton(
                      onPressed: _busy ? null : _share,
                      child: _busyOr(_busy, 'Post')),
                  const SizedBox(height: 10),
                  const Text(
                      'Your words show straight away. Photos show after a moderator checks them.',
                      style: TextStyle(
                          fontSize: 13, height: 1.45, color: _muted)),
                ]),
          ),
        ),
      );
}

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  static const _kinds = [
    ('Road damage', Icons.construction_rounded),
    ('Garbage', Icons.delete_outline_rounded),
    ('Water supply', Icons.water_drop_outlined),
    ('Drainage', Icons.water_damage_outlined),
    ('Electricity', Icons.bolt_rounded),
    ('Streetlight', Icons.lightbulb_outline_rounded),
    ('Public transport', Icons.directions_bus_outlined),
    ('Other', Icons.more_horiz_rounded),
  ];
  final _title = TextEditingController(), _what = TextEditingController();
  String _kind = 'Road damage', _town = transitTowns.first.name;
  LatLng? _pin;
  Uint8List? _photo;
  bool _own = false, _busy = false, _finding = false;

  @override
  void dispose() {
    _title.dispose();
    _what.dispose();
    super.dispose();
  }

  Future<void> _locate(bool on) async {
    if (!on) return setState(() => _pin = null);
    setState(() => _finding = true);
    final here = await findMe(context);
    if (mounted) {
      setState(() {
        _finding = false;
        _pin = here;
      });
    }
  }

  Future<void> _send() async {
    final title = _title.text.trim(), what = _what.text.trim();
    if (title.length < 5 || what.length < 10) {
      return _say(context,
          'Add a short title and at least 10 letters about the problem.');
    }
    if (_photo != null && !_own) {
      return _say(context, 'Confirm that you took this photo.');
    }
    if (!await ensureSignedIn(context) || !mounted) return;
    setState(() => _busy = true);
    try {
      final r = await ApiClient.instance.createComplaint(
          title: title,
          category: _kind,
          description: what,
          locality: _town,
          latitude: _pin?.latitude,
          longitude: _pin?.longitude);
      final note = await _sendPhoto('report:${r.id}', title, _photo);
      if (!mounted) return;
      await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
                title: const Text('Report sent'),
                content: Text(
                    'Reference ${r.reference}.$note\n\nThis is a community report in this app. It does not reach a government office by itself. For an official complaint, use the grievance desk.'),
                actions: [
                  FilledButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('See my reports')),
                ],
              ));
      if (mounted) {
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => const ReportsScreen(mine: true)));
      }
    } on ApiException catch (e) {
      if (mounted) _say(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF6F4FA),
        appBar: AppBar(title: const Text('Report a problem'), actions: [
          TextButton(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ReportsScreen())),
              child: const Text('All reports')),
        ]),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                children: [
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final k in _kinds)
                      ChoiceChip(
                          avatar: Icon(k.$2,
                              size: 17,
                              color: _kind == k.$1 ? _lime : _muted),
                          label: Text(k.$1),
                          selected: _kind == k.$1,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: _kind == k.$1
                                  ? _lime
                                  : const Color(0xFF4B4458)),
                          onSelected: (_) => setState(() => _kind = k.$1)),
                  ]),
                  const SizedBox(height: 16),
                  TextField(
                      controller: _title,
                      maxLength: 140,
                      decoration: const InputDecoration(
                          labelText: 'Short title',
                          hintText: 'Deep pothole near the school')),
                  const SizedBox(height: 6),
                  TextField(
                      controller: _what,
                      minLines: 3,
                      maxLines: 7,
                      decoration: const InputDecoration(
                          labelText: 'What is wrong, and exactly where?')),
                  const SizedBox(height: 14),
                  _TownField(_town, (v) => setState(() => _town = v)),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _pin != null,
                    onChanged: _finding || _busy ? null : _locate,
                    title: Text(
                        _finding ? 'Finding you…' : 'I am at the problem now',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: const Text(
                        'Adds a public map pin where you are standing. Leave it off if you are at home.'),
                  ),
                  const SizedBox(height: 6),
                  PhotoBox(
                      bytes: _photo,
                      confirmed: _own,
                      enabled: !_busy,
                      onChanged: (b, ok) => setState(() {
                            _photo = b;
                            _own = ok;
                          })),
                  const SizedBox(height: 18),
                  FilledButton(
                      onPressed: _busy ? null : _send,
                      child: _busyOr(_busy, 'Send report')),
                  const SizedBox(height: 10),
                  const Text(
                      'Everyone can read reports, without your name. Do not write phone numbers or names. In danger, call 112.',
                      style: TextStyle(
                          fontSize: 13, height: 1.45, color: _muted)),
                ]),
          ),
        ),
      );
}

/// Problems people reported, newest first.
class ReportsScreen extends StatefulWidget {
  final bool mine;
  const ReportsScreen({super.key, this.mine = false});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late bool _mine = widget.mine;
  late Future<List<Report>> _data = _load();

  Future<List<Report>> _load() => ApiClient.instance.getReports(mine: _mine);

  static String _status(String s) => switch (s) {
        'submitted' => 'Sent',
        'awaiting_review' => 'Being checked',
        'verified' => 'Checked',
        'assigned' => 'Assigned',
        'in_progress' => 'Work started',
        'resolved' => 'Fixed',
        'closed' => 'Closed',
        'rejected' => 'Not accepted',
        'duplicate' => 'Already reported',
        'reopened' => 'Opened again',
        _ => 'More details needed',
      };

  Future<void> _switch(bool mine) async {
    if (mine && !await ensureSignedIn(context)) return;
    if (mounted) {
      setState(() {
        _mine = mine;
        _data = _load();
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF6F4FA),
        appBar: AppBar(title: const Text('Problem reports')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(padding: const EdgeInsets.all(12), children: [
              Wrap(spacing: 8, children: [
                for (final t in const [(false, 'Everyone'), (true, 'Mine')])
                  ChoiceChip(
                      label: Text(t.$2),
                      selected: _mine == t.$1,
                      showCheckmark: false,
                      labelStyle: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _mine == t.$1
                              ? _lime
                              : const Color(0xFF4B4458)),
                      onSelected: (_) => _switch(t.$1)),
              ]),
              FutureBuilder<List<Report>>(
                future: _data,
                builder: (context, s) {
                  if (s.hasError) {
                    return EmptyNote(
                        icon: Icons.wifi_off_rounded,
                        title: 'Reports did not load',
                        body: 'Check your connection and try again.',
                        actions: [
                          ('Try again', () => setState(() => _data = _load()))
                        ]);
                  }
                  if (s.connectionState != ConnectionState.done) {
                    return const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()));
                  }
                  if (s.data!.isEmpty) {
                    return EmptyNote(
                        icon: Icons.task_alt_rounded,
                        title: _mine
                            ? 'You have not reported anything'
                            : 'No reports yet',
                        body: 'See a pothole or a broken streetlight? Report it.');
                  }
                  return Column(
                      children: [for (final r in s.data!) _card(r)]);
                },
              ),
            ]),
          ),
        ),
      );

  Widget _card(Report r) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 10),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(22)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (r.photoUrl != null)
            Image.network(r.photoUrl!,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink()),
          Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.title,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800, color: _ink)),
              const SizedBox(height: 3),
              Text('${_status(r.status)} · ${r.category} · ${r.locality}',
                  style: const TextStyle(fontSize: 13, color: _muted)),
              const SizedBox(height: 8),
              Text(r.description,
                  style: const TextStyle(fontSize: 14, height: 1.45)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                    child: Text(r.reference,
                        style: const TextStyle(fontSize: 12.5, color: _muted))),
                if (r.latitude != null && r.longitude != null)
                  TextButton.icon(
                      onPressed: () => openLink(
                          'https://www.google.com/maps/search/?api=1&query=${r.latitude},${r.longitude}'),
                      icon: const Icon(Icons.location_on_rounded, size: 18),
                      label: const Text('Map')),
              ]),
            ]),
          ),
        ]),
      );
}
