import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'tourism_data.dart';
import 'ui/auth_prompt.dart';
import 'theme.dart';

const _lime = Color(0xFFC8FF4D);
const _night = Color(0xFF0B0A14);
const _muted = Color(0xFF5B5468);

/// Bumped after an approval or upload so open pages reload.
final _changed = ValueNotifier<int>(0);

/// Names of salons opened in this visit, for photo labels.
final salonNames = <String, String>{};

String _spotName(String id) {
  if (id.startsWith('salon:')) {
    return salonNames[id.substring(6)] ?? tr('Photo of a shop', 'கடையின் படம்');
  }
  if (id.startsWith('item:')) {
    return salonNames[id] ?? tr('Photo of an item', 'பொருளின் படம்');
  }
  for (final s in tourSpots) {
    if (s.id == id) return tr(s.name, spotInfo[id]?.ta ?? '');
  }
  if (id.startsWith('post:')) return tr('Photo on a post', 'பதிவின் படம்');
  if (id.startsWith('fest:')) {
    return salonNames[id] ?? tr('Photo of a festival', 'திருவிழாவின் படம்');
  }
  if (id.startsWith('event:')) return tr('Photo of an event', 'நிகழ்ச்சியின் படம்');
  if (id.startsWith('report:')) {
    return tr('Photo on a problem report', 'புகாரின் படம்');
  }
  return id;
}

void _say(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

String _errorText(Object e) => e is ApiException
    ? e.message
    : tr('Something went wrong. Try again.', 'பிழை ஏற்பட்டது. மீண்டும் முயலவும்.');

/// Opens the share screen, asking guests to sign in first.
Future<void> openSharePhoto(BuildContext context, {String? spotId}) async {
  if (ApiClient.instance.currentUser == null) {
    final ok = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const AuthSheet());
    if (ok != true || !context.mounted) return;
  }
  await Navigator.push(context,
      MaterialPageRoute(builder: (_) => SharePhotoScreen(spotId: spotId)));
}

class SharePhotoScreen extends StatefulWidget {
  final String? spotId;
  const SharePhotoScreen({super.key, this.spotId});
  @override
  State<SharePhotoScreen> createState() => _SharePhotoScreenState();
}

class _SharePhotoScreenState extends State<SharePhotoScreen> {
  final _caption = TextEditingController();
  late String? _spot = widget.spotId;
  Uint8List? _bytes;
  bool _own = false, _busy = false;
  late Future<List<CommunityPhoto>> _mine = _loadMine();

  Future<List<CommunityPhoto>> _loadMine() =>
      ApiClient.instance.getMySpotPhotos();

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    try {
      final f = await ImagePicker().pickImage(
          source: ImageSource.gallery, maxWidth: 2400, imageQuality: 88);
      if (f == null) return;
      final b = await f.readAsBytes();
      if (mounted) setState(() => _bytes = b);
    } catch (_) {
      if (mounted) {
        _say(context, tr('That photo could not be opened.', 'படத்தைத் திறக்க முடியவில்லை.'));
      }
    }
  }

  Future<void> _send() async {
    final spot = _spot, bytes = _bytes;
    if (bytes == null || spot == null || !_own) {
      _say(
          context,
          bytes == null
              ? tr('Choose a photo first.', 'முதலில் படத்தைத் தேர்ந்தெடுக்கவும்.')
              : spot == null
                  ? tr('Choose the place.', 'இடத்தைத் தேர்ந்தெடுக்கவும்.')
                  : tr('Confirm that you took this photo.', 'இது நீங்கள் எடுத்த படம் என உறுதி செய்யவும்.'));
      return;
    }
    setState(() => _busy = true);
    try {
      await ApiClient.instance.uploadSpotPhoto(
          spotId: spot, caption: _caption.text.trim(), bytes: bytes);
      if (!mounted) return;
      setState(() {
        _bytes = null;
        _own = false;
        _caption.clear();
        _mine = _loadMine();
      });
      _changed.value++;
      _say(context,
          tr('Photo sent. It appears after approval.', 'படம் அனுப்பப்பட்டது. ஒப்புதலுக்குப் பிறகு தோன்றும்.'));
    } catch (e) {
      if (mounted) _say(context, _errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(CommunityPhoto p) async {
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: Text(tr('Delete this photo?', 'படத்தை நீக்கவா?')),
              content: Text(tr('This cannot be undone.', 'இதைத் திரும்பப் பெற முடியாது.')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(tr('Keep photo', 'வைத்திரு'))),
                FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(tr('Delete photo', 'நீக்கு'))),
              ],
            ));
    if (ok != true) return;
    try {
      await ApiClient.instance.deleteSpotPhoto(p.id);
      _changed.value++;
      if (mounted) setState(() => _mine = _loadMine());
    } catch (e) {
      if (mounted) _say(context, _errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => Scaffold(
          backgroundColor: paint(Color(0xFFF6F4FA)),
          appBar: AppBar(
              title: Text(tr('Share your photo', 'உங்கள் படத்தைப் பகிர்க')),
              actions: const [
                Padding(
                    padding: EdgeInsets.only(right: 12),
                    child: Center(child: LangToggle()))
              ]),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                children: [
                  Material(
                    color: paint(Color(0xFFE6DFF6)),
                    borderRadius: BorderRadius.circular(26),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: _busy ? null : _pick,
                      child: SizedBox(
                        height: 260,
                        width: double.infinity,
                        child: _bytes != null
                            ? Image.memory(_bytes!, fit: BoxFit.cover)
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                    Icon(Icons.add_a_photo_rounded,
                                        size: 42, color: fore(Color(0xFF4C1D95))),
                                    const SizedBox(height: 10),
                                    Text(tr('Choose a photo', 'படத்தைத் தேர்ந்தெடுக்க'),
                                        style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800)),
                                  ]),
                      ),
                    ),
                  ),
                  if (_bytes != null)
                    TextButton(
                        onPressed: _busy ? null : _pick,
                        child: Text(tr('Choose a different photo', 'வேறு படத்தைத் தேர்வு செய்க'))),
                  const SizedBox(height: 14),
                  if (_spot?.contains(':') ?? false)
                    Text(_spotName(_spot!),
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w800))
                  else
                    DropdownButtonFormField<String>(
                      value: _spot,
                      isExpanded: true,
                      decoration: InputDecoration(
                          labelText: tr('Which place is this?', 'இது எந்த இடம்?')),
                      items: [
                        for (final s in tourSpots)
                          DropdownMenuItem(
                              value: s.id,
                              child: Text(_spotName(s.id),
                                  overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) => setState(() => _spot = v),
                    ),
                  const SizedBox(height: 12),
                  TextField(
                      controller: _caption,
                      maxLength: 200,
                      decoration: InputDecoration(
                          labelText: _spot?.startsWith('fest:') ?? false
                              ? tr('Which year, and what does it show?', 'எந்த ஆண்டு, என்ன காட்சி?')
                              : tr('Caption (optional)', 'விளக்கம் (விருப்பம்)'))),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _own,
                    onChanged: (v) => setState(() => _own = v ?? false),
                    title: Text(
                        tr('I took this photo, anyone recognisable in it agreed, and it can be shown here with my name.',
                            'இது நான் எடுத்த படம்; இதில் அடையாளம் தெரியும் நபர்கள் சம்மதித்துள்ளனர்; என் பெயருடன் இங்கே காட்டலாம்.'),
                        style: const TextStyle(fontSize: 13.5, height: 1.4)),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                      onPressed: _busy ? null : _send,
                      icon: _busy
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.send_rounded, size: 18),
                      label: Text(_busy
                          ? tr('Sending…', 'அனுப்பப்படுகிறது…')
                          : tr('Send for approval', 'ஒப்புதலுக்கு அனுப்பு'))),
                  const SizedBox(height: 8),
                  Text(
                      tr('We remove the location hidden inside the photo file.',
                          'படக் கோப்பில் மறைந்துள்ள இருப்பிடத் தகவல் நீக்கப்படும்.'),
                      style: TextStyle(fontSize: 12.5, color: fore(_muted))),
                  const SizedBox(height: 26),
                  Text(tr('My photos', 'என் படங்கள்'),
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  FutureBuilder<List<CommunityPhoto>>(
                    future: _mine,
                    builder: (context, snap) {
                      if (snap.hasError) return Text(_errorText(snap.error!));
                      final list = snap.data;
                      if (list == null) return const LinearProgressIndicator();
                      if (list.isEmpty) {
                        return Text(
                            tr('Photos you send appear here with their status.',
                                'நீங்கள் அனுப்பும் படங்களும் அவற்றின் நிலையும் இங்கே தோன்றும்.'),
                            style: TextStyle(color: fore(_muted)));
                      }
                      return Column(children: [
                        for (final p in list)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                                switch (p.status) {
                                  'approved' => Icons.check_circle_rounded,
                                  'rejected' => Icons.cancel_rounded,
                                  _ => Icons.schedule_rounded,
                                },
                                color: switch (p.status) {
                                  'approved' => const Color(0xFF15803D),
                                  'rejected' => const Color(0xFFDC2626),
                                  _ => const Color(0xFFB45309),
                                }),
                            title: Text(_spotName(p.spotId)),
                            subtitle: Text(switch (p.status) {
                              'approved' => tr('Approved. Everyone can see it.', 'ஏற்கப்பட்டது. அனைவரும் பார்க்கலாம்.'),
                              'rejected' =>
                                '${tr('Not approved', 'ஏற்கப்படவில்லை')}: ${p.reviewNote}',
                              _ => tr('Waiting for approval', 'ஒப்புதலுக்காகக் காத்திருக்கிறது'),
                            }),
                            trailing: IconButton(
                                tooltip: tr('Delete photo', 'நீக்கு'),
                                onPressed: () => _delete(p),
                                icon: const Icon(Icons.delete_outline_rounded)),
                          ),
                      ]);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

// ------------------------------------------------------------- moderation

/// Shown to moderators only.
class ReviewPhotosButton extends StatelessWidget {
  const ReviewPhotosButton({super.key});

  @override
  Widget build(BuildContext context) {
    if (!ApiClient.instance.canModerate) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
              backgroundColor: Colors.transparent,
              foregroundColor: Colors.white,
              side: BorderSide(color: brand(_lime))),
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const ReviewPhotosScreen())),
          icon: const Icon(Icons.fact_check_outlined, size: 18),
          label: Text(tr('Review photos', 'படங்களை ஆய்வு செய்க'))),
    );
  }
}

class ReviewPhotosScreen extends StatefulWidget {
  const ReviewPhotosScreen({super.key});
  @override
  State<ReviewPhotosScreen> createState() => _ReviewPhotosScreenState();
}

class _ReviewPhotosScreenState extends State<ReviewPhotosScreen> {
  late Future<List<List<CommunityPhoto>>> _data = _load();
  final _images = <String, Future<Uint8List>>{};
  String? _busy;

  Future<List<List<CommunityPhoto>>> _load() async => [
        await ApiClient.instance.getPendingSpotPhotos(),
        await ApiClient.instance.getSpotPhotos(),
      ];

  Future<void> _decide(CommunityPhoto p, bool approve) async {
    String? note;
    if (!approve) {
      note = await showDialog<String>(
          context: context,
          builder: (c) => SimpleDialog(
                title: Text(tr('Why not?', 'ஏன் இல்லை?')),
                children: [
                  for (final r in const [
                    'Not this place',
                    'Blurry or too dark',
                    'Shows people who may not have agreed',
                    'Not suitable for everyone',
                    'Looks copied from somewhere else',
                  ])
                    SimpleDialogOption(
                        onPressed: () => Navigator.pop(c, r),
                        child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Text(r))),
                ],
              ));
      if (note == null) return;
    }
    setState(() => _busy = p.id);
    try {
      await ApiClient.instance.decideSpotPhoto(p.id, approve, note);
      _changed.value++;
      if (mounted) {
        _say(context, approve ? tr('Approved. It is live now.', 'ஒப்புதல் அளிக்கப்பட்டது. இப்போது தெரிகிறது.') : 'Removed.');
      }
    } catch (e) {
      if (mounted) _say(context, _errorText(e));
    }
    if (mounted) {
      setState(() {
        _busy = null;
        _data = _load();
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: paint(Color(0xFFF6F4FA)),
        appBar: AppBar(title: Text(tr('Review photos', 'படங்களைச் சரிபார்'))),
        body: FutureBuilder<List<List<CommunityPhoto>>>(
          future: _data,
          builder: (context, snap) {
            if (snap.hasError) {
              return Center(child: Text(_errorText(snap.error!)));
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final waiting = snap.data![0], live = snap.data![1];
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                    children: [
                      Text(
                          waiting.isEmpty
                              ? tr('Nothing is waiting. New photos will appear here.', 'காத்திருப்பவை இல்லை. புதிய படங்கள் இங்கே தெரியும்.')
                              : '${waiting.length} waiting for you',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      for (final p in waiting) _card(p, true),
                      if (live.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(tr('Live now', 'இப்போது நேரலையில்'),
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        for (final p in live) _card(p, false),
                      ],
                    ]),
              ),
            );
          },
        ),
      );

  Widget _card(CommunityPhoto p, bool waiting) {
    final busy = _busy == p.id;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
          color: paint(Colors.white), borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          height: waiting ? 320 : 170,
          width: double.infinity,
          child: ColoredBox(
            color: _night,
            child: waiting
                ? FutureBuilder<Uint8List>(
                    future: _images[p.id] ??=
                        ApiClient.instance.getReviewImage(p.id),
                    builder: (_, s) => s.hasData
                        ? Image.memory(s.data!, fit: BoxFit.contain)
                        : Center(
                            child: s.hasError
                                ? Text(tr('Photo did not load', 'படம் ஏற்றப்படவில்லை'),
                                    style: TextStyle(color: Colors.white))
                                : const CircularProgressIndicator()))
                : Image.network(p.url(thumb: true), fit: BoxFit.cover),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_spotName(p.spotId),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text('By ${p.name}', style: TextStyle(color: fore(_muted))),
            if (p.caption.isNotEmpty) Text(p.caption),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (waiting)
                FilledButton(
                    onPressed: busy ? null : () => _decide(p, true),
                    child: Text(tr('Approve', 'ஒப்புதல்'))),
              OutlinedButton(
                  onPressed: busy ? null : () => _decide(p, false),
                  child: Text(waiting ? 'Reject' : 'Take down')),
            ]),
          ]),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- display

class _Tile extends StatelessWidget {
  final CommunityPhoto p;
  const _Tile(this.p);

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Photo of ${_spotName(p.spotId)} by ${p.name}',
        child: GestureDetector(
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  fullscreenDialog: true, builder: (_) => _Viewer(p))),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(fit: StackFit.expand, children: [
              const ColoredBox(color: Color(0xFF3B1D6E)),
              Image.network(p.url(thumb: true),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink()),
              Align(
                alignment: Alignment.bottomLeft,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(10, 18, 10, 9),
                  decoration: const BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x000B0A14), Color(0xE60B0A14)])),
                  child: Text('${_spotName(p.spotId)}\n${p.name}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          height: 1.35,
                          fontWeight: FontWeight.w700)),
                ),
              ),
            ]),
          ),
        ),
      );
}

class _Viewer extends StatelessWidget {
  final CommunityPhoto p;
  const _Viewer(this.p);

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(fit: StackFit.expand, children: [
            InteractiveViewer(
                maxScale: 5,
                child: Image.network(p.url(), fit: BoxFit.contain)),
            Positioned(
                top: 8,
                left: 8,
                child: IconButton.filledTonal(
                    tooltip: tr('Close', 'மூடு'),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded))),
            Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: Text(
                    '${_spotName(p.spotId)} · ${p.name}${p.caption.isEmpty ? '' : '\n${p.caption}'}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white, shadows: [Shadow(blurRadius: 6)]))),
          ]),
        ),
      );
}

/// Loads approved photos again whenever something changes.
class _PhotoLoader extends StatefulWidget {
  final String? spotId;
  final Widget Function(List<CommunityPhoto>) builder;
  const _PhotoLoader({this.spotId, required this.builder});
  @override
  State<_PhotoLoader> createState() => _PhotoLoaderState();
}

class _PhotoLoaderState extends State<_PhotoLoader> {
  List<CommunityPhoto> _list = const [];

  @override
  void initState() {
    super.initState();
    _changed.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _changed.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final l = await ApiClient.instance.getSpotPhotos(spotId: widget.spotId);
      if (mounted) setState(() => _list = l);
    } catch (_) {
      // The page still works without community photos.
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(_list);
}

class CommunityPhotoGrid extends StatelessWidget {
  const CommunityPhotoGrid({super.key});

  @override
  Widget build(BuildContext context) => _PhotoLoader(
        builder: (list) => list.isEmpty
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GridView.count(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount:
                      MediaQuery.sizeOf(context).width > 760 ? 4 : 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.1,
                  children: [for (final p in list.take(12)) _Tile(p)],
                ),
              ),
      );
}

class SpotCommunityPhotos extends StatelessWidget {
  final String spotId;
  const SpotCommunityPhotos(this.spotId, {super.key});

  @override
  Widget build(BuildContext context) => _PhotoLoader(
        spotId: spotId,
        builder: (list) =>
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Photos from our community', 'நம் மக்கள் எடுத்த படங்கள்'),
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          if (list.isEmpty)
            Text(
                tr('Been here? Be the first to share a photo.',
                    'இங்கு வந்துள்ளீர்களா? முதல் படத்தை நீங்களே பகிருங்கள்.'),
                style: TextStyle(color: fore(_muted)))
          else
            SizedBox(
              height: 170,
              child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) =>
                      SizedBox(width: 200, child: _Tile(list[i]))),
            ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
              onPressed: () => openSharePhoto(context, spotId: spotId),
              icon: const Icon(Icons.add_a_photo_outlined, size: 18),
              label: Text(tr('Share your photo', 'உங்கள் படத்தைப் பகிர்க'))),
        ]),
      );
}
