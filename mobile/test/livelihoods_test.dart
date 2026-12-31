import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_kumari/livelihoods.dart';

void main() {
  testWidgets('shows the three groups and their helplines', (tester) async {
    tester.view.physicalSize = const Size(900, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: LivelihoodsScreen()));
    await tester.pump(const Duration(seconds: 1));
    for (final text in ['Farmers', 'Fishermen', 'Volunteer', '1554', 'Kisan Call Centre']) {
      expect(find.text(text), findsOneWidget);
    }
  });
}
