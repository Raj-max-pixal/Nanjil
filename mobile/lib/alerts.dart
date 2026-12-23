import 'package:flutter/material.dart';

import 'charity.dart';
import 'city_prefs.dart';
import 'core/api_client.dart';
import 'events.dart';
import 'green.dart';
import 'notices.dart';
import 'platform/web_tools.dart';
import 'board.dart';
import 'education.dart';
import 'everyday.dart';
import 'problems.dart';
import 'salon_booking.dart';
import 'salon_owner.dart';
import 'salons.dart';
import 'ui/auth_prompt.dart';

/// Opens the page an alert is about.
Future<void> openAlertPage(BuildContext context, String go) async {
  if (go.startsWith('problem-') && go != 'problem-mine' && go != 'problem-review') {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => ProblemScreen(go.substring(8))));
    return;
  }
  if (go.startsWith('event-') && go != 'event-mine' && go != 'event-review') {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => EventScreen(go.substring(6))));
    return;
  }
  if (go.startsWith('board-') && go != 'board-mine' && go != 'board-review') {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => BoardPostScreen(go.substring(6))));
    return;
  }
  if (go == 'green') {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const GreenScreen()));
    return;
  }
  if (go == 'charity') {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const CharityScreen()));
    return;
  }
  if (go == 'schools' || go == 'colleges' || go == 'education') {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => EducationScreen(go == 'colleges' ? 'college' : 'school')));
    return;
  }
  if (go == 'esevai' || go == 'everyday') {
    await Navigator.push(context, MaterialPageRoute(
        builder: (_) => go == 'esevai' ? const ESevaiScreen() : const EverydayScreen()));
    return;
  }
  final screen = switch (go) {
    'board-mine' => const BoardScreen(mine: true),
    'board-review' => const ReviewBoardScreen(),
    'charity-review' => const ReviewCharityScreen(),
    'bookings' => const MySalonBookingsScreen(),
    'desk' => const SalonDeskScreen(),
    'review' => const ReviewSalonsScreen(),
    'event-mine' => const EventsScreen(mine: true),
    'event-review' => const ReviewEventsScreen(),
    'problem-mine' => const ProblemsScreen(mine: true),
    'problem-review' => const ReviewProblemsScreen(),
    _ => const NoticesScreen(),
  };
  if (!await ensureSignedIn(context) || !context.mounted) return;
  await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
}

/// Turns alerts on or off for this browser. Hidden where they cannot work.
class AlertSwitch extends StatefulWidget {
  final String? state;
  const AlertSwitch({super.key, this.state});
  @override
  State<AlertSwitch> createState() => _AlertSwitchState();
}

class _AlertSwitchState extends State<AlertSwitch> {
  late String _state = widget.state ?? 'unsupported';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.state == null) _check();
  }

  Future<void> _check() async {
    try {
      final s = await pushState();
      if (mounted) setState(() => _state = s);
    } catch (_) {
      // Stays hidden.
    }
  }

  Future<void> _run(Future<String?> Function() work) async {
    setState(() => _busy = true);
    String? note;
    try {
      note = await work();
    } catch (e) {
      note = salonError(e);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (note != null) saySalon(context, note);
    _check();
  }

  Future<void> _on() async {
    if (!await ensureSignedIn(context) || !mounted) return;
    await _run(() async {
      final ok = await ApiClient.instance.turnOnPush(tamilOn.value ? 'ta' : 'en');
      return ok
          ? null
          : tr('Your browser did not allow alerts.', 'உலாவி அறிவிப்பை அனுமதிக்கவில்லை.');
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_state == 'unsupported') return const SizedBox.shrink();
    final on = _state == 'on';
    return SalonBox(
      color: on ? const Color(0xFFD5F5E3) : const Color(0xFFE6DFF6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SalonHead(on
            ? tr('Alerts are on for this browser', 'இந்த உலாவியில் அறிவிப்புகள் இயங்குகின்றன')
            : tr('Get alerts on this device', 'இந்தச் சாதனத்தில் அறிவிப்பு பெறுங்கள்')),
        Text(
            switch (_state) {
              'on' => tr('We tell you when a booking or order changes, even when the app is closed.',
                  'முன்பதிவு, ஆர்டர் மாறும்போது ஆப் மூடியிருந்தாலும் சொல்கிறோம்.'),
              'install' => tr('On iPhone, tap Share, then Add to Home Screen. Open the app from there and turn on alerts.',
                  'ஐபோனில் Share, பிறகு Add to Home Screen தட்டவும். அங்கிருந்து ஆப்பைத் திறந்து அறிவிப்பை இயக்கவும்.'),
              'blocked' => tr('Alerts are blocked for this site. Allow notifications in your browser\'s site settings, then come back.',
                  'இந்தத் தளத்துக்கு அறிவிப்பு தடுக்கப்பட்டுள்ளது. உலாவியின் தள அமைப்பில் அனுமதித்துத் திரும்பவும்.'),
              _ => tr('Hear at once when a booking or order is made, confirmed, ready or cancelled.',
                  'முன்பதிவு, ஆர்டர் வந்தாலும், உறுதியானாலும், தயாரானாலும், ரத்தானாலும் உடனே அறியலாம்.'),
            },
            style: const TextStyle(fontSize: 14, height: 1.45)),
        if (_state == 'off') ...[
          const SizedBox(height: 12),
          FilledButton.icon(
              onPressed: _busy ? null : _on,
              icon: const Icon(Icons.notifications_active_rounded, size: 18),
              label: Text(tr('Turn on alerts', 'அறிவிப்பை இயக்கு'))),
        ],
        if (on) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                          await ApiClient.instance.testPush();
                          return tr('Test alert sent.', 'சோதனை அறிவிப்பு அனுப்பப்பட்டது.');
                        }),
                child: Text(tr('Send a test', 'சோதித்துப் பார்'))),
            TextButton(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                          await ApiClient.instance.turnOffPush();
                          return null;
                        }),
                child: Text(tr('Turn off', 'அணை'))),
          ]),
        ],
      ]),
    );
  }
}
