import 'package:flutter/material.dart';

import 'charity.dart';
import 'city_prefs.dart';
import 'board.dart';
import 'compose.dart';
import 'delete_account.dart';
import 'documents.dart';
import 'community_photos.dart';
import 'core/api_client.dart';
import 'friends.dart';
import 'main.dart';
import 'events.dart';
import 'problems.dart';
import 'profiles.dart';
import 'salon_booking.dart';
import 'salon_owner.dart';
import 'saved_places.dart';
import 'ui/auth_prompt.dart';
import 'tour_mode.dart';
import 'theme.dart';
import 'ui/photo_ui.dart' show showTileCredits;

const _violet = Color(0xFF7C3AED);
const _muted = Color(0xFF5B5468);

/// The signed-in person's own picture, or the plain grey person when there is none.
class UserDot extends StatefulWidget {
  final double size;
  const UserDot({super.key, this.size = 38});
  @override
  State<UserDot> createState() => _UserDotState();
}

class _UserDotState extends State<UserDot> {
  @override
  void initState() {
    super.initState();
    ApiClient.instance.userChanges.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    ApiClient.instance.userChanges.removeListener(_load);
    super.dispose();
  }

  void _load() => ApiClient.instance.loadMyPhoto();

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final none = Container(
        width: size,
        height: size,
        color: const Color(0xFFCFD8DC),
        alignment: Alignment.bottomCenter,
        child: Icon(Icons.person_rounded, color: Colors.white, size: size * .92));
    return ClipOval(
      child: ValueListenableBuilder<String?>(
        valueListenable: ApiClient.instance.myPhoto,
        builder: (_, url, __) => url == null
            ? none
            : Image.network(url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                semanticLabel: tr('Your picture', 'உங்கள் படம்'),
                errorBuilder: (_, __, ___) => none),
      ),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable:
            Listenable.merge([ApiClient.instance.userChanges, tamilOn, skin]),
        builder: (context, _) {
          final user = ApiClient.instance.currentUser;
          return Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
                // As on Instagram, the name at the top left opens the account menu.
                title: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _menu(context, user),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(
                        child: Text(user == null ? tr('Profile', 'சுயவிவரம்') : '@${user.username}',
                            overflow: TextOverflow.ellipsis)),
                    const Icon(Icons.keyboard_arrow_down_rounded),
                  ]),
                ),
                actions: [
                  IconButton(
                      tooltip: tr('Themes', 'தோற்றங்கள்'),
                      onPressed: () => showSkinPicker(context),
                      icon: const Icon(Icons.palette_outlined)),
                  const Padding(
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

void _menu(BuildContext context, SessionUser? user) => showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    builder: (sheet) {
      Widget row(IconData icon, String label, VoidCallback go) => ListTile(
          leading: Icon(icon),
          title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          onTap: () {
            Navigator.pop(sheet);
            go();
          });
      return SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (user == null)
            row(Icons.map_outlined, tr('Tour mode and my travel map', 'சுற்றுலா முறை, பயண வரைபடம்'), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TourModeScreen()))),
          row(Icons.palette_outlined, tr('Themes', 'தோற்றங்கள்'), () => showSkinPicker(context)),
          row(Icons.text_fields_rounded, tr('Text size and contrast', 'எழுத்து அளவு, வண்ணம்'), () => showReadingSettings(context)),
          if (user == null)
            row(Icons.login_rounded, tr('Sign in or join', 'உள்நுழைக / இணைக'), () => _signIn(context))
          else
            row(Icons.logout_rounded, tr('Log out', 'வெளியேறு'), () async {
              await ApiClient.instance.logout();
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const AuthGate()), (_) => false);
            }),
        ]),
      );
    });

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
  late Future<List<PostSummary>> _posts, _saved;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _posts = ApiClient.instance.getMyPosts();
    _saved = ApiClient.instance.getMyPosts(saved: true);
    for (final f in <Future<Object>>[_posts, _saved]) {
      f.then((_) {}, onError: (_) {}); // shown by the builders below
    }
  }

  Future<void> _refresh() async {
    setState(_load);
    try {
      await _posts;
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
          MyProfileTop(u.id),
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
            if (ApiClient.instance.canModerate)
              OutlinedButton(
                  onPressed: () => _go(const ReviewTicksScreen()),
                  child: Text(tr('Review ticks', 'குறி கோரிக்கைகள்'))),
          ]),
          const SizedBox(height: 18),
          Material(
            color: paint(Colors.white),
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: Column(children: [
              _row(Icons.verified_outlined, tr('Get a blue or yellow tick', 'நீல அல்லது மஞ்சள் குறி'),
                  () => _go(const GetTickScreen())),
              _row(Icons.campaign_outlined, tr('Report a problem', 'புகார் அளிக்க'),
                  () => _go(const ReportScreen())),
              _row(Icons.lock_person_outlined, tr('My documents', 'என் ஆவணங்கள்'),
                  () => _go(const DocumentsScreen())),
              _row(Icons.fact_check_outlined, tr('My reports', 'என் புகார்கள்'),
                  () => _go(const ProblemsScreen(mine: true))),
              _row(Icons.map_outlined, tr('Tour mode and my travel map', 'சுற்றுலா முறை, பயண வரைபடம்'),
                  () => _go(const TourModeScreen())),
              _row(Icons.bookmark_border_rounded, tr('Saved places', 'சேமித்த இடங்கள்'),
                  () => _go(const SavedPlacesScreen(find: savedPlaceItem))),
              _row(Icons.shopping_bag_outlined, tr('Bookings and orders', 'முன்பதிவுகள், ஆர்டர்கள்'),
                  () => _go(const MySalonBookingsScreen())),
              _row(Icons.storefront_outlined, tr('My shop desk', 'என் கடைப் பக்கம்'),
                  () => _go(const SalonDeskScreen())),
              _row(Icons.handyman_outlined, tr('Worker bookings', 'பணியாளர் முன்பதிவுகள்'),
                  () => _go(const MyBookingsScreen())),
              _row(Icons.chat_bubble_outline_rounded, tr('Messages and friends map', 'செய்திகள், நண்பர்கள் வரைபடம்'),
                  () => _go(const FriendsScreen())),
              _row(Icons.forum_outlined, tr('Threads', 'உரையாடல்கள்'),
                  () => _go(const ThreadsScreen())),
              _row(Icons.text_fields_rounded,
                  tr('Text size and contrast', 'எழுத்து அளவு, வண்ணம்'),
                  () => showReadingSettings(context)),
              _row(Icons.travel_explore_rounded, tr('My lost, found and blood posts', 'என் தொலைந்தவை, இரத்தப் பதிவுகள்'),
                  () => _go(const BoardScreen(mine: true))),
              _row(Icons.photo_library_outlined, tr('Photo credits', 'படங்களின் உரிமை'),
                  () => showTileCredits(context)),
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
                          : fore(Color(0xFF4B4458))),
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
                    style: TextStyle(color: fore(_muted)));
              }
              return PostGrid(list);
            },
          ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, VoidCallback onTap) => ListTile(
      leading: Icon(icon, color: fore(_violet)),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap);
}
