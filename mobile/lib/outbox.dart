// Problem reports that have not reached the server. Each one is written to this
// device before it is sent, so closing the app cannot lose it. One that did not
// arrive waits here until the person taps "Send now", never on its own.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'salons.dart' show SalonBox, saySalon;

const _store = FlutterSecureStorage();

/// No answer from the server at all, as opposed to the server saying no.
/// The gateway codes are what the host answers while the server is not up.
bool neverArrived(ApiException e) =>
    const [502, 503, 504].contains(e.statusCode) || (e.statusCode == null && e.message.startsWith('Cannot reach'));

/// Sends each waiting report and returns the ones still waiting. Stops at the
/// first one the connection drops on; one the server refuses stays for the
/// person to read and remove.
Future<(List<Map<String, dynamic>>, String?)> sendAll(
    List<Map<String, dynamic>> waiting, Future<void> Function(Map<String, dynamic>) send) async {
  final left = <Map<String, dynamic>>[];
  String? problem;
  var offline = false;
  for (final report in waiting) {
    if (offline) {
      left.add(report);
      continue;
    }
    try {
      await send(report);
    } on ApiException catch (e) {
      offline = neverArrived(e);
      problem = e.message;
      left.add(report);
    } catch (_) {
      problem = tr('Something went wrong. Try again.', 'பிழை ஏற்பட்டது. மீண்டும் முயலவும்.');
      left.add(report);
    }
  }
  return (left, problem);
}

String get _key => 'outbox:${ApiClient.instance.currentUser?.id ?? 'guest'}';

/// Goes up whenever the waiting list changes, so the banner can reload.
final outboxChanged = ValueNotifier<int>(0);

/// Throws if the device will not give the list back, so that a failed read is
/// never saved over reports that are still there.
Future<List<Map<String, dynamic>>> _read(String key) async {
  final text = await _store.read(key: key);
  return text == null ? [] : [for (final r in jsonDecode(text) as List) r as Map<String, dynamic>];
}

Future<List<Map<String, dynamic>>> waitingReports() async {
  try {
    return await _read(_key);
  } catch (_) {
    return [];
  }
}

// One change at a time, or two could overwrite each other.
Future<void> _last = Future.value();

Future<void> _change(void Function(List<Map<String, dynamic>>) edit) {
  final key = _key;
  final next = _last.then((_) async {
    final reports = await _read(key);
    edit(reports);
    await _store.write(key: key, value: jsonEncode(reports));
    outboxChanged.value++;
  });
  _last = next.catchError((Object _) {});
  return next;
}

/// Saves a report and returns what was saved, to remove it with later.
Future<Map<String, dynamic>> keepReport(Map<String, dynamic> report) async {
  final kept = {...report, 'saved_at': DateTime.now().microsecondsSinceEpoch};
  await _change((all) => all.add(kept));
  return kept;
}

Future<void> dropReport(Map<String, dynamic> report) {
  final wanted = jsonEncode(report);
  return _change((all) {
    final i = all.indexWhere((r) => jsonEncode(r) == wanted);
    if (i >= 0) all.removeAt(i);
  });
}

/// Used when the account is deleted.
Future<void> clearOutbox() => _change((all) => all.clear());

Future<void> _post(Map<String, dynamic> r) => ApiClient.instance.createComplaint(
    title: '${r['title']}',
    category: '${r['category']}',
    description: '${r['description']}',
    locality: '${r['locality']}',
    showName: r['show_name'] == true,
    latitude: (r['latitude'] as num?)?.toDouble(),
    longitude: (r['longitude'] as num?)?.toDouble());

/// Shows the reports still waiting, with buttons to send or remove them.
class OutboxBanner extends StatefulWidget {
  const OutboxBanner({super.key});
  @override
  State<OutboxBanner> createState() => _OutboxBannerState();
}

class _OutboxBannerState extends State<OutboxBanner> {
  List<Map<String, dynamic>> _waiting = const [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    outboxChanged.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    outboxChanged.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final w = await waitingReports();
    if (mounted) setState(() => _waiting = w);
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    // Each report is removed as soon as it has arrived.
    final (_, problem) = await sendAll(_waiting, (r) async {
      await _post(r);
      await dropReport(r);
    });
    if (!mounted) return;
    setState(() => _busy = false);
    saySalon(context, problem ?? tr('Sent.', 'அனுப்பப்பட்டது.'));
  }

  Future<void> _remove(int index) => dropReport(_waiting[index]);

  @override
  Widget build(BuildContext context) => _waiting.isEmpty
      ? const SizedBox.shrink()
      : SalonBox(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(tr('Waiting to be sent: ${_waiting.length}', 'அனுப்பக் காத்திருப்பவை: ${_waiting.length}'), style: const TextStyle(fontWeight: FontWeight.w900)),
            for (var i = 0; i < _waiting.length; i++)
              Row(children: [
                Expanded(child: Text('${_waiting[i]['title']}', maxLines: 1, overflow: TextOverflow.ellipsis)),
                IconButton(tooltip: tr('Remove', 'நீக்கு'), onPressed: _busy ? null : () => _remove(i), icon: const Icon(Icons.delete_outline_rounded)),
              ]),
            FilledButton(onPressed: _busy ? null : _send, child: Text(tr('Send now', 'இப்போது அனுப்பு'))),
          ]));
}
