import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'search.dart';
import 'theme.dart';
import 'city_prefs.dart';

const _lime = Color(0xFFC8FF4D);
const _soft = Color(0xFFC9C4DA);

/// Speak in Tamil, Malayalam or English and get matching places and services.
class KumariVoiceScreen extends StatefulWidget {
  final List<SearchItem> items;
  const KumariVoiceScreen({super.key, required this.items});
  @override
  State<KumariVoiceScreen> createState() => _KumariVoiceScreenState();
}

class _KumariVoiceScreenState extends State<KumariVoiceScreen> {
  static const _languages = [
    ('தமிழ்', 'ta-IN', 'அருகிலுள்ள மருத்துவமனை'),
    ('മലയാളം', 'ml-IN', 'അടുത്തുള്ള ആശുപത്രി'),
    ('English', 'en-IN', 'Birth certificate'),
  ];
  final _speech = SpeechToText();
  final _text = TextEditingController();
  int _lang = 0;
  bool _ready = false, _listening = false, _starting = false;
  String _note = '';

  @override
  void dispose() {
    _speech.cancel().catchError((_) {});
    _text.dispose();
    super.dispose();
  }

  String _reason(String code) {
    if (code.contains('not-allowed') || code.contains('permission')) {
      return 'The microphone is blocked. Allow it in your browser or phone settings, or type below.';
    }
    if (code.contains('no-speech') || code.contains('speech_timeout') || code.contains('no_match')) {
      return 'I did not hear anything. Tap and try again.';
    }
    if (code.contains('network')) {
      return 'Voice needs the internet. Check your connection, or type below.';
    }
    if (code.contains('language')) {
      return 'This device cannot listen in this language. Try another, or type below.';
    }
    return 'Voice did not work this time. Try again, or type below.';
  }

  Future<void> _toggle() async {
    if (_starting) return;
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    setState(() {
      _starting = true;
      _note = '';
    });
    try {
      _ready = _ready ||
          await _speech.initialize(
            onError: (e) {
              if (!mounted) return;
              setState(() {
                _listening = false;
                if (_text.text.trim().isEmpty) _note = _reason(e.errorMsg);
              });
            },
            onStatus: (s) {
              if (!mounted) return;
              setState(() => _listening = s == 'listening');
            },
          );
      if (!mounted) return;
      if (!_ready) {
        setState(() => _note =
            'This browser cannot listen, or the microphone is blocked. Chrome works best. You can type below.');
        return;
      }
      _text.clear();
      await _speech.listen(
        localeId: _languages[_lang].$2,
        listenFor: const Duration(seconds: 20),
        pauseFor: const Duration(seconds: 4),
        onResult: (r) {
          if (mounted) setState(() => _text.text = r.recognizedWords);
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _listening = false;
          _note = 'Voice is not available here. You can type below.';
        });
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _text.text.trim();
    final results = searchItems(widget.items, query, limit: 12);
    return Scaffold(
      backgroundColor: const Color(0xFF0B0A14),
      appBar: AppBar(
          backgroundColor: const Color(0xFF0B0A14),
          foregroundColor: Colors.white,
          title: Text(tr('Kumari Voice', 'குமரி குரல்'),
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
            children: [
              Text(tr('What do you need?', 'உங்களுக்கு என்ன வேண்டும்?'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < _languages.length; i++)
                      ChoiceChip(
                        label: Text(_languages[i].$1),
                        selected: _lang == i,
                        showCheckmark: false,
                        selectedColor: _lime,
                        backgroundColor: const Color(0xFF241C36),
                        labelStyle: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: _lang == i
                                ? const Color(0xFF17121F)
                                : Colors.white),
                        onSelected: _listening
                            ? null
                            : (_) => setState(() => _lang = i),
                      ),
                  ]),
              const SizedBox(height: 28),
              Center(
                child: Semantics(
                  button: true,
                  label: _listening ? 'Stop listening' : 'Start listening',
                  child: GestureDetector(
                    onTap: _toggle,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: 116,
                      height: 116,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _listening ? const Color(0xFFFF4D8D) : brand(_lime),
                          border: Border.all(
                              width: _listening ? 8 : 0,
                              color: _listening
                                  ? const Color(0x66FF4D8D)
                                  : Colors.transparent)),
                      child: Icon(
                          _listening ? Icons.stop_rounded : Icons.mic_rounded,
                          size: 50,
                          color: _listening
                              ? Colors.white
                              : const Color(0xFF17121F)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                  _listening
                      ? tr('Listening. Tap to stop.', 'கேட்கிறேன். நிறுத்தத் தொடவும்.')
                      : _starting
                          ? tr('Starting the microphone…', 'ஒலிவாங்கி தொடங்குகிறது…')
                          : tr('Tap and say: ${_languages[_lang].$3}', 'தொட்டுச் சொல்லுங்கள்: ${_languages[_lang].$3}'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
              if (_note.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(_note,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Color(0xFFFFC2D6), fontSize: 14, height: 1.4)),
                ),
              const SizedBox(height: 20),
              TextField(
                controller: _text,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                    prefixIcon: Icon(Icons.keyboard_rounded),
                    hintText: tr('Your words show here. You can also type.', 'நீங்கள் பேசுவது இங்கே தெரியும். தட்டச்சும் செய்யலாம்.')),
              ),
              const SizedBox(height: 14),
              if (query.isNotEmpty && results.isEmpty && !_listening)
                Text(tr('Nothing matched. Try fewer words.', 'பொருத்தம் இல்லை. குறைவான சொற்களில் முயலவும்.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _soft, fontSize: 14)),
              SearchResults(results, dark: true),
              const SizedBox(height: 14),
              Text(
                  tr('Your browser or phone turns speech into text and may send the audio to its own speech service. This app keeps no recording.', 'உங்கள் உலாவி அல்லது தொலைபேசி பேச்சை எழுத்தாக மாற்றுகிறது; ஒலியை அதன் சேவைக்கு அனுப்பலாம். இந்தச் செயலி பதிவு எதையும் வைப்பதில்லை.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _soft, fontSize: 12.5, height: 1.45)),
            ],
          ),
        ),
      ),
    );
  }
}
