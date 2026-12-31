import 'dart:async';

import 'package:flutter/material.dart';

import '../city_prefs.dart';
import '../community_photos.dart';
import '../photo_data.dart';
import '../spot_detail_screen.dart' show SpotDetailScreen, openLink;
import '../tourism_data.dart';
import '../theme.dart';

const night = Color(0xFF0B0A14);
const nightCard = Color(0xFF171528);
const _lime = Color(0xFFC8FF4D);

TourSpot? spotById(String id) {
  for (final s in tourSpots) {
    if (s.id == id) return s;
  }
  return null;
}

String _name(TourSpot s) => tr(s.name, spotInfo[s.id]?.ta ?? '');

/// A cover photo that fades in over a dark gradient.
class PhotoFill extends StatelessWidget {
  final Photo? photo;
  final int size;

  /// Shows a tiny copy while the large one downloads.
  final bool preview;
  const PhotoFill(this.photo,
      {super.key, this.size = 960, this.preview = false});

  @override
  Widget build(BuildContext context) {
    const back = DecoratedBox(
        decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF3B1D6E), Color(0xFF8A3B5E), Color(0xFFCB7440)])));
    final p = photo;
    if (p == null) return const SizedBox.expand(child: back);
    return Stack(fit: StackFit.expand, children: [
      back,
      if (preview)
        Image.network(p.at(330),
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (_, __, ___) => const SizedBox.shrink()),
      Image.network(
        p.at(size),
        fit: BoxFit.cover,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        frameBuilder: (_, child, frame, sync) => AnimatedOpacity(
            opacity: sync || frame != null ? 1 : 0,
            duration: const Duration(milliseconds: 500),
            child: child),
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      ),
    ]);
  }
}

// ------------------------------------------------------------------- hero

const _heroIds = [
  'vivekananda-rock',
  'sunrise-point',
  'thiruvalluvar-statue',
  'mathur-aqueduct',
  'padmanabhapuram-palace',
  'our-lady-of-ransom',
];

/// Full-width slideshow of real places with slow zoom.
class PhotoHero extends StatefulWidget {
  final bool compact;
  final List<Widget> actions;
  const PhotoHero({super.key, required this.compact, required this.actions});
  @override
  State<PhotoHero> createState() => _PhotoHeroState();
}

class _PhotoHeroState extends State<PhotoHero> {
  int _i = 0;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    if (!MediaQuery.disableAnimationsOf(context)) _start();
  }

  Photo _photoOf(int i) {
    final list = spotPhotos[_heroIds[i]]!;
    // The dusk shot suits the wide hero; cards use the daylight one.
    return _heroIds[i] == 'thiruvalluvar-statue' ? list[1] : list.first;
  }

  int get _size =>
      MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context) >
              2100
          ? 3840
          : 1920;

  /// Loads the next photo first, so a slide never appears empty.
  void _start() {
    _timer?.cancel();
    final next = (_i + 1) % _heroIds.length;
    var failed = false;
    final ready = precacheImage(
        NetworkImage(_photoOf(next).at(_size)), context,
        onError: (_, __) => failed = true);
    _timer = Timer(const Duration(seconds: 6), () async {
      final mine = _timer;
      await ready;
      if (!mounted || mine != _timer) return;
      setState(() => _i = next);
      if (failed) return;
      _start();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) {
          final still = MediaQuery.disableAnimationsOf(context);
          final id = _heroIds[_i];
          final s = spotById(id)!;
          final p = _photoOf(_i);
          final high = MediaQuery.sizeOf(context).height - 175;
          return ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: SizedBox(
              height: high.clamp(380.0, widget.compact ? 520.0 : 620.0),
              width: double.infinity,
              child: Stack(fit: StackFit.expand, children: [
                const ColoredBox(color: night),
                AnimatedSwitcher(
                  duration: Duration(milliseconds: still ? 0 : 1100),
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(id),
                    tween: Tween(begin: 1, end: still ? 1 : 1.09),
                    duration: const Duration(seconds: 9),
                    builder: (_, v, child) =>
                        Transform.scale(scale: v, child: child),
                    child: SizedBox.expand(
                        child: PhotoFill(p, size: _size, preview: true)),
                  ),
                ),
                const DecoratedBox(
                    decoration: BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: [0, .35, 1],
                            colors: [
                      Color(0x330B0A14),
                      Color(0x1A0B0A14),
                      Color(0xF20B0A14)
                    ]))),
                Padding(
                  padding: EdgeInsets.all(widget.compact ? 20 : 34),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => SpotDetailScreen(s))),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                              color: const Color(0x99100E1C),
                              borderRadius: BorderRadius.circular(99)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.place_rounded,
                                size: 16, color: _lime),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(_name(s),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700)),
                            ),
                            const Icon(Icons.chevron_right_rounded,
                                size: 18, color: Colors.white),
                          ]),
                        ),
                      ),
                      const Spacer(),
                      Text(
                          tr('Your city,\nall in one place.',
                              'உங்கள் ஊர்,\nஒரே இடத்தில்.'),
                          style: TextStyle(
                              color: Colors.white,
                              height: 1.05,
                              fontSize: widget.compact ? 36 : 62,
                              letterSpacing: tamilOn.value ? 0 : -1.6,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 16),
                      Wrap(spacing: 8, runSpacing: 8, children: widget.actions),
                      const SizedBox(height: 16),
                      Row(children: [
                        for (var k = 0; k < _heroIds.length; k++)
                          Semantics(
                            button: true,
                            label: spotById(_heroIds[k])!.name,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                setState(() => _i = k);
                                if (!still) _start();
                              },
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(0, 10, 6, 10),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  width: k == _i ? 30 : 12,
                                  height: 4,
                                  decoration: BoxDecoration(
                                      color: k == _i ? _lime : Colors.white54,
                                      borderRadius: BorderRadius.circular(4)),
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(p.credit,
                              maxLines: 1,
                              textAlign: TextAlign.right,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 11)),
                        ),
                      ]),
                    ],
                  ),
                ),
              ]),
            ),
          );
        },
      );
}

// ------------------------------------------------------------ photo cards

class SpotPhotoCard extends StatelessWidget {
  final TourSpot spot;
  final VoidCallback onTap;
  const SpotPhotoCard(this.spot, {super.key, required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: spot.name,
        child: Material(
          color: nightCard,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 208,
              child: Stack(fit: StackFit.expand, children: [
                PhotoFill(spotPhotos[spot.id]?.first),
                const DecoratedBox(
                    decoration: BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: [.4, 1],
                            colors: [Color(0x000B0A14), Color(0xEB0B0A14)]))),
                Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_name(spot),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16.5,
                                height: 1.2,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Text(spot.area,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12.5)),
                      ]),
                ),
              ]),
            ),
          ),
        ),
      );
}

// ---------------------------------------------------------------- gallery

/// Large photo with thumbnails; tap opens the full-resolution viewer.
class PhotoGallery extends StatefulWidget {
  final List<Photo> photos;
  final String name;
  const PhotoGallery(this.photos, this.name, {super.key});
  @override
  State<PhotoGallery> createState() => _PhotoGalleryState();
}

class _PhotoGalleryState extends State<PhotoGallery> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final p = widget.photos[_i];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Semantics(
        button: true,
        label: 'Open photo of ${widget.name}',
        child: GestureDetector(
          onTap: () => openPhoto(context, widget.photos, _i),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: SizedBox(
              height: MediaQuery.sizeOf(context).width > 700 ? 430 : 290,
              width: double.infinity,
              child: Stack(fit: StackFit.expand, children: [
                PhotoFill(p, key: ValueKey(p.path), size: 1920, preview: true),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    decoration: BoxDecoration(
                        color: const Color(0xB30B0A14),
                        borderRadius: BorderRadius.circular(99)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.open_in_full_rounded,
                          size: 14, color: Colors.white),
                      const SizedBox(width: 6),
                      Text(p.is4k ? tr('View in 4K', '4K-ல் காண்க') : tr('Full size', 'முழு அளவு'),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
      if (widget.photos.length > 1)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: SizedBox(
            height: 62,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.photos.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, k) => GestureDetector(
                onTap: () => setState(() => _i = k),
                child: Container(
                  width: 88,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14)),
                  foregroundDecoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          width: 3,
                          color: k == _i
                              ? brand(Color(0xFF7C3AED))
                              : Colors.transparent)),
                  child: PhotoFill(widget.photos[k], size: 330),
                ),
              ),
            ),
          ),
        ),
      TextButton(
        onPressed: () => openLink(p.page),
        style: TextButton.styleFrom(
            padding: EdgeInsets.zero, foregroundColor: fore(Color(0xFF5B5468))),
        child: Text('${tr('Photo', 'படம்')}: ${p.credit}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
      ),
    ]);
  }
}

void openPhoto(BuildContext context, List<Photo> photos, int start) =>
    Navigator.push(
        context,
        MaterialPageRoute(
            fullscreenDialog: true, builder: (_) => _PhotoViewer(photos, start)));

class _PhotoViewer extends StatefulWidget {
  final List<Photo> photos;
  final int start;
  const _PhotoViewer(this.photos, this.start);
  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  late int _i = widget.start;

  void _step(int d) => setState(
      () => _i = (_i + d + widget.photos.length) % widget.photos.length);

  @override
  Widget build(BuildContext context) {
    final p = widget.photos[_i];
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(fit: StackFit.expand, children: [
          InteractiveViewer(
            key: ValueKey(p.path),
            maxScale: 6,
            child: Stack(fit: StackFit.expand, children: [
              Image.network(p.at(960), fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink()),
              Image.network(p.best,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            ]),
          ),
          Positioned(
            top: 8,
            left: 8,
            child: IconButton.filledTonal(
                tooltip: tr('Close', 'மூடு'),
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded)),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Row(children: [
              if (widget.photos.length > 1)
                IconButton.filledTonal(
                    tooltip: tr('Previous photo', 'முந்தைய படம்'),
                    onPressed: () => _step(-1),
                    icon: const Icon(Icons.chevron_left_rounded)),
              Expanded(
                child: GestureDetector(
                  onTap: () => openLink(p.page),
                  child: Text('${p.credit}\n${p.source}'.trim(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          shadows: [Shadow(blurRadius: 6)])),
                ),
              ),
              if (widget.photos.length > 1)
                IconButton.filledTonal(
                    tooltip: tr('Next photo', 'அடுத்த படம்'),
                    onPressed: () => _step(1),
                    icon: const Icon(Icons.chevron_right_rounded)),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- tickets

class Ticket {
  final String title, titleTa, note, noteTa, action, actionTa, url, site, photo;
  const Ticket(this.title, this.titleTa, this.note, this.noteTa, this.action,
      this.actionTa, this.url, this.site, this.photo);
}

const _ferry = Ticket(
    'Rock and statue ferry', 'பாறை மற்றும் சிலைக்கான படகு',
    '₹100 normal, ₹300 special. Slots from 8 am; carry the ID you booked with.',
    'சாதாரணம் ₹100, சிறப்பு ₹300. காலை 8 மணி முதல்; பதிவு செய்த அடையாள அட்டையைக் கொண்டு செல்லவும்.',
    'Book ferry', 'படகு முன்பதிவு',
    'https://psckfs.tn.gov.in/', 'psckfs.tn.gov.in', 'thiruvalluvar-statue');
const _memorial = Ticket(
    'Rock Memorial entry pass', 'நினைவு மண்டப நுழைவுச் சீட்டு',
    'Separate from the ferry ticket. Also covers Ramayana Darshanam bookings.',
    'படகு டிக்கெட்டில் இருந்து தனி. இராமாயண தரிசனமும் இங்கே பதிவு செய்யலாம்.',
    'Book entry', 'நுழைவு முன்பதிவு',
    'https://darshanam.vrmvk.org/', 'darshanam.vrmvk.org', 'vivekananda-rock');
const _light = Ticket(
    'Lighthouse tickets', 'கலங்கரை விளக்க டிக்கெட்',
    'Kanyakumari and Muttom. ₹10 plus GST for Indians. Same-day booking only.',
    'கன்னியாகுமரி மற்றும் முட்டம். இந்தியர்களுக்கு ₹10 + GST. அன்றைய தினத்திற்கு மட்டும்.',
    'Book lighthouse', 'முன்பதிவு',
    'https://lighthouse.nic.in/eticket/', 'lighthouse.nic.in', 'kanyakumari-lighthouse');
const _palace = Ticket(
    'Padmanabhapuram Palace', 'பத்மநாபபுரம் அரண்மனை',
    'Adults ₹40, children ₹10. Closed on Mondays. See the official page for all rates.',
    'பெரியவர் ₹40, குழந்தை ₹10. திங்கள் விடுமுறை. முழு விவரம் அதிகாரப்பூர்வ பக்கத்தில்.',
    'See rates', 'கட்டண விவரம்',
    'https://www.archaeology.kerala.gov.in/pages/padmanabhapuram-palace-kanyakumari-kerala/60',
    'archaeology.kerala.gov.in', 'padmanabhapuram-palace');
const _stay = Ticket(
    'Stay at Vivekanandapuram', 'விவேகானந்தபுரத்தில் தங்க',
    'Budget rooms run by Vivekananda Kendra in Kanyakumari.',
    'கன்னியாகுமரியில் விவேகானந்த கேந்திரம் நடத்தும் குறைந்த கட்டண அறைகள்.',
    'Book a room', 'அறை முன்பதிவு',
    'https://yatra.vrmvk.org/', 'yatra.vrmvk.org', 'sunrise-point');
const _train = Ticket(
    'Train tickets', 'ரயில் டிக்கெட்',
    'To Nagercoil Junction or Kanniyakumari.',
    'நாகர்கோவில் சந்திப்பு அல்லது கன்னியாகுமரிக்கு.',
    'Book train', 'ரயில் முன்பதிவு',
    'https://www.irctc.co.in/', 'irctc.co.in', 'mathur-aqueduct');
const _bus = Ticket(
    'Government bus tickets', 'அரசுப் பேருந்து டிக்கெட்',
    'Long-distance TNSTC and SETC buses.',
    'தொலைதூர TNSTC, SETC பேருந்துகள்.',
    'Book bus', 'பேருந்து முன்பதிவு',
    'https://www.tnstc.in/', 'tnstc.in', 'pechiparai-dam');

const allTickets = [_ferry, _memorial, _light, _palace, _stay, _train, _bus];
const spotTickets = <String, List<Ticket>>{
  'vivekananda-rock': [_ferry, _memorial],
  'thiruvalluvar-statue': [_ferry],
  'kanyakumari-lighthouse': [_light],
  'muttom-point': [_light],
  'padmanabhapuram-palace': [_palace],
};

class TicketCard extends StatelessWidget {
  final Ticket t;
  const TicketCard(this.t, {super.key});

  @override
  Widget build(BuildContext context) => Material(
        color: nightCard,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openLink(t.url),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
                height: 104,
                width: double.infinity,
                child: PhotoFill(spotPhotos[t.photo]?.first)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(15, 13, 15, 14),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr(t.title, t.titleTa),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              height: 1.2,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 5),
                      Expanded(
                        child: Text(tr(t.note, t.noteTa),
                            overflow: TextOverflow.fade,
                            style: const TextStyle(
                                color: Color(0xFFC9C4DA),
                                fontSize: 12.5,
                                height: 1.4)),
                      ),
                      Row(children: [
                        Expanded(
                            flex: 3,
                            child: Text(t.site,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Color(0xFFA9A3BF), fontSize: 11))),
                        const SizedBox(width: 6),
                        Flexible(
                          flex: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 13, vertical: 9),
                            decoration: BoxDecoration(
                                color: brand(_lime),
                                borderRadius: BorderRadius.circular(99)),
                            child: Text(tr(t.action, t.actionTa),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: night,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800)),
                          ),
                        ),
                      ]),
                    ]),
              ),
            ),
          ]),
        ),
      );
}

class TicketsSection extends StatelessWidget {
  const TicketsSection({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => NightPanel(
          title: tr('Book your tickets', 'டிக்கெட் முன்பதிவு'),
          sub: tr('These open the official booking sites. Pay only there.',
              'இவை அதிகாரப்பூர்வ தளங்களைத் திறக்கும். அங்கு மட்டுமே பணம் செலுத்தவும்.'),
          child: SizedBox(
            height: 190 + 86 * MediaQuery.textScalerOf(context).scale(1),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              itemCount: allTickets.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) =>
                  SizedBox(width: 270, child: TicketCard(allTickets[i])),
            ),
          ),
        ),
      );
}

/// Dark section that carries the photo content.
class NightPanel extends StatelessWidget {
  final String title, sub;
  final Widget child;
  final Widget? trailing;
  const NightPanel(
      {super.key,
      required this.title,
      this.sub = '',
      required this.child,
      this.trailing});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
            color: night, borderRadius: BorderRadius.circular(30)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: SizedBox(
             width: double.infinity,
             child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 8,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        height: 1.2,
                        letterSpacing: -.4,
                        fontWeight: FontWeight.w800)),
                if (trailing != null) trailing!,
              ],
             ),
            ),
          ),
          if (sub.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 5, 18, 0),
              child: Text(sub,
                  style: const TextStyle(
                      color: Color(0xFFC9C4DA), fontSize: 13, height: 1.4)),
            ),
          const SizedBox(height: 14),
          child,
        ]),
      );
}

// ------------------------------------------------------------ photo wall

const _wall = [
  ('sunrise-point', 1),
  ('colachel', 0),
  ('muttom-point', 0),
  ('kalikesam', 0),
  ('kanyakumari-beach', 3),
  ('mathur-aqueduct', 1),
  ('gandhi-mandapam', 1),
  ('thirparappu-falls', 0),
  ('suchindram-temple', 0),
  ('manakudy-estuary', 0),
  ('padmanabhapuram-palace', 1),
  ('chitharal', 0),
];

void openSocial(String site, String place) {
  final q = Uri.encodeComponent(place);
  openLink(switch (site) {
    'instagram' => 'https://www.instagram.com/explore/search/keyword/?q=$q',
    'youtube' => 'https://www.youtube.com/results?search_query=$q',
    _ => 'https://www.google.com/maps/search/?api=1&query=$q',
  });
}

class SocialLinks extends StatelessWidget {
  final String place;
  final bool dark;
  const SocialLinks(this.place, {super.key, this.dark = false});

  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final s in const [
          ('instagram', 'Instagram', Icons.camera_alt_outlined),
          ('youtube', 'YouTube', Icons.play_circle_outline_rounded),
          ('maps', 'Google Maps', Icons.map_outlined),
        ])
          OutlinedButton.icon(
            onPressed: () => openSocial(s.$1, place),
            style: dark
                ? OutlinedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54))
                : null,
            icon: Icon(s.$3, size: 18),
            label: Text(s.$2),
          ),
      ]);
}

class PhotoWall extends StatelessWidget {
  final VoidCallback onShare;
  const PhotoWall({super.key, required this.onShare});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => NightPanel(
          title: tr('Shot by visitors', 'பார்வையாளர்கள் எடுத்த படங்கள்'),
          sub: tr('Real photos people took here and shared publicly. Tap one to see it full size.',
              'இங்கு வந்தவர்கள் எடுத்துப் பகிர்ந்த உண்மையான படங்கள். முழு அளவில் காணத் தட்டவும்.'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CommunityPhotoGrid(),
                  GridView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _wall.length,
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 240,
                            mainAxisExtent: 158,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8),
                    itemBuilder: (context, i) {
                      final w = _wall[i];
                      final s = spotById(w.$1)!;
                      final list = spotPhotos[w.$1]!;
                      return Semantics(
                        button: true,
                        label: 'Photo of ${s.name}',
                        child: GestureDetector(
                          onTap: () => openPhoto(context, list, w.$2),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Stack(fit: StackFit.expand, children: [
                              PhotoFill(list[w.$2], size: 500),
                              Align(
                                alignment: Alignment.bottomLeft,
                                child: Container(
                                  width: double.infinity,
                                  padding:
                                      const EdgeInsets.fromLTRB(10, 18, 10, 9),
                                  decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                        Color(0x000B0A14),
                                        Color(0xE60B0A14)
                                      ])),
                                  child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(_name(s),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w800)),
                                        Text(list[w.$2].credit,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                color: Colors.white70,
                                                fontSize: 10.5)),
                                      ]),
                                ),
                              ),
                            ]),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  const ReviewPhotosButton(),
                  FilledButton.icon(
                    onPressed: onShare,
                    style: FilledButton.styleFrom(
                        backgroundColor: brand(_lime), foregroundColor: night),
                    icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                    label: Text(tr('Share your photo', 'உங்கள் படத்தைப் பகிர்க')),
                  ),
                  const SizedBox(height: 14),
                  Text(tr('See the latest posts', 'புதிய பதிவுகளைக் காண்க'),
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  const SocialLinks('Kanyakumari', dark: true),
                ]),
          ),
        ),
      );
}

/// Who took the round pictures on the home page.
void showTileCredits(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
          Text(tr('Photo credits', 'படங்களின் உரிமை'),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text(tr('Free-licence photos, cropped to a circle on the home page. They stand for the whole section, not one shop.',
              'இலவச உரிமப் படங்கள்; முகப்பில் வட்டமாக வெட்டப்பட்டுள்ளன. இவை ஒரு கடையை அல்ல, முழுப் பிரிவைக் குறிக்கின்றன.')),
          for (final p in tilePhotos.entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: ClipOval(child: SizedBox.square(dimension: 48, child: PhotoFill(p.value, size: 330))),
              title: Text('${p.key[0].toUpperCase()}${p.key.substring(1)}'),
              subtitle: Text('${p.value.credit}\n${p.value.source}'.trim()),
              onTap: () => openLink(p.value.page),
            ),
        ]),
      ),
    );
