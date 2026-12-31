import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:namma_kumari/here_photo.dart';

void main() {
  test('only counts when standing at the shop', () {
    expect(isAt(const LatLng(8.1, 77.5), 8.1005, 77.5), isTrue);
    expect(isAt(const LatLng(8.1, 77.5), 8.103, 77.5), isFalse);
  });
}
