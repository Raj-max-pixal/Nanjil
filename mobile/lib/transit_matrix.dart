import 'package:flutter/material.dart';

import 'city_prefs.dart';
import 'spot_detail_screen.dart';
import 'tourism_data.dart';
import 'transit_data.dart';
import 'theme.dart';

const _ink = Color(0xFF17121F);
const _muted = Color(0xFF5B5468);
const _lime = Color(0xFFC8FF4D);

String _town(int i) => tr(transitTowns[i].name, transitTowns[i].ta);

/// Distance and time between towns, and bus numbers to tourist spots.
class TransitMatrixScreen extends StatefulWidget {
  final int from, to;
  const TransitMatrixScreen({super.key, this.from = 0, this.to = 1});
  @override
  State<TransitMatrixScreen> createState() => _TransitMatrixScreenState();
}

class _TransitMatrixScreenState extends State<TransitMatrixScreen> {
  late int _from = widget.from, _to = widget.to;
  int _view = 0;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => Scaffold(
          backgroundColor: paint(Color(0xFFF6F4FA)),
          appBar: AppBar(
              title: Text(tr('Transit matrix', 'போக்குவரத்து அட்டவணை')),
              actions: const [
                Padding(
                    padding: EdgeInsets.only(right: 12),
                    child: Center(child: LangToggle()))
              ]),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                children: [
                  _planner(),
                  const SizedBox(height: 18),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final v in [
                      (0, tr('Distance', 'தூரம்')),
                      (1, tr('Travel time', 'பயண நேரம்')),
                      (2, tr('Bus numbers', 'பேருந்து எண்கள்')),
                      (3, tr('Nearest towns', 'அருகிலுள்ள ஊர்கள்')),
                    ])
                      ChoiceChip(
                        label: Text(v.$2),
                        selected: _view == v.$1,
                        labelStyle: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: _view == v.$1
                                ? _lime
                                : fore(Color(0xFF4B4458))),
                        onSelected: (_) => setState(() => _view = v.$1),
                      ),
                  ]),
                  const SizedBox(height: 10),
                  Text(
                      _view == 3
                          ? tr('Every town from ${_town(_from)}, nearest first. Tap one to see the trip.',
                              '${_town(_from)}: அருகிலிருந்து வரிசையாக. விவரம் காண ஒன்றைத் தட்டவும்.')
                          : _view == 2
                          ? tr('Buses from each stand to tourist spots. Swipe sideways for more stands.',
                              'ஒவ்வொரு நிலையத்தில் இருந்தும் சுற்றுலா இடங்களுக்கான பேருந்துகள். பக்கவாட்டில் நகர்த்தவும்.')
                          : tr('Read from the town on the left to the town on top. Tap a box to see that trip.',
                              'இடதுபுற ஊரில் இருந்து மேலே உள்ள ஊருக்கு. விவரம் காணக் கட்டத்தைத் தட்டவும்.'),
                      style: TextStyle(fontSize: 13, color: fore(_muted))),
                  const SizedBox(height: 10),
                  if (_view == 3) _nearest() else if (_view == 2) _buses() else _towns(),
                  const SizedBox(height: 14),
                  Text(
                      tr('Distances follow OpenStreetMap roads. Times are for a car without traffic, so a bus takes longer. Bus numbers come from the district website and can change: ask the conductor before you board. "–" means the site lists no bus.',
                          'தூரம் OpenStreetMap சாலைகளின்படி. நேரம் நெரிசல் இல்லாத கார் பயணத்திற்கு; பேருந்தில் கூடுதல் நேரம் ஆகும். பேருந்து எண்கள் மாவட்ட இணையதளத்தில் இருந்து; மாறக்கூடும். ஏறும் முன் நடத்துநரிடம் கேட்கவும். "–" என்றால் தளத்தில் பேருந்து குறிப்பிடப்படவில்லை.'),
                      style: TextStyle(
                          fontSize: 12.5, height: 1.5, color: fore(_muted))),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _pick(String label, int value, ValueChanged<int> change) =>
      DropdownButtonFormField<int>(
        key: ValueKey('$label$value${tamilOn.value}'),
        value: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          for (var i = 0; i < transitTowns.length; i++)
            DropdownMenuItem(value: i, child: Text(_town(i)))
        ],
        onChanged: (v) => setState(() => change(v ?? value)),
      );

  /// One readable column, easier than the grid on a phone.
  Widget _nearest() {
    final order = [
      for (var i = 0; i < transitTowns.length; i++)
        if (i != _from) i
    ]..sort((a, b) => roadKm[_from][a].compareTo(roadKm[_from][b]));
    final far = roadKm[_from][order.last];
    return Column(children: [
      for (final i in order)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: i == _to ? _ink : paint(Colors.white),
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => setState(() => _to = i),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(children: [
                  Row(children: [
                    Expanded(
                        child: Text(_town(i),
                            style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: i == _to ? Colors.white : fore(_ink)))),
                    Text('${roadKm[_from][i]} km · ${roadMin[_from][i]} min',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: i == _to ? _lime : fore(_muted))),
                  ]),
                  const SizedBox(height: 9),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                        value: roadKm[_from][i] / far,
                        minHeight: 5,
                        backgroundColor: i == _to
                            ? const Color(0xFF3A3150)
                            : paint(Color(0xFFEDE7F8)),
                        color: i == _to ? _lime : const Color(0xFF7C3AED)),
                  ),
                ]),
              ),
            ),
          ),
        ),
    ]);
  }

  Widget _planner() {
    final same = _from == _to;
    final a = transitTowns[_from], b = transitTowns[_to];
    final rail = !same && a.station.isNotEmpty && b.station.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: paint(Colors.white), borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _pick(tr('From', 'எங்கிருந்து'), _from, (v) => _from = v),
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
              tooltip: tr('Swap towns', 'மாற்று'),
              onPressed: () => setState(() {
                    final t = _from;
                    _from = _to;
                    _to = t;
                  }),
              icon: const Icon(Icons.swap_vert_rounded)),
        ),
        _pick(tr('To', 'எங்கே'), _to, (v) => _to = v),
        const SizedBox(height: 16),
        if (same)
          Text(tr('Choose two different towns.', 'இரண்டு வெவ்வேறு ஊர்களைத் தேர்ந்தெடுக்கவும்.'))
        else ...[
          Text('${roadKm[_from][_to]} km',
              style: const TextStyle(
                  fontSize: 34, height: 1.1, fontWeight: FontWeight.w800)),
          Text(
              tr('About ${roadMin[_from][_to]} minutes by car without traffic',
                  'நெரிசல் இல்லாமல் காரில் சுமார் ${roadMin[_from][_to]} நிமிடம்'),
              style: const TextStyle(fontSize: 15)),
          if (rail)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                  tr('Both have a railway station: ${a.station} and ${b.station}. Check that a train stops at both.',
                      'இரண்டிலும் ரயில் நிலையம் உள்ளது: ${a.station}, ${b.station}. இரண்டிலும் ரயில் நிற்கிறதா எனப் பார்க்கவும்.'),
                  style: TextStyle(fontSize: 13, color: fore(_muted))),
            ),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(
                onPressed: () => _maps('transit'),
                icon: const Icon(Icons.directions_bus_rounded, size: 18),
                label: Text(tr('Bus and train options', 'பேருந்து, ரயில் வழிகள்'))),
            OutlinedButton.icon(
                onPressed: () => _maps('driving'),
                icon: const Icon(Icons.directions_car_rounded, size: 18),
                label: Text(tr('Drive', 'காரில்'))),
          ]),
        ],
      ]),
    );
  }

  void _maps(String mode) {
    final a = transitTowns[_from], b = transitTowns[_to];
    openLink('https://www.google.com/maps/dir/?api=1&origin=${a.lat},${a.lng}'
        '&destination=${b.lat},${b.lng}&travelmode=$mode');
  }

  Widget _towns() => _Grid(
        corner: tr('From \\ To', 'இருந்து \\ வரை'),
        columns: [for (var i = 0; i < transitTowns.length; i++) _town(i)],
        rows: [for (var i = 0; i < transitTowns.length; i++) _town(i)],
        columnWidth: 104,
        cell: (r, c) {
          if (r == c) return const SizedBox.shrink();
          final v = _view == 0 ? roadKm[r][c] : roadMin[r][c];
          // Nearer trips are darker, so clusters stand out.
          final near = 1 - ((_view == 0 ? v / 55 : v / 58).clamp(0.0, 1.0));
          final on = r == _from && c == _to;
          final bg = on
              ? _ink
              : Color.lerp(Colors.white, const Color(0xFFB79CF0), near * .85)!;
          return Semantics(
            button: true,
            label: '${_town(r)} to ${_town(c)}',
            child: InkWell(
              onTap: () => setState(() {
                _from = r;
                _to = c;
              }),
              child: Container(
                color: bg,
                alignment: Alignment.center,
                child: Text(_view == 0 ? '$v km' : '$v min',
                    style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: on ? _lime : _ink)),
              ),
            ),
          );
        },
      );

  Widget _buses() {
    final ids = spotBuses.keys.toList();
    TourSpot spot(int r) => tourSpots.firstWhere((s) => s.id == ids[r]);
    return _Grid(
      corner: tr('Spot \\ Bus stand', 'இடம் \\ நிலையம்'),
      columns: [for (final b in busStands) tr(b.$1, b.$2)],
      rows: [
        for (var r = 0; r < ids.length; r++)
          tr(spot(r).name, spotInfo[ids[r]]?.ta ?? '')
      ],
      columnWidth: 150,
      rowHeight: 74,
      onRow: (r) => Navigator.push(context,
          MaterialPageRoute(builder: (_) => SpotDetailScreen(spot(r)))),
      cell: (r, c) {
        final v = spotBuses[ids[r]]![c];
        return Container(
          color: v.isEmpty ? paint(Colors.white) : paint(Color(0xFFEDE7FB)),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          child: Text(v.isEmpty ? '–' : v,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: v.isEmpty ? fore(_muted) : fore(_ink))),
        );
      },
    );
  }
}

/// A table whose first column stays put while the rest scrolls sideways.
class _Grid extends StatefulWidget {
  final String corner;
  final List<String> columns, rows;
  final double columnWidth, rowHeight;
  final Widget Function(int row, int column) cell;
  final void Function(int row)? onRow;
  const _Grid(
      {required this.corner,
      required this.columns,
      required this.rows,
      required this.cell,
      this.columnWidth = 100,
      this.rowHeight = 54,
      this.onRow});
  @override
  State<_Grid> createState() => _GridState();
}

class _GridState extends State<_Grid> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Widget _head(String t, {bool dark = false, VoidCallback? onTap}) => InkWell(
        onTap: onTap,
        child: Container(
          color: dark ? _ink : paint(Colors.white),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.centerLeft,
          child: Text(t,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 12.5,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: dark ? Colors.white : fore(_ink))),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final k = MediaQuery.textScalerOf(context).scale(1);
    final h = widget.rowHeight * k, w = widget.columnWidth * k;
    Widget box(double width, Widget child) => Container(
        width: width,
        height: h,
        decoration: BoxDecoration(
            border: Border(
                right: BorderSide(color: paint(Color(0xFFE6E0F0))),
                bottom: BorderSide(color: paint(Color(0xFFE6E0F0))))),
        child: child);
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: ColoredBox(
        color: paint(Colors.white),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Column(children: [
            box(118 * k, _head(widget.corner, dark: true)),
            for (var r = 0; r < widget.rows.length; r++)
              box(
                  118 * k,
                  _head(widget.rows[r],
                      onTap: widget.onRow == null
                          ? null
                          : () => widget.onRow!(r))),
          ]),
          Expanded(
            child: Scrollbar(
              controller: _scroll,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        for (final c in widget.columns)
                          box(w, _head(c, dark: true))
                      ]),
                      for (var r = 0; r < widget.rows.length; r++)
                        Row(children: [
                          for (var c = 0; c < widget.columns.length; c++)
                            box(w, widget.cell(r, c))
                        ]),
                    ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
