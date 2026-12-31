// Private messages between friends, and a map of the friends who chose to show
// where they are. Friends are two accounts that follow each other.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'main.dart' show KumariPlace, PlaceDetailScreen, kumariPlaces;
import 'near_me.dart';
import 'profiles.dart';
import 'salons.dart' show SalonBox, SalonPage, salonError, salonMuted, saySalon;
import 'theme.dart';
import 'ui/auth_prompt.dart';

TextStyle get _small => TextStyle(fontSize: 12.5, color: fore(salonMuted), height: 1.4);

List<Map<String, dynamic>> _list(Object? v) => [for (final x in (v as List? ?? const [])) x as Map<String, dynamic>];

String _clock(Object? iso) {
  final t = DateTime.tryParse('$iso')?.toLocal();
  return t == null ? '' : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

void _open(BuildContext context, Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

/// The list of chats, after sign-in.
Future<void> openMessages(BuildContext context) async {
  if (!await ensureSignedIn(context) || !context.mounted) return;
  await Navigator.push(context, MaterialPageRoute(builder: (_) => const FriendsScreen()));
}

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});
  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final _name = TextEditingController();
  List<Map<String, dynamic>>? _friends;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await ApiClient.instance.getFriends();
      if (mounted) {
        setState(() {
          _friends = _list(data['friends']);
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = salonError(e));
    }
  }

  Future<void> _find() async {
    final name = _name.text.trim();
    if (name.isEmpty || !await ensureSignedIn(context) || !mounted) return;
    try {
      final person = await ApiClient.instance.findPerson(name);
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => UserProfileScreen('${person['id']}')));
      if (mounted) await _load();
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
  }

  @override
  Widget build(BuildContext context) => SalonPage(
        title: tr('Messages', 'செய்திகள்'),
        onRefresh: _load,
        children: [
          FilledButton.icon(
              onPressed: () => _open(context, const FriendsMapScreen()),
              icon: const Icon(Icons.map_rounded),
              label: Text(tr('Friends and places map', 'நண்பர்கள், இடங்கள் வரைபடம்'))),
          const SizedBox(height: 12),
          TextField(
              controller: _name,
              onSubmitted: (_) => _find(),
              decoration: InputDecoration(
                  labelText: tr('Add a friend by username', 'பயனர்பெயரால் நண்பரைச் சேர்'),
                  prefixText: '@',
                  suffixIcon: IconButton(tooltip: tr('Find', 'தேடு'), onPressed: _find, icon: const Icon(Icons.search_rounded)))),
          const SizedBox(height: 6),
          Text(tr('When you both follow each other, you can message and, if you choose, see each other on the map.', 'இருவரும் ஒருவரையொருவர் பின்தொடர்ந்தால் செய்தி அனுப்பலாம்; விரும்பினால் வரைபடத்தில் பார்க்கலாம்.'), style: _small),
          const SizedBox(height: 14),
          if (_error != null) SalonBox(child: Text(_error!)),
          if (_friends == null && _error == null) const Center(child: CircularProgressIndicator()),
          if (_friends != null && _friends!.isEmpty) Text(tr('No friends yet.', 'இன்னும் நண்பர்கள் இல்லை.'), style: _small),
          TextButton(onPressed: () => _open(context, const BlockedScreen()), child: Text(tr('People you blocked', 'நீங்கள் தடுத்தவர்கள்'))),
          for (final f in _friends ?? const <Map<String, dynamic>>[])
            ListTile(
              leading: Avatar('${(f['user'] as Map)['name']}', null),
              title: Text('${(f['user'] as Map)['name']}', style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${f['last'] ?? '@${(f['user'] as Map)['username']}'}', maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: (f['unread'] as int? ?? 0) > 0 ? CircleAvatar(radius: 12, child: Text('${f['unread']}', style: const TextStyle(fontSize: 11))) : null,
              onTap: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen('${(f['user'] as Map)['id']}', '${(f['user'] as Map)['name']}')));
                if (mounted) await _load();
              },
            ),
        ],
      );
}

/// Asks first, then blocks. True when the person is now blocked.
Future<bool> blockPerson(BuildContext context, String userId, String name) async {
  final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
            title: Text(tr('Block $name?', '$name-ஐத் தடுக்கவா?')),
            content: Text(tr('They will not be able to follow or message you.', 'அவர் உங்களைப் பின்தொடரவோ செய்தி அனுப்பவோ முடியாது.')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Cancel', 'ரத்து'))),
              FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Block', 'தடு'))),
            ],
          ));
  if (yes != true) return false;
  try {
    await ApiClient.instance.setBlocked(userId, true);
    if (context.mounted) saySalon(context, tr('Blocked.', 'தடுக்கப்பட்டார்.'));
    return true;
  } catch (e) {
    if (context.mounted) saySalon(context, salonError(e));
    return false;
  }
}

class BlockedScreen extends StatefulWidget {
  const BlockedScreen({super.key});
  @override
  State<BlockedScreen> createState() => _BlockedScreenState();
}

class _BlockedScreenState extends State<BlockedScreen> {
  List<Map<String, dynamic>>? _people;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final people = await ApiClient.instance.getBlocked();
      if (mounted) {
        setState(() {
          _people = people;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = salonError(e));
    }
  }

  Future<void> _unblock(String id) async {
    try {
      await ApiClient.instance.setBlocked(id, false);
      await _load();
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
  }

  @override
  Widget build(BuildContext context) => SalonPage(
        title: tr('People you blocked', 'நீங்கள் தடுத்தவர்கள்'),
        children: [
          if (_error != null) SalonBox(child: Text(_error!)),
          if (_people == null && _error == null) const Center(child: CircularProgressIndicator()),
          if (_people != null && _people!.isEmpty) Text(tr('You have not blocked anyone.', 'நீங்கள் யாரையும் தடுக்கவில்லை.'), style: _small),
          for (final p in _people ?? const <Map<String, dynamic>>[])
            ListTile(
              leading: Avatar('${p['name']}', null),
              title: Text('${p['name']}'),
              subtitle: Text('@${p['username']}'),
              trailing: TextButton(onPressed: () => _unblock('${p['id']}'), child: Text(tr('Unblock', 'தடை நீக்கு'))),
            ),
        ],
      );
}

class ChatScreen extends StatefulWidget {
  final String userId, name;
  const ChatScreen(this.userId, this.name, {super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  List<Map<String, dynamic>>? _messages;
  String? _error;
  Timer? _timer;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final messages = await ApiClient.instance.getChat(widget.userId);
      if (mounted) {
        setState(() {
          _messages = messages;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = salonError(e));
    }
  }

  Future<void> _send({LatLng? at}) async {
    final body = _text.text.trim();
    if (_sending || (body.isEmpty && at == null)) return;
    setState(() => _sending = true);
    try {
      await ApiClient.instance.sendChat(widget.userId, at == null ? body : '', lat: at?.latitude, lng: at?.longitude);
      if (at == null) _text.clear();
      await _load();
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendPlace() async {
    final here = await findMe(context);
    if (here != null && mounted) await _send(at: here);
  }

  Widget _bubble(Map<String, dynamic> m) {
    final mine = m['mine'] == true;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 300),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: mine ? paint(const Color(0xFFEDE7FA)) : paint(Colors.white), borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if ('${m['body']}'.isNotEmpty) Text('${m['body']}', style: const TextStyle(fontSize: 14.5)),
          if (m['lat'] != null)
            TextButton.icon(
                onPressed: () => launchUrl(Uri.parse('https://www.google.com/maps/search/?api=1&query=${m['lat']},${m['lng']}'), mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.location_on_rounded),
                label: Text(mine ? tr('Where I was', 'நான் இருந்த இடம்') : tr('See where they are', 'இருக்கும் இடத்தைப் பார்'))),
          Text(_clock(m['sent_at']), style: _small),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.name), actions: [
          IconButton(
              tooltip: tr('Block', 'தடு'),
              icon: const Icon(Icons.block_rounded),
              onPressed: () async {
                if (await blockPerson(context, widget.userId, widget.name) && context.mounted) Navigator.pop(context);
              }),
        ]),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(children: [
              Expanded(
                child: _messages == null
                    ? Center(child: _error == null ? const CircularProgressIndicator() : Text(_error!))
                    : ListView(reverse: true, padding: const EdgeInsets.all(14), children: [for (final m in _messages!.reversed) _bubble(m)]),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                  child: Row(children: [
                    IconButton(tooltip: tr('Send where I am', 'என் இருப்பிடத்தை அனுப்பு'), onPressed: _sending ? null : _sendPlace, icon: const Icon(Icons.share_location_rounded)),
                    Expanded(child: TextField(controller: _text, maxLength: 500, minLines: 1, maxLines: 4, onSubmitted: (_) => _send(), decoration: InputDecoration(hintText: tr('Message', 'செய்தி'), counterText: ''))),
                    IconButton(tooltip: tr('Send', 'அனுப்பு'), onPressed: _sending ? null : _send, icon: const Icon(Icons.send_rounded)),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      );
}

class FriendsMapScreen extends StatefulWidget {
  const FriendsMapScreen({super.key});
  @override
  State<FriendsMapScreen> createState() => _FriendsMapScreenState();
}

class _FriendsMapScreenState extends State<FriendsMapScreen> {
  static const _town = LatLng(8.1833, 77.4119);
  final _map = MapController();
  final _going = TextEditingController();
  List<Map<String, dynamic>> _friends = const [];
  LatLng? _me;
  bool _sharing = false, _places = false, _busy = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 45), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _going.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await ApiClient.instance.getFriends();
      if (mounted) {
        setState(() {
          _friends = _list(data['friends']);
          _sharing = data['sharing'] == true;
        });
      }
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
  }

  Future<void> _tick() async {
    if (_sharing) await _sendMine();
    if (mounted) await _load();
  }

  Future<void> _sendMine() async {
    final here = await findMe(context);
    if (here == null || !mounted || !_sharing) return;
    setState(() => _me = here);
    try {
      await ApiClient.instance.showMe(here.latitude, here.longitude, _going.text.trim());
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
  }

  Future<void> _share(bool on) async {
    if (_busy || !await ensureSignedIn(context) || !mounted) return;
    setState(() {
      _busy = true;
      _sharing = on;
    });
    try {
      if (on) {
        await _sendMine();
        if (_me == null) _sharing = false;
        if (_me != null) _map.move(_me!, 15);
      } else {
        await ApiClient.instance.hideMe();
      }
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _around() async {
    final here = _me ?? await findMe(context);
    if (here == null || !mounted) return;
    setState(() {
      _me = here;
      _places = true;
    });
    _map.move(here, 15);
  }

  /// The places closest to me, or to the middle of town before I am found.
  List<KumariPlace> get _near {
    final from = _me ?? _town;
    const d = Distance();
    final all = kumariPlaces.where((p) => p.point != null).toList()..sort((a, b) => d(from, a.point!).compareTo(d(from, b.point!)));
    return all.take(30).toList();
  }

  String _away(LatLng to) {
    final m = const Distance()(_me!, to);
    return m < 1000 ? '${m.round()} m' : '${(m / 1000).toStringAsFixed(1)} km';
  }

  Widget _pin(IconData icon, String label, Color colour) => Column(mainAxisSize: MainAxisSize.min, children: [
        CircleAvatar(radius: 17, backgroundColor: colour, child: Icon(icon, size: 19, color: Colors.white)),
        // Map labels sit on a light map, so they keep their own colours.
        Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF17121F)))),
      ]);

  @override
  Widget build(BuildContext context) {
    final shown = [for (final f in _friends) if (f['lat'] != null) f];
    LatLng at(Map<String, dynamic> f) => LatLng((f['lat'] as num).toDouble(), (f['lng'] as num).toDouble());
    return Scaffold(
      appBar: AppBar(title: Text(tr('Friends map', 'நண்பர்கள் வரைபடம்'))),
      body: Column(children: [
        SwitchListTile(
            value: _sharing,
            onChanged: _busy ? null : _share,
            title: Text(_sharing ? tr('Friends can see you', 'நண்பர்கள் உங்களைக் காணலாம்') : tr('You are hidden', 'நீங்கள் மறைந்துள்ளீர்கள்')),
            subtitle: Text(tr('Only people you both follow. Your place disappears an hour after you leave this map.', 'இருவரும் பின்தொடர்பவர்கள் மட்டும். வரைபடத்தை விட்ட ஒரு மணி நேரத்தில் மறையும்.'), style: _small)),
        if (_sharing)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
                controller: _going,
                maxLength: 60,
                onSubmitted: (_) => _sendMine(),
                decoration: InputDecoration(
                    labelText: tr('Where are you going? (optional)', 'எங்கே செல்கிறீர்கள்?'),
                    counterText: '',
                    suffixIcon: IconButton(tooltip: tr('Show friends', 'நண்பர்களுக்குக் காட்டு'), onPressed: _sendMine, icon: const Icon(Icons.send_rounded)))),
          ),
        if (shown.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(children: [
              // Nearest first, once we know where the viewer is.
              for (final f in [...shown]..sort((a, b) => _me == null ? 0 : const Distance()(_me!, at(a)).compareTo(const Distance()(_me!, at(b)))))
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ActionChip(
                      onPressed: () => _map.move(at(f), 15),
                      label: Text([
                        '${(f['user'] as Map)['name']}',
                        if (_me != null) _away(at(f)),
                        if ('${f['going_to'] ?? ''}'.isNotEmpty) '${tr('to', 'செல்வது')} ${f['going_to']}',
                      ].join(' · '))),
                ),
            ]),
          ),
        Expanded(
          child: FlutterMap(
            mapController: _map,
            options: const MapOptions(initialCenter: _town, initialZoom: 12, minZoom: 7, maxZoom: 18),
            children: [
              TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'in.nammakumari.app'),
              MarkerLayer(markers: [
                if (_places)
                  for (final p in _near)
                    Marker(
                        point: p.point!,
                        width: 130,
                        height: 58,
                        child: GestureDetector(onTap: () => _open(context, PlaceDetailScreen(place: p)), child: _pin(p.icon, p.name, const Color(0xFF0F766E)))),
                if (_me != null) Marker(point: _me!, width: 80, height: 58, child: _pin(Icons.my_location_rounded, tr('You', 'நீங்கள்'), const Color(0xFF2563EB))),
                for (final f in shown)
                  Marker(
                      point: at(f),
                      width: 130,
                      height: 58,
                      child: GestureDetector(
                          onTap: () => _open(context, ChatScreen('${(f['user'] as Map)['id']}', '${(f['user'] as Map)['name']}')),
                          child: _pin(Icons.person_rounded, '${(f['user'] as Map)['name']}${_me == null ? '' : ' · ${_away(at(f))}'}', const Color(0xFFDB2777)))),
              ]),
              RichAttributionWidget(attributions: [TextSourceAttribution('OpenStreetMap contributors', onTap: () => launchUrl(Uri.parse('https://www.openstreetmap.org/copyright')))]),
            ],
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
              FilledButton.icon(onPressed: _around, icon: const Icon(Icons.near_me_rounded), label: Text(tr('Places near me', 'அருகிலுள்ள இடங்கள்'))),
              if (_places) OutlinedButton(onPressed: () => setState(() => _places = false), child: Text(tr('Hide places', 'இடங்களை மறை'))),
              OutlinedButton(onPressed: () => _open(context, const FriendsScreen()), child: Text(tr('Messages', 'செய்திகள்'))),
            ]),
          ),
        ),
      ]),
    );
  }
}
