import 'package:flutter/material.dart';

import 'core/api_client.dart';
import 'empty_state.dart';
import 'spot_detail_screen.dart' show openLink;

/// Number of announcements newer than the last time this person looked.
final unreadNotices = ValueNotifier<int>(0);
bool _checked = false;

Future<void> _refreshUnread() async {
  try {
    final items = await ApiClient.instance.getNotices();
    final seen = await ApiClient.instance.noticesSeenAt();
    unreadNotices.value = items
        .where((n) => seen == null || n.createdAt.isAfter(seen))
        .length;
  } catch (_) {
    // No dot when we cannot tell.
  }
}

/// The bell. It shows a dot only when there is something new to read.
class NoticeBell extends StatefulWidget {
  const NoticeBell({super.key});
  @override
  State<NoticeBell> createState() => _NoticeBellState();
}

class _NoticeBellState extends State<NoticeBell> {
  @override
  void initState() {
    super.initState();
    if (!_checked) {
      _checked = true;
      _refreshUnread();
    }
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
  const NoticesScreen({super.key});
  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  List<Notice>? _items;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final items = await ApiClient.instance.getNotices();
      if (!mounted) return;
      setState(() => _items = items);
      unreadNotices.value = 0;
      if (items.isNotEmpty) {
        final newest = items
            .map((n) => n.createdAt)
            .reduce((a, b) => a.isAfter(b) ? a : b);
        await ApiClient.instance.markNoticesSeen(newest);
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F4FA),
      appBar: AppBar(title: const Text('Notifications')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(children: [
            if (_failed)
              EmptyNote(
                  icon: Icons.wifi_off_rounded,
                  title: 'Notifications did not load',
                  body: 'Check your connection and try again.',
                  actions: [('Try again', _load)])
            else if (items == null)
              const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()))
            else if (items.isEmpty)
              EmptyNote(
                  icon: Icons.notifications_none_rounded,
                  title: 'You are all caught up',
                  body:
                      'Announcements from the Namma Kumari team will show here. For official warnings, use the government alert site.',
                  actions: [
                    ('Official alerts',
                        () => openLink('https://sachet.ndma.gov.in/')),
                  ])
            else
              for (final n in items)
                Container(
                  margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20)),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(n.title,
                            style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: n.severity == 'emergency'
                                    ? const Color(0xFFB91C1C)
                                    : const Color(0xFF17121F))),
                        const SizedBox(height: 5),
                        Text(n.body,
                            style: const TextStyle(fontSize: 14, height: 1.5)),
                        const SizedBox(height: 8),
                        Text(
                            '${n.author} · ${n.createdAt.toLocal().toString().substring(0, 16)}',
                            style: const TextStyle(
                                fontSize: 12.5, color: Color(0xFF5B5468))),
                      ]),
                ),
          ]),
        ),
      ),
    );
  }
}
