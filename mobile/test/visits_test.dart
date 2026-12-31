import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:namma_kumari/visits.dart';

void main() {
  test('one visit a day, filtered by year', () {
    final visits = <String, List<String>>{};
    expect(addVisit(visits, 'a', DateTime(2026, 3, 5)), isTrue);
    expect(addVisit(visits, 'a', DateTime(2026, 3, 5, 18)), isFalse);
    addVisit(visits, 'b', DateTime(2027, 1, 2));
    expect(visitedIn(visits, 2026), {'a'});
    expect(visitedIn(visits, null), {'a', 'b'});
  });

  test('only places within reach count', () {
    const near = VisitPlace('n', 'Near', LatLng(8.1001, 77.5));
    const far = VisitPlace('f', 'Far', LatLng(8.11, 77.5));
    expect(withinReach(const LatLng(8.1, 77.5), [near, far]).map((p) => p.id), ['n']);
  });
}
