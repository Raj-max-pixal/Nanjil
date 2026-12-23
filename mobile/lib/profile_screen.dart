import 'package:flutter/material.dart';

import 'charity.dart';
import 'city_prefs.dart';
import 'board.dart';
import 'compose.dart';
import 'delete_account.dart';
import 'documents.dart';
import 'community_photos.dart';
import 'core/api_client.dart';
import 'main.dart';
import 'events.dart';
import 'problems.dart';
import 'salon_booking.dart';
import 'salon_owner.dart';
import 'saved_places.dart';
import 'ui/auth_prompt.dart';

const _violet = Color(0xFF7C3AED);
const _muted = Color(0xFF5B5468);

String _initials(String name) => name
    .split(' ')
    .where((p) => p.isNotEmpty)
    .take(2)
    .map((p) => p.characters.first.toUpperCase())
    .join();

/// The signed-in person's initials, or a person icon for guests.
class UserDot extends StatelessWidget {
  final double size;
  const UserDot({super.key, this.size = 38});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<SessionUser?>(
        valueListenable: ApiClient.instance.userChanges,
        builder: (_, user, __) => Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient:
                  LinearGradient(colors: [_violet, Color(0xFFD6336C)])),
          child: user == null
              ? Icon(Icons.person_rounded, color: Colors.white, size: size * .55)
              : Text(_initials(user.fullName),
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: size * .34,
                      fontWeight: FontWeight.w800)),
        ),
      );
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable:
            Listenable.merge([ApiClient.instance.userChanges, tamilOn]),
        builder: (context, _) {
          final user = ApiClient.instance.currentUser;
          return Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
                title: Text(user == null
                    ? tr('Profile', 'சுயவிவரம்')
                    : '@${user.username}'),
                actions: const [
                  Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: Center(child: LangToggle()))
                ]),
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: user == null
                    ? const _Guest()
                    : _Mine(user, key: ValueKey(user.id)),
              ),
            ),
          );
        },
      );
}

Future<void> _signIn(BuildContext context) => showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const AuthSheet());

class _Guest extends StatelessWidget {
  const _Guest();

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 30, 20, 120),
        children: [
          const Center(child: UserDot(size: 84)),
          const SizedBox(height: 18),
          Text(tr('You are exploring as a guest', 'நீங்கள் விருந்தினராகப் பார்க்கிறீர்கள்'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(
              tr('Join to share photos, post, and save places. Browsing stays open to everyone.',
                  'படங்கள் பகிர, பதிவிட, சேமிக்க இணையுங்கள். பார்ப்பது அனைவருக்கும் இலவசம்.'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, height: 1.5)),
          const SizedBox(height: 20),
          Center(
              child: FilledButton(
                  onPressed: () => _signIn(context),
                  child: Text(tr('Sign in or join', 'உள்நுழைக / இணைக')))),
        ],
      );
}

class _Mine extends StatefulWidget {
  final SessionUser user;
  const _Mine(this.user, {super.key});
  @override
  State<_Mine> createState() => _MineState();
}

class _MineState extends State<_Mine> {
  late Future<ProfileCounts> _counts;
  late Future<List<PostSummary>> _posts, _saved;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _counts = ApiClient.instance.getProfile();
    _posts = ApiClient.instance.getMyPosts();
    _saved = ApiClient.instance.getMyPosts(saved: true);
    for (final f in <Future<Object>>[_counts, _posts, _saved]) {
      f.then((_) {}, onError: (_) {}); // shown by the builders below
    }
  }

  Future<void> _refresh() async {
    setState(_load);
    try {
      await _counts;
    } catch (_) {}
  }

  Future<void> _go(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    if (mounted) setState(_load);
  }

  Future<void> _edit() async {
    final name = TextEditingController(text: widget.user.fullName);
    final town = TextEditingController(text: widget.user.locality);
    final save = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: Text(tr('Edit profile', 'சுயவிவரத்தைத் திருத்து')),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                    controller: name,
                    maxLength: 100,
                    decoration: InputDecoration(labelText: tr('Name', 'பெயர்'))),
                TextField(
                    controller: town,
                    maxLength: 100,
                    decoration: InputDecoration(labelText: tr('Town', 'ஊர்'))),
              ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(tr('Cancel', 'ரத்து'))),
                FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(tr('Save profile', 'சேமி'))),
              ],
            ));
    if (save != true || !mounted) return;
    final m = ScaffoldMessenger.of(context);
    if (name.text.trim().length < 2 || town.text.trim().length < 2) {
      m.showSnackBar(SnackBar(
          content: Text(tr('Enter your name and town, at least 2 letters each.',
              'பெயரையும் ஊரையும் குறைந்தது 2 எழுத்துகளில் எழுதவும்.'))));
      return;
    }
    try {
      await ApiClient.instance.updateProfile(name.text, town.text);
      m.showSnackBar(
          SnackBar(content: Text(tr('Profile saved', 'சுயவிவரம் சேமிக்கப்பட்டது'))));
    } on ApiException catch (e) {
      m.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _logout() async {
    await ApiClient.instance.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context,
        MaterialPageRoute(builder: (_) => const AuthGate()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: [
          Row(children: [
            const UserDot(size: 76),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(u.fullName,
                        style: const TextStyle(
                            fontSize: 21,
                            height: 1.2,
                            fontWeight: FontWeight.w800)),
                    Text(u.locality, style: const TextStyle(color: _muted)),
                  ]),
            ),
          ]),
          const SizedBox(height: 18),
          FutureBuilder<ProfileCounts>(
            future: _counts,
            builder: (_, s) {
              if (s.hasError) {
                return Row(children: [
                  Expanded(
                      child: Text(tr('Your numbers did not load.',
                          'உங்கள் எண்ணிக்கைகள் ஏற்றப்படவில்லை.'))),
                  TextButton(
                      onPressed: () => setState(_load),
                      child: Text(tr('Try again', 'மீண்டும் முயல்க'))),
                ]);
              }
              final c = s.data;
              return Row(children: [
                _count(c?.posts, tr('Posts', 'பதிவுகள்')),
                _count(c?.photos, tr('Live photos', 'படங்கள்')),
                _count(c?.followers, tr('Followers', 'பின்தொடர்வோர்')),
                _count(c?.following, tr('Following', 'பின்தொடர்பவை')),
              ]);
            },
          ),
          const SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton(
                onPressed: _edit,
                child: Text(tr('Edit profile', 'திருத்து'))),
            OutlinedButton(
                onPressed: () => openSharePhoto(context),
                child: Text(tr('My photos', 'என் படங்கள்'))),
            if (ApiClient.instance.canModerate)
              OutlinedButton(
                  onPressed: () => _go(const ReviewPhotosScreen()),
                  child: Text(tr('Review photos', 'படங்களை ஆய்வு செய்க'))),
            if (ApiClient.instance.canModerate)
              OutlinedButton(
                  onPressed: () => _go(const ReviewSalonsScreen()),
                  child: Text(tr('Review shops', 'கடைகளை ஆய்வு செய்க'))),
            if (ApiClient.instance.canModerate)
              OutlinedButton(
                  onPressed: () => _go(const ReviewProblemsScreen()),
                  child: Text(tr('Review problems', 'பிரச்சனைப் பதிவுகளை ஆய்வு செய்க'))),
            if (ApiClient.instance.canModerate)
              OutlinedButton(
                  onPressed: () => _go(const ReviewEventsScreen()),
                  child: Text(tr('Review events', 'நிகழ்ச்சிகளை ஆய்வு செய்க'))),
            if (ApiClient.instance.canModerate)
              OutlinedButton(
                  onPressed: () => _go(const ReviewBoardScreen()),
                  child: Text(tr('Review lost, found and blood', 'தொலைந்தவை, இரத்தப் பதிவுகளை ஆய்வு செய்க'))),
            if (ApiClient.instance.canModerate)
              OutlinedButton(
                  onPressed: () => _go(const ReviewCharityScreen()),
                  child: Text(tr('Review charities', 'அறக்கட்டளைகளை ஆய்வு செய்க'))),
          ]),
          const SizedBox(height: 18),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: Column(children: [
              _row(Icons.campaign_outlined, tr('Report a problem', 'புகார் அளிக்க'),
                  () => _go(const ReportScreen())),
              _row(Icons.lock_person_outlined, tr('My documents', 'என் ஆவணங்கள்'),
                  () => _go(const DocumentsScreen())),
              _row(Icons.fact_check_outlined, tr('My reports', 'என் புகார்கள்'),
                  () => _go(const ProblemsScreen(mine: true))),
              _row(Icons.bookmark_border_rounded, tr('Saved places', 'சேமித்த இடங்கள்'),
                  () => _go(const SavedPlacesScreen(find: savedPlaceItem))),
              _row(Icons.shopping_bag_outlined, tr('Bookings and orders', 'முன்பதிவுகள், ஆர்டர்கள்'),
                  () => _go(const MySalonBookingsScreen())),
              _row(Icons.storefront_outlined, tr('My shop desk', 'என் கடைப் பக்கம்'),
                  () => _go(const SalonDeskScreen())),
              _row(Icons.handyman_outlined, tr('Worker bookings', 'பணியாளர் முன்பதிவுகள்'),
                  () => _go(const MyBookingsScreen())),
              _row(Icons.forum_outlined, tr('Threads', 'உரையாடல்கள்'),
                  () => _go(const ThreadsScreen())),
              _row(Icons.text_fields_rounded,
                  tr('Text size and contrast', 'எழுத்து அளவு, வண்ணம்'),
                  () => showReadingSettings(context)),
              _row(Icons.travel_explore_rounded, tr('My lost, found and blood posts', 'என் தொலைந்தவை, இரத்தப் பதிவுகள்'),
                  () => _go(const BoardScreen(mine: true))),
              _row(Icons.logout_rounded, tr('Log out', 'வெளியேறு'), _logout),
              _row(Icons.person_remove_outlined, tr('Delete my account', 'என் கணக்கை நீக்கு'),
                  () => _go(DeleteAccountScreen(u.username))),
            ]),
          ),
          const SizedBox(height: 22),
          Wrap(spacing: 8, children: [
            for (final t in [
              (0, tr('My posts', 'என் பதிவுகள்')),
              (1, tr('Saved', 'சேமித்தவை')),
            ])
              ChoiceChip(
                  label: Text(t.$2),
                  selected: _tab == t.$1,
                  labelStyle: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _tab == t.$1
                          ? const Color(0xFFC8FF4D)
                          : const Color(0xFF4B4458)),
                  onSelected: (_) => setState(() => _tab = t.$1)),
          ]),
          const SizedBox(height: 12),
          FutureBuilder<List<PostSummary>>(
            key: ValueKey(_tab),
            future: _tab == 0 ? _posts : _saved,
            builder: (_, s) {
              if (s.hasError) {
                return Text(tr('Posts did not load. Pull down to try again.',
                    'பதிவுகள் ஏற்றப்படவில்லை. மீண்டும் முயல கீழே இழுக்கவும்.'));
              }
              final list = s.data;
              if (list == null) return const LinearProgressIndicator();
              if (list.isEmpty) {
                return Text(
                    _tab == 0
                        ? tr('You have not posted yet. Tap + to share something.',
                            'நீங்கள் இன்னும் பதிவிடவில்லை. + தட்டி பகிரவும்.')
                        : tr('Posts you save appear here.',
                            'நீங்கள் சேமிக்கும் பதிவுகள் இங்கே தோன்றும்.'),
                    style: const TextStyle(color: _muted));
              }
              return Column(children: [
                for (final p in list)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_tab == 1)
                            Text(p.authorName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                          Text(p.body,
                              style:
                                  const TextStyle(fontSize: 15, height: 1.45)),
                          const SizedBox(height: 6),
                          Text(
                              '${p.category} · ${p.likes} ${tr('likes', 'விருப்பங்கள்')} · ${p.comments} ${tr('comments', 'கருத்துகள்')}',
                              style: const TextStyle(
                                  fontSize: 12.5, color: _muted)),
                        ]),
                  ),
              ]);
            },
          ),
        ],
      ),
    );
  }

  Widget _count(int? n, String label) => Expanded(
        child: Column(children: [
          Text(n == null ? '…' : '$n',
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: _muted)),
        ]),
      );

  Widget _row(IconData icon, String label, VoidCallback onTap) => ListTile(
      leading: Icon(icon, color: _violet),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap);
}
