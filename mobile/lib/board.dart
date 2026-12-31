import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'city_prefs.dart';
import 'compose.dart' show PhotoBox, sendPhoto;
import 'core/api_client.dart';
import 'empty_state.dart';
import 'gov_services.dart' show dial;
import 'platform/web_tools.dart';
import 'problems.dart' show townName;
import 'salon_booking.dart' show isMobile;
import 'salons.dart'
    show SalonBox, SalonHead, SalonPage, istNow, isoDay, niceDay, salonChip, salonError, salonInk, salonLime, salonMuted, saySalon, whatsApp;
import 'spot_detail_screen.dart' show openLink;
import 'transit_data.dart';
import 'ui/auth_prompt.dart';
import 'theme.dart';

const _site = 'https://namma-kumari-web-2kf8.onrender.com';
const _blood = Color(0xFF8F1230);
const _slate = Color(0xFF1F3A4D);
TextStyle get _small => TextStyle(fontSize: 13.5, height: 1.45, color: fore(salonMuted));

const bloodGroups = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

/// Kinds of things people lose. The key is what the server keeps.
const itemKinds = <String, (String, String, IconData)>{
  'phone': ('Phone', 'கைபேசி', Icons.smartphone_rounded),
  'wallet': ('Wallet or purse', 'பணப்பை', Icons.account_balance_wallet_outlined),
  'documents': ('Cards and papers', 'அட்டை, ஆவணம்', Icons.badge_outlined),
  'bag': ('Bag', 'பை', Icons.work_outline_rounded),
  'keys': ('Keys', 'சாவி', Icons.key_rounded),
  'jewellery': ('Jewellery', 'நகை', Icons.diamond_outlined),
  'vehicle': ('Vehicle', 'வாகனம்', Icons.two_wheeler_rounded),
  'pet': ('Pet', 'செல்லப் பிராணி', Icons.pets_rounded),
  'other': ('Other', 'மற்றவை', Icons.more_horiz_rounded),
};

String itemKind(String k) => tr(itemKinds[k]?.$1 ?? k, itemKinds[k]?.$2 ?? k);

class BoardPost {
  final String id, kind, category, title, details, town, place, group, hidden, contactName, contactPhone;
  final String? photoUrl;
  final DateTime day, at;
  final int units, replies;
  final int? alerted;
  final bool closed, ended, mine, replied;
  final List<Map<String, dynamic>> answers;

  BoardPost.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        kind = j['kind'] as String,
        category = j['category'] as String,
        title = j['title'] as String,
        details = j['details'] as String,
        town = j['town'] as String,
        place = j['place'] as String,
        group = j['blood_group'] as String,
        hidden = j['hidden'] as String? ?? '',
        contactName = j['contact_name'] as String? ?? '',
        contactPhone = j['contact_phone'] as String? ?? '',
        photoUrl = ApiClient.absolute(j['photo_url'] as String?),
        day = DateTime.parse(j['day'] as String),
        at = DateTime.parse(j['created_at'] as String),
        units = j['units'] as int,
        replies = j['replies'] as int,
        alerted = j['alerted'] as int?,
        closed = j['closed'] == true,
        ended = j['ended'] == true,
        mine = j['mine'] == true,
        replied = j['replied'] == true,
        answers = (j['answers'] as List<dynamic>? ?? const []).cast();

  bool get isBlood => kind == 'blood';
  bool get open => !closed && !ended && hidden.isEmpty;

  String get heading => isBlood ? tr('$group blood needed', '$group இரத்தம் தேவை') : title;

  String get state => hidden == 'removed'
      ? tr('Removed by a moderator', 'மதிப்பாய்வாளர் நீக்கினார்')
      : hidden.isNotEmpty
          ? tr('Hidden while a moderator checks it', 'மதிப்பாய்வாளர் பார்க்கிறார்')
          : closed
              ? tr('Closed', 'முடிந்தது')
              : ended
                  ? tr('Too old, no longer shown', 'காலம் முடிந்தது')
                  : switch (kind) {
                      'lost' => tr('Lost', 'தொலைந்தது'),
                      'found' => tr('Found', 'கிடைத்தது'),
                      _ => tr('Needed', 'தேவை'),
                    };

  String get when => switch (kind) {
        'lost' => tr('Lost on ${niceDay(day)}', 'தொலைந்த நாள் ${niceDay(day)}'),
        'found' => tr('Found on ${niceDay(day)}', 'கிடைத்த நாள் ${niceDay(day)}'),
        _ => isoDay(day) == isoDay(istNow())
            ? tr('Needed today', 'இன்றே தேவை')
            : tr('Needed by ${niceDay(day)}', '${niceDay(day)}-க்குள் தேவை'),
      };

  String get shareText => isBlood
      ? tr('$group blood needed, $units units. $place, ${townName(town)}. $when.',
          '$group இரத்தம் தேவை, $units யூனிட். $place, ${townName(town)}. $when.')
      : '$state: $title. $place, ${townName(town)}. $when.';
  String get link => '$_site/?board=$id';
}

Future<void> _share(BuildContext context, BoardPost p) async {
  if (await shareLink(p.shareText, p.link)) return;
  await Clipboard.setData(ClipboardData(text: '${p.shareText}\n${p.link}'));
  if (context.mounted) {
    saySalon(context, tr('Link copied. Paste it anywhere.', 'இணைப்பு நகலெடுக்கப்பட்டது. எங்கும் ஒட்டலாம்.'));
  }
}

class _Body extends StatelessWidget {
  final BoardPost p;
  final bool full;
  const _Body(this.p, {this.full = false});
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (p.photoUrl != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.network(p.photoUrl!,
                  height: full ? 280 : 170,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  semanticLabel: p.heading,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            ),
          ),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: p.isBlood ? _blood : paint(Color(0xFFDCE9F0)),
                borderRadius: BorderRadius.circular(16)),
            child: p.isBlood
                ? Text(p.group,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900))
                : Icon(itemKinds[p.category]?.$3 ?? Icons.more_horiz_rounded, color: fore(_slate)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.heading,
                  style: TextStyle(
                      fontSize: full ? 22 : 18, height: 1.25, fontWeight: FontWeight.w900)),
              const SizedBox(height: 2),
              Text(
                  p.isBlood
                      ? tr('${p.units} ${p.units == 1 ? 'unit' : 'units'} · ${p.when}', '${p.units} யூனிட் · ${p.when}')
                      : '${p.state} · ${p.when}',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: p.isBlood ? _blood : _slate)),
              Text('${p.place}, ${townName(p.town)}', style: _small),
            ]),
          ),
        ]),
        if (p.details.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 9),
            child: Text(p.details,
                maxLines: full ? null : 3,
                overflow: full ? null : TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14.5, height: 1.5)),
          ),
        if (!p.open)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(p.state,
                style: TextStyle(fontWeight: FontWeight.w800, color: fore(Color(0xFF8A1C1C)))),
          ),
      ]);
}

/// Lost and found, or blood requests.
class BoardScreen extends StatefulWidget {
  final bool blood, mine;
  final List<BoardPost>? posts;
  const BoardScreen({super.key, this.blood = false, this.mine = false, this.posts});
  @override
  State<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends State<BoardScreen> {
  late List<BoardPost>? _all = widget.posts;
  late bool _mine = widget.mine;
  bool _failed = false;
  String _pick = '', _q = '';
  int _ask = 0;

  @override
  void initState() {
    super.initState();
    if (_all == null) _load();
  }

  Future<void> _load() async {
    final ask = ++_ask;
    setState(() => _failed = false);
    try {
      final rows = await ApiClient.instance.getBoard(blood: widget.blood, mine: _mine);
      if (mounted && ask == _ask) {
        setState(() => _all = rows.map(BoardPost.fromJson).toList());
      }
    } catch (_) {
      if (mounted && ask == _ask) setState(() => _failed = _all == null);
    }
  }

  Future<void> _switch() async {
    if (!_mine && !await ensureSignedIn(context)) return;
    if (!mounted) return;
    setState(() {
      _mine = !_mine;
      _all = null;
      _pick = '';
    });
    _load();
  }

  Future<void> _go(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) _load();
  }

  List<BoardPost> get _shown {
    final q = _q.toLowerCase();
    return [
      for (final p in _all ?? const <BoardPost>[])
        if ((_pick.isEmpty || p.kind == _pick || p.category == _pick || p.group == _pick) &&
            '${p.title} ${p.details} ${p.place} ${p.town} ${townName(p.town)} ${p.isBlood ? '' : itemKind(p.category)}'
                .toLowerCase()
                .contains(q))
          p
    ];
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final shown = _shown, all = _all ?? const <BoardPost>[];
          final blood = widget.blood;
          return SalonPage(
            title: _mine && widget.mine
                ? tr('My posts', 'என் பதிவுகள்')
                : blood
                    ? tr('Blood needed', 'இரத்தம் தேவை')
                    : tr('Lost and found', 'தொலைந்தவை, கிடைத்தவை'),
            onRefresh: _load,
            children: [
              SalonBox(
                color: blood ? _blood : _slate,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                      blood
                          ? tr('Ask once. Matching donors hear at once.', 'ஒருமுறை கேளுங்கள். பொருந்தும் கொடையாளர்களுக்கு உடனே தெரியும்.')
                          : tr('Lost something? Found something?', 'ஏதாவது தொலைந்ததா? கிடைத்ததா?'),
                      style: const TextStyle(
                          color: Colors.white, fontSize: 23, height: 1.2, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text(
                      blood
                          ? tr('In an emergency call 108 and ask the hospital blood bank first. Never pay a donor or ask for money.',
                              'அவசரத்தில் 108 அழைத்து, முதலில் மருத்துவமனை இரத்த வங்கியைக் கேளுங்கள். கொடையாளருக்குப் பணம் கொடுக்கவோ கேட்கவோ வேண்டாம்.')
                          : tr('Answers go only to the person who posted. For a missing child call 1098, for any missing person call 112.',
                              'பதில்கள் பதிவிட்டவருக்கு மட்டுமே தெரியும். குழந்தை காணாமல் போனால் 1098, வேறு எவரும் காணாமல் போனால் 112 அழைக்கவும்.'),
                      style: const TextStyle(color: Color(0xFFF1E6EA), fontSize: 14, height: 1.45)),
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final k in blood ? ['blood'] : ['lost', 'found'])
                      FilledButton(
                          style: FilledButton.styleFrom(
                              backgroundColor: brand(salonLime), foregroundColor: salonInk),
                          onPressed: () => _go(NewBoardPostScreen(k)),
                          child: Text(switch (k) {
                            'lost' => tr('I lost something', 'என்னுடையது தொலைந்தது'),
                            'found' => tr('I found something', 'எனக்கு ஒன்று கிடைத்தது'),
                            _ => tr('Ask for blood', 'இரத்தம் கேள்'),
                          })),
                    OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54)),
                        onPressed: _switch,
                        child: Text(_mine
                            ? tr("Everyone's posts", 'அனைவரின் பதிவுகள்')
                            : tr('My posts', 'என் பதிவுகள்'))),
                  ]),
                ]),
              ),
              if (blood && !_mine) ...[
                DonorBox(load: widget.posts == null),
                SalonBox(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SalonHead(tr('Blood bank stock', 'இரத்த வங்கி இருப்பு')),
                    Text(tr('See which blood banks report your group in stock, on the Health Ministry site.',
                        'எந்த இரத்த வங்கியில் உங்கள் வகை உள்ளது என்பதை சுகாதார அமைச்சகத் தளத்தில் பார்க்கலாம்.'), style: _small),
                    const SizedBox(height: 10),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      OutlinedButton(
                          onPressed: () => openLink('https://eraktkosh.mohfw.gov.in/'),
                          child: const Text('e-RaktKosh')),
                      OutlinedButton(
                          onPressed: () => dial('108'),
                          child: Text(tr('Call 108', '108 அழை'))),
                    ]),
                  ]),
                ),
              ],
              if (all.isNotEmpty) ...[
                TextField(
                    onChanged: (v) => setState(() => _q = v.trim()),
                    decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded),
                        hintText: tr('Search', 'தேடுக'))),
                const SizedBox(height: 10),
                Wrap(spacing: 7, runSpacing: 7, children: [
                  salonChip(tr('All', 'அனைத்தும்'), _pick.isEmpty, () => setState(() => _pick = '')),
                  for (final k in ['lost', 'found'])
                    if (all.any((p) => p.kind == k))
                      salonChip(k == 'lost' ? tr('Lost', 'தொலைந்தது') : tr('Found', 'கிடைத்தது'),
                          _pick == k, () => setState(() => _pick = k)),
                  for (final k in itemKinds.keys)
                    if (all.any((p) => p.category == k))
                      salonChip(itemKind(k), _pick == k, () => setState(() => _pick = k)),
                  for (final g in bloodGroups)
                    if (all.any((p) => p.group == g))
                      salonChip(g, _pick == g, () => setState(() => _pick = g)),
                ]),
                const SizedBox(height: 12),
              ],
              if (_failed)
                EmptyNote(
                    icon: Icons.wifi_off_rounded,
                    title: tr('Posts did not load', 'பதிவுகள் கிடைக்கவில்லை'),
                    body: tr('The server may be waking up. Try again in a minute.',
                        'சர்வர் தொடங்கிக்கொண்டிருக்கலாம். ஒரு நிமிடத்தில் முயலவும்.'),
                    actions: [(tr('Try again', 'மீண்டும் முயல்க'), _load)])
              else if (_all == null)
                const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(child: CircularProgressIndicator()))
              else if (shown.isEmpty)
                EmptyNote(
                    icon: blood ? Icons.bloodtype_rounded : Icons.search_rounded,
                    title: all.isEmpty
                        ? (_mine
                            ? tr('You have not posted anything', 'நீங்கள் எதுவும் பதிவிடவில்லை')
                            : blood
                                ? tr('Nobody is asking right now', 'இப்போது யாரும் கேட்கவில்லை')
                                : tr('Nothing posted yet', 'இன்னும் பதிவுகள் இல்லை'))
                        : tr('Nothing matches', 'பொருந்தவில்லை'),
                    body: blood
                        ? tr('Requests show here until the day the blood is needed.', 'தேவைப்படும் நாள் வரை கோரிக்கைகள் இங்கே தெரியும்.')
                        : tr('Posts stay for 60 days, or until they are closed.', 'பதிவுகள் 60 நாள் அல்லது முடியும் வரை இருக்கும்.'))
              else
                for (final p in shown)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Material(
                      color: paint(Colors.white),
                      borderRadius: BorderRadius.circular(24),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () => _go(BoardPostScreen(p.id, preview: p)),
                        child: Padding(padding: const EdgeInsets.all(16), child: _Body(p)),
                      ),
                    ),
                  ),
            ],
          );
        },
      );
}

/// Join or leave the people who hear about blood requests.
class DonorBox extends StatefulWidget {
  final bool load;
  const DonorBox({super.key, this.load = true});
  @override
  State<DonorBox> createState() => _DonorBoxState();
}

class _DonorBoxState extends State<DonorBox> {
  String? _group;
  String _pick = '';
  bool _adult = false, _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.load && ApiClient.instance.currentUser != null) _load();
  }

  Future<void> _load() async {
    try {
      final r = await ApiClient.instance.bloodDonor();
      if (mounted) setState(() => _group = r['blood_group'] as String?);
    } catch (_) {
      // The form stays, and joining again only repeats the same choice.
    }
  }

  Future<void> _set(String? group) async {
    if (!await ensureSignedIn(context) || !mounted) return;
    setState(() => _busy = true);
    try {
      final r = await ApiClient.instance.setBloodDonor(group);
      if (mounted) setState(() => _group = r['blood_group'] as String?);
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => SalonBox(
        color: const Color(0xFFFBE3E8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SalonHead(_group == null
              ? tr('Can you give blood?', 'நீங்கள் இரத்தம் கொடுக்க முடியுமா?')
              : tr('You are a donor, $_group', 'நீங்கள் கொடையாளர், $_group')),
          Text(
              _group == null
                  ? tr('Choose your group and we alert you when someone here needs it. Nobody sees your name or number unless you answer a request.',
                      'உங்கள் வகையைத் தேர்ந்தெடுங்கள்; இங்கே யாருக்காவது தேவைப்பட்டால் தெரிவிப்போம். நீங்கள் பதில் அளிக்கும் வரை பெயர், எண் யாருக்கும் தெரியாது.')
                  : tr('You get an alert when someone needs your group. The hospital checks whether you can give that day.',
                      'உங்கள் வகை தேவைப்படும்போது அறிவிப்பு வரும். அன்று கொடுக்க முடியுமா என்பதை மருத்துவமனை சரிபார்க்கும்.'),
              style: _small),
          const SizedBox(height: 10),
          if (_group != null)
            OutlinedButton(
                onPressed: _busy ? null : () => _set(null),
                child: Text(tr('Stop these alerts', 'அறிவிப்பை நிறுத்து')))
          else ...[
            Wrap(spacing: 7, runSpacing: 7, children: [
              for (final g in bloodGroups)
                salonChip(g, _pick == g, () => setState(() => _pick = g)),
            ]),
            CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _adult,
                onChanged: (v) => setState(() => _adult = v ?? false),
                title: Text(
                    tr('I am 18 or older, and you may keep my blood group to send these alerts.',
                        'எனக்கு 18 வயது நிறைந்தது; அறிவிப்புக்காக என் இரத்த வகையைச் சேமிக்கலாம்.'),
                    style: const TextStyle(fontSize: 14))),
            FilledButton(
                onPressed: _busy || _pick.isEmpty || !_adult ? null : () => _set(_pick),
                child: Text(tr('Alert me', 'எனக்குத் தெரிவி'))),
          ],
        ]),
      );
}

/// One post. The person who wrote it reads the answers here.
class BoardPostScreen extends StatefulWidget {
  final String id;
  final BoardPost? preview, loaded;
  const BoardPostScreen(this.id, {super.key, this.preview, this.loaded});
  @override
  State<BoardPostScreen> createState() => _BoardPostScreenState();
}

class _BoardPostScreenState extends State<BoardPostScreen> {
  late BoardPost? _p = widget.loaded ?? widget.preview;
  final _note = TextEditingController(), _phone = TextEditingController();
  bool _busy = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    ApiClient.instance.readMyPhone().then((v) {
      if (mounted && _phone.text.isEmpty) _phone.text = v;
    }).catchError((_) {});
    if (widget.loaded == null) _load();
  }

  @override
  void dispose() {
    _note.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _load() => _run(() => ApiClient.instance.getBoardPost(widget.id), first: true);

  Future<bool> _run(Future<Map<String, dynamic>> Function() work, {bool first = false}) async {
    if (_busy) return false;
    setState(() {
      _busy = true;
      _error = '';
    });
    var ok = false;
    try {
      final next = BoardPost.fromJson(await work());
      ok = true;
      if (mounted) setState(() => _p = next);
    } catch (e) {
      if (mounted) {
        first ? setState(() => _error = salonError(e)) : saySalon(context, salonError(e));
      }
    }
    if (mounted) setState(() => _busy = false);
    return ok;
  }

  Future<void> _answer(BoardPost p) async {
    final phone = tenDigits(_phone.text), note = _note.text.trim();
    if (!isMobile(phone)) {
      return saySalon(context, tr('Enter your 10-digit mobile number.', '10 இலக்க கைபேசி எண்ணை எழுதவும்.'));
    }
    if (!p.isBlood && note.length < 10) {
      return saySalon(context, tr('Write at least 10 letters so they know it is real.', 'நம்பும்படி குறைந்தது 10 எழுத்துகள் எழுதவும்.'));
    }
    if (!await ensureSignedIn(context) || !mounted) return;
    if (await _run(() => ApiClient.instance.answerBoardPost(p.id, note, phone))) {
      await ApiClient.instance.writeMyPhone(phone);
      if (mounted) saySalon(context, tr('Sent. Only they can read it.', 'அனுப்பப்பட்டது. அவர் மட்டுமே படிக்க முடியும்.'));
    }
  }

  Future<bool> _sure(String title, String text, String yes) async =>
      await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(title: Text(title), content: Text(text), actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(tr('Go back', 'திரும்பு'))),
                FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(yes)),
              ])) ??
      false;

  Future<void> _close(BoardPost p) async {
    if (await _sure(
            tr('Close this post?', 'இந்தப் பதிவை முடிக்கவா?'),
            tr('It leaves the list, everyone who answered is told, and their numbers are erased.',
                'பட்டியலில் இருந்து நீங்கும்; பதிலளித்தவர்களுக்குத் தெரிவிக்கப்படும்; அவர்களின் எண்கள் அழிக்கப்படும்.'),
            tr('Close it', 'முடி')) &&
        mounted) {
      await _run(() => ApiClient.instance.closeBoardPost(p.id));
    }
  }

  Future<void> _delete(BoardPost p) async {
    if (!await _sure(
            tr('Delete this post?', 'இந்தப் பதிவை நீக்கவா?'),
            tr('The photo and answers go too. This cannot be undone.', 'படமும் பதில்களும் நீங்கும். திரும்பப் பெற முடியாது.'),
            tr('Delete post', 'பதிவை நீக்கு')) ||
        !mounted) {
      return;
    }
    try {
      await ApiClient.instance.deleteBoardPost(p.id);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
  }

  Future<void> _flag(BoardPost p) async {
    if (!await ensureSignedIn(context) || !mounted) return;
    final reason = await showDialog<String>(
        context: context,
        builder: (c) => SimpleDialog(
              title: Text(tr('What is wrong with it?', 'இதில் என்ன தவறு?')),
              children: [
                for (final r in [
                  ('misinformation', tr('It is not true', 'உண்மை இல்லை')),
                  ('spam', tr('It asks for money, or is spam', 'பணம் கேட்கிறது அல்லது விளம்பரம்')),
                  ('inappropriate', tr('Rude or not suitable', 'தகாத உள்ளடக்கம்')),
                  ('other', tr('Something else', 'வேறு காரணம்')),
                ])
                  SimpleDialogOption(
                      onPressed: () => Navigator.pop(c, r.$1),
                      child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7), child: Text(r.$2))),
              ],
            ));
    if (reason == null || !mounted) return;
    try {
      await ApiClient.instance.flagBoardPost(p.id, reason);
      if (mounted) saySalon(context, tr('Thank you. A moderator will look.', 'நன்றி. மதிப்பாய்வாளர் பார்ப்பார்.'));
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final p = _p;
          return SalonPage(
            title: p == null || !p.isBlood ? tr('Lost and found', 'தொலைந்தவை, கிடைத்தவை') : tr('Blood needed', 'இரத்தம் தேவை'),
            onRefresh: _load,
            children: [
              if (_error.isNotEmpty)
                EmptyNote(
                    icon: Icons.info_outline_rounded,
                    title: tr('This did not load', 'கிடைக்கவில்லை'),
                    body: _error,
                    actions: [(tr('Try again', 'மீண்டும் முயல்க'), _load)])
              else if (p == null)
                const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()))
              else ..._content(p),
            ],
          );
        },
      );

  Widget _call(String phone, String text) => Wrap(spacing: 8, runSpacing: 8, children: [
        FilledButton.icon(
            onPressed: () => dial(phone),
            icon: const Icon(Icons.call_rounded, size: 18),
            label: Text(tr('Call $phone', 'அழை $phone'))),
        OutlinedButton(onPressed: () => whatsApp(phone, text), child: const Text('WhatsApp')),
      ]);

  List<Widget> _content(BoardPost p) => [
        SalonBox(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _Body(p, full: true),
            if (p.open) ...[
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, children: [
                OutlinedButton.icon(
                    onPressed: () => _share(context, p),
                    icon: const Icon(Icons.share_rounded, size: 18),
                    label: Text(tr('Share', 'பகிர்'))),
                OutlinedButton(
                    onPressed: () => openLink(
                        'https://wa.me/?text=${Uri.encodeComponent('${p.shareText}\n${p.link}')}'),
                    child: const Text('WhatsApp')),
                if (p.isBlood)
                  OutlinedButton.icon(
                      onPressed: () => openLink(
                          'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('${p.place}, ${p.town}')}'),
                      icon: const Icon(Icons.location_on_rounded, size: 18),
                      label: Text(tr('Map', 'வரைபடம்'))),
              ]),
            ],
            const SizedBox(height: 10),
            Text(
                p.replies == 0
                    ? tr('Posted ${niceDay(p.at.toLocal())}', 'பதிவிட்ட நாள் ${niceDay(p.at.toLocal())}')
                    : tr('Posted ${niceDay(p.at.toLocal())} · ${p.replies} answered',
                        'பதிவிட்ட நாள் ${niceDay(p.at.toLocal())} · ${p.replies} பதில்'),
                style: _small),
          ]),
        ),
        if (p.mine) ..._mine(p) else if (p.open) _answerBox(p),
        if (!p.mine)
          Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                  onPressed: () => _flag(p),
                  child: Text(tr('Report this post', 'இந்தப் பதிவைப் புகார் செய்')))),
      ];

  List<Widget> _mine(BoardPost p) => [
        if (p.open)
          SalonBox(
            color: const Color(0xFFE6DFF6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SalonHead(tr('Answers', 'பதில்கள்')),
              if (p.isBlood && (p.alerted ?? 0) > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                      tr('We alerted ${p.alerted} ${p.alerted == 1 ? 'donor' : 'donors'} with ${p.group}.',
                          '${p.group} வகை உள்ள ${p.alerted} கொடையாளருக்குத் தெரிவித்தோம்.'),
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
              if (p.answers.isEmpty)
                Text(
                    tr('Nobody has answered yet. Share the post in your WhatsApp groups too.',
                        'இன்னும் பதில் இல்லை. உங்கள் WhatsApp குழுக்களிலும் பகிருங்கள்.'),
                    style: _small),
              if (p.kind == 'found' && p.answers.isNotEmpty)
                Text(
                    tr('Before you hand it over, ask about something you did not write in the post.',
                        'கொடுக்கும் முன், பதிவில் எழுதாத ஒரு அடையாளத்தைக் கேளுங்கள்.'),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              if (p.kind == 'lost' && p.answers.isNotEmpty)
                Text(
                    tr('Meet in a public place. Do not send money first.',
                        'பொது இடத்தில் சந்திக்கவும். முன்பணம் அனுப்ப வேண்டாம்.'),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              for (final a in p.answers)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${a['name']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                    if ('${a['note']}'.isNotEmpty)
                      Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text('${a['note']}', style: const TextStyle(fontSize: 14.5, height: 1.45))),
                    const SizedBox(height: 8),
                    _call('${a['phone']}', p.shareText),
                  ]),
                ),
            ]),
          ),
        SalonBox(
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            if (p.open)
              FilledButton(
                  onPressed: _busy ? null : () => _close(p),
                  child: Text(switch (p.kind) {
                    'lost' => tr('I got it back', 'திரும்பக் கிடைத்தது'),
                    'found' => tr('The owner has it', 'உரியவரிடம் சேர்ந்தது'),
                    _ => tr('We have the blood', 'இரத்தம் கிடைத்துவிட்டது'),
                  })),
            TextButton(
                onPressed: () => _delete(p), child: Text(tr('Delete post', 'பதிவை நீக்கு'))),
          ]),
        ),
      ];

  Widget _answerBox(BoardPost p) => SalonBox(
        color: const Color(0xFFE6DFF6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (p.replied) ...[
            SalonHead(p.isBlood ? tr('Thank you for offering', 'முன்வந்ததற்கு நன்றி') : tr('Your answer is sent', 'உங்கள் பதில் அனுப்பப்பட்டது')),
            Text(
                p.isBlood
                    ? tr('Call ${p.contactName} before you set out. The hospital checks whether you can give today.',
                        'கிளம்பும் முன் ${p.contactName} அவர்களை அழைக்கவும். இன்று கொடுக்க முடியுமா என மருத்துவமனை சரிபார்க்கும்.')
                    : tr('They can now see your name, message and number.', 'உங்கள் பெயர், செய்தி, எண் அவருக்குத் தெரியும்.'),
                style: _small),
            const SizedBox(height: 10),
            if (p.contactPhone.isNotEmpty) _call(p.contactPhone, p.shareText),
            TextButton(
                onPressed: _busy ? null : () => _run(() => ApiClient.instance.takeBackAnswer(p.id)),
                child: Text(tr('Take back my answer', 'என் பதிலைத் திரும்பப் பெறு'))),
          ] else ...[
            SalonHead(switch (p.kind) {
              'lost' => tr('Have you seen it?', 'நீங்கள் பார்த்தீர்களா?'),
              'found' => tr('Is it yours?', 'இது உங்களுடையதா?'),
              _ => tr('Can you give?', 'நீங்கள் கொடுக்க முடியுமா?'),
            }),
            TextField(
                controller: _note,
                minLines: 2,
                maxLines: 5,
                maxLength: 500,
                decoration: InputDecoration(
                    labelText: switch (p.kind) {
                  'lost' => tr('Where did you see it?', 'எங்கே பார்த்தீர்கள்?'),
                  'found' => tr('Describe it, so they know it is yours', 'உங்களுடையது என அறிய அடையாளம் சொல்லவும்'),
                  _ => tr('When can you come? (optional)', 'எப்போது வர முடியும்? (விருப்பம்)'),
                })),
            TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(labelText: tr('Your mobile number', 'உங்கள் கைபேசி எண்'))),
            const SizedBox(height: 10),
            FilledButton(
                onPressed: _busy ? null : () => _answer(p),
                child: Text(p.isBlood ? tr('I can give', 'நான் கொடுக்கிறேன்') : tr('Send privately', 'தனியாக அனுப்பு'))),
            const SizedBox(height: 8),
            Text(
                p.isBlood
                    ? tr('They see your name and number, and you see theirs. Nobody else does.',
                        'உங்கள் பெயர், எண் அவருக்கும், அவருடையது உங்களுக்கும் மட்டுமே தெரியும்.')
                    : tr('Only the person who posted sees your name, message and number.',
                        'பதிவிட்டவருக்கு மட்டுமே உங்கள் பெயர், செய்தி, எண் தெரியும்.'),
                style: _small),
          ],
        ]),
      );
}

/// 91 or 0 in front of a number is dropped.
String tenDigits(String text) {
  final d = text.replaceAll(RegExp(r'\D'), '');
  return d.length == 12 && d.startsWith('91')
      ? d.substring(2)
      : d.length == 11 && d.startsWith('0')
          ? d.substring(1)
          : d;
}

class NewBoardPostScreen extends StatefulWidget {
  final String kind;
  const NewBoardPostScreen(this.kind, {super.key});
  @override
  State<NewBoardPostScreen> createState() => _NewBoardPostScreenState();
}

class _NewBoardPostScreenState extends State<NewBoardPostScreen> {
  final _title = TextEditingController(),
      _details = TextEditingController(),
      _place = TextEditingController(),
      _phone = TextEditingController();
  String _kind = 'phone', _group = '', _town = transitTowns.first.name;
  int _units = 1;
  late DateTime _day = _today;
  Uint8List? _photo;
  bool _own = false, _busy = false;

  bool get _isBlood => widget.kind == 'blood';
  DateTime get _today {
    final n = istNow();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void initState() {
    super.initState();
    if (_isBlood) {
      ApiClient.instance.readMyPhone().then((v) {
        if (mounted && _phone.text.isEmpty) _phone.text = v;
      }).catchError((_) {});
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _details, _place, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDay() async {
    final d = await showDatePicker(
        context: context,
        initialDate: _day,
        firstDate: _isBlood ? _today : DateTime(_today.year, _today.month, _today.day - 60),
        lastDate: _isBlood ? DateTime(_today.year, _today.month, _today.day + 14) : _today);
    if (d != null && mounted) setState(() => _day = d);
  }

  Future<void> _send() async {
    final phone = tenDigits(_phone.text), place = _place.text.trim(), title = _title.text.trim();
    final wrong = _isBlood && _group.isEmpty
        ? tr('Choose the blood group.', 'இரத்த வகையைத் தேர்ந்தெடுக்கவும்.')
        : !_isBlood && title.length < 4
            ? tr('Say what it is.', 'அது என்ன என்று எழுதவும்.')
            : place.length < 3
                ? tr('Write the place.', 'இடத்தை எழுதவும்.')
                : _isBlood && !isMobile(phone)
                    ? tr('Enter a 10-digit mobile number.', '10 இலக்க கைபேசி எண்ணை எழுதவும்.')
                    : _photo != null && !_own
                        ? tr('Confirm that you took this photo.', 'படத்தை நீங்கள் எடுத்ததாக உறுதிசெய்யவும்.')
                        : null;
    if (wrong != null) return saySalon(context, wrong);
    if (!await ensureSignedIn(context) || !mounted) return;
    setState(() => _busy = true);
    try {
      final made = BoardPost.fromJson(await ApiClient.instance.addToBoard({
        'kind': widget.kind,
        'category': _isBlood ? '' : _kind,
        'title': _isBlood ? '' : title,
        'details': _details.text.trim(),
        'town': _town,
        'place': place,
        'day': isoDay(_day),
        if (_isBlood) ...{'blood_group': _group, 'units': _units, 'phone': phone},
      }));
      final note = await sendPhoto('board:${made.id}', title, _photo);
      if (_isBlood) await ApiClient.instance.writeMyPhone(phone);
      if (!mounted) return;
      saySalon(context, '${tr('Posted.', 'பதிவானது.')}$note');
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => BoardPostScreen(made.id, preview: made)));
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => SalonPage(
          title: switch (widget.kind) {
            'lost' => tr('I lost something', 'என்னுடையது தொலைந்தது'),
            'found' => tr('I found something', 'எனக்கு ஒன்று கிடைத்தது'),
            _ => tr('Ask for blood', 'இரத்தம் கேள்'),
          },
          children: [
            if (_isBlood) ...[
              SalonHead(tr('Blood group', 'இரத்த வகை')),
              Wrap(spacing: 7, runSpacing: 7, children: [
                for (final g in bloodGroups)
                  salonChip(g, _group == g, () => setState(() => _group = g)),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: SalonHead(tr('Units', 'யூனிட்'))),
                IconButton(
                    tooltip: tr('Fewer', 'குறை'),
                    onPressed: _units > 1 ? () => setState(() => _units--) : null,
                    icon: const Icon(Icons.remove_circle_outline_rounded)),
                Text('$_units', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                IconButton(
                    tooltip: tr('More', 'கூட்டு'),
                    onPressed: _units < 10 ? () => setState(() => _units++) : null,
                    icon: const Icon(Icons.add_circle_outline_rounded)),
              ]),
            ] else ...[
              Wrap(spacing: 7, runSpacing: 7, children: [
                for (final k in itemKinds.keys)
                  salonChip(itemKind(k), _kind == k, () => setState(() => _kind = k)),
              ]),
              const SizedBox(height: 14),
              TextField(
                  controller: _title,
                  maxLength: 100,
                  decoration: InputDecoration(
                      labelText: tr('What is it?', 'அது என்ன?'),
                      hintText: tr('Brown leather wallet', 'பழுப்பு நிறப் பணப்பை'))),
            ],
            const SizedBox(height: 8),
            TextField(
                controller: _place,
                maxLength: 160,
                decoration: InputDecoration(
                    labelText: _isBlood
                        ? tr('Hospital and ward', 'மருத்துவமனை, வார்டு')
                        : widget.kind == 'lost'
                            ? tr('Where did you lose it?', 'எங்கே தொலைந்தது?')
                            : tr('Where did you find it?', 'எங்கே கிடைத்தது?'))),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _town,
              isExpanded: true,
              decoration: InputDecoration(labelText: tr('Nearest town', 'அருகிலுள்ள ஊர்')),
              items: [
                for (final t in transitTowns)
                  DropdownMenuItem(value: t.name, child: Text(townName(t.name))),
              ],
              onChanged: (v) => setState(() => _town = v ?? _town),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
                onPressed: _pickDay,
                icon: const Icon(Icons.event_rounded, size: 18),
                label: Text(_isBlood
                    ? tr('Needed by ${niceDay(_day)}', '${niceDay(_day)}-க்குள் தேவை')
                    : niceDay(_day))),
            const SizedBox(height: 14),
            TextField(
                controller: _details,
                minLines: 2,
                maxLines: 6,
                maxLength: 800,
                decoration: InputDecoration(
                    labelText: tr('Anything else? (optional)', 'வேறு விவரம்? (விருப்பம்)'),
                    helperMaxLines: 4,
                    helperText: switch (widget.kind) {
                      'lost' => tr('Colour, size or marks. No phone or ID numbers.', 'நிறம், அளவு, அடையாளம். தொலைபேசி, அட்டை எண் வேண்டாம்.'),
                      'found' => tr('Keep one detail back, so you can ask the owner about it. No names or ID numbers.',
                          'உரியவரைச் சரிபார்க்க ஒரு அடையாளத்தை எழுதாமல் விடவும். பெயர், அட்டை எண் வேண்டாம்.'),
                      _ => tr('Do not write the patient\'s name or illness.', 'நோயாளியின் பெயர், நோய் எழுத வேண்டாம்.'),
                    })),
            const SizedBox(height: 10),
            if (_isBlood)
              TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                      labelText: tr('Mobile number of someone at the hospital', 'மருத்துவமனையில் இருப்பவரின் எண்'),
                      helperMaxLines: 3,
                      helperText: tr('Shown only to people who say they can give.', 'கொடுக்க முன்வருபவர்களுக்கு மட்டும் தெரியும்.')))
            else ...[
              if (_kind == 'documents')
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                      tr('Cover the name, number and face before you add a photo of a card.',
                          'அட்டையின் படம் சேர்க்கும் முன் பெயர், எண், முகத்தை மறைக்கவும்.'),
                      style: TextStyle(fontWeight: FontWeight.w800, color: fore(Color(0xFF8A1C1C)))),
                ),
              PhotoBox(
                  bytes: _photo,
                  confirmed: _own,
                  enabled: !_busy,
                  onChanged: (b, ok) => setState(() {
                        _photo = b;
                        _own = ok;
                      })),
            ],
            const SizedBox(height: 18),
            FilledButton(
                onPressed: _busy ? null : _send,
                child: Text(_busy
                    ? tr('Posting…', 'பதிவாகிறது…')
                    : _isBlood
                        ? tr('Post and alert donors', 'பதிவிட்டு கொடையாளருக்குத் தெரிவி')
                        : tr('Post for everyone to see', 'அனைவரும் பார்க்கப் பதிவிடு'))),
            const SizedBox(height: 10),
            Text(
                _isBlood
                    ? tr('We cannot promise a donor. Keep asking the hospital blood bank too.',
                        'கொடையாளர் கிடைப்பார் என உறுதி அளிக்க முடியாது. மருத்துவமனை இரத்த வங்கியையும் தொடர்ந்து கேளுங்கள்.')
                    : tr('For a stolen thing, or lost ID cards, also tell the police.',
                        'திருடப்பட்டிருந்தால் அல்லது அடையாள அட்டை தொலைந்தால் காவல்துறையிலும் தெரிவிக்கவும்.'),
                style: _small),
          ],
        ),
      );
}

/// Posts people reported, for moderators.
class ReviewBoardScreen extends StatefulWidget {
  const ReviewBoardScreen({super.key});
  @override
  State<ReviewBoardScreen> createState() => _ReviewBoardScreenState();
}

class _ReviewBoardScreenState extends State<ReviewBoardScreen> {
  List<Map<String, dynamic>>? _rows;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = '');
    try {
      final rows = await ApiClient.instance.getBoardFlags();
      if (mounted) setState(() => _rows = rows);
    } catch (e) {
      if (mounted) setState(() => _error = salonError(e));
    }
  }

  Future<void> _decide(Map<String, dynamic> x, bool remove) async {
    try {
      await ApiClient.instance.decideBoardFlag('${x['id']}', remove);
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) =>
      SalonPage(title: tr('Review lost, found and blood', 'தொலைந்தவை, கிடைத்தவை, இரத்தம் சரிபார்'), onRefresh: _load, children: [
        if (_error.isNotEmpty)
          EmptyNote(
              icon: Icons.wifi_off_rounded,
              title: tr('This did not load', 'இது ஏற்றப்படவில்லை'),
              body: _error,
              actions: [('Try again', _load)])
        else if (_rows == null)
          const Center(child: CircularProgressIndicator())
        else if (_rows!.isEmpty)
          EmptyNote(
              icon: Icons.fact_check_rounded,
              title: tr('Nothing is waiting', 'காத்திருப்பவை எதுவும் இல்லை'),
              body: tr('Posts that people report show here. Three reports hide one until you decide.', 'மக்கள் புகாரளிக்கும் பதிவுகள் இங்கே தெரியும். மூன்று புகார்கள் வந்தால் நீங்கள் முடிவெடுக்கும் வரை மறைக்கப்படும்.'))
        else
          for (final x in _rows!)
            SalonBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SalonHead('${x['title']}'),
                Text('${x['body']}\n\nWritten by ${x['person']}\nReported for: ${(x['reasons'] as List).join(', ')}',
                    style: const TextStyle(fontSize: 14.5, height: 1.5)),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton(onPressed: () => _decide(x, false), child: Text(tr('Keep it', 'வைத்திரு'))),
                  OutlinedButton(
                      onPressed: () => _decide(x, true), child: Text(tr('Remove for good', 'நிரந்தரமாக நீக்கு'))),
                ]),
              ]),
            ),
      ]);
}

/// Home panel with both.
class BoardSection extends StatelessWidget {
  const BoardSection({super.key});

  Widget _tile(BuildContext context, Color color, IconData icon, String title, String text, Widget page) =>
      Material(
        color: color,
        borderRadius: BorderRadius.circular(26),
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(children: [
              Icon(icon, color: salonLime, size: 32),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                  Text(text, style: const TextStyle(color: Color(0xFFF1E6EA), fontSize: 13.5, height: 1.4)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white70),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => Column(children: [
          _tile(context, _blood, Icons.bloodtype_rounded, tr('Blood needed', 'இரத்தம் தேவை'),
              tr('Ask for blood, or join as a donor', 'இரத்தம் கேளுங்கள் அல்லது கொடையாளராகுங்கள்'),
              const BoardScreen(blood: true)),
          const SizedBox(height: 10),
          _tile(context, _slate, Icons.travel_explore_rounded, tr('Lost and found', 'தொலைந்தவை, கிடைத்தவை'),
              tr('Phones, wallets, keys, bags and pets', 'கைபேசி, பணப்பை, சாவி, பை, பிராணிகள்'),
              const BoardScreen()),
        ]),
      );
}
