import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'theme.dart';

/// App-wide reading preferences, kept on this device.
final tamilOn = ValueNotifier<bool>(false);
final textScale = ValueNotifier<double>(1);
final highContrast = ValueNotifier<bool>(false);

const _store = FlutterSecureStorage();

/// Reads the saved language, text size and contrast, then saves every change.
Future<void> loadReadingPrefs() async {
  try {
    final kept = (await _store.read(key: 'reading') ?? '').split('|');
    if (kept.length == 3) {
      tamilOn.value = kept[0] == 'ta';
      textScale.value = (double.tryParse(kept[1]) ?? 1).clamp(.8, 1.6);
      highContrast.value = kept[2] == '1';
    }
  } catch (_) {
    // No storage, for example a private window: use the normal settings.
  }
  Listenable.merge([tamilOn, textScale, highContrast]).addListener(() async {
    try {
      await _store.write(key: 'reading', value: '${tamilOn.value ? 'ta' : 'en'}|${textScale.value}|${highContrast.value ? 1 : 0}');
    } catch (_) {}
  });
}

String tr(String en, String ta) => tamilOn.value && ta.isNotEmpty ? ta : en;

/// Applies text size and contrast to every screen.
class ReadingPrefs extends StatelessWidget {
  final Widget child;
  const ReadingPrefs({super.key, required this.child});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([textScale, highContrast]),
        child: child,
        builder: (context, child) {
          final scaled = MediaQuery(
            data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(
                    MediaQuery.textScalerOf(context).scale(1) *
                        textScale.value)),
            child: child!,
          );
          if (!highContrast.value) return scaled;
          const c = 1.35;
          const o = 128 * (1 - c);
          return ColorFiltered(
            colorFilter: const ColorFilter.matrix(<double>[
              c, 0, 0, 0, o, //
              0, c, 0, 0, o, //
              0, 0, c, 0, o, //
              0, 0, 0, 1, 0,
            ]),
            child: scaled,
          );
        },
      );
}

/// EN / Tamil switch.
class LangToggle extends StatelessWidget {
  const LangToggle({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (_, ta, __) => Semantics(
          button: true,
          label: ta ? 'Switch to English' : 'Switch to Tamil',
          child: InkWell(
            borderRadius: BorderRadius.circular(99),
            onTap: () => tamilOn.value = !ta,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: paint(Color(0xFFF1ECFA)),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                _side('EN', !ta),
                _side('தமிழ்', ta),
              ]),
            ),
          ),
        ),
      );

  Widget _side(String t, bool on) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: on ? const Color(0xFF17121F) : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(t,
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: on ? const Color(0xFFC8FF4D) : fore(Color(0xFF4B4458)))),
      );
}

void showReadingSettings(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: ListenableBuilder(
            listenable: Listenable.merge([textScale, highContrast, tamilOn]),
            builder: (_, __) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('Reading and display', 'வாசிப்பு அமைப்புகள்'),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w900)),
                const SizedBox(height: 14),
                Text(tr('Text size', 'எழுத்து அளவு')),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [
                  for (final o in const [('A', 1.0), ('A+', 1.12), ('A++', 1.25)])
                    ChoiceChip(
                      label: Text(o.$1),
                      selected: textScale.value == o.$2,
                      onSelected: (_) => textScale.value = o.$2,
                    ),
                ]),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('High contrast', 'அதிக வண்ண வேறுபாடு')),
                  value: highContrast.value,
                  onChanged: (v) => highContrast.value = v,
                ),
                const LangToggle(),
              ],
            ),
          ),
        ),
      ),
    );
