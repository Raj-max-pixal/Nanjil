import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:namma_kumari/local_economy.dart';
import 'package:namma_kumari/city_guide.dart';
import 'package:namma_kumari/city_prefs.dart';
import 'package:namma_kumari/community_photos.dart';
import 'package:namma_kumari/compose.dart';
import 'package:namma_kumari/core/api_client.dart';
import 'package:namma_kumari/dams.dart';
import 'package:namma_kumari/day_planner.dart';
import 'package:namma_kumari/documents.dart';
import 'package:namma_kumari/gov_services.dart';
import 'package:namma_kumari/helplines_screen.dart';
import 'package:namma_kumari/join_city_screen.dart';
import 'package:namma_kumari/main.dart';
import 'package:namma_kumari/profile_screen.dart';
import 'package:namma_kumari/search.dart';
import 'package:namma_kumari/transit_matrix.dart';
import 'package:namma_kumari/ui/auth_prompt.dart';
import 'package:namma_kumari/vault_crypto.dart';
import 'package:namma_kumari/voice_screen.dart';

void main() {
  testWidgets('shows the social feed and Instagram-style navigation',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AppShell()));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Your city,\nall in one place.'), findsOneWidget);
    expect(find.text('Emergency help, 24/7'), findsOneWidget);
    expect(find.text('Government services'), findsWidgets);
    expect(find.text('New post'), findsOneWidget);
    expect(find.text('Kumari Hub'), findsWidgets);
    expect(find.text('For you'), findsOneWidget);
  });

  testWidgets('shows secure sign in for signed-out users', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Explore as a guest'), findsOneWidget);
  });

  testWidgets('shows district-wide verified service discovery', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ServicesScreen()));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Kumari Help Network'), findsOneWidget);
    expect(find.text('Available professionals'), findsOneWidget);
    expect(find.text('No workers listed yet'), findsOneWidget);
    expect(find.text('Johnson Electricals'), findsNothing);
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

  testWidgets('finds a government service by search', (tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: GovServicesScreen()));
    await tester.enterText(find.byType(TextField).first, 'birth');
    await tester.pump();
    expect(find.text('Birth certificate'), findsOneWidget);
    expect(find.text('Ration card'), findsNothing);
  });

  testWidgets('asks for a photo before sending', (tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
        const MaterialApp(home: SharePhotoScreen(spotId: 'kalikesam')));
    await tester.pump();
    expect(find.text('Kalikesam'), findsWidgets);
    await tester.tap(find.text('Send for approval'));
    await tester.pump();
    expect(find.text('Choose a photo first.'), findsOneWidget);
  });

  testWidgets('transit matrix shows trips and bus numbers', (tester) async {
    await tester.binding.setSurfaceSize(const Size(500, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: TransitMatrixScreen()));
    expect(find.text('19.1 km'), findsWidgets);
    await tester.tap(find.text('Travel time'));
    await tester.pump();
    expect(find.text('19 min'), findsWidgets);
    await tester.tap(find.byTooltip('Swap towns'));
    await tester.pump();
    expect(find.text('19.8 km'), findsOneWidget);
    await tester.tap(find.text('Bus numbers'));
    await tester.pump();
    expect(find.text('1, 2, 3, 303'), findsWidgets);
  });

  testWidgets('guest profile shows no invented numbers', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await tester.pump();
    expect(find.text('You are exploring as a guest'), findsOneWidget);
    expect(find.text('286'), findsNothing);
    expect(find.textContaining('Maria'), findsNothing);
  });

  testWidgets('local economy finds a shop and official business help',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: LocalEconomyScreen()));
    await tester.enterText(find.byType(TextField), 'vadasery');
    await tester.pump();
    expect(find.text('Vadasery Market'), findsOneWidget);
    expect(find.text('Pothys'), findsNothing);
    await tester.tap(find.text('Stay'));
    await tester.pump();
    expect(find.text('Host visitors at home'), findsOneWidget);
    await tester.tap(find.text('Grow'));
    await tester.pump();
    expect(find.text('District Industries Centre'), findsOneWidget);
  });

  testWidgets('home transit finder works on a phone', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: Column(
                    children: [TransitSection(), LocalEconomySection()])))));
    expect(find.text('19.1 km, about 19 min by car'), findsOneWidget);
    await tester.tap(find.text('Open the matrix'));
    await tester.pumpAndSettle();
    expect(find.byType(TransitMatrixScreen), findsOneWidget);
  });

  testWidgets('screens show no invented listings', (tester) async {
    for (final (screen, note) in const [
      (WorkScreen(), 'No local jobs posted yet'),
      (RentalsScreen(), 'No rentals listed yet'),
      (ThreadsScreen(), 'No threads yet'),
      (MessagesScreen(), 'No messages yet'),
      (CitizenPollsScreen(), 'No poll is open'),
      (FmScreen(), 'Kumari FM 101.0'),
    ]) {
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text(note), findsOneWidget, reason: note);
    }
  });

  test('built-in places carry no invented ratings', () {
    expect(kumariPlaces.length, greaterThan(100));
    expect(kumariPlaces.every((p) => p.rating.isEmpty), isTrue);
  });

  test('search understands English, Tamil and Malayalam', () {
    String first(String q) => searchItems(searchIndex, q).first.title;
    expect(first('find a hospital near me'), 'Hospitals');
    expect(first('அருகிலுள்ள மருத்துவமனை'), 'Hospitals');
    expect(first('അടുത്തുള്ള ആശുപത്രി'), 'Hospitals');
    expect(first('எங்கள் பகுதியில் குடிநீர் வரவில்லை'), 'Report a problem');
    expect(first('birth certificate'), 'Birth certificate');
    expect(first('Vadasery market'), 'Vadasery Market');
    expect(searchItems(searchIndex, 'zzqq'), isEmpty);
  });

  test('map groups pins that would overlap and splits them when zoomed', () {
    final far = groupPlaces(kumariPlaces, 9);
    final near = groupPlaces(kumariPlaces, 17);
    expect(far.length, lessThan(near.length));
    expect(far.expand((g) => g).length, kumariPlaces.length);
  });

  testWidgets('voice falls back to typing when it cannot listen',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester
        .pumpWidget(MaterialApp(home: KumariVoiceScreen(items: searchIndex)));
    await tester.tap(find.byIcon(Icons.mic_rounded));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Listening'), findsNothing);
    await tester.enterText(find.byType(TextField), 'bus');
    await tester.pump();
    expect(find.text('Buses, trains and tickets'), findsOneWidget);
  });

  testWidgets('a report needs details and never claims a location',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: ReportScreen()));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    await tester.tap(find.text('Send report'));
    await tester.pump();
    expect(find.textContaining('Add a short title'), findsOneWidget);
  });

  testWidgets('a guest is asked to sign in before posting', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: CreatePostScreen()));
    await tester.enterText(find.byType(TextField), 'Sunrise today');
    await tester.tap(find.widgetWithText(FilledButton, 'Post'));
    await tester.pumpAndSettle();
    expect(find.text('Skip, just explore'), findsOneWidget);
  });

  testWidgets('directory and shops fit a small phone', (tester) async {
    await tester.binding.setSurfaceSize(const Size(340, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final page in const [
      DirectoryScreen('hospital'),
      LocalEconomyScreen(tab: 1)
    ]) {
      await tester.pumpWidget(MaterialApp(home: page));
      await tester.pump();
      expect(find.text('Near me'), findsOneWidget);
    }
  });

  testWidgets('joining explains what is wrong inside the sheet',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(460, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester
        .pumpWidget(const MaterialApp(home: Scaffold(body: AuthSheet())));
    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Raj');
    await tester.enterText(find.byType(TextField).at(1), 'raj kumar');
    await tester.enterText(find.byType(TextField).at(2), 'short');
    await tester.tap(find.text('Create my account'));
    await tester.pump();
    expect(find.textContaining('with no spaces'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), 'raj_kumar');
    await tester.tap(find.text('Create my account'));
    await tester.pump();
    expect(find.text('Password: use at least 10 characters.'), findsOneWidget);
  });

  testWidgets('lists every dam and opens its details', (tester) async {
    Map<String, dynamic> read(String d, double level, double pct) => {
          'date': d,
          'level_ft': level,
          'storage_mcft': 2029.0,
          'percent': pct
        };
    final report = DamReport.fromJson({
      'today': '2026-12-23',
      'updating': false,
      'dams': [
        {
          'id': 'pechiparai',
          'full_ft': 48.0,
          'capacity_mcft': 4350.0,
          'latest': read('2026-12-22', 29.9, 46.6),
          'previous': read('2026-12-21', 30.06, 47.0),
          'last_year': read('2025-12-22', 41.78, 79.2),
          'inflow_cusecs': 388.0,
          'outflow_cusecs': 1519.0,
          'flow_date': '2026-12-21',
          'history': [
            for (var i = 10; i < 23; i++) read('2026-12-$i', 31 - i / 20, 47)
          ],
        },
        for (final id in ['perunchani', 'chittar-1', 'chittar-2', 'mambazhathuraiyaru', 'poigai'])
          {
            'id': id,
            'full_ft': 77.0,
            'capacity_mcft': 2890.0,
            'latest': id == 'poigai' ? null : read('2026-12-22', 44.02, 22.1),
            'history': <dynamic>[],
          },
      ],
    });
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(() => tamilOn.value = false);
    for (final tamil in [false, true]) {
      tamilOn.value = tamil;
      for (final width in [340.0, 1100.0]) {
        await tester.binding.setSurfaceSize(Size(width, 3200));
        await tester.pumpWidget(MaterialApp(
            key: ValueKey('$tamil$width'), home: DamsScreen(report: report)));
        await tester.pumpAndSettle();
        for (final f in damFacts) {
          expect(find.text(tamil ? f.ta : f.name), findsOneWidget);
        }
      }
    }
    tamilOn.value = false;
    await tester.binding.setSurfaceSize(const Size(340, 3600));
    await tester.pumpAndSettle();
    expect(find.text('Down 0.16 ft since 21 Dec'), findsOneWidget);
    expect(find.text("Today's report is not out yet."), findsOneWidget);
    expect(find.text("Not in the state's daily report."), findsOneWidget);
    await tester.tap(find.text('Pechiparai Dam'));
    await tester.pumpAndSettle();
    expect(find.text('1,519 cu ft a second (21 Dec)'), findsOneWidget);
    expect(find.text('41.78 ft (79.2%)'), findsOneWidget);
    expect(find.text('Show all 13 days'), findsOneWidget);
  });

  test('requests that expire together renew the session once', () async {
    FlutterSecureStorage.setMockInitialValues(
        {'access_token': 'old', 'refresh_token': 'r1'});
    var renewals = 0;
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/auth/refresh')) {
        renewals++;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return http.Response(
            jsonEncode(renewals == 1
                ? {'access_token': 'new', 'refresh_token': 'r2'}
                : {'detail': 'used'}),
            renewals == 1 ? 200 : 401);
      }
      final ok = request.headers['Authorization'] == 'Bearer new';
      return http.Response(
          ok ? '{"posts":0,"followers":0,"following":0,"photos":0}' : '{}',
          ok ? 200 : 401);
    });
    await http.runWithClient(
        () => Future.wait([
              for (var i = 0; i < 5; i++) ApiClient.instance.getProfile(),
            ]),
        () => client);
    expect(renewals, 1);
    expect(await ApiClient.instance.hasSession(), isTrue);
  });

  testWidgets('documents ask guests to sign in', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: DocumentsScreen()));
    expect(find.text('Sign in to start'), findsOneWidget);
  });

  test('a locked document opens only with the right password', () async {
    final file = Uint8List.fromList(utf8.encode('%PDF-1.7 birth certificate'));
    final (locker, key) =
        await VaultCrypto.create('blue boat morning', iterations: 1000);
    final id = VaultCrypto.newId();
    final sealed = await locker.sealFile(id, file);
    final details = await locker.sealDetails(
        id, const DocumentDetails('birth', 'அம்மா', 'application/pdf'));
    expect(id, matches(RegExp(r'^[a-f0-9]{32}$')));
    expect(latin1.decode(sealed), isNot(contains('birth')));
    expect(utf8.decode(base64Decode(details), allowMalformed: true),
        isNot(contains('birth')));

    expect(await VaultCrypto.unlock('blue boat evening', key), isNull);
    final again = (await VaultCrypto.unlock('blue boat morning', key))!;
    expect(await again.openFile(id, sealed), file);
    expect((await again.openDetails(id, details)).name, 'அம்மா');
    // A document cannot be swapped for another one on the server.
    await expectLater(
        again.openFile(VaultCrypto.newId(), sealed), throwsA(anything));
    expect(documentMime(file), 'application/pdf');
    expect(documentMime(Uint8List.fromList(utf8.encode('<html><script>'))),
        isNull);
  });
}
