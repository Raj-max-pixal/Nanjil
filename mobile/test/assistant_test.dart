import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_kumari/assistant.dart';
import 'package:namma_kumari/search.dart';

void main() {
  final items = [
    SearchItem('Sea View Lodge', 'Kanyakumari · 04652 000000', Icons.hotel, (_) {}, words: 'hotel stay'),
    SearchItem('Hospitals', 'Directory with directions', Icons.local_hospital, (_) {}),
  ];

  test('answers from the items it was given', () {
    expect(answerQuestion('is there any good hotel?', items).text, contains('Sea View Lodge'));
    expect(answerQuestion('ambulance number', items).text, contains('108'));
    expect(answerQuestion('spaceship repair', items).found, isEmpty);
  });

  testWidgets('shows the answer on screen', (tester) async {
    await tester.pumpWidget(MaterialApp(home: AssistantScreen(items: items, live: () async => [])));
    await tester.enterText(find.byType(TextField), 'hotel');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('04652 000000'), findsWidgets);
  });
}
