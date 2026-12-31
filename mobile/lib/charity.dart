import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'board.dart' show tenDigits;
import 'city_prefs.dart';
import 'core/api_client.dart';
import 'empty_state.dart';
import 'gov_services.dart' show dial;
import 'problems.dart' show townName;
import 'salon_booking.dart' show isMobile;
import 'salons.dart'
    show SalonBox, SalonHead, SalonPage, istNow, niceDay, salonChip, salonError, salonInk, salonLime, salonMuted, saySalon;
import 'transit_data.dart';
import 'ui/auth_prompt.dart';
import 'theme.dart';

const _green = Color(0xFF14532D);
TextStyle get _small => TextStyle(fontSize: 13.5, height: 1.45, color: fore(salonMuted));

/// The key is what the server keeps.
const charityKinds = <String, (String, String)>{
  'children': ('Children\'s home', 'குழந்தைகள் இல்லம்'),
  'elders': ('Old age home', 'முதியோர் இல்லம்'),
  'shelter': ('Shelter', 'தங்குமிடம்'),
  'trust': ('Trust', 'அறக்கட்டளை'),
  'volunteers': ('Volunteer group', 'தன்னார்வக் குழு'),
};

const occasions = <String, (String, String)>{
  'housewarming': ('House warming', 'புதுமனை புகுவிழா'),
  'wedding': ('Wedding', 'திருமணம்'),
  'birthday': ('Birthday', 'பிறந்தநாள்'),
  'temple': ('Temple or church feast', 'கோவில், திருவிழா விருந்து'),
  'function': ('Other function', 'பிற விழா'),
  'other': ('Other', 'மற்றவை'),
};

String _word(Map<String, (String, String)> from, String key) => tr(from[key]?.$1 ?? key, from[key]?.$2 ?? key);

/// Times are shown as the clock in Kanyakumari, whatever the phone is set to.
String _when(String iso) {
  final t = DateTime.parse(iso).toUtc().add(const Duration(hours: 5, minutes: 30));
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '${niceDay(t)}, $h:${'${t.minute}'.padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// Leftover function food, and the homes that collect it.
class CharityScreen extends StatefulWidget {
  final Map<String, dynamic>? loaded;
  const CharityScreen({super.key, this.loaded});
  @override
  State<CharityScreen> createState() => _CharityScreenState();
}

class _CharityScreenState extends State<CharityScreen> {
  late Map<String, dynamic>? _data = widget.loaded;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (_data == null) _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final data = await ApiClient.instance.getCharity();
      if (mounted) setState(() => _data = data);
    } catch (_) {
      if (mounted) setState(() => _failed = _data == null);
    }
  }

  Future<void> _open(Widget page) async {
    if (!await ensureSignedIn(context) || !mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) _load();
  }

  Future<void> _act(String id, String action) async {
    try {
      await ApiClient.instance.actOnFood(id, action);
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
    if (mounted) _load();
  }

  Widget _gift(Map<String, dynamic> g) {
    final mine = g['mine'] == true, taken = g['taken_by_me'] == true, status = '${g['status']}';
    final ended = g['ended'] == true, live = status == 'open' || status == 'taken';
    final state = switch (status) {
      'collected' => tr('Collected. Thank you.', 'பெறப்பட்டது. நன்றி.'),
      'cancelled' => tr('Withdrawn', 'ரத்து செய்யப்பட்டது'),
      'taken' => taken
          ? tr('You accepted this', 'நீங்கள் ஏற்றீர்கள்')
          : tr('${g['other_name']} is coming', '${g['other_name']} வருகிறது'),
      _ => ended ? tr('Time is over', 'நேரம் முடிந்தது') : tr('Waiting for a charity', 'அறக்கட்டளைக்காகக் காத்திருக்கிறது'),
    };
    final phone = '${g['phone'] ?? ''}', address = '${g['address'] ?? ''}';
    return SalonBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Food for ${g['people']} people', '${g['people']} பேருக்கான உணவு'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
        Text('${_word(occasions, '${g['occasion']}')} · ${g['veg'] == true ? tr('Veg', 'சைவம்') : tr('Non-veg', 'அசைவம்')} · ${townName('${g['town']}')}',
            style: _small),
        const SizedBox(height: 4),
        Text('${g['food']}', style: const TextStyle(fontSize: 14.5, height: 1.4)),
        Text(tr('Cooked ${_when('${g['cooked_at']}')}', 'சமைத்தது ${_when('${g['cooked_at']}')}'), style: _small),
        Text(tr('Collect by ${_when('${g['pickup_by']}')}', '${_when('${g['pickup_by']}')}-க்குள் பெறவும்'),
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: fore(Color(0xFF8A1C1C)))),
        if (mine || taken) Text(state, style: TextStyle(fontWeight: FontWeight.w800, color: fore(_green))),
        if (address.isNotEmpty) Text(address, style: const TextStyle(fontSize: 14.5, height: 1.4)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (!mine && !taken && status == 'open')
            FilledButton(onPressed: () => _act('${g['id']}', 'take'), child: Text(tr('We will collect', 'நாங்கள் பெறுகிறோம்'))),
          if (live && phone.isNotEmpty)
            OutlinedButton.icon(
                onPressed: () => dial(phone),
                icon: const Icon(Icons.call_rounded, size: 17),
                label: Text('${tr('Call', 'அழை')} $phone')),
          if ((mine || taken) && live && !(mine && status == 'open'))
            FilledButton(onPressed: () => _act('${g['id']}', 'collected'), child: Text(tr('Collected', 'பெறப்பட்டது'))),
          if (mine && live)
            TextButton(onPressed: () => _act('${g['id']}', 'cancel'), child: Text(tr('Withdraw', 'ரத்து செய்'))),
          if (taken && status == 'taken')
            TextButton(onPressed: () => _act('${g['id']}', 'release'), child: Text(tr('We cannot come', 'வர இயலாது'))),
        ]),
      ]),
    );
  }

  List<Map<String, dynamic>> _list(String key) =>
      [for (final x in (_data?[key] as List? ?? const [])) Map<String, dynamic>.from(x as Map)];

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final mine = _list('mine'), waiting = _list('waiting'), charities = _list('charities');
          final my = _data?['my_charity'] as Map?;
          return SalonPage(
            title: tr('Charity', 'தர்மம்'),
            onRefresh: _load,
            children: [
              SalonBox(
                color: _green,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('Extra food from your function? Do not waste it.', 'விழாவில் உணவு மீந்ததா? வீணாக்காதீர்கள்.'),
                      style: const TextStyle(color: Colors.white, fontSize: 23, height: 1.2, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text(
                      tr('Post it here. Checked homes and volunteers are alerted and collect it. You can also post a few days before the function.',
                          'இங்கே பதிவிடுங்கள். சரிபார்க்கப்பட்ட இல்லங்களுக்கும் தன்னார்வலர்களுக்கும் தெரிவிக்கப்படும். விழாவுக்கு முன்பே பதிவிடலாம்.'),
                      style: const TextStyle(color: Color(0xFFE7F5EC), fontSize: 14, height: 1.45)),
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: brand(salonLime), foregroundColor: salonInk),
                        onPressed: () => _open(const GiveFoodScreen()),
                        child: Text(tr('Give food', 'உணவு கொடு'))),
                    OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54)),
                        onPressed: () => _open(JoinCharityScreen(current: my == null ? null : Map<String, dynamic>.from(my))),
                        child: Text(my == null ? tr('We are a charity', 'நாங்கள் அறக்கட்டளை') : tr('Our charity page', 'எங்கள் பக்கம்'))),
                  ]),
                ]),
              ),
              if (my != null && my['status'] != 'approved')
                SalonBox(
                  child: Text(my['status'] == 'pending'
                      ? tr('${my['name']} is being checked. You will get an alert.', '${my['name']} சரிபார்க்கப்படுகிறது. அறிவிப்பு வரும்.')
                      : tr('${my['name']} was not approved.', '${my['name']} ஏற்கப்படவில்லை.')),
                ),
              if (_failed)
                EmptyNote(
                    icon: Icons.wifi_off_rounded,
                    title: tr('This did not load', 'ஏற்ற முடியவில்லை'),
                    body: tr('The server may be waking up. Try again in a minute.', 'ஒரு நிமிடம் கழித்து மீண்டும் முயலவும்.'),
                    actions: [(tr('Try again', 'மீண்டும் முயல்'), _load)])
              else if (_data == null)
                const Center(child: CircularProgressIndicator())
              else ...[
                if (mine.isNotEmpty) SalonHead(tr('Yours', 'உங்களுடையவை')),
                for (final g in mine) _gift(g),
                if (waiting.isNotEmpty) SalonHead(tr('Food waiting now', 'காத்திருக்கும் உணவு')),
                for (final g in waiting)
                  if (!mine.any((m) => m['id'] == g['id'])) _gift(g),
                SalonHead(tr('Charities here', 'இங்குள்ள அறக்கட்டளைகள்')),
                if (charities.isEmpty)
                  SalonBox(
                      child: Text(tr('No charity has joined yet. Ask a home near you to join, so your food has somewhere to go.',
                          'இன்னும் எந்த அறக்கட்டளையும் சேரவில்லை. அருகிலுள்ள இல்லத்தைச் சேரச் சொல்லுங்கள்.'))),
                for (final c in charities)
                  SalonBox(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${c['name']}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                      Text('${_word(charityKinds, '${c['kind']}')} · ${townName('${c['town']}')}', style: _small),
                      const SizedBox(height: 4),
                      Text('${c['about']}', style: const TextStyle(fontSize: 14, height: 1.4)),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                          onPressed: () => dial('${c['phone']}'),
                          icon: const Icon(Icons.call_rounded, size: 17),
                          label: Text('${tr('Call', 'அழை')} ${c['phone']}')),
                    ]),
                  ),
              ],
            ],
          );
        },
      );
}

class GiveFoodScreen extends StatefulWidget {
  const GiveFoodScreen({super.key});
  @override
  State<GiveFoodScreen> createState() => _GiveFoodScreenState();
}

class _GiveFoodScreenState extends State<GiveFoodScreen> {
  final _food = TextEditingController(),
      _people = TextEditingController(),
      _address = TextEditingController(),
      _phone = TextEditingController();
  String _occasion = 'housewarming', _town = transitTowns.first.name;
  bool _veg = true, _safe = false, _busy = false;
  // Null means it has just been cooked. Otherwise it is the planned time, on the Kanyakumari clock.
  DateTime? _later;
  int _hours = 3;

  @override
  void initState() {
    super.initState();
    ApiClient.instance.readMyPhone().then((v) {
      if (mounted && _phone.text.isEmpty) _phone.text = v;
    }).catchError((_) {});
  }

  @override
  void dispose() {
    for (final c in [_food, _people, _address, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickTime() async {
    final now = istNow();
    final today = DateTime(now.year, now.month, now.day);
    final day = await showDatePicker(
        context: context, initialDate: today, firstDate: today, lastDate: DateTime(today.year, today.month, today.day + 6));
    if (day == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 13, minute: 0));
    if (time != null && mounted) {
      setState(() => _later = DateTime.utc(day.year, day.month, day.day, time.hour, time.minute));
    }
  }

  Future<void> _send() async {
    final food = _food.text.trim(), address = _address.text.trim(), phone = tenDigits(_phone.text);
    final people = int.tryParse(_people.text.trim()) ?? 0;
    final wrong = food.length < 3
        ? tr('Write what the food is.', 'என்ன உணவு என்று எழுதவும்.')
        : people < 5 || people > 2000
            ? tr('Say how many people it can feed, from 5 to 2000.', 'எத்தனை பேருக்குப் போதும் என எழுதவும் (5 முதல் 2000).')
            : address.length < 8
                ? tr('Write the full address.', 'முழு முகவரியை எழுதவும்.')
                : !isMobile(phone)
                    ? tr('Enter a 10-digit mobile number.', '10 இலக்க கைபேசி எண்ணை எழுதவும்.')
                    : !_safe
                        ? tr('Confirm that the food is good to eat.', 'உணவு நன்றாக உள்ளதை உறுதிசெய்யவும்.')
                        : null;
    if (wrong != null) return saySalon(context, wrong);
    final cooked = _later == null
        ? DateTime.now().toUtc()
        : _later!.subtract(const Duration(hours: 5, minutes: 30));
    setState(() => _busy = true);
    try {
      await ApiClient.instance.offerFood({
        'occasion': _occasion,
        'food': food,
        'people': people,
        'veg': _veg,
        'cooked_at': cooked.toIso8601String(),
        'pickup_by': cooked.add(Duration(hours: _hours)).toIso8601String(),
        'town': _town,
        'address': address,
        'phone': phone,
        'safe': true,
      });
      await ApiClient.instance.writeMyPhone(phone);
      if (!mounted) return;
      saySalon(context, tr('Posted. Charities are being told.', 'பதிவானது. அறக்கட்டளைகளுக்குத் தெரிவிக்கப்படுகிறது.'));
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        saySalon(context, salonError(e));
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => SalonPage(
        title: tr('Give food', 'உணவு கொடு'),
        children: [
          SalonHead(tr('Function', 'விழா')),
          Wrap(spacing: 7, runSpacing: 7, children: [
            for (final k in occasions.keys)
              salonChip(_word(occasions, k), _occasion == k, () => setState(() => _occasion = k)),
          ]),
          const SizedBox(height: 14),
          TextField(
              controller: _food,
              maxLength: 300,
              decoration: InputDecoration(
                  labelText: tr('What food?', 'என்ன உணவு?'), hintText: tr('Rice, sambar, payasam', 'சோறு, சாம்பார், பாயசம்'))),
          TextField(
              controller: _people,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(labelText: tr('Enough for how many people?', 'எத்தனை பேருக்குப் போதும்?'))),
          const SizedBox(height: 10),
          Wrap(spacing: 7, children: [
            salonChip(tr('Veg', 'சைவம்'), _veg, () => setState(() => _veg = true)),
            salonChip(tr('Non-veg', 'அசைவம்'), !_veg, () => setState(() => _veg = false)),
          ]),
          const SizedBox(height: 14),
          SalonHead(tr('When is it cooked?', 'எப்போது சமைக்கப்படுகிறது?')),
          Wrap(spacing: 7, runSpacing: 7, children: [
            salonChip(tr('Just now', 'இப்போதுதான்'), _later == null, () => setState(() => _later = null)),
            salonChip(
                _later == null
                    ? tr('Later (choose time)', 'பிறகு (நேரம் தேர்வு)')
                    : _when(_later!.subtract(const Duration(hours: 5, minutes: 30)).toIso8601String()),
                _later != null,
                _pickTime),
          ]),
          const SizedBox(height: 14),
          SalonHead(tr('Collect within', 'எவ்வளவு நேரத்தில் பெற வேண்டும்')),
          Wrap(spacing: 7, runSpacing: 7, children: [
            for (final h in [1, 2, 3, 4, 6])
              salonChip(tr('$h ${h == 1 ? 'hour' : 'hours'}', '$h மணி'), _hours == h, () => setState(() => _hours = h)),
          ]),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            value: _town,
            isExpanded: true,
            decoration: InputDecoration(labelText: tr('Nearest town', 'அருகிலுள்ள ஊர்')),
            items: [for (final t in transitTowns) DropdownMenuItem(value: t.name, child: Text(townName(t.name)))],
            onChanged: (v) => setState(() => _town = v ?? _town),
          ),
          const SizedBox(height: 10),
          TextField(
              controller: _address,
              maxLength: 240,
              decoration: InputDecoration(labelText: tr('Address for pickup', 'பெற வேண்டிய முகவரி'))),
          TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                  labelText: tr('Your mobile number', 'உங்கள் கைபேசி எண்'),
                  helperMaxLines: 3,
                  helperText: tr('Address and number go only to the charity that accepts, and are erased afterwards.',
                      'முகவரியும் எண்ணும் ஏற்கும் அறக்கட்டளைக்கு மட்டுமே தெரியும். பின்னர் அழிக்கப்படும்.'))),
          CheckboxListTile(
              value: _safe,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              onChanged: (v) => setState(() => _safe = v ?? false),
              title: Text(
                  tr('The food is clean, covered, not served on a plate, and good to eat.',
                      'உணவு சுத்தமாக, மூடி வைக்கப்பட்டு, இலையில் பரிமாறப்படாத, உண்ணத் தகுந்ததாக உள்ளது.'),
                  style: const TextStyle(fontSize: 14))),
          const SizedBox(height: 10),
          FilledButton(
              onPressed: _busy ? null : _send,
              child: Text(_busy ? tr('Posting…', 'பதிவாகிறது…') : tr('Tell the charities', 'அறக்கட்டளைகளுக்குத் தெரிவி'))),
          const SizedBox(height: 8),
          Text(tr('We cannot promise someone will come. If no one accepts, call a charity from the list.',
              'யாராவது வருவார்கள் என உறுதி அளிக்க முடியாது. யாரும் ஏற்கவில்லை எனில் பட்டியலில் உள்ளவர்களை அழைக்கவும்.'), style: _small),
        ],
      );
}

class JoinCharityScreen extends StatefulWidget {
  final Map<String, dynamic>? current;
  const JoinCharityScreen({super.key, this.current});
  @override
  State<JoinCharityScreen> createState() => _JoinCharityScreenState();
}

class _JoinCharityScreenState extends State<JoinCharityScreen> {
  late final _name = TextEditingController(text: '${widget.current?['name'] ?? ''}'),
      _about = TextEditingController(text: '${widget.current?['about'] ?? ''}'),
      _phone = TextEditingController(text: '${widget.current?['phone'] ?? ''}');
  late String _kind = '${widget.current?['kind'] ?? 'elders'}';
  late String _town = '${widget.current?['town'] ?? transitTowns.first.name}';
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _about, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim(), about = _about.text.trim(), phone = tenDigits(_phone.text);
    final wrong = name.length < 4
        ? tr('Write the name.', 'பெயரை எழுதவும்.')
        : about.length < 20
            ? tr('Say who you feed, in at least 20 letters.', 'யாருக்கு உணவளிக்கிறீர்கள் என எழுதவும்.')
            : !isMobile(phone)
                ? tr('Enter a 10-digit mobile number.', '10 இலக்க கைபேசி எண்ணை எழுதவும்.')
                : null;
    if (wrong != null) return saySalon(context, wrong);
    await _run(() => ApiClient.instance.saveCharity({'name': name, 'kind': _kind, 'town': _town, 'about': about, 'phone': phone}),
        tr('Sent. We will check it.', 'அனுப்பப்பட்டது. சரிபார்ப்போம்.'));
  }

  Future<void> _run(Future<void> Function() work, String done) async {
    setState(() => _busy = true);
    try {
      await work();
      if (!mounted) return;
      saySalon(context, done);
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        saySalon(context, salonError(e));
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => SalonPage(
        title: tr('Our charity', 'எங்கள் அறக்கட்டளை'),
        children: [
          TextField(controller: _name, maxLength: 100, decoration: InputDecoration(labelText: tr('Name', 'பெயர்'))),
          Wrap(spacing: 7, runSpacing: 7, children: [
            for (final k in charityKinds.keys)
              salonChip(_word(charityKinds, k), _kind == k, () => setState(() => _kind = k)),
          ]),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            value: _town,
            isExpanded: true,
            decoration: InputDecoration(labelText: tr('Town', 'ஊர்')),
            items: [for (final t in transitTowns) DropdownMenuItem(value: t.name, child: Text(townName(t.name)))],
            onChanged: (v) => setState(() => _town = v ?? _town),
          ),
          const SizedBox(height: 10),
          TextField(
              controller: _about,
              minLines: 2,
              maxLines: 5,
              maxLength: 500,
              decoration: InputDecoration(labelText: tr('Who do you feed, and how do you collect?', 'யாருக்கு உணவு? எப்படிப் பெறுவீர்கள்?'))),
          TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                  labelText: tr('Mobile number', 'கைபேசி எண்'),
                  helperMaxLines: 2,
                  helperText: tr('Everyone can see this, so donors can call.', 'கொடையாளர்கள் அழைக்க, அனைவருக்கும் தெரியும்.'))),
          const SizedBox(height: 18),
          FilledButton(onPressed: _busy ? null : _save, child: Text(tr('Send to be checked', 'சரிபார்க்க அனுப்பு'))),
          if (widget.current != null)
            TextButton(
                onPressed: _busy
                    ? null
                    : () => _run(ApiClient.instance.leaveCharity, tr('Removed.', 'நீக்கப்பட்டது.')),
                child: Text(tr('Remove our charity', 'எங்கள் பக்கத்தை நீக்கு'))),
        ],
      );
}

/// Charities waiting to be checked, for moderators.
class ReviewCharityScreen extends StatefulWidget {
  const ReviewCharityScreen({super.key});
  @override
  State<ReviewCharityScreen> createState() => _ReviewCharityScreenState();
}

class _ReviewCharityScreenState extends State<ReviewCharityScreen> {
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
      final rows = await ApiClient.instance.getCharitiesToCheck();
      if (mounted) setState(() => _rows = rows);
    } catch (e) {
      if (mounted) setState(() => _error = salonError(e));
    }
  }

  Future<void> _decide(String id, bool approve) async {
    try {
      await ApiClient.instance.decideCharity(id, approve);
    } catch (e) {
      if (mounted) saySalon(context, salonError(e));
    }
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) => SalonPage(title: tr('Review charities', 'அறக்கட்டளைகளைச் சரிபார்'), onRefresh: _load, children: [
        if (_error.isNotEmpty)
          EmptyNote(icon: Icons.wifi_off_rounded, title: tr('This did not load', 'இது ஏற்றப்படவில்லை'), body: _error, actions: [('Try again', _load)])
        else if (_rows == null)
          const Center(child: CircularProgressIndicator())
        else ...[
          Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(tr('Call or visit before you approve. Approved charities see donors\' addresses once they accept food.', 'ஒப்புதல் தரும் முன் அழைக்கவும் அல்லது நேரில் செல்லவும். ஒப்புதல் பெற்ற அமைப்புகள் உணவை ஏற்றதும் கொடையாளரின் முகவரியைப் பார்க்கும்.'), style: _small)),
          for (final c in _rows!)
            SalonBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SalonHead('${c['name']} (${c['status']})'),
                Text('${_word(charityKinds, '${c['kind']}')}, ${c['town']}\n${c['about']}\n${c['phone']}',
                    style: const TextStyle(fontSize: 14.5, height: 1.5)),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton(onPressed: () => dial('${c['phone']}'), child: Text(tr('Call', 'அழை'))),
                  if (c['status'] != 'approved')
                    FilledButton(onPressed: () => _decide('${c['id']}', true), child: Text(tr('Approve', 'ஒப்புதல்'))),
                  if (c['status'] != 'rejected')
                    TextButton(onPressed: () => _decide('${c['id']}', false), child: Text(tr('Reject', 'நிராகரி'))),
                ]),
              ]),
            ),
        ],
      ]);
}
