import 'package:flutter_test/flutter_test.dart';
import 'package:namma_kumari/city_prefs.dart';
import 'package:namma_kumari/tamil_labels.dart';

void main() {
  test('menu labels follow the language choice', () {
    final before = tamilOn.value;
    addTearDown(() => tamilOn.value = before);
    tamilOn.value = true;
    expect(tx('Hospitals'), 'மருத்துவமனைகள்');
    expect(tx('Something new'), 'Something new');
    tamilOn.value = false;
    expect(tx('Hospitals'), 'Hospitals');
  });
}
