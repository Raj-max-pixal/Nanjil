import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import 'city_prefs.dart';
import 'compose.dart' show ReportScreen;
import 'core/api_client.dart';
import 'empty_state.dart';
import 'gov_services.dart' show GovServicesScreen;
import 'near_me.dart';
import 'platform/web_tools.dart';
import 'salons.dart'
    show SalonBox, SalonHead, SalonPage, niceDay, salonChip, salonError, salonInk, salonLime, salonMuted, saySalon;
import 'spot_detail_screen.dart' show openLink;
import 'transit_data.dart';
import 'ui/auth_prompt.dart';
import 'outbox.dart';
import 'problems_map.dart';
import 'theme.dart';

const _site = 'https://namma-kumari-web-2kf8.onrender.com';
const _red = Color(0xFF8A1C1C);

/// Kinds of problem. The English name is what the server keeps.
const problemKinds = <String, (String, IconData)>{
  'Road damage': ('சாலை சேதம்', Icons.construction_rounded),
  'Garbage': ('குப்பை', Icons.delete_outline_rounded),
  'Water supply': ('குடிநீர்', Icons.water_drop_outlined),
  'Drainage': ('வடிகால்', Icons.water_damage_outlined),
  'Electricity': ('மின்சாரம்', Icons.bolt_rounded),
  'Streetlight': ('தெருவிளக்கு', Icons.lightbulb_outline_rounded),
  'Stray animals': ('தெருநாய், கால்நடை', Icons.pets_rounded),
  'Mosquitoes': ('கொசு', Icons.pest_control_rounded),
  'Risky tree': ('ஆபத்தான மரம்', Icons.park_outlined),
  'Public toilet': ('பொதுக் கழிப்பறை', Icons.wc_rounded),
  'Plastic waste': ('பிளாஸ்டிக் குப்பை', Icons.recycling_rounded),
  'Tree cut or damaged': ('மரம் வெட்டுதல், சேதம்', Icons.forest_rounded),
  'Public transport': ('பொதுப் போக்குவரத்து', Icons.directions_bus_outlined),
  'Other': ('மற்றவை', Icons.more_horiz_rounded),
};

String problemKind(String k) => tr(k, problemKinds[k]?.$1 ?? k);

String townName(String town) =>
    tr(town, transitTowns.where((t) => t.name == town).firstOrNull?.ta ?? town);

String problemStatus(String s) => switch (s) {
      'submitted' => tr('Open', 'தீரவில்லை'),
      'awaiting_review' => tr('Being checked', 'சரிபார்க்கப்படுகிறது'),
      'verified' => tr('Checked', 'சரிபார்க்கப்பட்டது'),
      'assigned' => tr('Assigned', 'ஒப்படைக்கப்பட்டது'),
      'in_progress' => tr('Work started', 'பணி தொடங்கியது'),
      'resolved' => tr('Fixed', 'சரியானது'),
      'closed' => tr('Closed', 'முடிந்தது'),
      'rejected' => tr('Not accepted', 'ஏற்கப்படவில்லை'),
      'duplicate' => tr('Already reported', 'ஏற்கெனவே பதிவானது'),
      'reopened' => tr('Back again', 'மீண்டும் உள்ளது'),
      _ => tr('More details needed', 'கூடுதல் விவரம் தேவை'),
    };

String _ago(DateTime at) {
  final d = DateTime.now().toUtc().difference(at.toUtc());
  if (d.inMinutes < 1) return tr('Just now', 'இப்போது');
  if (d.inHours < 1) return tr('${d.inMinutes} min ago', '${d.inMinutes} நிமிடம் முன்');
  if (d.inDays < 1) return tr('${d.inHours} h ago', '${d.inHours} மணி முன்');
  if (d.inDays < 7) return tr('${d.inDays} d ago', '${d.inDays} நாள் முன்');
  return niceDay(at.toLocal());
}

class Problem {
  final String id, reference, title, category, description, locality, status, hidden;
  final String? photoUrl, name, department;
  final double? lat, lng;
  final bool official, mine, supported;
  final int supports, comments;
  final DateTime at;
  final List<Map<String, dynamic>> discussion, steps;

  Problem.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        reference = j['reference'] as String,
        title = j['title'] as String,
        category = j['category'] as String,
        description = j['description'] as String,
        locality = j['locality'] as String,
        status = j['status'] as String,
        hidden = j['hidden'] as String? ?? '',
        photoUrl = ApiClient.absolute(j['photo_url'] as String?),
        name = j['name'] as String?,
        department = j['department'] as String?,
        lat = (j['latitude'] as num?)?.toDouble(),
        lng = (j['longitude'] as num?)?.toDouble(),
        official = j['official'] == true,
        mine = j['mine'] == true,
        supported = j['supported'] == true,
        supports = j['supports'] as int,
        comments = j['comments'] as int,
        at = DateTime.parse(j['created_at'] as String),
        discussion = (j['discussion'] as List<dynamic>? ?? const []).cast(),
        steps = (j['steps'] as List<dynamic>? ?? const []).cast();

  bool get fixed => status == 'resolved' || status == 'closed';
  bool get open => !fixed && status != 'rejected' && status != 'duplicate';

  /// The poster counts as the first person affected.
  int get affected => supports + 1;
}

Future<void> shareProblem(BuildContext context, Problem p) async {
  final link = '$_site/?problem=${p.id}';
  final text = tr('City problem in ${p.locality}: ${p.title}',
      '${townName(p.locality)} பிரச்சனை: ${p.title}');
  if (await shareLink(text, link)) return;
  await Clipboard.setData(ClipboardData(text: '$text\n$link'));
  if (context.mounted) {
    saySalon(context, tr('Link copied. Paste it anywhere.', 'இணைப்பு நகலெடுக்கப்பட்டது. எங்கும் ஒட்டலாம்.'));
  }
}

/// Photo, words and place of one problem.
class _ProblemBody extends StatelessWidget {
  final Problem p;
  final bool full;
  const _ProblemBody(this.p, {this.full = false});

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (p.photoUrl != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.network(p.photoUrl!,
                  height: full ? 280 : 190,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  semanticLabel: p.title,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            ),
          ),
        Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                      color: p.fixed
                          ? paint(Color(0xFFD5F5E3))
                          : p.open
                              ? paint(Color(0xFFFDE4D3))
                              : paint(Color(0xFFECE8F4)),
                      borderRadius: BorderRadius.circular(99)),
                  child: Text(problemStatus(p.status),
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: p.fixed
                              ? fore(Color(0xFF0B5A35))
                              : p.open
                                  ? fore(Color(0xFF8A3208))
                                  : fore(Color(0xFF4B4458))))),
              Text('${problemKind(p.category)} · ${townName(p.locality)} · ${_ago(p.at)}',
                  style: TextStyle(fontSize: 13, color: fore(salonMuted))),
            ]),
        const SizedBox(height: 8),
        Text(p.title,
            style: TextStyle(
                fontSize: full ? 23 : 18,
                height: 1.25,
                fontWeight: FontWeight.w900)),
        const SizedBox(height: 5),
        Text(p.description,
            maxLines: full ? null : 3,
            overflow: full ? null : TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14.5, height: 1.5)),
        if (p.name != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(tr('Posted by ${p.name}', 'பதிவிட்டவர்: ${p.name}'),
                style: TextStyle(fontSize: 13, color: fore(salonMuted))),
          ),
        if (p.hidden.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
                p.hidden == 'removed'
                    ? tr('A moderator removed this post.', 'மதிப்பாய்வாளர் இந்தப் பதிவை நீக்கினார்.')
                    : tr('Hidden from others while a moderator checks it.',
                        'மதிப்பாய்வாளர் பார்க்கும் வரை மற்றவர்களுக்குத் தெரியாது.'),
                style: const TextStyle(
                    fontSize: 13.5, fontWeight: FontWeight.w700, color: _red)),
          ),
      ]);
}

Widget _supportButton(Problem p, VoidCallback? tap) => FilledButton.icon(
    style: FilledButton.styleFrom(
        backgroundColor: p.supported ? salonInk : brand(salonLime),
        foregroundColor: p.supported ? salonLime : salonInk),
    onPressed: tap,
    icon: Icon(
        p.supported ? Icons.check_circle_rounded : Icons.pan_tool_alt_rounded,
        size: 18),
    label: Text(p.mine
        ? tr('${p.affected} affected', 'பாதிப்பு ${p.affected} பேர்')
        : tr('Me too · ${p.affected}', 'எனக்கும் · ${p.affected}')));

/// Every problem people posted, for everyone to see.
class ProblemsScreen extends StatefulWidget {
  final bool mine;
  final List<Problem>? problems;
  const ProblemsScreen({super.key, this.mine = false, this.problems});
  @override
  State<ProblemsScreen> createState() => _ProblemsScreenState();
}

class _ProblemsScreenState extends State<ProblemsScreen> {
  late List<Problem>? _all = widget.problems;
  late bool _mine = widget.mine;
  bool _failed = false, _busy = false;
  String _kind = '', _town = '', _show = 'new', _q = '';
  LatLng? _here;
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
      final rows = await ApiClient.instance.getProblems(mine: _mine);
      if (mounted && ask == _ask) {
        setState(() => _all = rows.map(Problem.fromJson).toList());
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
    });
    _load();
  }

  Future<void> _post() async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => const ReportScreen()));
    if (mounted) _load();
  }

  Future<void> _openOne(Problem p) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => ProblemScreen(p.id, preview: p)));
    if (mounted) _load();
  }

  Future<void> _support(Problem p) async {
    if (_busy || !await ensureSignedIn(context) || !mounted) return;
    _busy = true;
    try {
      final next = Problem.fromJson(
          await ApiClient.instance.supportProblem(p.id, !p.supported));
      if (mounted) {
        setState(() => _all = [for (final x in _all!) x.id == p.id ? next : x]);
      }
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
    _busy = false;
  }

  double _km(Problem p) => p.lat == null || p.lng == null || _here == null
      ? 9999
      : const Distance().as(LengthUnit.Meter, _here!, LatLng(p.lat!, p.lng!)) / 1000;

  List<Problem> get _shown {
    final q = _q.toLowerCase();
    final rows = [
      for (final p in _all ?? const <Problem>[])
        if ((_kind.isEmpty || p.category == _kind) &&
            (_town.isEmpty || p.locality == _town) &&
            (_mine || (_show == 'fixed' ? p.fixed : p.open)) &&
            '${p.title} ${p.description} ${p.locality} ${p.reference}'
                .toLowerCase()
                .contains(q))
          p
    ];
    if (_here != null) {
      rows.sort((a, b) => _km(a).compareTo(_km(b)));
    } else if (_show == 'top') {
      rows.sort((a, b) => b.supports != a.supports
          ? b.supports.compareTo(a.supports)
          : b.at.compareTo(a.at));
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final shown = _shown;
          final towns = {for (final p in _all ?? const <Problem>[]) p.locality};
          return SalonPage(
            title: tr('City problems', 'நகரப் பிரச்சனைகள்'),
            onRefresh: _load,
            children: [
              SalonBox(
                color: _red,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('See it? Post it. Get it noticed.', 'பார்த்தால் பதிவிடுங்கள். அனைவரும் அறியட்டும்.'),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          height: 1.2,
                          fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text(
                      tr('Everyone can see problems here, say "Me too", comment and share.',
                          'அனைவரும் பார்க்கலாம், "எனக்கும்" சொல்லலாம், கருத்து எழுதலாம், பகிரலாம்.'),
                      style: const TextStyle(
                          color: Color(0xFFF8D9D3), fontSize: 14, height: 1.45)),
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton.icon(
                        style: FilledButton.styleFrom(
                            backgroundColor: brand(salonLime), foregroundColor: salonInk),
                        onPressed: _post,
                        icon: const Icon(Icons.campaign_rounded, size: 18),
                        label: Text(tr('Post a problem', 'பிரச்சனையைப் பதிவிடு'))),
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
              const OutboxBanner(),
              if (_mine && (_all ?? const []).isNotEmpty)
                SalonBox(
                    child: Text(
                        tr('Your posts: ${_all!.where((p) => p.open).length} open, ${_all!.where((p) => p.fixed).length} fixed', 'உங்கள் பதிவுகள்: ${_all!.where((p) => p.open).length} நிலுவை, ${_all!.where((p) => p.fixed).length} சரியானவை'),
                        style: const TextStyle(fontWeight: FontWeight.w800))),
              if ((_all ?? const []).isNotEmpty) ...[
                TextField(
                    onChanged: (v) => setState(() => _q = v.trim()),
                    decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded),
                        hintText: tr('Search problems', 'பிரச்சனையைத் தேடுக'))),
                const SizedBox(height: 10),
                Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (!_mine)
                        for (final f in [
                          ('new', tr('Newest', 'புதியவை')),
                          ('top', tr('Most affected', 'அதிகம் பாதித்தவை')),
                          ('fixed', tr('Fixed', 'சரியானவை')),
                        ])
                          salonChip(f.$2, _show == f.$1,
                              () => setState(() => _show = f.$1)),
                      NearMeChip(
                          here: _here,
                          onChanged: (v) => setState(() => _here = v)),
                      ActionChip(
                          avatar: const Icon(Icons.map_rounded, size: 17),
                          label: Text(tr('Map', 'வரைபடம்')),
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProblemsMapScreen(shown)))),
                    ]),
                const SizedBox(height: 7),
                Wrap(spacing: 7, runSpacing: 7, children: [
                  salonChip(tr('All kinds', 'அனைத்து வகை'), _kind.isEmpty,
                      () => setState(() => _kind = '')),
                  for (final k in problemKinds.keys)
                    if (_all!.any((p) => p.category == k))
                      salonChip(problemKind(k), _kind == k,
                          () => setState(() => _kind = k)),
                ]),
                if (towns.length > 1)
                  SizedBox(
                    width: 230,
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: towns.contains(_town) ? _town : '',
                      onChanged: (v) => setState(() => _town = v ?? ''),
                      items: [
                        DropdownMenuItem(
                            value: '', child: Text(tr('Every town', 'அனைத்து ஊர்களும்'))),
                        for (final t in towns.toList()..sort())
                          DropdownMenuItem(
                              value: t,
                              child: Text(townName(t), overflow: TextOverflow.ellipsis)),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
              ],
              if (_failed)
                EmptyNote(
                    icon: Icons.wifi_off_rounded,
                    title: tr('Problems did not load', 'பதிவுகள் கிடைக்கவில்லை'),
                    body: tr('The server may be waking up. Try again in a minute.',
                        'சர்வர் தொடங்கிக்கொண்டிருக்கலாம். ஒரு நிமிடத்தில் முயலவும்.'),
                    actions: [(tr('Try again', 'மீண்டும் முயல்க'), _load)])
              else if (_all == null)
                const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(child: CircularProgressIndicator()))
              else if (shown.isEmpty)
                EmptyNote(
                    icon: Icons.campaign_rounded,
                    title: _mine && _all!.isEmpty
                        ? tr('You have not posted anything', 'நீங்கள் எதுவும் பதிவிடவில்லை')
                        : _all!.isEmpty
                            ? tr('No problems posted yet', 'இன்னும் பதிவுகள் இல்லை')
                            : tr('Nothing matches', 'பொருந்தவில்லை'),
                    body: tr('Seen a pothole, a broken streetlight or uncollected garbage? Post it with a photo.',
                        'பள்ளம், எரியாத தெருவிளக்கு, அள்ளாத குப்பை? படத்துடன் பதிவிடுங்கள்.'),
                    actions: [(tr('Post a problem', 'பிரச்சனையைப் பதிவிடு'), _post)])
              else
                for (final p in shown) _card(p),
            ],
          );
        },
      );

  Widget _card(Problem p) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: paint(Colors.white),
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => _openOne(p),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _ProblemBody(p),
                const SizedBox(height: 12),
                if (p.hidden.isEmpty)
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    _supportButton(p, p.mine ? null : () => _support(p)),
                    OutlinedButton.icon(
                        onPressed: () => _openOne(p),
                        icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                        label: Text(tr('Comment · ${p.comments}', 'கருத்து · ${p.comments}'))),
                    OutlinedButton.icon(
                        onPressed: () => shareProblem(context, p),
                        icon: const Icon(Icons.share_rounded, size: 18),
                        label: Text(tr('Share', 'பகிர்'))),
                  ]),
              ]),
            ),
          ),
        ),
      );
}

/// One problem with its comments and updates.
class ProblemScreen extends StatefulWidget {
  final String id;
  final Problem? preview, loaded;
  const ProblemScreen(this.id, {super.key, this.preview, this.loaded});
  @override
  State<ProblemScreen> createState() => _ProblemScreenState();
}

class _ProblemScreenState extends State<ProblemScreen> {
  late Problem? _p = widget.loaded ?? widget.preview;
  final _text = TextEditingController();
  bool _busy = false, _ready = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _ready = widget.loaded != null;
    if (!_ready) _load();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() => _run(() => ApiClient.instance.getProblem(widget.id), first: true);

  Future<bool> _run(Future<Map<String, dynamic>> Function() work,
      {bool first = false}) async {
    if (_busy) return false;
    setState(() {
      _busy = true;
      _error = '';
    });
    var ok = false;
    try {
      final next = Problem.fromJson(await work());
      ok = true;
      if (mounted) {
        setState(() {
          _p = next;
          _ready = true;
        });
      }
    } catch (e) {
      if (mounted) {
        first ? setState(() => _error = salonError(e)) : saySalon(context, salonError(e));
      }
    }
    if (mounted) setState(() => _busy = false);
    return ok;
  }

  Future<void> _signed(Future<void> Function() work) async {
    if (await ensureSignedIn(context) && mounted) await work();
  }

  Future<void> _comment() => _signed(() async {
        final body = _text.text.trim();
        if (body.isEmpty) {
          if (mounted) saySalon(context, tr('Write a comment first.', 'முதலில் கருத்து எழுதவும்.'));
          return;
        }
        if (await _run(() => ApiClient.instance.commentOnProblem(widget.id, body))) {
          _text.clear();
        }
      });

  Future<void> _flag(String kind, String id) => _signed(() async {
        final reason = await showDialog<String>(
            context: context,
            builder: (c) => SimpleDialog(
                  title: Text(tr('What is wrong with it?', 'இதில் என்ன தவறு?')),
                  children: [
                    for (final r in [
                      ('misinformation', tr('It is not true', 'உண்மை இல்லை')),
                      ('harassment', tr('It attacks a person', 'ஒருவரைத் தாக்குகிறது')),
                      ('inappropriate', tr('Rude or not suitable', 'தகாத உள்ளடக்கம்')),
                      ('spam', tr('Advertising or spam', 'விளம்பரம்')),
                      ('other', tr('Something else', 'வேறு காரணம்')),
                    ])
                      SimpleDialogOption(
                          onPressed: () => Navigator.pop(c, r.$1),
                          child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              child: Text(r.$2))),
                  ],
                ));
        if (reason == null || !mounted) return;
        try {
          await ApiClient.instance.flagProblem(kind, id, reason);
          if (mounted) {
            saySalon(context, tr('Thank you. A moderator will look.', 'நன்றி. மதிப்பாய்வாளர் பார்ப்பார்.'));
          }
        } catch (e) {
          if (mounted) saySalon(context, salonError(e));
        }
      });

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: Text(tr('Delete this post?', 'இந்தப் பதிவை நீக்கவா?')),
              content: Text(tr('The photo and every comment go too. This cannot be undone. If it is fixed, mark it as fixed instead.',
                  'படமும் கருத்துகளும் நீங்கும். திரும்பப் பெற முடியாது. சரியாகிவிட்டால் "சரியானது" எனக் குறிக்கவும்.')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(tr('Keep it', 'வைத்திரு'))),
                FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(tr('Delete post', 'பதிவை நீக்கு'))),
              ],
            ));
    if (yes != true || !mounted) return;
    try {
      await ApiClient.instance.deleteProblem(widget.id);
      if (mounted) Navigator.pop(context);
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
            title: tr('City problem', 'நகரப் பிரச்சனை'),
            onRefresh: _load,
            children: [
              if (_error.isNotEmpty)
                EmptyNote(
                    icon: Icons.info_outline_rounded,
                    title: tr('This did not load', 'கிடைக்கவில்லை'),
                    body: _error,
                    actions: [
                      (tr('Try again', 'மீண்டும் முயல்க'), _load),
                    ])
              else if (p == null)
                const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()))
              else ..._content(p),
            ],
          );
        },
      );

  List<Widget> _content(Problem p) => [
        SalonBox(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _ProblemBody(p, full: true),
            const SizedBox(height: 14),
            if (p.hidden.isEmpty)
              Wrap(spacing: 8, runSpacing: 8, children: [
                _supportButton(
                    p,
                    p.mine || _busy
                        ? null
                        : () => _signed(() => _run(() => ApiClient.instance
                            .supportProblem(p.id, !p.supported)))),
                OutlinedButton.icon(
                    onPressed: () => shareProblem(context, p),
                    icon: const Icon(Icons.share_rounded, size: 18),
                    label: Text(tr('Share', 'பகிர்'))),
                OutlinedButton.icon(
                    onPressed: () => openLink(
                        'https://wa.me/?text=${Uri.encodeComponent('${p.title}, ${p.locality}\n$_site/?problem=${p.id}')}'),
                    icon: const Icon(Icons.chat_rounded, size: 18),
                    label: const Text('WhatsApp')),
                if (p.lat != null && p.lng != null)
                  OutlinedButton.icon(
                      onPressed: () => openLink(
                          'https://www.google.com/maps/search/?api=1&query=${p.lat},${p.lng}'),
                      icon: const Icon(Icons.location_on_rounded, size: 18),
                      label: Text(tr('Map', 'வரைபடம்'))),
              ]),
            const SizedBox(height: 10),
            Text(tr('Reference ${p.reference}', 'எண் ${p.reference}'),
                style: TextStyle(fontSize: 12.5, color: fore(salonMuted))),
          ]),
        ),
        if (p.mine && p.hidden.isEmpty)
          SalonBox(
            color: const Color(0xFFE6DFF6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SalonHead(tr('Your post', 'உங்கள் பதிவு')),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (p.open || p.fixed)
                  FilledButton(
                      onPressed: _busy
                          ? null
                          : () => _run(() =>
                              ApiClient.instance.markProblemFixed(p.id, !p.fixed)),
                      child: Text(p.fixed
                          ? tr('It is back again', 'மீண்டும் உள்ளது')
                          : tr('It is fixed now', 'இப்போது சரியானது'))),
                TextButton(
                    onPressed: _delete, child: Text(tr('Delete post', 'பதிவை நீக்கு'))),
              ]),
            ]),
          ),
        if (p.steps.isNotEmpty)
          SalonBox(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SalonHead(tr('Updates', 'நிலை மாற்றங்கள்')),
              for (final s in p.steps)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text(
                      '${problemStatus('${s['status']}')}, ${_ago(DateTime.parse('${s['created_at']}'))}${'${s['note'] ?? ''}'.isEmpty ? '' : '\n${s['note']}'}',
                      style: const TextStyle(fontSize: 14.5, height: 1.45)),
                ),
              if (!p.official)
                Text(tr('Marked by the person who posted it, not by a government office.',
                    'பதிவிட்டவர் குறித்தது; அரசு அலுவலகம் அல்ல.'),
                    style: TextStyle(fontSize: 13, color: fore(salonMuted))),
            ]),
          ),
        if (p.open)
          SalonBox(
            color: const Color(0xFFFFF0C7),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  tr('Posting here does not send it to a government office. To get official action, file it with the CM Helpline too.',
                      'இங்கே பதிவிடுவது அரசு அலுவலகத்துக்குச் செல்லாது. நடவடிக்கைக்கு முதல்வர் உதவி மையத்திலும் புகார் அளிக்கவும்.'),
                  style: TextStyle(
                      fontSize: 14, height: 1.5, color: fore(Color(0xFF4A3200)))),
              const SizedBox(height: 8),
              OutlinedButton(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(
                        text: '${p.title}\n${p.description}\n${p.locality}${p.lat == null ? '' : '\nhttps://www.google.com/maps/search/?api=1&query=${p.lat},${p.lng}'}'));
                    if (!mounted) return;
                    saySalon(context, tr('Details copied. Paste them in the official form.',
                        'விவரம் நகலெடுக்கப்பட்டது. அரசுப் படிவத்தில் ஒட்டவும்.'));
                    Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const GovServicesScreen(group: 'help')));
                  },
                  child: Text(tr('Copy and open official complaint', 'நகலெடுத்து அரசுப் புகாரைத் திற'))),
            ]),
          ),
        SalonHead(tr('Comments (${p.comments})', 'கருத்துகள் (${p.comments})')),
        if (!_ready)
          const LinearProgressIndicator()
        else if (p.discussion.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(tr('No comments yet. Do you know more about it?', 'இன்னும் கருத்து இல்லை. உங்களுக்கு மேலும் தெரியுமா?'),
                style: TextStyle(fontSize: 14, color: fore(salonMuted))),
          ),
        for (final c in p.discussion) _said(p, c),
        if (p.hidden.isEmpty) ...[
          TextField(
              controller: _text,
              minLines: 1,
              maxLines: 5,
              maxLength: 800,
              decoration: InputDecoration(
                  labelText: tr('Write a comment', 'கருத்து எழுதுக'))),
          Text(tr('Your name shows with your comment. Keep it polite, and leave out phone numbers and private people\'s names.',
              'உங்கள் பெயர் கருத்துடன் தெரியும். மரியாதையாக எழுதவும்; தொலைபேசி எண், தனிநபர் பெயர் வேண்டாம்.'),
              style: TextStyle(fontSize: 13, height: 1.45, color: fore(salonMuted))),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
                onPressed: _busy ? null : _comment,
                child: Text(tr('Post comment', 'கருத்தைப் பதிவிடு'))),
          ),
          if (!p.mine)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                  onPressed: () => _flag('problem', p.id),
                  icon: const Icon(Icons.flag_outlined, size: 18),
                  label: Text(tr('Something wrong with this post?', 'இந்தப் பதிவில் தவறா?'))),
            ),
        ],
      ];

  Widget _said(Problem p, Map<String, dynamic> c) => SalonBox(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${c['name']}',
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
              Text('${c['body']}', style: const TextStyle(fontSize: 14.5, height: 1.45)),
              Text(_ago(DateTime.parse('${c['created_at']}')),
                  style: TextStyle(fontSize: 12.5, color: fore(salonMuted))),
            ]),
          ),
          IconButton(
              tooltip: c['mine'] == true
                  ? tr('Delete my comment', 'என் கருத்தை நீக்கு')
                  : tr('Report this comment', 'இந்தக் கருத்தைப் புகார் செய்'),
              onPressed: () => c['mine'] == true
                  ? _run(() => ApiClient.instance.deleteProblemComment(p.id, '${c['id']}'))
                  : _flag('comment', '${c['id']}'),
              icon: Icon(
                  c['mine'] == true ? Icons.delete_outline_rounded : Icons.flag_outlined,
                  size: 20,
                  color: fore(salonMuted))),
        ]),
      );
}

/// Moderators decide about posts and comments that people reported.
class ReviewProblemsScreen extends StatefulWidget {
  const ReviewProblemsScreen({super.key});
  @override
  State<ReviewProblemsScreen> createState() => _ReviewProblemsScreenState();
}

class _ReviewProblemsScreenState extends State<ReviewProblemsScreen> {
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
      final rows = await ApiClient.instance.getProblemFlags();
      if (mounted) setState(() => _rows = rows);
    } catch (e) {
      if (mounted) setState(() => _error = salonError(e));
    }
  }

  Future<void> _decide(Map<String, dynamic> x, bool remove) async {
    try {
      await ApiClient.instance.decideProblemFlag('${x['kind']}', '${x['id']}', remove);
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) =>
      SalonPage(title: 'Review problems', onRefresh: _load, children: [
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
              body: tr('Posts and comments that people report show here. Three reports hide one until you decide.', 'புகாரளிக்கப்படும் பதிவுகளும் கருத்துகளும் இங்கே தெரியும். மூன்று புகார்கள் வந்தால் நீங்கள் முடிவெடுக்கும் வரை மறைக்கப்படும்.'))
        else
          for (final x in _rows!)
            SalonBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SalonHead('${x['title']}'),
                Text('${x['body']}\n\nWritten by ${x['person']}\nReported for: ${(x['reasons'] as List).join(', ')}',
                    style: const TextStyle(fontSize: 14.5, height: 1.5)),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton(
                      onPressed: () => _decide(x, false), child: Text(tr('Keep it', 'வைத்திரு'))),
                  OutlinedButton(
                      onPressed: () => _decide(x, true),
                      child: Text(tr('Remove for good', 'நிரந்தரமாக நீக்கு'))),
                ]),
              ]),
            ),
      ]);
}

/// Home panel for city problems.
class ProblemsSection extends StatelessWidget {
  const ProblemsSection({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => Material(
          color: _red,
          borderRadius: BorderRadius.circular(30),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('City problems', 'நகரப் பிரச்சனைகள்'),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        height: 1.25,
                        fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text(
                    tr('Post what is broken. Everyone can support, comment and share.',
                        'பழுதானதைப் பதிவிடுங்கள். அனைவரும் ஆதரிக்கலாம், கருத்து எழுதலாம், பகிரலாம்.'),
                    style: const TextStyle(color: Color(0xFFF8D9D3), fontSize: 14)),
                const SizedBox(height: 14),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: brand(salonLime), foregroundColor: salonInk),
                      onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const ReportScreen())),
                      icon: const Icon(Icons.campaign_rounded, size: 18),
                      label: Text(tr('Post a problem', 'பிரச்சனையைப் பதிவிடு'))),
                  OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54)),
                      onPressed: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const ProblemsScreen())),
                      child: Text(tr('See all problems', 'அனைத்தும் பார்'))),
                ]),
              ]),
            ),
          ),
        ),
      );
}
