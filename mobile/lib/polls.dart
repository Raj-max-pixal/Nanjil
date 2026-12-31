// Community polls: one vote for each signed-in person.
import 'package:flutter/material.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'salons.dart' show SalonBox, SalonPage, salonError, salonMuted, saySalon;
import 'theme.dart';
import 'ui/auth_prompt.dart';

TextStyle get _small => TextStyle(fontSize: 12.5, color: fore(salonMuted), height: 1.4);

class CitizenPollsScreen extends StatefulWidget {
  const CitizenPollsScreen({super.key});
  @override
  State<CitizenPollsScreen> createState() => _CitizenPollsScreenState();
}

class _CitizenPollsScreenState extends State<CitizenPollsScreen> {
  List<Map<String, dynamic>>? _polls;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final polls = await ApiClient.instance.getPolls();
      if (mounted) {
        setState(() {
          _polls = polls;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = salonError(e));
    }
  }

  Future<void> _vote(String id, int choice) async {
    if (_busy || !await ensureSignedIn(context) || !mounted) return;
    setState(() => _busy = true);
    try {
      await ApiClient.instance.votePoll(id, choice);
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
    await _load();
    if (mounted) setState(() => _busy = false);
  }

  Widget _poll(Map<String, dynamic> p) {
    final options = (p['options'] as List).cast<String>();
    final votes = (p['votes'] as List).cast<int>();
    final total = votes.fold<int>(0, (a, b) => a + b);
    final mine = p['my_choice'] as int?;
    final results = mine != null || p['open'] != true;
    return SalonBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${p['question']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        for (var i = 0; i < options.length; i++)
          if (results) ...[
            Text('${options[i]}${mine == i ? ' · ${tr('your vote', 'உங்கள் வாக்கு')}' : ''}  ${total == 0 ? 0 : (votes[i] * 100 / total).round()}%'),
            const SizedBox(height: 4),
            LinearProgressIndicator(value: total == 0 ? 0 : votes[i] / total),
            const SizedBox(height: 10),
          ] else
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton(onPressed: _busy ? null : () => _vote('${p['id']}', i), child: Text(options[i])),
            ),
        Text(p['open'] == true ? '$total ${tr('votes', 'வாக்குகள்')} · ${tr('open until', 'கடைசி நாள்')} ${p['closes_on']}' : '$total ${tr('votes', 'வாக்குகள்')} · ${tr('closed', 'முடிந்தது')}', style: _small),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => SalonPage(
        title: tr('Citizen Polls', 'மக்கள் கருத்துக்கணிப்பு'),
        onRefresh: _load,
        children: [
          if (_error != null) SalonBox(child: Text(_error!)),
          if (_polls == null && _error == null) const Center(child: CircularProgressIndicator()),
          if (_polls != null && _polls!.isEmpty) SalonBox(child: Text(tr('No poll is open right now.', 'தற்போது கருத்துக்கணிப்பு எதுவும் இல்லை.'))),
          for (final p in _polls ?? const <Map<String, dynamic>>[]) _poll(p),
        ],
      );
}
