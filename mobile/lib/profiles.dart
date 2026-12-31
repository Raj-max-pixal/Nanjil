import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'city_prefs.dart';
import 'tamil_labels.dart';
import 'core/api_client.dart';
import 'friends.dart' show ChatScreen, blockPerson;
import 'salons.dart' show SalonBox, SalonPage, salonError, salonMuted, saySalon;
import 'ui/auth_prompt.dart';
import 'spot_detail_screen.dart' show openLink;
import 'theme.dart';

TextStyle get _small => TextStyle(fontSize: 13.5, height: 1.45, color: fore(salonMuted));
const _government = {'official', 'government_employee', 'representative'};

/// Blue for government officials, yellow for people who promote Nagercoil.
class Tick extends StatelessWidget {
  final String badge;
  final double size;
  const Tick(this.badge, {super.key, this.size = 16});

  static Color? colorOf(String badge) => _government.contains(badge)
      ? const Color(0xFF1D9BF0)
      : badge == 'creator'
          ? const Color(0xFFF5B301)
          : null;

  @override
  Widget build(BuildContext context) {
    final color = colorOf(badge);
    if (color == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Tooltip(
        message: _government.contains(badge) ? tr('Verified government account', 'சரிபார்க்கப்பட்ட அரசுக் கணக்கு') : tr('Verified promoter', 'சரிபார்க்கப்பட்ட விளம்பரதாரர்'),
        child: Icon(Icons.verified, color: color, size: size),
      ),
    );
  }
}

class Avatar extends StatelessWidget {
  final String name;
  final String? url;
  final double size;
  const Avatar(this.name, this.url, {super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();
    final back = brand(const Color(0xFF7C3AED));
    final dark = ThemeData.estimateBrightnessForColor(back) == Brightness.dark;
    final plain = CircleAvatar(
        radius: size / 2,
        backgroundColor: back,
        child: Text(letter, style: TextStyle(color: dark ? Colors.white : const Color(0xFF17121F), fontSize: size * .4, fontWeight: FontWeight.w900)));
    if (url == null) return plain;
    return ClipOval(child: Image.network(url!, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, __, ___) => plain));
  }
}

/// Picture, numbers, name, tick and bio, the way a social profile reads.
class ProfileTop extends StatelessWidget {
  final Map<String, dynamic> profile;
  const ProfileTop(this.profile, {super.key});

  Widget _count(BuildContext context, String key, String label, [VoidCallback? onTap]) => Expanded(
        child: InkWell(
          onTap: onTap,
          child: Column(children: [
            Text('${profile[key]}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: fore(salonMuted))),
          ]),
        ),
      );

  Future<void> _people(BuildContext context, String which, String title) async {
    if (!await ensureSignedIn(context) || !context.mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => PeopleScreen('${(profile['user'] as Map)['id']}', which, title)));
  }

  @override
  Widget build(BuildContext context) {
    final user = profile['user'] as Map<String, dynamic>;
    final badge = user['badge'] as String? ?? 'citizen';
    final bio = profile['bio'] as String? ?? '';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Avatar('${user['name']}', ApiClient.absolute(profile['avatar_url'] as String?), size: 80),
        const SizedBox(width: 10),
        _count(context, 'posts', tr('Posts', 'பதிவுகள்')),
        _count(context, 'followers', tr('Followers', 'பின்தொடர்வோர்'), () => _people(context, 'followers', tr('Followers', 'பின்தொடர்வோர்'))),
        _count(context, 'following', tr('Following', 'பின்தொடர்பவை'), () => _people(context, 'following', tr('Following', 'பின்தொடர்பவை'))),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Flexible(child: Text('${user['name']}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900))),
        Tick(badge, size: 18),
      ]),
      Text('@${user['username']} · ${user['locality']}', style: _small),
      if (bio.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(bio, style: const TextStyle(fontSize: 14.5, height: 1.4))),
      TextButton.icon(
          onPressed: () => showProfileCode(context, '${user['id']}', '${user['username']}'),
          icon: const Icon(Icons.qr_code_2_rounded, size: 18),
          label: Text(tr('Share profile', 'சுயவிவரத்தைப் பகிர்'))),
    ]);
  }
}

/// A link and a QR code that open this profile on the website.
Future<void> showProfileCode(BuildContext context, String userId, String username) {
  final link = 'https://namma-kumari-web-2kf8.onrender.com/?go=person-$userId';
  return showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
            title: Text('@$username'),
            content: SizedBox(
              width: 240,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(color: Colors.white, padding: const EdgeInsets.all(8), child: QrImageView(data: link, size: 200)),
                const SizedBox(height: 8),
                Text(tr('Scan to open this profile.', 'ஸ்கேன் செய்து திறக்கவும்.')),
              ]),
            ),
            actions: [
              TextButton(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: link));
                    if (c.mounted) saySalon(c, tr('Link copied', 'இணைப்பு நகலெடுக்கப்பட்டது'));
                  },
                  child: Text(tr('Copy link', 'இணைப்பை நகலெடு'))),
              TextButton(onPressed: () => openLink('https://wa.me/?text=${Uri.encodeComponent(link)}'), child: const Text('WhatsApp')),
              TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Close', 'மூடு'))),
            ],
          ));
}

/// Three squares to a row. Posts without a picture show their words.
class PostGrid extends StatelessWidget {
  final List<PostSummary> posts;
  const PostGrid(this.posts, {super.key});

  @override
  Widget build(BuildContext context) => GridView.count(
        crossAxisCount: 3,
        mainAxisSpacing: 3,
        crossAxisSpacing: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (final p in posts)
            Material(
              color: paint(Color(0xFFEDE7FA)),
              child: InkWell(
                onTap: () => showModalBottomSheet(context: context, isScrollControlled: true, showDragHandle: true, builder: (_) => _PostSheet(p)),
                child: p.imageUrl != null
                    ? Image.network(p.imageUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported_rounded))
                    : Padding(
                        padding: const EdgeInsets.all(8),
                        child: Center(child: Text(p.body, maxLines: 5, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)))),
              ),
            ),
        ],
      );
}

class _PostSheet extends StatefulWidget {
  final PostSummary post;
  const _PostSheet(this.post);
  @override
  State<_PostSheet> createState() => _PostSheetState();
}

class _PostSheetState extends State<_PostSheet> {
  late bool _liked = widget.post.likedByViewer;
  late int _likes = widget.post.likes;

  Future<void> _like() async {
    if (!await ensureSignedIn(context) || !mounted) return;
    try {
      final r = await ApiClient.instance.toggleLike(widget.post.id);
      if (mounted) {
        setState(() {
          _liked = r.active;
          _likes = r.count;
        });
      }
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.post;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Flexible(child: Text(p.authorName, style: const TextStyle(fontWeight: FontWeight.w900))), Tick(p.badge)]),
          Text('${p.category} · ${p.location ?? p.authorLocality}', style: _small),
          const SizedBox(height: 10),
          if (p.imageUrl != null) ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.network(p.imageUrl!, errorBuilder: (_, __, ___) => const SizedBox.shrink())),
          const SizedBox(height: 10),
          Text(p.body, style: const TextStyle(fontSize: 15, height: 1.45)),
          Row(children: [
            IconButton(tooltip: tr('Like', 'விருப்பம்'), onPressed: _like, icon: Icon(_liked ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: _liked ? Colors.red : null)),
            Text('$_likes'),
            const SizedBox(width: 16),
            const Icon(Icons.mode_comment_outlined, size: 20),
            const SizedBox(width: 6),
            Text('${p.comments}'),
          ]),
        ]),
      ),
    );
  }
}

class UserProfileScreen extends StatefulWidget {
  final String userId;
  const UserProfileScreen(this.userId, {super.key});
  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  Map<String, dynamic>? _profile;
  List<PostSummary> _posts = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final profile = await ApiClient.instance.publicProfile(widget.userId);
      final posts = await ApiClient.instance.postsBy(widget.userId);
      if (mounted) {
        setState(() {
          _profile = profile;
          _posts = posts;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = salonError(e));
    }
  }

  Future<void> _follow() async {
    if (!await ensureSignedIn(context) || !mounted) return;
    try {
      await ApiClient.instance.toggleFollow(widget.userId);
      await _load();
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
  }

  @override
  Widget build(BuildContext context) => SalonPage(
        title: tr('Profile', 'சுயவிவரம்'),
        children: [
          if (_error != null) SalonBox(child: Text(_error!)),
          if (_profile == null && _error == null) const Center(child: CircularProgressIndicator()),
          if (_profile != null) ...[
            ProfileTop(_profile!),
            const SizedBox(height: 12),
            if (_profile!['mine'] != true)
              SizedBox(
                width: double.infinity,
                child: FilledButton(onPressed: _follow, child: Text(_profile!['followed_by_viewer'] == true ? tr('Following', 'பின்தொடர்கிறீர்கள்') : tr('Follow', 'பின்தொடர்'))),
              ),
            if (_profile!['mine'] != true && _profile!['followed_by_viewer'] == true)
              TextButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(widget.userId, '${(_profile!['user'] as Map)['name']}'))),
                  icon: const Icon(Icons.chat_bubble_outline_rounded),
                  label: Text(tr('Message', 'செய்தி அனுப்பு'))),
            if (_profile!['mine'] != true)
              TextButton.icon(
                  onPressed: () async {
                    if (!await ensureSignedIn(context) || !context.mounted) return;
                    if (await blockPerson(context, widget.userId, '${(_profile!['user'] as Map)['name']}') && mounted) await _load();
                  },
                  icon: const Icon(Icons.block_rounded),
                  label: Text(tr('Block', 'தடு'))),
            const SizedBox(height: 12),
            if (_posts.isEmpty) Text(tr('No posts yet.', 'இன்னும் பதிவுகள் இல்லை.'), style: _small) else PostGrid(_posts),
          ],
        ],
      );
}

class PeopleScreen extends StatelessWidget {
  final String userId, which, title;
  const PeopleScreen(this.userId, this.which, this.title, {super.key});

  @override
  Widget build(BuildContext context) => SalonPage(
        title: title,
        children: [
          FutureBuilder<List<Map<String, dynamic>>>(
            future: ApiClient.instance.peopleOf(userId, which),
            builder: (context, s) {
              if (s.hasError) return Text(salonError(s.error!));
              if (!s.hasData) return const Center(child: CircularProgressIndicator());
              if (s.data!.isEmpty) return Text(tr('Nobody yet.', 'இன்னும் யாரும் இல்லை.'), style: _small);
              return Column(children: [
                for (final u in s.data!)
                  ListTile(
                    leading: Avatar('${u['name']}', null),
                    title: Row(children: [Flexible(child: Text('${u['name']}')), Tick('${u['badge']}')]),
                    subtitle: Text('@${u['username']}'),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => UserProfileScreen('${u['id']}'))),
                  ),
              ]);
            },
          ),
        ],
      );
}

/// The top of your own profile, with bio and picture changes.
class MyProfileTop extends StatefulWidget {
  final String userId;
  const MyProfileTop(this.userId, {super.key});
  @override
  State<MyProfileTop> createState() => _MyProfileTopState();
}

class _MyProfileTopState extends State<MyProfileTop> {
  late Future<Map<String, dynamic>> _profile = ApiClient.instance.publicProfile(widget.userId);

  void _reload() => setState(() => _profile = ApiClient.instance.publicProfile(widget.userId));

  Future<void> _bio(String now) async {
    final text = TextEditingController(text: now);
    final save = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: Text(tr('Bio', 'என்னைப் பற்றி')),
              content: TextField(controller: text, maxLength: 160, maxLines: 3),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Cancel', 'ரத்து'))),
                FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Save', 'சேமி'))),
              ],
            ));
    if (save != true || !mounted) return;
    try {
      await ApiClient.instance.setBio(text.text);
      if (mounted) _reload();
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
  }

  Future<void> _picture() async {
    try {
      final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 88);
      if (f == null || !mounted) return;
      final bytes = await f.readAsBytes();
      if (!mounted) return;
      final ok = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
                title: Text(tr('Use this picture?', 'இந்தப் படத்தைப் பயன்படுத்தவா?')),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(height: 180, child: Image.memory(bytes, fit: BoxFit.cover)),
                  const SizedBox(height: 8),
                  Text(tr('I took this photo or it is of me. It shows after a quick check.', 'இது நான் எடுத்தது அல்லது என் படம். சரிபார்த்த பின் தெரியும்.')),
                ]),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Cancel', 'ரத்து'))),
                  FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Send', 'அனுப்பு'))),
                ],
              ));
      if (ok != true) return;
      await ApiClient.instance.uploadSpotPhoto(spotId: 'avatar:${widget.userId}', caption: 'Profile picture', bytes: bytes);
      if (mounted) saySalon(context, tr('Sent. Your picture shows after a quick check.', 'அனுப்பப்பட்டது. சரிபார்த்த பின் தெரியும்.'));
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
        future: _profile,
        builder: (context, s) {
          if (s.hasError) {
            return Row(children: [
              Expanded(child: Text(tr('Your numbers did not load.', 'உங்கள் எண்ணிக்கைகள் ஏற்றப்படவில்லை.'))),
              TextButton(onPressed: _reload, child: Text(tr('Try again', 'மீண்டும் முயல்க'))),
            ]);
          }
          if (!s.hasData) return const LinearProgressIndicator();
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ProfileTop(s.data!),
            Wrap(spacing: 8, children: [
              TextButton.icon(onPressed: _picture, icon: const Icon(Icons.add_a_photo_rounded, size: 18), label: Text(tr('Change picture', 'படம் மாற்று'))),
              TextButton.icon(onPressed: () => _bio(s.data!['bio'] as String? ?? ''), icon: const Icon(Icons.edit_rounded, size: 18), label: Text(tr('Edit bio', 'விவரம் திருத்து'))),
            ]),
          ]);
        },
      );
}

const _tickKinds = {
  'official': 'Government official (blue tick)',
  'creator': 'Influencer promoting Nagercoil (yellow tick)',
};

class GetTickScreen extends StatefulWidget {
  const GetTickScreen({super.key});
  @override
  State<GetTickScreen> createState() => _GetTickScreenState();
}

class _GetTickScreenState extends State<GetTickScreen> {
  String _badge = 'creator';
  final _office = TextEditingController(), _note = TextEditingController();
  bool _busy = false;
  late Future<List<Map<String, dynamic>>> _mine = ApiClient.instance.myTickRequests();

  @override
  void dispose() {
    _office.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_note.text.trim().length < 20) return saySalon(context, tr('Write at least 20 letters about who you are.', 'உங்களைப் பற்றி குறைந்தது 20 எழுத்துகள் எழுதவும்.'));
    setState(() => _busy = true);
    try {
      await ApiClient.instance.requestTick(_badge, _office.text, _note.text);
      _note.clear();
      _mine = ApiClient.instance.myTickRequests();
      if (mounted) saySalon(context, tr('Sent for checking.', 'சரிபார்ப்புக்கு அனுப்பப்பட்டது.'));
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => SalonPage(
        title: tr('Get a tick', 'சரிபார்ப்புக் குறி'),
        children: [
          Text(tr('A tick is given only after we check who you are.', 'நீங்கள் யார் என்று சரிபார்த்த பிறகே குறி வழங்கப்படும்.'), style: _small),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
              value: _badge,
              isExpanded: true,
              items: [for (final k in _tickKinds.entries) DropdownMenuItem(value: k.key, child: Text(tx(k.value)))],
              onChanged: (v) => setState(() => _badge = v ?? _badge)),
          TextField(controller: _office, maxLength: 160, decoration: InputDecoration(labelText: tr('Office or page name', 'அலுவலகம் அல்லது பக்கத்தின் பெயர்'))),
          TextField(
              controller: _note,
              maxLength: 2000,
              maxLines: 4,
              decoration: InputDecoration(labelText: tr('How can we check? Official email or public page link', 'எப்படிச் சரிபார்ப்பது? அலுவல் மின்னஞ்சல் அல்லது பக்க இணைப்பு'))),
          FilledButton(onPressed: _busy ? null : _send, child: Text(tr('Send request', 'கோரிக்கை அனுப்பு'))),
          const SizedBox(height: 12),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _mine,
            builder: (_, s) => Column(children: [
              for (final r in s.data ?? const <Map<String, dynamic>>[])
                SalonBox(child: Text('${tx(_tickKinds[r['badge']] ?? '${r['badge']}')}: ${r['status']}${r['review_note'] == null ? '' : '\n${r['review_note']}'}')),
            ]),
          ),
        ],
      );
}

class ReviewTicksScreen extends StatefulWidget {
  const ReviewTicksScreen({super.key});
  @override
  State<ReviewTicksScreen> createState() => _ReviewTicksScreenState();
}

class _ReviewTicksScreenState extends State<ReviewTicksScreen> {
  late Future<List<Map<String, dynamic>>> _waiting = ApiClient.instance.tickRequestsToCheck();

  Future<void> _decide(String id, bool approve) async {
    try {
      await ApiClient.instance.decideTick(id, approve, approve ? '' : tr('We could not confirm who you are.', 'நீங்கள் யார் என்பதை உறுதி செய்ய முடியவில்லை.'));
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
    if (mounted) setState(() => _waiting = ApiClient.instance.tickRequestsToCheck());
  }

  @override
  Widget build(BuildContext context) => SalonPage(
        title: tr('Review ticks', 'குறி கோரிக்கைகள்'),
        children: [
          Text(tr('Check through the office or the public page yourself before approving. A wrong tick lets someone pose as an official.',
              'ஒப்புதல் தரும் முன் அலுவலகம் அல்லது பொதுப் பக்கம் வழியாக நீங்களே சரிபார்க்கவும்.'), style: _small),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _waiting,
            builder: (_, s) {
              if (s.hasError) return Text(salonError(s.error!));
              if (!s.hasData) return const LinearProgressIndicator();
              if (s.data!.isEmpty) return Text(tr('Nothing waiting.', 'எதுவும் இல்லை.'), style: _small);
              return Column(children: [
                for (final r in s.data!)
                  SalonBox(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${r['full_name']} (@${r['username']})', style: const TextStyle(fontWeight: FontWeight.w900)),
                      Text('${tx(_tickKinds[r['badge']] ?? '${r['badge']}')}'),
                      if (r['organisation'] != null) Text('${r['organisation']}'),
                      SelectableText('${r['evidence_note']}', style: _small),
                      Wrap(spacing: 8, children: [
                        FilledButton(onPressed: () => _decide('${r['id']}', true), child: Text(tr('Approve', 'ஒப்புதல்'))),
                        OutlinedButton(onPressed: () => _decide('${r['id']}', false), child: Text(tr('Reject', 'நிராகரி'))),
                      ]),
                    ]),
                  ),
              ]);
            },
          ),
        ],
      );
}
