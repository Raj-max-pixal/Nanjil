import 'package:flutter/material.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'outbox.dart';
import 'empty_state.dart';
import 'main.dart' show AuthGate;
import 'salons.dart' show SalonBox, SalonHead, SalonPage, salonError, saySalon;

const _red = Color(0xFF8A1C1C);

/// Deletes the signed-in account after the person confirms who they are.
class DeleteAccountScreen extends StatefulWidget {
  final String username;
  final Map<String, dynamic>? before;
  const DeleteAccountScreen(this.username, {super.key, this.before});
  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  late Map<String, dynamic>? _before = widget.before;
  final _name = TextEditingController(), _password = TextEditingController();
  bool _busy = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    if (_before == null) _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = '');
    try {
      final b = await ApiClient.instance.beforeDeletingAccount();
      if (mounted) setState(() => _before = b);
    } catch (e) {
      if (mounted) setState(() => _error = salonError(e));
    }
  }

  bool get _matches =>
      _name.text.trim().replaceFirst('@', '').toLowerCase() == widget.username.toLowerCase();

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: Text(tr('Delete your account now?', 'கணக்கை இப்போது நீக்கவா?')),
              content: Text(tr('Everything listed here goes at once. Nobody can bring it back, not even us.',
                  'இங்கே சொன்ன அனைத்தும் உடனே அழியும். எங்களாலும் திரும்பக் கொண்டுவர முடியாது.')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(tr('Keep my account', 'கணக்கை வைத்திரு'))),
                FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: _red, foregroundColor: Colors.white),
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(tr('Delete for good', 'நிரந்தரமாக நீக்கு'))),
              ],
            ));
    if (yes != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ApiClient.instance.deleteMyAccount(_name.text.trim(), _password.text);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        saySalon(context, salonError(e));
      }
      return;
    }
    try {
      try {
        await clearOutbox();
      } catch (_) {
        // The account is gone either way.
      }
      await ApiClient.instance.logout();
    } catch (_) {
      // The account is gone already; only this device had something left to clear.
    }
    if (!mounted) return;
    saySalon(context, tr('Your account is deleted.', 'உங்கள் கணக்கு நீக்கப்பட்டது.'));
    Navigator.pushAndRemoveUntil(
        context, MaterialPageRoute(builder: (_) => const AuthGate()), (_) => false);
  }

  Widget _line(String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text('•  $text', style: const TextStyle(fontSize: 14.5, height: 1.45)));

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final b = _before;
          final open = b?['open_bookings'] as int? ?? 0;
          final staff = b?['staff'] == true, needsPassword = b?['needs_password'] == true;
          return SalonPage(title: tr('Delete my account', 'என் கணக்கை நீக்கு'), children: [
            if (_error.isNotEmpty)
              EmptyNote(
                  icon: Icons.wifi_off_rounded,
                  title: tr('This did not load', 'கிடைக்கவில்லை'),
                  body: _error,
                  actions: [(tr('Try again', 'மீண்டும் முயல்க'), _load)])
            else if (b == null)
              const Center(child: CircularProgressIndicator())
            else ...[
              SalonBox(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SalonHead(tr('What goes at once', 'உடனே அழிபவை')),
                  _line(tr('Your profile, posts, comments, reviews and photos', 'உங்கள் விவரம், பதிவுகள், கருத்துகள், மதிப்புரைகள், படங்கள்')),
                  _line(tr('Your locked documents. Download any you need first.', 'பூட்டிய ஆவணங்கள். தேவையானதை முதலில் பதிவிறக்கவும்.')),
                  _line(tr('Your booking and order history, and any shop, stay or kitchen you added', 'முன்பதிவு வரலாறு; நீங்கள் சேர்த்த கடை, தங்குமிடம், சமையலறை')),
                  _line(tr('City problems you posted, with their comments', 'நீங்கள் பதிவிட்ட நகரப் பிரச்சனைகளும் அதன் கருத்துகளும்')),
                  const SizedBox(height: 12),
                  SalonHead(tr('What stays', 'இருப்பவை')),
                  _line(tr('Public places you suggested, without your name', 'நீங்கள் பரிந்துரைத்த பொது இடங்கள், உங்கள் பெயர் இல்லாமல்')),
                  _line(tr('Reference numbers of problems, and a record of moderator decisions, without your name', 'பிரச்சனை எண்களும் மதிப்பாய்வு முடிவுகளும், உங்கள் பெயர் இல்லாமல்')),
                ]),
              ),
              if (staff)
                EmptyNote(
                    icon: Icons.admin_panel_settings_outlined,
                    title: tr('This is a staff account', 'இது பணியாளர் கணக்கு'),
                    body: tr('Another administrator must remove its role first.', 'முதலில் வேறு நிர்வாகி இதன் பொறுப்பை நீக்க வேண்டும்.'))
              else if (open > 0)
                EmptyNote(
                    icon: Icons.event_busy_rounded,
                    title: tr('You have $open open ${open == 1 ? 'booking' : 'bookings'}', 'முடியாத முன்பதிவுகள்: $open'),
                    body: tr('Finish or cancel them first, because someone is counting on them. Look in Bookings and orders, and in My shop desk.',
                        'மற்றவர்கள் நம்பியிருப்பதால் முதலில் முடிக்கவும் அல்லது ரத்து செய்யவும். "முன்பதிவுகள்", "என் கடைப் பக்கம்" பார்க்கவும்.'))
              else
                SalonBox(
                  color: const Color(0xFFFBE3E3),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SalonHead(tr('Type ${widget.username} to confirm', 'உறுதிசெய்ய ${widget.username} என எழுதவும்')),
                    TextField(
                        controller: _name,
                        autocorrect: false,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(labelText: tr('Username', 'பயனர்பெயர்'))),
                    if (needsPassword) ...[
                      const SizedBox(height: 10),
                      TextField(
                          controller: _password,
                          obscureText: true,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(labelText: tr('Password', 'கடவுச்சொல்'))),
                    ],
                    const SizedBox(height: 14),
                    FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: _red, foregroundColor: Colors.white),
                        onPressed: _busy || !_matches || (needsPassword && _password.text.isEmpty) ? null : _delete,
                        child: Text(tr('Delete my account', 'என் கணக்கை நீக்கு'))),
                  ]),
                ),
            ],
          ]);
        },
      );
}
