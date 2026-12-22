import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/api_client.dart';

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
const _violet = Color(0xFF7C3AED);
const _pink = Color(0xFFFF4D8D);
const _lime = Color(0xFFC8FF4D);

class AuthSheet extends StatefulWidget {
  const AuthSheet({super.key, this.reminder = false});
  final bool reminder;

  @override
  State<AuthSheet> createState() => _AuthSheetState();
}

class _AuthSheetState extends State<AuthSheet> {
  bool join = false;
  bool loading = false;
  bool hide = true;
  final username = TextEditingController();
  final password = TextEditingController();
  final fullName = TextEditingController();
  final locality = TextEditingController(text: 'Nagercoil');

  Future<void> _submit({bool demo = false}) async {
    if (!demo && (username.text.trim().isEmpty || password.text.isEmpty)) {
      _toast('Enter your username and password');
      return;
    }
    setState(() => loading = true);
    try {
      if (demo) {
        await ApiClient.instance.login('maria', 'Citizen@123');
      } else if (join) {
        await ApiClient.instance.register(
          username: username.text.trim(),
          fullName: fullName.text.trim(),
          password: password.text,
          locality: locality.text.trim(),
        );
      } else {
        await ApiClient.instance.login(username.text.trim(), password.text);
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      _toast(e.message);
    } catch (_) {
      _toast('Could not reach the server. Try again in a moment.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _toast(String m) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(m)));

  InputDecoration _field(String hint, IconData icon, {Widget? suffix}) =>
      InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0x80FFFFFF)),
        prefixIcon: Icon(icon, size: 19, color: const Color(0xB3FFFFFF)),
        suffixIcon: suffix,
        filled: true,
        fillColor: const Color(0x14FFFFFF),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0x1FFFFFFF))),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0x1FFFFFFF))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _lime, width: 1.4)),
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
              decoration: const BoxDecoration(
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
                          color: const Color(0x40FFFFFF),
                          borderRadius: BorderRadius.circular(9))),
                  const SizedBox(height: 18),
                  Row(children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        gradient: const LinearGradient(
                            colors: [_violet, _pink],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight),
                      ),
                      child: const Text('ந',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w900)),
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
                                    ? 'Join to save places, post and walk the city.'
                                    : 'Sign in to post, save places and join the walk.',
                                style: const TextStyle(
                                    color: Color(0xB3FFFFFF), fontSize: 12)),
                          ]),
                    ),
                  ]),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                        color: const Color(0x14FFFFFF),
                        borderRadius: BorderRadius.circular(17)),
                    child: Row(children: [
                      _tab('Sign in', !join, () => setState(() => join = false)),
                      _tab('Join', join, () => setState(() => join = true)),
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
                            onPressed: () => setState(() => hide = !hide),
                            icon: Icon(
                                hide
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 19,
                                color: const Color(0xB3FFFFFF)))),
                  ),
                  if (join) ...[
                    const SizedBox(height: 10),
                    TextField(
                        controller: locality,
                        style: const TextStyle(color: Colors.white),
                        textCapitalization: TextCapitalization.words,
                        decoration:
                            _field('Locality', Icons.place_outlined)),
                  ],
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
                          : Text(join ? 'Create my account' : 'Sign in',
                              style: const TextStyle(
                                  color: _ink,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                      child: TextButton.icon(
                        onPressed: loading ? null : () => _submit(demo: true),
                        icon: const Icon(Icons.bolt_rounded,
                            size: 18, color: _lime),
                        label: const Text('Try demo citizen',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5)),
                      ),
                    ),
                    Expanded(
                      child: TextButton(
                        onPressed: loading
                            ? null
                            : () => Navigator.of(context).pop(false),
                        child: const Text('Skip, just explore',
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
    username.dispose();
    password.dispose();
    fullName.dispose();
    locality.dispose();
    super.dispose();
  }
}
