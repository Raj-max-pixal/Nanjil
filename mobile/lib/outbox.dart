// Problem reports written without a connection. They are kept on this device and
// sent when the person taps "Send now", never on their own.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'salons.dart' show SalonBox, saySalon;

const _store = FlutterSecureStorage();

/// No answer from the server at all, as opposed to the server saying no.
bool neverArrived(ApiException e) => e.statusCode == null && e.message.startsWith('Cannot reach');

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
    }
  }
  return (left, problem);
}

String get _key => 'outbox:${ApiClient.instance.currentUser?.id ?? 'guest'}';

Future<List<Map<String, dynamic>>> waitingReports() async {
  try {
    final text = await _store.read(key: _key);
    return text == null ? [] : [for (final r in jsonDecode(text) as List) r as Map<String, dynamic>];
  } catch (_) {
    return [];
  }
}

Future<void> _keep(List<Map<String, dynamic>> reports) => _store.write(key: _key, value: jsonEncode(reports));

Future<void> keepReport(Map<String, dynamic> report) async => _keep([...await waitingReports(), report]);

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
    waitingReports().then((w) {
      if (mounted) setState(() => _waiting = w);
    });
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    final (left, problem) = await sendAll(_waiting, _post);
    await _keep(left);
    if (!mounted) return;
    setState(() {
      _waiting = left;
      _busy = false;
    });
    saySalon(context, problem ?? tr('Sent.', 'அனுப்பப்பட்டது.'));
  }

  Future<void> _remove(int index) async {
    final left = [..._waiting]..removeAt(index);
    await _keep(left);
    if (mounted) setState(() => _waiting = left);
  }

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
