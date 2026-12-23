// A worker lists themselves here. The listing shows after it has been checked.
import 'package:flutter/material.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'salons.dart' show SalonBox, SalonPage, salonError, saySalon;
import 'ui/auth_prompt.dart';

const workerKinds = ['Electrician', 'Plumber', 'Cleaning', 'AC repair', 'Mechanic', 'Carpenter', 'Painter'];

class JoinWorkerScreen extends StatefulWidget {
  const JoinWorkerScreen({super.key});
  @override
  State<JoinWorkerScreen> createState() => _JoinWorkerScreenState();
}

class _JoinWorkerScreenState extends State<JoinWorkerScreen> {
  final _town = TextEditingController(), _about = TextEditingController(), _price = TextEditingController();
  String _kind = workerKinds.first;
  bool _taking = true, _listed = false, _checked = false, _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _town.dispose();
    _about.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final mine = await ApiClient.instance.myWorkerListing();
      if (!mounted || mine['category'] == null) return;
      setState(() {
        _listed = true;
        _checked = mine['checked'] == true;
        _taking = mine['taking_work'] == true;
        _kind = '${mine['category']}';
        _town.text = '${mine['locality']}';
        _about.text = '${mine['about']}';
        _price.text = '${mine['starting_price'] ?? ''}';
      });
    } catch (_) {
      // Signed out, or nothing listed yet: the empty form is right.
    }
  }

  Future<void> _save() async {
    if (_busy || !await ensureSignedIn(context) || !mounted) return;
    if (_town.text.trim().length < 2 || _about.text.trim().length < 10) {
      saySalon(context, tr('Add your town and a line about your work.', 'உங்கள் ஊரும் வேலை பற்றிய ஒரு வரியும் சேர்க்கவும்.'));
      return;
    }
    setState(() => _busy = true);
    try {
      await ApiClient.instance.saveWorkerListing({
        'category': _kind,
        'locality': _town.text.trim(),
        'about': _about.text.trim(),
        'starting_price': int.tryParse(_price.text.trim()),
        'taking_work': _taking,
      });
      await _load();
      if (mounted) saySalon(context, tr('Saved', 'சேமிக்கப்பட்டது'));
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _leave() async {
    try {
      await ApiClient.instance.leaveWork();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
  }

  @override
  Widget build(BuildContext context) => SalonPage(
        title: tr('Join as a worker', 'பணியாளராக இணையுங்கள்'),
        children: [
          if (_listed)
            SalonBox(
                child: Text(_checked
                    ? tr('Your listing is live.', 'உங்கள் பதிவு நேரலையில் உள்ளது.')
                    : tr('Waiting to be checked. It shows once approved.', 'சரிபார்ப்புக்குக் காத்திருக்கிறது.'))),
          DropdownButtonFormField<String>(
              key: ValueKey(_kind),
              initialValue: _kind,
              decoration: InputDecoration(labelText: tr('Your work', 'உங்கள் வேலை')),
              items: [for (final k in workerKinds) DropdownMenuItem(value: k, child: Text(k))],
              onChanged: (v) => setState(() => _kind = v ?? _kind)),
          const SizedBox(height: 10),
          TextField(controller: _town, maxLength: 100, decoration: InputDecoration(labelText: tr('Town or area', 'ஊர் அல்லது பகுதி'))),
          TextField(controller: _about, maxLength: 400, minLines: 2, maxLines: 4, decoration: InputDecoration(labelText: tr('About your work (no phone number)', 'வேலை பற்றி (தொலைபேசி எண் வேண்டாம்)'))),
          TextField(controller: _price, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: tr('Starting price ₹ (optional)', 'ஆரம்ப விலை ₹ (விருப்பம்)'))),
          SwitchListTile(value: _taking, onChanged: (v) => setState(() => _taking = v), title: Text(tr('Taking work now', 'இப்போது வேலை ஏற்கிறேன்'))),
          FilledButton(onPressed: _busy ? null : _save, child: Text(tr('Save', 'சேமி'))),
          if (_listed) TextButton(onPressed: _leave, child: Text(tr('Remove my listing', 'என் பதிவை நீக்கு'))),
        ],
      );
}
