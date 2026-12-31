// Places this person has been to. Kept on this device only and never sent to
// the server.
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:latlong2/latlong.dart';

/// Close enough to count as being there.
const reachMetres = 150.0;

class VisitPlace {
  final String id, name;
  final LatLng at;
  const VisitPlace(this.id, this.name, this.at);
}

/// Place id to the days it was visited, as yyyy-mm-dd.
typedef Visits = Map<String, List<String>>;

String dayOf(DateTime t) => '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

/// True when this day was new for the place.
bool addVisit(Visits visits, String id, DateTime when) {
  final days = visits.putIfAbsent(id, () => []);
  final day = dayOf(when);
  if (days.contains(day)) return false;
  days
    ..add(day)
    ..sort();
  return true;
}

/// The places visited in [year], or ever when it is null.
Set<String> visitedIn(Visits visits, int? year) => {
      for (final e in visits.entries)
        if (e.value.any((d) => year == null || d.startsWith('$year-'))) e.key
    };

List<VisitPlace> withinReach(LatLng here, Iterable<VisitPlace> places) =>
    [for (final p in places) if (const Distance()(here, p.at) <= reachMetres) p];

const _store = FlutterSecureStorage();

Future<Visits> loadVisits(String owner) async {
  try {
    final text = await _store.read(key: 'visits:$owner');
    if (text == null) return {};
    return (jsonDecode(text) as Map<String, dynamic>).map((k, v) => MapEntry(k, [for (final d in v as List) '$d']));
  } catch (_) {
    return {};
  }
}

Future<void> saveVisits(String owner, Visits visits) => _store.write(key: 'visits:$owner', value: jsonEncode(visits));
