import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'city_prefs.dart';

/// One colour theme. The classic look is the colours written in each screen;
/// every other theme maps those colours through [paint], [fore] and [brand].
class Skin {
  final String id, name, nameTa;
  final bool dark;
  final Color bg, card, ink, muted, primary, accent;
  const Skin(this.id, this.name, this.nameTa,
      {this.dark = false, required this.bg, required this.card, required this.ink, required this.muted, required this.primary, required this.accent});

  bool get classic => id == 'classic';
}

const skins = <Skin>[
  Skin('classic', 'Classic', 'வழக்கமானது',
      bg: Color(0xFFF6F3FF), card: Color(0xFFFFFFFF), ink: Color(0xFF17121F), muted: Color(0xFF5B5468), primary: Color(0xFF7C3AED), accent: Color(0xFFC8FF4D)),
  Skin('github', 'GitHub dark', 'கிட்ஹப் இருள்',
      dark: true, bg: Color(0xFF0D1117), card: Color(0xFF161B22), ink: Color(0xFFE6EDF3), muted: Color(0xFF9DA7B3), primary: Color(0xFF58A6FF), accent: Color(0xFF56D364)),
  Skin('navy', 'Navy, cream and amber', 'நீலம், க்ரீம், ஆம்பர்',
      dark: true, bg: Color(0xFF0B1A33), card: Color(0xFF142647), ink: Color(0xFFFDF3DC), muted: Color(0xFFC3C9D9), primary: Color(0xFFFFC857), accent: Color(0xFFFFC857)),
  Skin('teal', 'Deep teal, cream and orange', 'அடர் பச்சைநீலம், ஆரஞ்சு',
      dark: true, bg: Color(0xFF05343A), card: Color(0xFF0B464D), ink: Color(0xFFFFF3DD), muted: Color(0xFFBBD6D3), primary: Color(0xFFFFA24C), accent: Color(0xFFFFB066)),
  Skin('blush', 'Blush, wine and green', 'ரோஜா, ஒயின், பச்சை',
      bg: Color(0xFFFBE3E8), card: Color(0xFFFFF6F7), ink: Color(0xFF4A0E25), muted: Color(0xFF7A4355), primary: Color(0xFF7B1E3C), accent: Color(0xFF6FD63A)),
  Skin('pistachio', 'Pistachio and raspberry', 'பிஸ்தா, ராஸ்பெர்ரி',
      bg: Color(0xFFDCEBC3), card: Color(0xFFF7FBEE), ink: Color(0xFF1B1F3B), muted: Color(0xFF474C63), primary: Color(0xFFB3164F), accent: Color(0xFFFF9EC0)),
  Skin('glacier', 'Glacier, navy and lemon', 'பனி நீலம், எலுமிச்சை',
      bg: Color(0xFFD3E9F5), card: Color(0xFFF4FAFD), ink: Color(0xFF0F2547), muted: Color(0xFF42577A), primary: Color(0xFF1D4E89), accent: Color(0xFFFFF176)),
  Skin('cream', 'Cream, ink and orange', 'க்ரீம், ஆரஞ்சு',
      bg: Color(0xFFF6ECD6), card: Color(0xFFFFFBF0), ink: Color(0xFF1E1B18), muted: Color(0xFF5E564C), primary: Color(0xFFB84D07), accent: Color(0xFFFFB066)),
  Skin('midnight', 'Midnight black', 'நள்ளிரவுக் கருப்பு',
      dark: true, bg: Color(0xFF000000), card: Color(0xFF16181C), ink: Color(0xFFE7E9EA), muted: Color(0xFF8B98A5), primary: Color(0xFF1D9BF0), accent: Color(0xFF8ECDF8)),
  Skin('paperplane', 'Paper plane blue', 'காகித விமான நீலம்',
      bg: Color(0xFFDCEAF5), card: Color(0xFFFFFFFF), ink: Color(0xFF101C27), muted: Color(0xFF546879), primary: Color(0xFF2481CC), accent: Color(0xFFA6DAFF)),
];

final skin = ValueNotifier<Skin>(skins.first);

const _store = FlutterSecureStorage();
const _key = 'theme';

Future<void> loadSkin() async {
  try {
    final id = await _store.read(key: _key);
    skin.value = skins.firstWhere((s) => s.id == id, orElse: () => skins.first);
  } catch (_) {
    // No storage, for example a private window: keep the classic look.
  }
}

Future<void> chooseSkin(Skin chosen) async {
  skin.value = chosen;
  _repaint();
  try {
    await _store.write(key: _key, value: chosen.id);
  } catch (_) {}
}

/// The colour of a background, card or border.
Color paint(Color c) {
  final s = skin.value;
  if (s.classic) return c;
  if (c.computeLuminance() < .7) return c;
  final white = c.r > .98 && c.g > .98 && c.b > .98;
  final opaque = c.withValues(alpha: 1);
  final base = white ? s.card : Color.lerp(s.card, opaque, s.dark ? .12 : .45)!;
  return base.withValues(alpha: c.a);
}

/// The colour of words and icons that sit on the page or a card.
Color fore(Color c) {
  final s = skin.value;
  if (s.classic) return c;
  final hsl = HSLColor.fromColor(c);
  final light = c.computeLuminance();
  if (c.toARGB32() == 0xFF7C3AED) return s.primary;
  if (light < .03 && hsl.saturation < .45) return s.ink.withValues(alpha: c.a);
  if (light < .25 && hsl.saturation < .25) return s.muted.withValues(alpha: c.a);
  // Strong dark colours are hard to read on a dark page.
  if (s.dark && light < .3) return Color.lerp(c, Colors.white, .5)!;
  return c;
}

/// The app's violet and lime become the theme's two colours.
Color brand(Color c) {
  final s = skin.value;
  if (s.classic) return c;
  return switch (c.toARGB32()) {
    0xFF7C3AED => s.primary,
    0xFFC8FF4D => s.accent,
    _ => c,
  };
}

/// Every screen reads its colours while building, so build them all again.
/// The person stays on the page they were on.
void _repaint() {
  void visit(Element e) {
    e.markNeedsBuild();
    e.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
}

/// The list of themes, opened from the profile page.
void showSkinPicker(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ValueListenableBuilder<Skin>(
        valueListenable: skin,
        // The sheet wears the chosen theme too, so its title can always be read.
        builder: (_, current, __) => Material(
          color: current.bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          clipBehavior: Clip.antiAlias,
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 20, 16, 24), children: [
          Text(tr('Choose a theme', 'தோற்றத்தைத் தேர்ந்தெடுக்கவும்'), style: TextStyle(color: current.ink, fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          for (final s in skins)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: s.card,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: s.id == current.id ? s.primary : s.muted.withValues(alpha: .3), width: s.id == current.id ? 2.5 : 1)),
                child: ListTile(
                  onTap: () => chooseSkin(s),
                  title: Text(tr(s.name, s.nameTa), style: TextStyle(color: s.ink, fontWeight: FontWeight.w800)),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    for (final c in [s.bg, s.ink, s.primary, s.accent])
                      Container(
                          width: 18,
                          height: 18,
                          margin: const EdgeInsets.only(left: 4),
                          decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: s.muted.withValues(alpha: .5)))),
                  ]),
                ),
              ),
            ),
        ]),
        ),
      ),
    );
