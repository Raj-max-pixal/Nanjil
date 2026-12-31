import 'package:namma_kumari/theme.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:namma_kumari/local_economy.dart';
import 'package:namma_kumari/alerts.dart';
import 'package:namma_kumari/board.dart';
import 'package:namma_kumari/city_guide.dart';
import 'package:namma_kumari/city_prefs.dart';
import 'package:namma_kumari/community_photos.dart';
import 'package:namma_kumari/compose.dart';
import 'package:namma_kumari/core/api_client.dart';
import 'package:namma_kumari/dams.dart';
import 'package:namma_kumari/day_planner.dart';
import 'package:namma_kumari/delete_account.dart';
import 'package:namma_kumari/documents.dart';
import 'package:namma_kumari/education.dart';
import 'package:namma_kumari/events.dart';
import 'package:namma_kumari/everyday.dart';
import 'package:namma_kumari/gov_services.dart';
import 'package:namma_kumari/helplines_screen.dart';
import 'package:namma_kumari/home_food.dart';
import 'package:namma_kumari/join_city_screen.dart';
import 'package:namma_kumari/main.dart';
import 'package:namma_kumari/near_this.dart';
import 'package:namma_kumari/notices.dart';
import 'package:namma_kumari/charity.dart';
import 'package:namma_kumari/green.dart';
import 'package:namma_kumari/prices.dart';
import 'package:namma_kumari/profiles.dart';
import 'package:namma_kumari/sea.dart';
import 'package:namma_kumari/share_location.dart';
import 'package:namma_kumari/problems.dart';
import 'package:namma_kumari/profile_screen.dart';
import 'package:namma_kumari/salon_booking.dart';
import 'package:namma_kumari/salon_owner.dart';
import 'package:namma_kumari/salons.dart';
import 'package:namma_kumari/search.dart';
import 'package:namma_kumari/shops.dart';
import 'package:namma_kumari/transit_matrix.dart';
import 'package:namma_kumari/travel.dart';
import 'package:namma_kumari/ui/auth_prompt.dart';
import 'package:namma_kumari/vault_crypto.dart';
import 'package:namma_kumari/voice_screen.dart';

void main() {
  testWidgets('shows the social feed and Instagram-style navigation',
      (tester) async {
    // Tall enough for the whole home page to be on screen at once.
    await tester.binding.setSurfaceSize(const Size(430, 12000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: AppShell()));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Your city,\nall in one place.'), findsOneWidget);
    for (final part in ['Emergency help, 24/7', 'Government services', 'Charity', 'Kumari Hub', 'Kumari People', 'City problems', 'Transit matrix', 'Home food', 'Official alerts and radio']) {
      expect(find.text(part), findsWidgets, reason: part);
    }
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
      (FmScreen(), 'Kumari FM 101.0'),
    ]) {
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text(note), findsOneWidget, reason: note);
    }
  });

  test('nearby places are the closest ones, nearest first', () {
    final rows = nearest<int>([9, 2, 30, 1], (x) => x.toDouble(), within: 10, count: 2);
    expect(rows.map((r) => r.$1), [1, 2]);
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
    // Neither the place nor the name is shared unless asked for.
    expect(tester.widgetList<Switch>(find.byType(Switch)).map((s) => s.value),
        [false, false]);
    await tester.tap(find.text('Post for everyone to see'));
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

  Map<String, dynamic> salonJson(String id, String name,
          {bool joined = false, List<dynamic>? hours}) =>
      {
        'id': id,
        'name': name,
        'area': 'Nagercoil',
        'address': '12, a long building name, Kottar Parvathipuram Road, Nagercoil 629001',
        'latitude': joined ? 8.18 : null,
        'longitude': joined ? 77.41 : null,
        'phone': '9445519644',
        'serves': 'all',
        'hours': hours ?? List.filled(7, ['00:00', '23:59']),
        'hours_note': '',
        'rating': joined ? 4.5 : 0,
        'review_count': joined ? 2 : 0,
        'from_price': joined ? 200 : null,
        'photo_id': null,
        'bookable': joined,
        'joined': joined,
        'is_owner': false,
        'services': [
          if (joined) {'id': 's1', 'name': 'Haircut', 'price': 200, 'minutes': 30},
          if (joined) {'id': 's2', 'name': 'Bridal make-up and hair styling', 'price': 9500, 'minutes': 180},
        ],
        'reviews': [
          if (joined)
            {'name': 'Maria', 'rating': 5, 'body': 'Neat work', 'booked_here': true, 'mine': false, 'created_at': '2026-12-20T10:00:00Z'}
        ],
        'photo_ids': <dynamic>[],
      };

  testWidgets('salons list, prices and an honest way to ask for a time',
      (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(() => tamilOn.value = false);
    final joined = Salon.fromJson(salonJson('a', 'Style Zone', joined: true));
    final other = Salon.fromJson(salonJson('b', 'Old Town Barbers'));
    for (final tamil in [true, false]) {
      tamilOn.value = tamil;
      for (final width in [340.0, 1000.0]) {
        await tester.binding.setSurfaceSize(Size(width, 2600));
        for (final page in [
          SalonsScreen(salons: [joined, other]),
          SalonDetailScreen('a', loaded: joined),
          SalonDetailScreen('b', loaded: other),
          AskSalonScreen(other),
          EditSalonScreen(joined),
          const EditSalonScreen(null),
        ]) {
          await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
          await tester.pump(const Duration(milliseconds: 300));
        }
      }
    }
    await tester.binding.setSurfaceSize(const Size(400, 2600));
    await tester.pumpWidget(MaterialApp(
        key: UniqueKey(), home: SalonsScreen(salons: [joined, other])));
    await tester.pump();
    expect(find.text('From ₹200'), findsOneWidget);
    expect(find.text('4.5 (2)'), findsOneWidget);
    expect(find.text('No reviews yet'), findsOneWidget);
    await tester.tap(find.text('Book in app'));
    await tester.pump();
    expect(find.text('Old Town Barbers'), findsNothing);
    await tester.tap(find.text('All'));
    await tester.pump();
    await tester.tap(find.text('Ask for a time'));
    await tester.pumpAndSettle();
    expect(find.textContaining('has not joined Naanjil yet'), findsOneWidget);
    expect(find.text('Try WhatsApp'), findsOneWidget);
  });

  testWidgets('booking needs a free time and a mobile number', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(400, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final client = MockClient((request) async => http.Response(
        '{"day":"2026-12-24","closed":false,"slots":[{"time":"14:30","free":true},{"time":"15:00","free":false}]}',
        200));
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(
          home: BookSalonScreen(
              Salon.fromJson(salonJson('a', 'Style Zone', joined: true)))));
      await tester.pumpAndSettle();
      expect(find.text('2:30 pm'), findsOneWidget);
      expect(find.text('3:00 pm'), findsNothing);
      await tester.tap(find.text('Choose a time to book'));
      await tester.pump();
      expect(find.text('Choose a time.'), findsOneWidget);
      await tester.tap(find.text('2:30 pm'));
      await tester.pump();
      await tester.enterText(find.byType(TextField).at(0), 'Raj');
      await tester.enterText(find.byType(TextField).at(1), '12345');
      await tester.tap(find.text('Book 2:30 pm, ₹200'));
      await tester.pump();
      expect(find.text('Enter a 10-digit mobile number.'), findsOneWidget);
    }, () => client);
  });

  testWidgets('shops list by kind and a basket adds up', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(() => tamilOn.value = false);
    Salon place(String id, String name, String kind, {bool joined = false}) =>
        Salon.fromJson({
          ...salonJson(id, name, joined: joined),
          'kind': kind,
          'serves': '',
          'services': [
            if (joined) {'id': 'p1', 'name': 'Rice 5 kg', 'price': 320, 'minutes': 0},
            if (joined) {'id': 'p2', 'name': 'Milk 500 ml', 'price': 28, 'minutes': 0},
          ],
        });
    final store = place('a', 'Kumari Stores', 'grocery', joined: true);
    final mall = place('b', 'Big Mall', 'mall');
    final cafe = place('c', 'Beach Cafe', 'food');
    for (final tamil in [true, false]) {
      tamilOn.value = tamil;
      for (final width in [340.0, 1000.0]) {
        await tester.binding.setSurfaceSize(Size(width, 3000));
        for (final page in [
          ShopsScreen(shops: [store, mall, cafe]),
          SalonDetailScreen('a', loaded: store),
          SalonDetailScreen('b', loaded: mall),
          AskShopScreen(cafe),
          OrderScreen(store),
          EditSalonScreen(store),
          const Scaffold(body: ShopsSection()),
        ]) {
          await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
          await tester.pump(const Duration(milliseconds: 300));
        }
      }
    }
    await tester.binding.setSurfaceSize(const Size(400, 3000));
    await tester.pumpWidget(MaterialApp(
        key: UniqueKey(), home: ShopsScreen(shops: [store, mall, cafe])));
    await tester.pump();
    // A mall has nobody to take an order.
    expect(find.text('Order to collect'), findsOneWidget);
    expect(find.text('Ask the shop'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Malls'));
    await tester.pump();
    expect(find.text('Big Mall'), findsOneWidget);
    expect(find.text('Kumari Stores'), findsNothing);

    await tester.pumpWidget(
        MaterialApp(key: UniqueKey(), home: OrderScreen(store)));
    await tester.pump();
    await tester.tap(find.text('Add items to order'));
    await tester.pump();
    expect(find.text('Add something to your order.'), findsOneWidget);
    await tester.tap(find.byTooltip('Add Rice 5 kg'));
    await tester.tap(find.byTooltip('Add Milk 500 ml'));
    await tester.tap(find.byTooltip('Add Milk 500 ml'));
    await tester.pump();
    expect(find.text('Order 3 for ₹376'), findsOneWidget);
    await tester.tap(find.text('Order 3 for ₹376'));
    await tester.pump();
    expect(find.text('Choose when you will collect it.'), findsOneWidget);
  });

  testWidgets('stays, rentals, home food and alerts', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(() => tamilOn.value = false);
    final now = istNow();
    final today = isoDay(DateTime(now.year, now.month, now.day));
    Salon place(String id, String kind, List<Map<String, dynamic>> items,
            {bool joined = true}) =>
        Salon.fromJson({
          ...salonJson(id, 'Place $id', joined: joined),
          'kind': kind,
          'serves': '',
          'from_price': 1500,
          'fssai': kind == 'homefood' ? '12345678901234' : '',
          'prices_from': joined ? null : '2026-12-23',
          'services': [
            for (final (i, v) in items.indexed) {'id': '$id$i', 'minutes': 0, ...v}
          ],
        });
    final hotel = place('h', 'stay', [
      {'name': 'Sea view room with two beds', 'price': 1800, 'unit': 'night', 'stock': 2, 'details': 'AC, hot water, breakfast for two'},
      {'name': 'Sunrise weekend', 'price': 5500, 'unit': 'package', 'days': 2, 'stock': 1, 'details': 'Room and boat ticket'},
    ]);
    final cars = place('v', 'vehicle', [
      {'name': 'Maruti Swift', 'price': 1500, 'unit': 'day', 'details': '5 seats. Deposit ₹5,000.'},
    ], joined: false);
    final cook = place('c', 'homefood', [
      {'name': 'Fish curry meal', 'price': 90, 'details': 'Rice, fish, coconut', 'food': 'nonveg', 'for_day': today, 'stock': 2},
      {'name': 'Kesari', 'price': 30, 'details': 'Rava, ghee, cashew', 'food': 'veg', 'for_day': '2020-01-01', 'stock': 9},
    ]);
    final dish = Dish.fromJson({
      'id': 'c0', 'name': 'Fish curry meal', 'price': 90, 'details': 'Rice, fish, coconut',
      'food': 'nonveg', 'day': today, 'left': 2, 'photo_id': null, 'cook_id': 'c',
      'cook': 'Amma Kitchen', 'area': 'Vadasery', 'latitude': 8.19, 'longitude': 77.43,
      'rating': 4.5, 'review_count': 2, 'hours': ['06:00', '22:00'],
    });
    final alert = PersonalAlert.fromJson({
      'title': 'New booking', 'body': 'Sea view room, 26 Dec to 28 Dec. Place h',
      'go': 'desk', 'read': false, 'created_at': '2026-12-23T04:20:00Z',
    });
    final stay = SalonBooking.fromJson({
      'id': 'b', 'kind': 'stay', 'items': <dynamic>[], 'salon_id': 'h', 'salon_name': 'Place h',
      'salon_phone': '9445519644', 'address': 'Beach Road', 'latitude': 8.08, 'longitude': 77.54,
      'service_name': 'Sea view room', 'price': 3600, 'minutes': 0, 'units': 1,
      'day': '2030-12-26', 'end_day': '2030-12-28', 'time': '12:00', 'customer_name': 'Raj',
      'customer_phone': '9876543210', 'note': '', 'status': 'requested', 'reason': '', 'past': false,
    });
    await http.runWithClient(() async {
      for (final tamil in [true, false]) {
        tamilOn.value = tamil;
        for (final width in [340.0, 1000.0]) {
          await tester.binding.setSurfaceSize(Size(width, 4200));
          for (final page in [
            TravelScreen(places: [hotel, cars]),
            TravelScreen(kind: 'vehicle', places: [hotel, cars]),
            RentScreen(hotel),
            RentScreen(hotel, itemId: 'h1'),
            AskRentScreen(cars),
            SalonDetailScreen('h', loaded: hotel),
            SalonDetailScreen('v', loaded: cars),
            SalonDetailScreen('c', loaded: cook),
            HomeFoodScreen(dishes: [dish]),
            const HomeFoodScreen(dishes: []),
            const SellFoodScreen(),
            OrderScreen(cook, itemId: 'c0'),
            EditSalonScreen(hotel),
            EditSalonScreen(cook),
            const EditSalonScreen(null, kind: 'homefood'),
            const EditSalonScreen(null, kind: 'vehicle'),
            BookingDoneScreen(stay),
            NoticesScreen(alerts: [alert]),
            for (final s in ['on', 'off', 'install', 'blocked'])
              Scaffold(body: AlertSwitch(state: s)),
            const Scaffold(body: Column(children: [TravelSection(), HomeFoodBanner()])),
          ]) {
            await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
            await tester.pump(const Duration(milliseconds: 300));
            await tester.pump(const Duration(milliseconds: 300));
          }
        }
      }
      await tester.binding.setSurfaceSize(const Size(400, 4200));
      Future<void> show(Widget page) async {
        await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
        await tester.pumpAndSettle();
      }

      await show(RentScreen(hotel));
      expect(find.text('Book for ₹3600'), findsOneWidget);
      await show(AskRentScreen(cars, itemId: 'v0'));
      expect(find.textContaining('Maruti Swift free from'), findsOneWidget);
      expect(find.textContaining('From their own website'), findsOneWidget);

      // A home cook's address never shows, and only today's dish is on sale.
      await show(SalonDetailScreen('c', loaded: cook));
      expect(find.textContaining('This is a home'), findsOneWidget);
      expect(find.text('Route'), findsNothing);
      await show(OrderScreen(cook, itemId: 'c0'));
      expect(find.text('Kesari'), findsNothing);
      expect(find.text('Order 1 for ₹90'), findsOneWidget);
      await tester.tap(find.byTooltip('Add Fish curry meal'));
      await tester.pump();
      await tester.tap(find.byTooltip('Add Fish curry meal'));
      await tester.pump();
      expect(find.text('Order 2 for ₹180'), findsOneWidget);
      await show(NoticesScreen(alerts: [alert]));
      expect(find.text('New booking'), findsOneWidget);
      expect(find.text('Wed, 23 Dec, 9:50 am'), findsOneWidget);
    },
        () => MockClient((r) async => http.Response(
            r.url.path.endsWith('/quote')
                ? '{"end":"2030-12-28","days":2,"price":3600,"free":2}'
                : '[]',
            200)));
  });

  testWidgets('city problems can be read, sorted, supported and discussed',
      (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(() => tamilOn.value = false);
    Problem problem(String id, String title,
            {int supports = 0, String status = 'submitted', bool mine = false, String hidden = ''}) =>
        Problem.fromJson({
          'id': id, 'reference': 'NK-261223-0001', 'title': title, 'category': 'Road damage',
          'description': 'Two bikes slipped here last week, near the long wall of the old school.',
          'locality': id == 'a' ? 'Nagercoil' : 'Kanyakumari', 'status': status, 'official': false,
          'department': null, 'latitude': 8.18, 'longitude': 77.41, 'photo_url': null,
          'name': mine ? 'Raj' : null, 'hidden': hidden, 'mine': mine, 'supports': supports,
          'supported': false, 'comments': 1, 'created_at': '2026-12-20T04:20:00Z', 'updated_at': '2026-12-20T04:20:00Z',
          'discussion': [
            {'id': 'c', 'name': 'Maria', 'body': 'Same here', 'mine': mine, 'created_at': '2026-12-21T04:20:00Z'}
          ],
          'steps': [
            if (status == 'resolved') {'status': 'resolved', 'note': null, 'created_at': '2026-12-22T04:20:00Z'}
          ],
        });
    final a = problem('a', 'Deep pothole near the bus stand');
    final b = problem('b', 'Streetlight is out', supports: 7);
    final done = problem('d', 'Garbage was cleared', status: 'resolved', mine: true);
    final held = problem('h', 'Waiting for a check', mine: true, hidden: 'reported');
    for (final tamil in [true, false]) {
      tamilOn.value = tamil;
      for (final width in [340.0, 1000.0]) {
        await tester.binding.setSurfaceSize(Size(width, 3200));
        for (final page in [
          ProblemsScreen(problems: [a, b, done, held]),
          const ProblemsScreen(problems: []),
          for (final p in [a, done, held]) ProblemScreen(p.id, loaded: p),
          const ReportScreen(),
          const Scaffold(body: ProblemsSection()),
        ]) {
          await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
          await tester.pump(const Duration(milliseconds: 300));
        }
      }
    }
    await tester.binding.setSurfaceSize(const Size(420, 3200));
    await tester.pumpWidget(MaterialApp(
        key: UniqueKey(), home: ProblemsScreen(problems: [a, b, done])));
    await tester.pump();
    double top(String t) => tester.getTopLeft(find.text(t)).dy;
    expect(top(a.title), lessThan(top(b.title)));
    expect(find.text(done.title), findsNothing);
    await tester.tap(find.text('Most affected'));
    await tester.pump();
    expect(top(b.title), lessThan(top(a.title)));
    expect(find.text('Me too · 8'), findsOneWidget);
    await tester.tap(find.text('Me too · 8'));
    await tester.pumpAndSettle();
    expect(find.text('Skip, just explore'), findsOneWidget);
    await tester.pumpWidget(MaterialApp(
        key: UniqueKey(), home: ProblemScreen('d', loaded: done)));
    await tester.pump();
    expect(find.text('It is back again'), findsOneWidget);
    expect(find.textContaining('not by a government office'), findsOneWidget);
  });

  testWidgets('events show dates, holidays and a calendar entry', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(() => tamilOn.value = false);
    final n = istNow();
    String on(int days) => isoDay(DateTime(n.year, n.month, n.day + days));
    CityEvent event(String id, String title, int from, int to,
            {String basis = 'official', String holiday = '', String time = '', bool mine = false, bool cancelled = false, String status = 'approved'}) =>
        CityEvent.fromJson({
          'id': id, 'title': title, 'title_ta': mine ? '' : 'மண்டைக்காடு மாசிக் கொடை விழா', 'kind': 'temple', 'basis': basis,
          'link': 'https://example.org', 'place': 'Bhagavathi Amman Temple', 'town': 'Nagercoil',
          'summary': 'Ten days of processions, music and dance', 'summary_ta': '', 'day': on(from), 'end_day': on(to),
          'time': time, 'holiday': holiday, 'price': mine ? 'Free' : '', 'phone': mine ? '9445519644' : '', 'photo_url': null,
          'status': status, 'review_note': null, 'cancelled': cancelled, 'mine': mine, 'going': 3, 'i_go': false,
        });
    final car = event('suchindram-car-${n.year}', 'Car festival', 0, 0, basis: 'news');
    expect(car.series, 'suchindram-margazhi');
    expect(event('pongal-2027', 'Pongal', 30, 32).past, hasLength(2));
    expect(event('mandaikadu-kodai-2027', 'Kodai', 60, 69).past, isEmpty);
    final now = event('a', 'Car festival', -2, 3, basis: 'news', holiday: 'local');
    final later = event('b', 'Harvest day', 40, 40, holiday: 'state');
    final guess = event('c', 'Temple Kodai', 60, 69, basis: 'expected');
    final own = event('d', 'Open chess day', 1, 1, basis: 'organiser', time: '09:30', mine: true);
    final off = event('e', 'Rained off', 5, 5, basis: 'organiser', mine: true, cancelled: true);
    expect(own.series, isEmpty);
    final all = [now, own, off, later, guess];
    for (final tamil in [true, false]) {
      tamilOn.value = tamil;
      for (final width in [340.0, 1000.0]) {
        await tester.binding.setSurfaceSize(Size(width, 3200));
        for (final page in [
          EventsScreen(events: all),
          const EventsScreen(events: []),
          for (final e in [...all, car]) EventScreen(e.id, loaded: e),
          const AddEventScreen(),
          Scaffold(body: SingleChildScrollView(child: EventsSection(events: all))),
        ]) {
          await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
          await tester.pump(const Duration(milliseconds: 300));
        }
      }
    }
    await tester.binding.setSurfaceSize(const Size(420, 3200));
    await tester.pumpWidget(
        MaterialApp(key: UniqueKey(), home: EventsScreen(events: all)));
    await tester.pump();
    await tester.pumpWidget(
        MaterialApp(key: UniqueKey(), home: EventScreen(car.id, loaded: car)));
    await tester.pump();
    expect(find.text('Photos from past years'), findsOneWidget);
    expect(find.textContaining('December 2020'), findsOneWidget);
    expect(find.textContaining('Balurbala'), findsOneWidget);
    expect(find.text('Photo: Naanjil'), findsOneWidget);
    expect(car.past.first.photo.at(330), endsWith('suchindram-car-2026-960.jpg'));
    await tester.pumpWidget(
        MaterialApp(key: UniqueKey(), home: EventsScreen(events: all)));
    await tester.pump();
    expect(find.text('On now'), findsOneWidget);
    expect(find.text('Tomorrow'), findsOneWidget);
    expect(find.text('In 40 days'), findsOneWidget);
    expect(find.text('Expected date'), findsOneWidget);
    await tester.tap(find.text('Holidays'));
    await tester.pump();
    expect(find.text('Harvest day'), findsOneWidget);
    expect(find.text('Temple Kodai'), findsNothing);
    final day = on(1).replaceAll('-', '');
    expect(own.ics, contains('DTSTART;TZID=Asia/Kolkata:${day}T093000'));
    expect(own.ics, contains('DTEND;TZID=Asia/Kolkata:${day}T113000'));
    expect(own.ics, contains('LOCATION:Bhagavathi Amman Temple\\, Nagercoil'));
    expect(guess.ics, contains('DTEND;VALUE=DATE:${on(70).replaceAll('-', '')}'));
    expect(Uri.parse(later.googleLink).queryParameters['dates'],
        '${on(40)}/${on(41)}'.replaceAll('-', ''));
  });

  testWidgets('schools and colleges show facts, compare and link out', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(() => tamilOn.value = false);
    Salon edu(String id, String name, String kind, String stream, Map<String, String> items, {bool sourced = true}) =>
        Salon.fromJson({
          ...salonJson(id, name),
          'kind': kind, 'serves': '', 'services': const [], 'hours': null, 'joined': !sourced,
          'facts': {
            'stream': stream,
            'items': items,
            'sources': [if (sourced) ...[['College website', 'https://example.org'], ['A handbook', '']]],
          },
          'links': {'instagram': 'https://www.instagram.com/college', 'youtube': 'https://youtu.be/abc'},
          'reviews': [
            {'name': 'Priya', 'rating': 5, 'role': 'alumni', 'body': 'I work in Chennai now.', 'booked_here': false, 'mine': false, 'created_at': '2026-12-20T04:20:00Z'}
          ],
        });
    final long = 'Civil, Computer Science, Electronics and Communication, and Mechanical. ' * 5;
    final a = edu('a', 'Kumari College of Engineering and Technology for Everyone', 'college', 'engineering',
        {'status': 'Autonomous', 'quality': 'NAAC A+', 'courses': long, 'placement': '69% placed'});
    final b = edu('b', 'Beach Arts College', 'college', 'arts', {'status': 'Started in 1965', 'fees': 'Ask'});
    final c = edu('c', 'Lighthouse School', 'school', 'cbse', {'status': 'CBSE', 'results': 'All 129 passed'}, sourced: false);
    for (final tamil in [true, false]) {
      tamilOn.value = tamil;
      for (final width in [340.0, 1000.0]) {
        await tester.binding.setSurfaceSize(Size(width, 6000));
        for (final page in [
          for (final k in ['school', 'college']) ...[
            EducationScreen(k, places: [a, b, c]),
            EducationScreen(k, places: const []),
            BeforeYouJoinScreen(k),
          ],
          CompareScreen([a, b, c]),
          for (final s in [a, c]) SalonDetailScreen(s.id, loaded: s),
          EditSalonScreen(a),
          const EditSalonScreen(null, kind: 'school'),
          const Scaffold(body: EducationSection()),
        ]) {
          await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
          await tester.pump(const Duration(milliseconds: 300));
        }
      }
    }
    await tester.binding.setSurfaceSize(const Size(420, 6000));
    Future<void> show(Widget page) async {
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
      await tester.pump();
    }

    await show(EducationScreen('school', places: [a, b, c]));
    expect(find.text('Lighthouse School'), findsOneWidget);
    expect(find.text('Beach Arts College'), findsNothing);
    await show(EducationScreen('college', places: [a, b, c]));
    expect(find.text('Lighthouse School'), findsNothing);
    await tester.tap(find.text('Compare').first);
    await tester.pump();
    await tester.tap(find.text('Compare').first);
    await tester.pump();
    await tester.tap(find.text('Compare these 2'));
    await tester.pumpAndSettle();
    expect(find.text('Not known. Ask them.'), findsWidgets);
    await show(EducationScreen('school', places: [
      for (var i = 10; i < 50; i++) edu('s$i', 'Town School $i', 'school', 'govt', {'status': 'Up to Class 12'}),
      edu('z', 'Zion School', 'school', 'state', {'status': 'A', 'results': 'All passed'}),
    ]));
    expect(find.text('41 schools'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Zion School')).dy, lessThan(tester.getTopLeft(find.text('Town School 10')).dy));
    await tester.enterText(find.byType(TextField), 'school 49');
    await tester.pump();
    expect(find.text('Town School 49'), findsOneWidget);
    expect(find.text('1 school'), findsOneWidget);
    await show(SalonDetailScreen('a', loaded: a));
    expect(find.text('Instagram'), findsOneWidget);
    expect(find.text('Facebook'), findsNothing);
    expect(find.text('Studied there'), findsOneWidget);
    expect(find.text('Order to collect'), findsNothing);
    await show(SalonDetailScreen('c', loaded: c));
    expect(find.text('Written by the school itself.'), findsOneWidget);
  });

  testWidgets('everyday services and e-Sevai papers', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(() => tamilOn.value = false);
    expect({for (final d in dailies) d.id}.length, dailies.length);
    for (final d in dailies) {
      expect(dailyGroups.containsKey(d.group), isTrue, reason: d.id);
      expect(d.kind.isEmpty || shopKinds.containsKey(d.kind), isTrue, reason: d.id);
    }
    expect(mapSearch('xerox shop', 'Thuckalay'), contains('xerox%20shop%20near%20Thuckalay'));
    for (final tamil in [true, false]) {
      tamilOn.value = tamil;
      for (final width in [340.0, 1000.0]) {
        await tester.binding.setSurfaceSize(Size(width, 14000));
        for (final page in [
          const EverydayScreen(listed: {'print': 2}),
          const EverydayScreen(listed: {}, query: 'zzz'),
          for (final c in certificates) ESevaiScreen(certificate: c.id),
          const Scaffold(body: EverydaySection()),
          const EditSalonScreen(null, kind: 'print'),
        ]) {
          await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
          await tester.pump(const Duration(milliseconds: 300));
        }
      }
    }
    Future<void> show(Widget page) async {
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
      await tester.pump();
    }

    await show(const EverydayScreen(listed: {'print': 2}, query: 'xerox'));
    expect(find.text('2 in the app'), findsOneWidget);
    expect(find.text('Book a gas cylinder'), findsNothing);
    await show(const ESevaiScreen());
    expect(find.text('0 of 4 ready · charge ₹60'), findsOneWidget);
    await tester.tap(find.text('Your photo'));
    await tester.pump();
    expect(find.text('1 of 4 ready · charge ₹60'), findsOneWidget);
    await show(const EditSalonScreen(null, kind: 'print'));
    await tester.tap(find.text('Fill in the usual items'));
    await tester.pump();
    expect(find.text('Spiral binding'), findsOneWidget);
  });

  testWidgets('lost, found and blood posts keep numbers private', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(() => tamilOn.value = false);
    BoardPost post(String id, String kind,
            {bool mine = false, bool replied = false, bool closed = false, String hidden = ''}) =>
        BoardPost.fromJson({
          'id': id, 'kind': kind, 'category': kind == 'blood' ? '' : 'wallet',
          'title': kind == 'blood' ? '' : 'Brown leather wallet with a long broken zip',
          'details': 'Near the temple car on the east street, close to the tank.', 'town': 'Suchindram',
          'place': 'Government Medical College Hospital, Asaripallam', 'day': isoDay(istNow()),
          'blood_group': kind == 'blood' ? 'AB+' : '', 'units': kind == 'blood' ? 2 : 0, 'photo_url': null,
          'closed': closed, 'ended': false, 'hidden': hidden, 'mine': mine, 'replied': replied, 'replies': 1,
          'created_at': '2026-12-23T04:20:00Z', 'alerted': mine ? 3 : null,
          'contact_name': replied && kind == 'blood' ? 'Maria' : '',
          'contact_phone': replied && kind == 'blood' ? '9876500001' : '',
          'answers': [
            if (mine) {'name': 'Kumar', 'note': 'I can come this evening', 'phone': '9876500002', 'created_at': '2026-12-23T05:20:00Z'}
          ],
        });
    final lost = post('l', 'lost'), found = post('f', 'found', mine: true);
    final blood = post('b', 'blood'), offered = post('o', 'blood', replied: true);
    final asked = post('m', 'blood', mine: true), over = post('c', 'lost', mine: true, closed: true);
    for (final tamil in [true, false]) {
      tamilOn.value = tamil;
      for (final width in [340.0, 1000.0]) {
        await tester.binding.setSurfaceSize(Size(width, 3200));
        for (final page in [
          BoardScreen(posts: [lost, found, over]),
          BoardScreen(blood: true, posts: [blood, offered, asked]),
          const BoardScreen(posts: []),
          for (final p in [lost, found, blood, offered, asked, over, post('h', 'found', mine: true, hidden: 'reported')])
            BoardPostScreen(p.id, loaded: p),
          for (final k in ['lost', 'found', 'blood']) NewBoardPostScreen(k),
          const Scaffold(body: BoardSection()),
          for (final open in [0, 2])
            DeleteAccountScreen('raj', before: {'needs_password': true, 'open_bookings': open, 'staff': false}),
        ]) {
          await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
          await tester.pump(const Duration(milliseconds: 300));
        }
      }
    }
    await tester.binding.setSurfaceSize(const Size(420, 3200));
    Future<void> show(Widget page) async {
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
      await tester.pump();
    }

    await show(BoardPostScreen('b', loaded: blood));
    expect(find.text('I can give'), findsOneWidget);
    expect(find.textContaining('98765'), findsNothing);
    await tester.tap(find.text('I can give'));
    await tester.pump();
    expect(find.text('Enter your 10-digit mobile number.'), findsOneWidget);
    await show(BoardPostScreen('o', loaded: offered));
    expect(find.text('Call 9876500001'), findsOneWidget);
    await show(BoardPostScreen('m', loaded: asked));
    expect(find.text('We alerted 3 donors with AB+.'), findsOneWidget);
    expect(find.text('Call 9876500002'), findsOneWidget);
    expect(tenDigits('+91 98765-00002'), '9876500002');
    await show(const DeleteAccountScreen('raj',
        before: {'needs_password': true, 'open_bookings': 0, 'staff': false}));
    FilledButton button() => tester.widget(find.widgetWithText(FilledButton, 'Delete my account'));
    expect(button().onPressed, isNull);
    await tester.enterText(find.byType(TextField).first, '@Raj');
    await tester.enterText(find.byType(TextField).last, 'secret');
    await tester.pump();
    expect(button().onPressed, isNotNull);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete my account'));
    await tester.pumpAndSettle();
    expect(find.text('Keep my account'), findsOneWidget);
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

  testWidgets('keeps a donor address to the charity page, and groups the home features', (tester) async {
    Map<String, dynamic> gift({bool mine = false, bool taken = false, String status = 'open'}) => {
          'id': 'g$mine$taken', 'occasion': 'housewarming', 'food': 'Rice and sambar', 'people': 40, 'veg': true,
          'cooked_at': '2026-12-23T06:00:00Z', 'pickup_by': '2026-12-23T09:00:00Z', 'town': 'Nagercoil', 'status': status,
          'ended': false, 'mine': mine, 'taken_by_me': taken,
          'address': mine || taken ? '12 Test Street' : '', 'phone': taken ? '9876500022' : '', 'other_name': 'Anbu Home',
        };
    const home = {'name': 'Anbu Home', 'kind': 'elders', 'town': 'Nagercoil', 'about': 'Forty elders eat here.', 'phone': '9876500011', 'status': 'approved'};
    Future<void> show(Widget page) async {
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
      await tester.pump(const Duration(milliseconds: 300));
    }

    for (final width in [340.0, 1000.0]) {
      await tester.binding.setSurfaceSize(Size(width, 3200));
      await show(CharityScreen(loaded: {
        'charities': [home], 'my_charity': home,
        'waiting': [gift()], 'mine': [gift(taken: true, status: 'taken'), gift(mine: true)],
      }));
      expect(find.text('We will collect'), findsOneWidget);
      expect(find.text('Call 9876500022'), findsOneWidget);
      expect(find.text('6 AM'), findsNothing);
      for (final page in [const GiveFoodScreen(), const JoinCharityScreen(), const Scaffold(body: SingleChildScrollView(child: HomeCategories()))]) {
        await show(page);
      }
    }
    await tester.binding.setSurfaceSize(null);
  });


  testWidgets('shows green totals without naming anyone', (tester) async {
    for (final width in [340.0, 1000.0]) {
      await tester.binding.setSurfaceSize(Size(width, 3200));
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: const GreenScreen(loaded: {
        'trees': 12, 'pledges': 3, 'pledged': false, 'my_trees': 5,
        'recent': [{'id': 't', 'species': 'neem', 'count': 5, 'town': 'Nagercoil', 'place': 'School ground', 'mine': true}],
      })));
      await tester.pump();
      expect(find.text('12'), findsOneWidget);
      expect(find.textContaining('5 × Neem'), findsOneWidget);
    }
    await tester.binding.setSurfaceSize(null);
  });


  testWidgets('lists shop prices cheapest first and sends movies to the booking sites', (tester) async {
    Future<void> show(Widget page) async {
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: page));
      await tester.pump();
    }

    for (final width in [340.0, 1000.0]) {
      await tester.binding.setSurfaceSize(Size(width, 3200));
      await show(const PricesScreen('grocery', words: 'Tomato', loaded: [
        {'item': 'Tomato 1 kg', 'price': 45, 'shop_id': 'a', 'shop': 'Store A', 'area': 'Nagercoil', 'kind': 'grocery', 'details': ''},
      ]));
      expect(find.text('₹45'), findsOneWidget);
      expect(find.text('Instamart'), findsOneWidget);
      await show(const PricesScreen('food'));
      await show(const MoviesScreen());
      expect(find.text('BookMyShow'), findsOneWidget);
      await show(const Scaffold(body: PriceTiles()));
    }
    await tester.binding.setSurfaceSize(null);
  });


  testWidgets('gives a blue tick to officials and a yellow one to promoters only', (tester) async {
    expect(Tick.colorOf('official'), const Color(0xFF1D9BF0));
    expect(Tick.colorOf('creator'), const Color(0xFFF5B301));
    expect(Tick.colorOf('citizen'), isNull);
    expect(Tick.colorOf('business'), isNull);
    await tester.binding.setSurfaceSize(const Size(340, 900));
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: ProfileTop({
      'user': {'id': 'a', 'name': 'District Collector', 'username': 'collector', 'badge': 'official', 'locality': 'Nagercoil'},
      'bio': 'Office account',
      'avatar_url': null,
      'posts': 3,
      'followers': 1200,
      'following': 4,
    }))));
    expect(find.byIcon(Icons.verified), findsOneWidget);
    expect(find.text('1200'), findsOneWidget);
    await tester.binding.setSurfaceSize(null);
  });


  testWidgets('shows the sea forecast with a caution, and a location message', (tester) async {
    final days = seaDays({
      'daily': {'wave_height_max': [1.4]}
    }, {
      'daily': {'time': ['2026-12-23', '2026-12-24'], 'wind_speed_10m_max': [18, 20], 'precipitation_sum': [0, 3.5], 'precipitation_probability_max': [10, null]}
    });
    expect(days.length, 2);
    expect(days[1].wave, isNull);
    await tester.binding.setSurfaceSize(const Size(340, 2400));
    await tester.pumpWidget(MaterialApp(home: SeaScreen(loaded: days)));
    await tester.pump();
    expect(find.textContaining('not a warning service'), findsOneWidget);
    expect(find.textContaining('1.4 m'), findsOneWidget);
    expect(locationMessage(8.1777, 77.4344), contains('?q=8.177700,77.434400'));
    await tester.binding.setSurfaceSize(null);
  });


  testWidgets('a new theme does not start the app again', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    await http.runWithClient(() async {
      await tester.pumpWidget(const NammaKumariApp());
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final before = tester.state(find.byType(AppShell));
      await chooseSkin(skins.firstWhere((s) => s.dark));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(AppShell), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.state(find.byType(AppShell)), same(before));
      await chooseSkin(skins.first);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 5));
    }, () => MockClient((_) async => http.Response('[]', 200)));
  });

  test('the app has icons and photos, no emojis', () {
    final emoji = RegExp(r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}\u{FE0F}]', unicode: true);
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (f.path.endsWith('.dart')) expect(emoji.stringMatch(f.readAsStringSync()), isNull, reason: f.path);
    }
  });

  testWidgets('food opens the places to eat, under a food photo', (tester) async {
    Salon shop(String name, String kind) => Salon.fromJson({
          'id': name, 'name': name, 'kind': kind, 'area': 'Nagercoil', 'address': '', 'latitude': 8.18, 'longitude': 77.43,
          'phone': '', 'serves': '', 'hours_note': '', 'rating': 0, 'review_count': 0, 'bookable': false,
        });
    await tester.binding.setSurfaceSize(const Size(360, 2400));
    await tester.pumpWidget(MaterialApp(home: ShopsScreen(kind: 'food', shops: [shop('Meals House', 'food'), shop('Shoe House', 'clothes')])));
    await tester.pump();
    expect(find.text('Where to eat in Nagercoil'), findsOneWidget);
    expect(find.text('Meals House'), findsWidgets);
    expect(find.text('Shoe House'), findsNothing);
    await tester.binding.setSurfaceSize(null);
  });

  test('themes leave the classic colours alone and repaint the others', () {
    expect(paint(Colors.white), Colors.white);
    skin.value = skins.firstWhere((s) => s.id == 'github');
    expect(paint(Colors.white), skin.value.card);
    expect(fore(const Color(0xFF17121F)), skin.value.ink);
    skin.value = skins.first;
  });
}
