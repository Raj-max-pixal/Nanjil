import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../forgot.dart';
import '../core/api_client.dart';
import '../city_prefs.dart';

/// Lets a visitor explore first. Two seconds after the app opens a sign-in
/// sheet slides up. It can be skipped, and it comes back every
/// [reminderEvery] until the visitor signs in.
class GuestGate extends StatefulWidget {
  const GuestGate({
    super.key,
    required this.child,
    this.firstDelay = const Duration(seconds: 2),
    this.reminderEvery = const Duration(minutes: 2, seconds: 30),
  });

  /// Someone who tapped an alert reads it first. The sheet waits for its next turn.
  static bool quiet = false;

  final Widget child;
  final Duration firstDelay;
  final Duration reminderEvery;

  @override
  State<GuestGate> createState() => _GuestGateState();
}

class _GuestGateState extends State<GuestGate> {
  Timer? _timer;
  bool _open = false;
  bool _signedIn = false;
  int _shown = 0;
  int _epoch = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.firstDelay, _prompt);
  }

  Future<void> _prompt() async {
    if (!mounted ||
        _open ||
        _signedIn ||
        ApiClient.instance.currentUser != null) {
      return;
    }
    if (GuestGate.quiet) {
      GuestGate.quiet = false;
      _timer = Timer(widget.reminderEvery, _prompt);
      return;
    }
    _open = true;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x99080510),
      builder: (_) => AuthSheet(reminder: _shown > 0),
    );
    _open = false;
    _shown++;
    if (!mounted) return;
    if (ok == true) {
      setState(() {
        _signedIn = true;
        _epoch++;
      });
      return;
    }
    _timer?.cancel();
    _timer = Timer(widget.reminderEvery, _prompt);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: ValueKey(_epoch), child: widget.child);
}

const _ink = Color(0xFF0E0B16);
const _lime = Color(0xFFC8FF4D);

/// Opens the sign-in sheet for guests. True once the person is signed in.
Future<bool> ensureSignedIn(BuildContext context) async {
  if (ApiClient.instance.currentUser != null) return true;
  final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AuthSheet());
  return ok == true;
}

class AuthSheet extends StatefulWidget {
  const AuthSheet({super.key, this.reminder = false});
  final bool reminder;

  @override
  State<AuthSheet> createState() => _AuthSheetState();
}

class _AuthSheetState extends State<AuthSheet> {
  bool join = false;
  bool loading = false;
  bool hide = true, slow = false;
  late String error = _takeNote();

  static String _takeNote() {
    final note = ApiClient.instance.signInNote;
    ApiClient.instance.signInNote = '';
    return note;
  }

  final username = TextEditingController();
  final code = TextEditingController();
  bool needsCode = false;
  final password = TextEditingController();
  final fullName = TextEditingController();
  final locality = TextEditingController(text: 'Nagercoil');

  @override
  void initState() {
    super.initState();
    ApiClient.instance.socialReturned.addListener(_cameBack);
  }

  /// The browser has sent the person back to the app after a social sign-in.
  void _cameBack() {
    if (!mounted) return;
    if (ApiClient.instance.currentUser != null) {
      Navigator.of(context).pop(true);
    } else {
      _toast(_takeNote());
    }
  }

  Future<void> _submit() async {
    final name = username.text.trim();
    final problem = name.isEmpty || password.text.isEmpty
        ? tr('Enter your username and password.', 'பயனர் பெயரையும் கடவுச்சொல்லையும் எழுதவும்.')
        : !join
            ? null
            : fullName.text.trim().length < 2
                ? tr('Enter your full name.', 'முழுப் பெயரை எழுதவும்.')
                : !RegExp(r'^[a-zA-Z0-9_]{3,30}$').hasMatch(name)
                    ? 'Username: use 3 to 30 English letters, numbers or _ with no spaces.'
                    : password.text.length < 10
                        ? 'Password: use at least 10 characters.'
                        : locality.text.trim().length < 2
                            ? tr('Enter your town.', 'உங்கள் ஊரை எழுதவும்.')
                            : null;
    if (problem != null) return _toast(problem);
    setState(() {
      loading = true;
      error = '';
    });
    // The free server sleeps when nobody uses it.
    final waking = Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => slow = true);
    });
    try {
      if (join) {
        await ApiClient.instance.register(
          username: username.text.trim(),
          fullName: fullName.text.trim(),
          password: password.text,
          locality: locality.text.trim(),
        );
      } else {
        await ApiClient.instance.login(username.text.trim(), password.text, code.text);
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      // Staff who turned on the second step are asked for their code.
      final second = e.message.contains('authenticator');
      if (second && mounted) setState(() => needsCode = true);
      _toast(e.statusCode == 401 && !second
          ? tr('Username or password is incorrect. New here? Tap Join first.', 'பயனர் பெயர் அல்லது கடவுச்சொல் தவறு. புதியவரா? முதலில் சேர் என்பதைத் தொடவும்.')
          : e.message);
    } catch (_) {
      _toast(tr('Could not reach the server. Try again in a moment.', 'சேவையகத்தை அடைய முடியவில்லை. சிறிது நேரம் கழித்து முயலவும்.'));
    } finally {
      waking.cancel();
      if (mounted) {
        setState(() {
          loading = false;
          slow = false;
        });
      }
    }
  }

  // Shown inside the sheet. A snack bar would appear behind it.
  void _toast(String m) {
    if (mounted) setState(() => error = m);
  }

  Future<void> _social(String provider) async {
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final url = await ApiClient.instance.socialSignInUrl(provider);
      if (await launchUrl(url,
          mode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
          webOnlyWindowName: '_self')) {
        // In the app this sheet is still here when the browser comes back.
        if (!kIsWeb && mounted) setState(() => loading = false);
        return;
      }
    } catch (_) {}
    if (mounted) {
      setState(() => loading = false);
      _toast('That sign-in page did not open. Try again.');
    }
  }

  static const _brands = {
    'google': ('Google', FontAwesomeIcons.google),
    'facebook': ('Facebook', FontAwesomeIcons.facebook),
    'github': ('GitHub', FontAwesomeIcons.github),
    'linkedin': ('LinkedIn', FontAwesomeIcons.linkedin),
    'microsoft': ('Microsoft', FontAwesomeIcons.microsoft),
  };

  Widget _socialButtons() => FutureBuilder<List<String>>(
        future: ApiClient.instance.signInProviders(),
        builder: (_, s) {
          final on = [
            for (final p in s.data ?? const <String>[])
              if (_brands.containsKey(p)) p
          ];
          if (on.isEmpty) return const SizedBox.shrink();
          return Column(children: [
            const SizedBox(height: 14),
            Text(tr('or continue with', 'அல்லது இதன் மூலம் தொடரவும்'),
                style: TextStyle(color: Color(0xB3FFFFFF), fontSize: 13)),
            const SizedBox(height: 10),
            Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in on)
                    OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: _ink,
                            side: BorderSide.none,
                            minimumSize: const Size(48, 46)),
                        onPressed: loading ? null : () => _social(p),
                        icon: FaIcon(_brands[p]!.$2, size: 18),
                        label: Text(_brands[p]!.$1)),
                ]),
          ]);
        },
      );

  InputDecoration _field(String hint, IconData icon, {Widget? suffix}) =>
      InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0x80FFFFFF)),
        prefixIcon: Icon(icon, size: 19, color: const Color(0xB3FFFFFF)),
        suffixIcon: suffix,
        filled: true,
        fillColor: Color(0x14FFFFFF),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Color(0x1FFFFFFF))),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Color(0x1FFFFFFF))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: _lime, width: 1.4)),
      );

  Widget _tab(String label, bool active, VoidCallback onTap) => Expanded(
        child: GestureDetector(
          onTap: loading ? null : onTap,
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              color: active ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: active ? _ink : const Color(0xB3FFFFFF))),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xF2201046), Color(0xF20E0B16)],
                ),
                border: Border(top: BorderSide(color: Color(0x33FFFFFF))),
              ),
              padding: EdgeInsets.fromLTRB(22, 10, 22, 20 + bottom),
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                          color: Color(0x40FFFFFF),
                          borderRadius: BorderRadius.circular(9))),
                  const SizedBox(height: 18),
                  Row(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset('assets/images/logo_name.webp',
                          width: 92, height: 92, semanticLabel: 'Naanjil'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                widget.reminder
                                    ? 'Still exploring?'
                                    : 'Your city. Your people.',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    height: 1.1,
                                    letterSpacing: -.4,
                                    fontWeight: FontWeight.w900)),
                            const SizedBox(height: 3),
                            Text(
                                widget.reminder
                                    ? tr('Join to save places, post and walk the city.', 'இடங்களைச் சேமிக்க, பதிவிட, நகரில் நடக்கச் சேருங்கள்.')
                                    : tr('Sign in to post, save places and join the walk.', 'பதிவிடவும் சேமிக்கவும் உள்நுழையுங்கள்.'),
                                style: const TextStyle(
                                    color: Color(0xB3FFFFFF), fontSize: 12)),
                          ]),
                    ),
                  ]),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                        color: Color(0x14FFFFFF),
                        borderRadius: BorderRadius.circular(17)),
                    child: Row(children: [
                      _tab('Sign in', !join, () => setState(() {
                            join = false;
                            error = '';
                          })),
                      _tab('Join', join, () => setState(() {
                            join = true;
                            error = '';
                          })),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  if (join) ...[
                    TextField(
                        controller: fullName,
                        style: const TextStyle(color: Colors.white),
                        textCapitalization: TextCapitalization.words,
                        decoration:
                            _field('Full name', Icons.person_outline_rounded)),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                      controller: username,
                      style: const TextStyle(color: Colors.white),
                      autocorrect: false,
                      decoration:
                          _field('Username', Icons.alternate_email_rounded)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: password,
                    obscureText: hide,
                    style: const TextStyle(color: Colors.white),
                    onSubmitted: (_) => _submit(),
                    decoration: _field('Password', Icons.lock_outline_rounded,
                        suffix: IconButton(
                            tooltip: hide ? 'Show password' : 'Hide password',
                            onPressed: () => setState(() => hide = !hide),
                            icon: Icon(
                                hide
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 19,
                                color: const Color(0xB3FFFFFF)))),
                  ),
                  if (needsCode && !join) ...[
                    const SizedBox(height: 10),
                    TextField(
                        controller: code,
                        style: const TextStyle(color: Colors.white),
                        onSubmitted: (_) => _submit(),
                        decoration: _field('Authenticator code', Icons.shield_outlined)),
                  ],
                  if (join) ...[
                    const SizedBox(height: 10),
                    TextField(
                        controller: locality,
                        style: const TextStyle(color: Colors.white),
                        textCapitalization: TextCapitalization.words,
                        decoration:
                            _field('Locality', Icons.place_outlined)),
                  ],
                  if (join)
                    Padding(
                      padding: EdgeInsets.fromLTRB(4, 10, 4, 0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                            tr('Username: English letters, numbers or _. Password: at least 10 characters.', 'பயனர் பெயர்: ஆங்கில எழுத்து, எண் அல்லது _. கடவுச்சொல்: குறைந்தது 10 எழுத்துகள்.'),
                            style: TextStyle(
                                color: Color(0xB3FFFFFF),
                                fontSize: 13,
                                height: 1.4)),
                      ),
                    ),
                  if (error.isNotEmpty)
                    Semantics(
                      liveRegion: true,
                      child: Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                            color: Color(0xFFFFE4E6),
                            borderRadius: BorderRadius.circular(14)),
                        child: Text(error,
                            style: TextStyle(
                                color: Color(0xFF9F1239),
                                fontSize: 14,
                                height: 1.35,
                                fontWeight: FontWeight.w700)),
                      ),
                    ),
                  if (slow)
                    Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(
                          tr('Waking up the server. This can take up to a minute.', 'சேவையகம் தொடங்குகிறது. ஒரு நிமிடம் வரை ஆகலாம்.'),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white, fontSize: 14)),
                    ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: loading ? null : _submit,
                    child: Container(
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(17),
                        gradient: const LinearGradient(
                            colors: [_lime, Color(0xFF7CFFB2)]),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0x55C8FF4D),
                              blurRadius: 22,
                              offset: Offset(0, 8))
                        ],
                      ),
                      child: loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.2, color: _ink))
                          : Text(join ? tr('Create my account', 'என் கணக்கை உருவாக்கு') : 'Sign in',
                              style: const TextStyle(
                                  color: _ink,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900)),
                    ),
                  ),
                  if (!join)
                    TextButton(
                        onPressed: loading ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
                        child: Text(tr('Forgot password?', 'கடவுச்சொல் மறந்துவிட்டதா?'), style: TextStyle(color: Colors.white))),
                  _socialButtons(),
                  TextButton(
                      onPressed: () => launchUrl(
                          kIsWeb
                              ? Uri.base.resolve('/privacy.html')
                              : Uri.parse('https://namma-kumari-web-2kf8.onrender.com/privacy.html'),
                          webOnlyWindowName: '_blank'),
                      child: Text(tr('How we use your information', 'உங்கள் தகவலை எப்படிப் பயன்படுத்துகிறோம்'),
                          style: TextStyle(
                              color: Color(0xB3FFFFFF),
                              fontSize: 13,
                              decoration: TextDecoration.underline,
                              decorationColor: Color(0xB3FFFFFF)))),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: TextButton(
                        onPressed: loading
                            ? null
                            : () => Navigator.of(context).pop(false),
                        child: Text(tr('Skip, just explore', 'தவிர்த்து, பார்க்க மட்டும்'),
                            style: TextStyle(
                                color: Color(0xB3FFFFFF),
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5)),
                      ),
                    ),
                  ]),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    ApiClient.instance.socialReturned.removeListener(_cameBack);
    username.dispose();
    password.dispose();
    fullName.dispose();
    locality.dispose();
    super.dispose();
  }
}
