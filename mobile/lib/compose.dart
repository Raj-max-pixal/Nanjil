import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'near_me.dart';
import 'outbox.dart';
import 'problems.dart';
import 'transit_data.dart';
import 'ui/auth_prompt.dart';
import 'theme.dart';

const _muted = Color(0xFF5B5468);
const _lime = Color(0xFFC8FF4D);

/// Bumped after a post so the feed reloads.
final feedChanged = ValueNotifier<int>(0);

void _say(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

/// Sends the photo after its post or report exists. Returns a line to show.
Future<String> sendPhoto(String target, String caption, Uint8List? bytes) async {
  if (bytes == null) return '';
  try {
    await ApiClient.instance.uploadSpotPhoto(
        spotId: target,
        caption: caption.length > 200 ? caption.substring(0, 200) : caption,
        bytes: bytes);
    return tr(' Your photo shows after a quick check.', ' சரிபார்த்த பிறகு உங்கள் படம் தெரியும்.');
  } on ApiException catch (e) {
    return tr(' The photo was not sent: ${e.message}', ' படம் அனுப்பப்படவில்லை: ${e.message}');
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
      if (context.mounted) _say(context, tr('That photo could not be opened.', 'அந்தப் படத்தைத் திறக்க முடியவில்லை.'));
    }
  }

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Material(
          color: paint(Color(0xFFE6DFF6)),
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? () => _pick(context) : null,
            child: SizedBox(
              width: double.infinity,
              height: bytes == null ? 96 : 240,
              child: bytes != null
                  ? Image.memory(bytes!, fit: BoxFit.cover)
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                          Icon(Icons.add_a_photo_rounded,
                              size: 28, color: fore(Color(0xFF4C1D95))),
                          SizedBox(width: 12),
                          Flexible(
                            child: Text(tr('Add a photo (optional)', 'படம் சேர் (விருப்பம்)'),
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
            title: Text(
                tr('I took this photo, and anyone recognisable in it agreed.', 'இந்தப் படத்தை நானே எடுத்தேன்; இதில் அடையாளம் தெரிபவர்கள் சம்மதித்தனர்.'),
                style: TextStyle(fontSize: 14, height: 1.4)),
          ),
          TextButton(
              onPressed: enabled ? () => onChanged(null, false) : null,
              child: Text(tr('Remove photo', 'படத்தை நீக்கு'))),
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
        decoration: InputDecoration(labelText: tr('Nearest town', 'அருகிலுள்ள ஊர்')),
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
    if (body.isEmpty) return _say(context, tr('Write something first.', 'முதலில் ஏதாவது எழுதுங்கள்.'));
    if (_photo != null && !_own) {
      return _say(context, tr('Confirm that you took this photo.', 'இந்தப் படத்தை நீங்கள் எடுத்ததை உறுதி செய்யுங்கள்.'));
    }
    if (!await ensureSignedIn(context) || !mounted) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final post = await ApiClient.instance
          .createPost(body: body, category: _category, location: _town);
      final note = await sendPhoto('post:${post['id']}', body, _photo);
      feedChanged.value++;
      messenger.showSnackBar(SnackBar(content: Text(tr('Posted.$note', 'பதிவானது.$note'))));
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: paint(Color(0xFFF6F4FA)),
        appBar: AppBar(title: Text(tr('New post', 'புதிய பதிவு'))),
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
                      decoration: InputDecoration(
                          hintText: tr('What is happening near you?', 'உங்கள் அருகில் என்ன நடக்கிறது?'))),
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
                                  : fore(Color(0xFF4B4458))),
                          onSelected: (_) => setState(() => _category = c)),
                  ]),
                  const SizedBox(height: 14),
                  _TownField(_town, (v) => setState(() => _town = v)),
                  const SizedBox(height: 18),
                  FilledButton(
                      onPressed: _busy ? null : _share,
                      child: _busyOr(_busy, 'Post')),
                  const SizedBox(height: 10),
                  Text(
                      tr('Your words show straight away. Photos show after a moderator checks them.', 'உங்கள் எழுத்து உடனே தெரியும். படங்கள் சரிபார்த்த பிறகு தெரியும்.'),
                      style: TextStyle(
                          fontSize: 13, height: 1.45, color: fore(_muted))),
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
  final _title = TextEditingController(), _what = TextEditingController();
  String _kind = 'Road damage', _town = transitTowns.first.name;
  LatLng? _pin;
  Uint8List? _photo;
  bool _own = false, _busy = false, _finding = false, _named = false;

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
          tr('Add a short title and at least 10 letters about the problem.',
              'சிறு தலைப்பும், பிரச்சனை பற்றி குறைந்தது 10 எழுத்துகளும் எழுதவும்.'));
    }
    if (_photo != null && !_own) {
      return _say(context, tr('Confirm that you took this photo.', 'இந்தப் படத்தை நீங்கள் எடுத்ததை உறுதி செய்யுங்கள்.'));
    }
    if (!await ensureSignedIn(context) || !mounted) return;
    setState(() => _busy = true);
    // Saved on the device first: closing the app during a slow send loses nothing.
    Map<String, dynamic>? held;
    try {
      held = await keepReport({'title': title, 'category': _kind, 'description': what, 'locality': _town,
        'show_name': _named, 'latitude': _pin?.latitude, 'longitude': _pin?.longitude});
    } catch (_) {
      // Sending still goes ahead; the message below says if nothing was saved.
    }
    Future<void> forget() async {
      if (held == null) return;
      try {
        await dropReport(held);
      } catch (_) {
        // It stays in the list, where the person can remove it.
      }
    }

    try {
      final r = await ApiClient.instance.createComplaint(
          title: title,
          category: _kind,
          description: what,
          locality: _town,
          showName: _named,
          latitude: _pin?.latitude,
          longitude: _pin?.longitude);
      await forget();
      final note = await sendPhoto('report:${r.id}', title, _photo);
      if (!mounted) return;
      await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
                title: Text(tr('Posted for everyone', 'அனைவருக்கும் பதிவானது')),
                content: Text(tr(
                    'Reference ${r.reference}.$note\n\nShare it so more people can say "Me too". It does not reach a government office by itself; the next page helps you file it officially too.',
                    'எண் ${r.reference}.$note\n\nமற்றவர்களும் "எனக்கும்" சொல்லப் பகிருங்கள். இது அரசு அலுவலகத்துக்குத் தானாகச் செல்லாது; அடுத்த பக்கத்தில் அதற்கான வழி உள்ளது.')),
                actions: [
                  FilledButton(
                      onPressed: () => Navigator.pop(c),
                      child: Text(tr('See my post', 'என் பதிவைப் பார்'))),
                ],
              ));
      if (mounted) {
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => ProblemScreen(r.id)));
      }
    } on ApiException catch (e) {
      if (!neverArrived(e)) {
        await forget();
        if (mounted) _say(context, e.message);
      } else if (held == null) {
        if (mounted) {
          _say(context, tr('No connection, and this phone could not save it. Keep this screen open and try again.',
              'இணைப்பு இல்லை, சேமிக்கவும் முடியவில்லை. இந்தத் திரையை மூடாமல் மீண்டும் முயலவும்.'));
        }
      } else {
        if (mounted) {
          _say(context, tr('No connection. Saved here; tap "Send now" on City problems later.${_photo != null ? ' Add the photo after sending.' : ''}',
              'இணைப்பு இல்லை. சேமிக்கப்பட்டது; பின்னர் "இப்போது அனுப்பு" தட்டவும்.'));
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ProblemsScreen()));
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
      valueListenable: tamilOn, builder: (context, _, __) => _form(context));

  Widget _form(BuildContext context) => Scaffold(
        backgroundColor: paint(Color(0xFFF6F4FA)),
        appBar: AppBar(title: Text(tr('Post a problem', 'பிரச்சனையைப் பதிவிடு')), actions: [
          const Center(child: LangToggle()),
          TextButton(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ProblemsScreen())),
              child: Text(tr('See all', 'அனைத்தும்'))),
        ]),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                children: [
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final k in problemKinds.entries)
                      ChoiceChip(
                          avatar: Icon(k.value.$2,
                              size: 17,
                              color: _kind == k.key ? _lime : fore(_muted)),
                          label: Text(problemKind(k.key)),
                          selected: _kind == k.key,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: _kind == k.key
                                  ? _lime
                                  : fore(Color(0xFF4B4458))),
                          onSelected: (_) => setState(() => _kind = k.key)),
                  ]),
                  const SizedBox(height: 16),
                  TextField(
                      controller: _title,
                      maxLength: 140,
                      decoration: InputDecoration(
                          labelText: tr('Short title', 'சிறு தலைப்பு'),
                          hintText: tr('Deep pothole near the school', 'பள்ளி அருகே ஆழமான பள்ளம்'))),
                  const SizedBox(height: 6),
                  TextField(
                      controller: _what,
                      minLines: 3,
                      maxLines: 7,
                      decoration: InputDecoration(
                          labelText: tr('What is wrong, and exactly where?', 'என்ன பிரச்சனை, எங்கே?'))),
                  const SizedBox(height: 14),
                  _TownField(_town, (v) => setState(() => _town = v)),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _pin != null,
                    onChanged: _finding || _busy ? null : _locate,
                    title: Text(
                        _finding
                            ? tr('Finding you…', 'இடம் தேடுகிறது…')
                            : tr('I am at the problem now', 'நான் இப்போது அந்த இடத்தில் இருக்கிறேன்'),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(tr(
                        'Adds a public map pin where you are standing. Leave it off if you are at home.',
                        'நீங்கள் நிற்கும் இடம் வரைபடத்தில் பொதுவாகத் தெரியும். வீட்டில் இருந்தால் அணைத்து வைக்கவும்.')),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _named,
                    onChanged: _busy ? null : (v) => setState(() => _named = v),
                    title: Text(tr('Show my name on this post', 'பதிவில் என் பெயரைக் காட்டு'),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(tr('Off means people see the problem, not who posted it. Your comments always show your name.',
                        'அணைத்தால் யார் பதிவிட்டார் எனத் தெரியாது. உங்கள் கருத்துகளில் பெயர் தெரியும்.')),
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
                      child: _busyOr(_busy, tr('Post for everyone to see', 'அனைவரும் பார்க்கப் பதிவிடு'))),
                  const SizedBox(height: 10),
                  Text(
                      tr('Everyone can read this. Write about the problem, not about private people. Leave out phone numbers. In danger, call 112.',
                          'இதை அனைவரும் படிக்கலாம். பிரச்சனையைப் பற்றி மட்டும் எழுதவும்; தனிநபர் பெயர், தொலைபேசி எண் வேண்டாம். ஆபத்தில் 112 அழைக்கவும்.'),
                      style: TextStyle(
                          fontSize: 13, height: 1.45, color: fore(_muted))),
                ]),
          ),
        ),
      );
}
