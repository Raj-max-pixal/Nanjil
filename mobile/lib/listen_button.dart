// Reads a place's description aloud with the phone's or browser's own voice.
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'city_prefs.dart';

class ListenButton extends StatefulWidget {
  final String text;
  /// 'en-IN' or 'ta-IN'.
  final String language;
  const ListenButton(this.text, this.language, {super.key});
  @override
  State<ListenButton> createState() => _ListenButtonState();
}

class _ListenButtonState extends State<ListenButton> {
  FlutterTts? _voice;
  bool _playing = false;

  void _done() {
    if (mounted) setState(() => _playing = false);
  }

  // Stopping can fail where there is no voice engine; that must never become a crash.
  Future<void> _stop() async {
    try {
      await _voice?.stop();
    } catch (_) {}
  }

  Future<void> _toggle() async {
    if (_playing) {
      _done();
      await _stop();
      return;
    }
    try {
      final voice = _voice ??= FlutterTts()
        ..setCompletionHandler(_done)
        ..setCancelHandler(_done)
        ..setErrorHandler((_) => _done());
      if (await voice.isLanguageAvailable(widget.language) == false) {
        _say(tr('This device has no voice for this language.', 'இந்த சாதனத்தில் தமிழ்க் குரல் இல்லை.'));
        return;
      }
      await voice.setLanguage(widget.language);
      if (mounted) setState(() => _playing = true);
      await voice.speak(widget.text);
    } catch (_) {
      _done();
      _say(tr('Reading aloud did not work on this device.', 'இந்த சாதனத்தில் வாசிக்க முடியவில்லை.'));
    }
  }

  void _say(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  void didUpdateWidget(ListenButton old) {
    super.didUpdateWidget(old);
    if (_playing && old.text != widget.text) {
      _playing = false;
      _stop();
    }
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
      onPressed: _toggle,
      icon: Icon(_playing ? Icons.stop_rounded : Icons.volume_up_rounded, size: 18),
      label: Text(_playing ? tr('Stop', 'நிறுத்து') : tr('Listen', 'கேட்க')));
}
