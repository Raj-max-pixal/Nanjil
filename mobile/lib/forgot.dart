// Forgot password: the administrator checks who you are and gives you a one-time code.
import 'package:flutter/material.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'salons.dart' show SalonPage, salonError, saySalon;
import 'spot_detail_screen.dart' show openLink;

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _username = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _username.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    if (_password.text.length < 10) {
      saySalon(context, tr('The new password needs at least 10 characters.', 'கடவுச்சொல் குறைந்தது 10 எழுத்துகள்.'));
      return;
    }
    setState(() => _busy = true);
    try {
      await ApiClient.instance.resetPassword(_username.text, _code.text, _password.text);
      if (!mounted) return;
      saySalon(context, tr('Password changed. Sign in with the new one.', 'கடவுச்சொல் மாற்றப்பட்டது.'));
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        saySalon(context, salonError(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) => SalonPage(
        title: tr('Forgot password', 'கடவுச்சொல் மறந்துவிட்டதா'),
        children: [
          Text(tr('1. Write to us and tell us your username. We check it is you and give you a code.\n2. Enter the code here with a new password. The code works for 30 minutes.',
              '1. உங்கள் பயனர் பெயருடன் எங்களுக்கு எழுதவும். சரிபார்த்த பின் ஒரு குறியீடு தருவோம்.\n2. அதை இங்கே உள்ளிடவும். 30 நிமிடம் செல்லும்.')),
          TextButton.icon(
              onPressed: () => openLink('mailto:amalaraj020@gmail.com?subject=Forgot%20password'),
              icon: const Icon(Icons.mail_rounded),
              label: const Text('amalaraj020@gmail.com')),
          TextField(controller: _username, autocorrect: false, decoration: InputDecoration(labelText: tr('Username', 'பயனர் பெயர்'))),
          TextField(controller: _code, autocorrect: false, textCapitalization: TextCapitalization.characters, decoration: InputDecoration(labelText: tr('Code', 'குறியீடு'))),
          TextField(controller: _password, obscureText: true, decoration: InputDecoration(labelText: tr('New password', 'புதிய கடவுச்சொல்'))),
          const SizedBox(height: 16),
          FilledButton(onPressed: _busy ? null : _save, child: Text(tr('Change password', 'கடவுச்சொல்லை மாற்று'))),
        ],
      );
}
