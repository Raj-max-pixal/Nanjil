import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_kumari/main.dart';

void main() {
  testWidgets('shows the social feed and Instagram-style navigation',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AppShell()));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Namma Kumari'), findsWidgets);
    expect(find.text('Your story'), findsOneWidget);
    expect(find.text('Kumari Hub'), findsWidgets);
    expect(find.text('For you'), findsOneWidget);
  });

  testWidgets('shows secure sign in for signed-out users', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Enter with demo citizen'), findsOneWidget);
  });

  testWidgets('shows district-wide verified service discovery', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ServicesScreen()));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Kumari Help Network'), findsOneWidget);
    expect(find.text('Available professionals'), findsOneWidget);
    expect(find.text('Johnson Electricals'), findsOneWidget);
    expect(find.text('Bookings'), findsOneWidget);
  });
}
