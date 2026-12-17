import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_kumari/day_planner.dart';
import 'package:namma_kumari/helplines_screen.dart';
import 'package:namma_kumari/join_city_screen.dart';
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

  testWidgets('shows one-tap emergency helplines', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HelplinesScreen()));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Emergency helplines'), findsOneWidget);
    expect(find.text('Police'), findsOneWidget);
    expect(find.text('100'), findsOneWidget);
  });

  testWidgets('plans a day from real places and says when none match',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: DayPlannerScreen(fallback: [
      PlannerStop(
          name: 'Test Rock Memorial',
          area: 'Kanyakumari',
          category: 'Places',
          lat: 8.0883,
          lng: 77.5385),
    ])));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Plan my day'), findsOneWidget);
    expect(find.text('Test Rock Memorial'), findsOneWidget);
    expect(find.text('Nothing nearby in the directory yet'), findsWidgets);
  });

  testWidgets('asks people for a town, never an address, when joining the map',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: JoinCityScreen()));
    await tester.pump(const Duration(seconds: 1));
    // Signed out in tests, so the screen shows the sign-in message or the form.
    expect(find.text('Put me on the map'), findsOneWidget);
  });
}
