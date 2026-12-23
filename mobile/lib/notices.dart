import 'package:flutter/material.dart';

import 'alerts.dart';
import 'city_prefs.dart';
import 'core/api_client.dart';
import 'empty_state.dart';
import 'salons.dart' show SalonBox, SalonHead, SalonPage, niceDay, niceTime, clockOf, salonMuted;
import 'spot_detail_screen.dart' show openLink;
import 'theme.dart';

/// Something about this person's own bookings, orders or shop.
class PersonalAlert {
  final String title, body, go;
  final bool read;
  final DateTime at;
  PersonalAlert.fromJson(Map<String, dynamic> j)
      : title = j['title'] as String,
        body = j['body'] as String,
        go = j['go'] as String,
        read = j['read'] == true,
        at = DateTime.parse(j['created_at'] as String)
            .toUtc()
            .add(const Duration(hours: 5, minutes: 30));
}

/// New announcements, plus this person's unread alerts.
final unreadNotices = ValueNotifier<int>(0);
DateTime? _checkedAt;

Future<void> _refreshUnread() async {
  // Several pages show the bell, so ask at most once a minute.
  final now = DateTime.now();
  if (_checkedAt != null && now.difference(_checkedAt!).inSeconds < 60) return;
  _checkedAt = now;
  var mine = 0;
  try {
    if (await ApiClient.instance.hasSessionSafe()) {
      mine = (await ApiClient.instance.getAlerts('en'))['unread'] as int;
    }
  } catch (_) {
    // Announcements can still be counted.
  }
  try {
    final items = await ApiClient.instance.getNotices();
    final seen = await ApiClient.instance.noticesSeenAt();
    unreadNotices.value = mine +
        items.where((n) => seen == null || n.createdAt.isAfter(seen)).length;
  } catch (_) {
    unreadNotices.value = mine;
  }
}

/// The bell. It shows a dot only when there is something new to read.
class NoticeBell extends StatefulWidget {
  const NoticeBell({super.key});
  @override
  State<NoticeBell> createState() => _NoticeBellState();
}

class _NoticeBellState extends State<NoticeBell> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshUnread();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshUnread();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: unreadNotices,
        builder: (context, count, _) => IconButton(
          tooltip: count == 0 ? 'Notifications' : '$count new notifications',
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const NoticesScreen())),
          icon: Badge(
              isLabelVisible: count > 0,
              label: Text('$count'),
              child: const Icon(Icons.notifications_none_rounded, size: 26)),
        ),
      );
}

class NoticesScreen extends StatefulWidget {
  final List<PersonalAlert>? alerts;
  const NoticesScreen({super.key, this.alerts});
  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  List<Notice>? _items;
  late List<PersonalAlert> _mine = widget.alerts ?? const [];
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    var failed = false;
    if (widget.alerts == null && await ApiClient.instance.hasSessionSafe()) {
      try {
        final r =
            await ApiClient.instance.getAlerts(tamilOn.value ? 'ta' : 'en');
        if (!mounted) return;
        setState(() => _mine = [
              for (final a in r['items'] as List<dynamic>)
                PersonalAlert.fromJson(a as Map<String, dynamic>)
            ]);
        if ((r['unread'] as int) > 0) await ApiClient.instance.markAlertsRead();
      } catch (_) {
        failed = true;
      }
    }
    try {
      final items = await ApiClient.instance.getNotices();
      if (!mounted) return;
      setState(() => _items = items);
      if (items.isNotEmpty) {
        final newest = items
            .map((n) => n.createdAt)
            .reduce((a, b) => a.isAfter(b) ? a : b);
        await ApiClient.instance.markNoticesSeen(newest);
      }
    } catch (_) {
      failed = true;
    }
    if (!failed) unreadNotices.value = 0;
    if (mounted) setState(() => _failed = failed);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final items = _items;
          return SalonPage(
            title: tr('Alerts', 'அறிவிப்புகள்'),
            onRefresh: _load,
            children: [
              const AlertSwitch(),
              if (_mine.isNotEmpty) ...[
                SalonHead(tr('Your bookings and orders', 'உங்கள் முன்பதிவு, ஆர்டர்')),
                for (final a in _mine) _alert(a),
                const SizedBox(height: 8),
              ],
              if (_failed)
                EmptyNote(
                    icon: Icons.wifi_off_rounded,
                    title: tr('Some alerts did not load', 'சில அறிவிப்புகள் கிடைக்கவில்லை'),
                    body: tr('Check your connection and try again.',
                        'இணைப்பைப் பார்த்து மீண்டும் முயலவும்.'),
                    actions: [(tr('Try again', 'மீண்டும் முயல்க'), _load)])
              else if (items == null)
                const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()))
              else if (items.isEmpty && _mine.isEmpty)
                EmptyNote(
                    icon: Icons.notifications_none_rounded,
                    title: tr('You are all caught up', 'புதிதாக எதுவும் இல்லை'),
                    body: tr(
                        'News about your bookings and orders, and announcements from the Namma Kumari team, will show here. For official warnings, use the government alert site.',
                        'உங்கள் முன்பதிவு, ஆர்டர் செய்திகளும் நம்ம குமரி அறிவிப்புகளும் இங்கே தோன்றும். அரசு எச்சரிக்கைக்கு அரசுத் தளத்தைப் பார்க்கவும்.'),
                    actions: [
                      (tr('Official alerts', 'அரசு எச்சரிக்கை'),
                          () => openLink('https://sachet.ndma.gov.in/')),
                    ]),
              if (items != null && items.isNotEmpty)
                SalonHead(tr('Announcements', 'பொது அறிவிப்புகள்')),
              for (final n in items ?? const <Notice>[])
                SalonBox(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(n.title,
                            style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: n.severity == 'emergency'
                                    ? fore(Color(0xFFB91C1C))
                                    : fore(Color(0xFF17121F)))),
                        const SizedBox(height: 5),
                        Text(n.body,
                            style: const TextStyle(fontSize: 14, height: 1.5)),
                        const SizedBox(height: 8),
                        Text(
                            '${n.author} · ${n.createdAt.toLocal().toString().substring(0, 16)}',
                            style: TextStyle(
                                fontSize: 12.5, color: fore(salonMuted))),
                      ]),
                ),
            ],
          );
        },
      );

  Widget _alert(PersonalAlert a) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: a.read ? paint(Colors.white) : paint(Color(0xFFF1FFD6)),
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: a.go == 'alerts' ? null : () => openAlertPage(context, a.go),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.title,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 3),
                        Text(a.body,
                            style: const TextStyle(fontSize: 14, height: 1.45)),
                        const SizedBox(height: 5),
                        Text(
                            '${niceDay(a.at)}, ${niceTime(clockOf(a.at.hour * 60 + a.at.minute))}',
                            style: TextStyle(
                                fontSize: 12.5, color: fore(salonMuted))),
                      ]),
                ),
                if (a.go != 'alerts') const Icon(Icons.chevron_right_rounded),
              ]),
            ),
          ),
        ),
      );
}
