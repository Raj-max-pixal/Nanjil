import 'dart:async' show unawaited;
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'add_place_screen.dart';
import 'alerts.dart';
import 'core/api_client.dart';
import 'charity.dart';
import 'city_guide.dart';
import 'city_prefs.dart';
import 'friends.dart' show ChatScreen, openMessages;
import 'workers.dart';
import 'community_photos.dart';
import 'compose.dart';
import 'dams.dart';
import 'day_planner.dart';
import 'documents.dart';
import 'empty_state.dart';
import 'events.dart';
import 'gov_services.dart';
import 'green.dart';
import 'helplines_screen.dart';
import 'home_food.dart';
import 'join_city_screen.dart';
import 'forgot.dart';
import 'listings.dart';
import 'assistant.dart';
import 'tamil_labels.dart';
import 'resume.dart';
import 'livelihoods.dart';
import 'listings_data.dart';
import 'local_economy.dart';
import 'near_me.dart';
import 'notices.dart';
import 'photo_data.dart';
import 'platform/web_tools.dart' show cleanAddressBar, onAlertTap;
import 'polls.dart';
import 'board.dart';
import 'education.dart';
import 'everyday.dart';
import 'prices.dart';
import 'problems.dart';
import 'sea.dart';
import 'profiles.dart';
import 'profile_screen.dart';
import 'saved_places.dart';
import 'salons.dart';
import 'search.dart';
import 'shops.dart';
import 'shops_data.dart';
import 'spot_detail_screen.dart';
import 'tourism_data.dart';
import 'tourism_screen.dart';
import 'transit_matrix.dart';
import 'travel.dart';
import 'ui/auth_prompt.dart';
import 'ui/logo.dart';
import 'ui/gen_z.dart';
import 'ui/photo_ui.dart';
import 'voice_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiClient.instance.prepareStorage().timeout(const Duration(seconds: 1), onTimeout: () {});
  // Read the chosen theme first, but never hold the app back for it.
  await loadSkin().timeout(const Duration(milliseconds: 600), onTimeout: () {});
  await loadReadingPrefs().timeout(const Duration(milliseconds: 600), onTimeout: () {});
  // Draws behind the phone's bars on every Android version, as new phones do.
  if (!kIsWeb) unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  runApp(const NammaKumariApp());
}

const green = Color(0xFF7C3AED);
const deepGreen = Color(0xFF4C1D95);
const pulse = Color(0xFFFF4D8D);
const aqua = Color(0xFF22D3EE);
const sand = Color(0xFFF7F4FF);
const ink = Color(0xFF17121F);
const auroraBlue = Color(0xFF4F8CFF);
const auroraPink = Color(0xFFFF6FB1);
const auroraMint = Color(0xFF62E6C6);
const lime = Color(0xFFC8FF4D);
const pixelUrl = 'https://namma-kumari-web-2kf8.onrender.com/pixel/index.html';
const statueUrl = 'https://namma-kumari-web-2kf8.onrender.com/statue/index.html';
const walkUrl = 'https://namma-kumari-web-2kf8.onrender.com/walk/index.html?lat=8.1777&lng=77.4344';

class NammaKumariApp extends StatelessWidget {
  const NammaKumariApp({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Skin>(
        valueListenable: skin,
        builder: (context, s, _) => _app(s),
      );

  Widget _app(Skin s) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Naanjil',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: brand(green),
            brightness: s.dark ? Brightness.dark : Brightness.light,
            primary: brand(green),
            secondary: pulse,
            tertiary: aqua,
            surface: s.classic ? const Color(0xFFFFFBFF) : s.card,
            onSurface: s.ink,
            onSurfaceVariant: s.classic ? null : s.muted,
          ),
          scaffoldBackgroundColor: Colors.transparent,
          useMaterial3: true,
          visualDensity: VisualDensity.compact,
          textTheme: GoogleFonts.plusJakartaSansTextTheme(
              ThemeData(brightness: s.dark ? Brightness.dark : Brightness.light).textTheme)
              .apply(bodyColor: s.classic ? null : s.ink, displayColor: s.classic ? null : s.ink),
          pageTransitionsTheme: const PageTransitionsTheme(builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
            TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
          }),
          appBarTheme: AppBarTheme(
            systemOverlayStyle: _systemBars(s),
            backgroundColor: paint(Color(0xD9FFFFFF)),
            surfaceTintColor: Colors.transparent,
            foregroundColor: fore(ink),
            elevation: 0,
            scrolledUnderElevation: 0,
            titleTextStyle: TextStyle(
                color: fore(ink),
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: -.6),
          ),
          cardTheme: CardThemeData(
            elevation: 0,
            color: Colors.white,
            surfaceTintColor: Colors.transparent,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(24)),
              side: BorderSide(color: paint(Color(0xFFEBE5F5)), width: 1),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: paint(Colors.white),
            isDense: true,
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(18)),
              borderSide: BorderSide(color: paint(Color(0xFFE5DEF2))),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(18)),
              borderSide: BorderSide(color: paint(Color(0xFFE5DEF2))),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(18)),
              borderSide: BorderSide(color: fore(ink), width: 1.6),
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: s.classic ? ink : s.primary,
              foregroundColor: s.classic ? lime : (s.dark ? s.bg : Colors.white),
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 22),
              elevation: 0,
              textStyle: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800, fontSize: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: fore(green),
              textStyle: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: fore(ink),
              backgroundColor: paint(Colors.white),
              minimumSize: const Size(48, 48),
              textStyle: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800, fontSize: 14),
              side: BorderSide(color: fore(ink), width: 1.4),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
            ),
          ),
          chipTheme: ChipThemeData(
            backgroundColor: paint(Color(0xFFF1ECFA)),
            selectedColor: ink,
            side: BorderSide.none,
            // The system font: chips are measured before a web font arrives.
            labelStyle: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: fore(const Color(0xFF4B4458))),
            secondaryLabelStyle: const TextStyle(
                color: lime, fontWeight: FontWeight.w800, fontSize: 12),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            shape: const StadiumBorder(),
          ),
          bottomNavigationBarTheme: BottomNavigationBarThemeData(
            backgroundColor: paint(Color(0xCCFFFFFF)),
            selectedItemColor: brand(green),
            unselectedItemColor: Color(0xFF8C8498),
            elevation: 8,
          ),
          snackBarTheme: const SnackBarThemeData(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Color(0xFF241C31),
            contentTextStyle: TextStyle(color: Colors.white),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(14))),
          ),
          bottomSheetTheme: BottomSheetThemeData(
            backgroundColor: paint(Color(0xE6FFFFFF)),
            modalBackgroundColor: Color(0xE6FFFFFF),
            surfaceTintColor: Colors.transparent,
            showDragHandle: true,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(34))),
          ),
          dialogTheme: DialogThemeData(
            backgroundColor: paint(Color(0xEFFFFFFF)),
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(26))),
          ),
        ),
        builder: (context, child) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
                textScaler: TextScaler.linear(
                    media.textScaler.scale(1) * 1.12)),
            child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: _systemBars(s),
                child: ReadingPrefs(child: AuroraAppBackdrop(child: child!))),
          );
        },
        home: const AuthGate(),
      );
}

/// See-through phone bars, with a clock that can be read on every theme.
SystemUiOverlayStyle _systemBars(Skin s) =>
    (s.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: s.dark ? Brightness.light : Brightness.dark,
        systemNavigationBarContrastEnforced: false);

class AuroraAppBackdrop extends StatelessWidget {
  final Widget child;
  const AuroraAppBackdrop({super.key, required this.child});
  @override
  Widget build(BuildContext context) => AnimatedMeshBackdrop(child: child);
}

class AuroraGlassSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color tint;
  final double blur;
  const AuroraGlassSurface({
    super.key,
    required this.child,
    this.margin = EdgeInsets.zero,
    this.padding = const EdgeInsets.all(12),
    this.radius = 22,
    this.tint = const Color(0x9EFFFFFF),
    this.blur = 22,
  });
  @override
  Widget build(BuildContext context) {
    final highContrast = MediaQuery.highContrastOf(context);
    final effectiveTint = paint(
        highContrast ? Color.alphaBlend(const Color(0xD9FFFFFF), tint) : tint);
    return Padding(
      padding: margin,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(
              sigmaX: highContrast ? 0 : blur, sigmaY: highContrast ? 0 : blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.alphaBlend(paint(const Color(0x26FFFFFF)), effectiveTint),
                  effectiveTint.withValues(
                      alpha: effectiveTint.a * (highContrast ? .96 : .72)),
                ],
              ),
              border: Border.all(color: paint(Color(0xBFFFFFFF)), width: 1.1),
              boxShadow: [
                BoxShadow(
                    color: Color(0x164C1D95),
                    blurRadius: 24,
                    offset: Offset(0, 10)),
                BoxShadow(
                    color: paint(const Color(0x66FFFFFF)),
                    blurRadius: 1,
                    offset: Offset(0, 1)),
              ],
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class AuroraGlassButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color accent;
  final bool compact;
  const AuroraGlassButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.accent = green,
    this.compact = false,
  });
  @override
  State<AuroraGlassButton> createState() => _AuroraGlassButtonState();
}

class _AuroraGlassButtonState extends State<AuroraGlassButton> {
  bool pressed = false;
  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: widget.onPressed == null
            ? null
            : (_) => setState(() => pressed = true),
        onPointerUp: widget.onPressed == null
            ? null
            : (_) => setState(() => pressed = false),
        onPointerCancel: (_) => setState(() => pressed = false),
        child: AnimatedScale(
          scale: pressed ? .97 : 1,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 100),
          curve: Curves.easeOut,
          child: Semantics(
            button: true,
            enabled: widget.onPressed != null,
            child: GestureDetector(
              onTap: widget.onPressed,
              child: AuroraGlassSurface(
                radius: widget.compact ? 14 : 17,
                blur: 18,
                tint: widget.accent.withValues(alpha: .16),
                padding: EdgeInsets.symmetric(
                    horizontal: widget.compact ? 10 : 14,
                    vertical: widget.compact ? 8 : 11),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(widget.icon,
                      color: widget.onPressed == null
                          ? Colors.black26
                          : widget.accent,
                      size: widget.compact ? 15 : 18),
                  const SizedBox(width: 7),
                  Text(widget.label,
                      style: TextStyle(
                          color:
                              widget.onPressed == null ? Colors.black26 : fore(ink),
                          fontSize: widget.compact ? 9 : 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .1)),
                ]),
              ),
            ),
          ),
        ),
      );
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  // Asked once. A new theme repaints everything, and must not start the app again.
  late final _restored = ApiClient.instance.restoreSession();

  @override
  Widget build(BuildContext context) {
    if (Uri.base.queryParameters.containsKey('preview')) {
      return const AppShell();
    }
    return FutureBuilder<bool>(
      future: _restored,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Scaffold(
              body: Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
            const AppLogo(size: 96),
            const SizedBox(height: 16),
            const CircularProgressIndicator(strokeWidth: 2),
          ])));
        }
        return snapshot.data == true
            ? const AppShell()
            : const GuestGate(child: AppShell());
      },
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool registerMode = false;
  bool loading = false;
  bool hidePassword = true;
  final username = TextEditingController();
  final password = TextEditingController();
  final code = TextEditingController();
  bool needsCode = false;
  final fullName = TextEditingController();
  final locality = TextEditingController(text: 'Nagercoil');

  Future<void> submit() async {
    setState(() => loading = true);
    try {
      if (registerMode) {
        await ApiClient.instance.register(
          username: username.text,
          fullName: fullName.text,
          password: password.text,
          locality: locality.text,
        );
      } else {
        await ApiClient.instance.login(username.text, password.text, code.text);
      }
      if (!mounted) return;
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const AppShell()));
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.message.contains('authenticator')) setState(() => needsCode = true);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(fit: StackFit.expand, children: [
          Image.asset('assets/images/kanyakumari-sunrise.jpg',
              fit: BoxFit.cover),
          const DecoratedBox(
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                Color(0x44000000),
                Color(0x22000000),
                Color(0xDD000000)
              ]))),
          SafeArea(
              child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  children: [
                    const SizedBox(height: 14),
                    const Text('நாஞ்சில்',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            shadows: [
                              Shadow(blurRadius: 12, color: Colors.black45)
                            ])),
                    Text(tr('KANYAKUMARI DISTRICT', 'கன்னியாகுமரி மாவட்டம்'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            letterSpacing: 4,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 20),
                    AuroraGlassSurface(
                        padding: const EdgeInsets.all(12),
                        radius: 24,
                        blur: 28,
                        tint: const Color(0xB8FFFFFF),
                        child: Column(children: [
                          Text(
                              registerMode
                                  ? tr('Join your district', 'உங்கள் மாவட்டத்தில் சேருங்கள்')
                                  : 'Welcome back',
                              style: const TextStyle(
                                  fontSize: 19, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 5),
                          Text(
                              registerMode
                                  ? tr('Create your citizen profile', 'உங்கள் குடிமகன் சுயவிவரத்தை உருவாக்குங்கள்')
                                  : 'People, places and progress—together.',
                              style: TextStyle(
                                  fontSize: 12, color: fore(Colors.black54))),
                          const SizedBox(height: 12),
                          if (registerMode) ...[
                            TextField(
                                controller: fullName,
                                textCapitalization: TextCapitalization.words,
                                decoration: InputDecoration(
                                    prefixIcon: Icon(Icons.person_outline),
                                    hintText: tr('Full name', 'முழுப் பெயர்'))),
                            const SizedBox(height: 10),
                          ],
                          TextField(
                              controller: username,
                              autocorrect: false,
                              decoration: InputDecoration(
                                  prefixIcon: Icon(Icons.alternate_email),
                                  hintText: tr('Username', 'பயனர் பெயர்'))),
                          const SizedBox(height: 10),
                          TextField(
                              controller: password,
                              obscureText: hidePassword,
                              decoration: InputDecoration(
                                  prefixIcon: const Icon(Icons.lock_outline),
                                  hintText: tr('Password', 'கடவுச்சொல்'),
                                  suffixIcon: IconButton(
                                      tooltip: hidePassword ? 'Show password' : 'Hide password',
                                      onPressed: () => setState(
                                          () => hidePassword = !hidePassword),
                                      icon: Icon(hidePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined)))),
                          if (needsCode && !registerMode) ...[
                            const SizedBox(height: 10),
                            TextField(
                                controller: code,
                                decoration: InputDecoration(prefixIcon: Icon(Icons.shield_outlined), hintText: tr('Authenticator code', 'அங்கீகாரக் குறியீடு'))),
                          ],
                          if (registerMode) ...[
                            const SizedBox(height: 10),
                            TextField(
                                controller: locality,
                                textCapitalization: TextCapitalization.words,
                                decoration: InputDecoration(
                                    prefixIcon:
                                        Icon(Icons.location_on_outlined),
                                    hintText: tr('Locality', 'ஊர்ப் பகுதி'))),
                          ],
                          const SizedBox(height: 12),
                          FilledButton(
                              onPressed: loading ? null : submit,
                              style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(44),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(13))),
                              child: loading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                          color: Colors.white, strokeWidth: 2))
                                  : Text(registerMode
                                      ? 'Create account'
                                      : 'Sign in')),
                          TextButton(
                              onPressed: loading
                                  ? null
                                  : () => setState(
                                      () => registerMode = !registerMode),
                              child: Text(registerMode
                                  ? tr('Already have an account? Sign in', 'கணக்கு உள்ளதா? உள்நுழையுங்கள்')
                                  : tr('New to Naanjil? Create account', 'புதியவரா? கணக்கு உருவாக்குங்கள்'))),
                          if (!registerMode)
                            TextButton(
                                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
                                child: Text(tr('Forgot password?', 'கடவுச்சொல் மறந்துவிட்டதா?'))),
                          if (!registerMode) ...[
                            Row(children: [
                              Expanded(child: Divider()),
                              Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 10),
                                  child: Text(tr('OR', 'அல்லது'),
                                      style: TextStyle(
                                          fontSize: 11, color: fore(Colors.black45)))),
                              Expanded(child: Divider()),
                            ]),
                            TextButton(
                                onPressed: loading
                                    ? null
                                    : () => Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) => const AppShell())),
                                child:
                                    Text(tr('Explore as a guest', 'விருந்தினராகப் பார்'))),
                          ],
                        ])),
                  ]),
            ),
          )),
        ]),
      );

  @override
  void dispose() {
    username.dispose();
    password.dispose();
    fullName.dispose();
    locality.dispose();
    super.dispose();
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int index = 0;

  @override
  void initState() {
    super.initState();
    // Opened from an alert or a shared link.
    final problem = Uri.base.queryParameters['problem'];
    final event = Uri.base.queryParameters['event'];
    final board = Uri.base.queryParameters['board'];
    final go = board != null
        ? 'board-$board'
        : problem != null
        ? 'problem-$problem'
        : event != null
            ? 'event-$event'
            : Uri.base.queryParameters['go'];
    if (go != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        cleanAddressBar();
        if (mounted) openAlertPage(context, go);
      });
    }
    // Opened by tapping an alert on the phone.
    onAlertTap((page) {
      GuestGate.quiet = true;
      if (mounted) openAlertPage(context, page);
    });
    unawaited(ApiClient.instance.startPhoneAlerts());
    if (Uri.base.queryParameters.containsKey('join')) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.push(context,
            MaterialPageRoute(builder: (_) => const JoinCityScreen()));
      });
    }
  }

  final pages = const [
    HomeScreen(),
    ReelsScreen(embedded: true),
    SizedBox(),
    KumariHubScreen(),
    _MapWithPeople(),
    ProfileScreen(),
  ];
  void create() => showModalBottomSheet(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr('Create', 'உருவாக்கு'),
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                _Action(
                  icon: Icons.campaign_outlined,
                  title: tr('Report a civic problem', 'பொதுப் பிரச்சனையைப் புகாரளி'),
                  subtitle: 'Add evidence, location and track progress',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ReportScreen()),
                    );
                  },
                ),
                _Action(
                  icon: Icons.add_photo_alternate_outlined,
                  title: tr('Share a community post', 'சமூகப் பதிவைப் பகிர்'),
                  subtitle: 'Photos, video, news or an update',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CreatePostScreen(),
                      ),
                    );
                  },
                ),
                _Action(
                  icon: Icons.handyman_outlined,
                  title: tr('Request a local service', 'உள்ளூர் சேவையைக் கோரு'),
                  subtitle: tr('Describe what you need and receive responses', 'தேவையை எழுதி பதில்களைப் பெறுங்கள்'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ServicesScreen()),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      );
  static const navItems = [
    PillNavItem(Iconsax.home, 'Home'),
    PillNavItem(Iconsax.video_play, 'Clips'),
    PillNavItem(Iconsax.add_square, 'Create'),
    PillNavItem(Iconsax.category, 'Hub'),
    PillNavItem(Iconsax.map_1, 'Map'),
    PillNavItem(Iconsax.profile_circle, 'Profile'),
  ];

  void _go(int i) {
    if (i == 2) {
      create();
    } else {
      setState(() => index = i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    if (!wide) {
      return Scaffold(
        extendBody: true,
        body: IndexedStack(index: index, children: pages),
        bottomNavigationBar: FloatingPillNav(
          dark: index == 1,
          index: index,
          createIndex: 2,
          onTap: _go,
          items: navItems,
        ),
      );
    }
    return Scaffold(
      body: Row(children: [
        _DesktopRail(index: index, onTap: _go),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1360),
              child: IndexedStack(index: index, children: pages),
            ),
          ),
        ),
      ]),
    );
  }
}

class _MapWithPeople extends StatelessWidget {
  const _MapWithPeople();
  @override
  Widget build(BuildContext context) => Stack(children: [
        const MapScreen(),
        Positioned(
          right: 16,
          bottom: 104,
          child: GestureDetector(
            onTap: openCityMap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: ink,
                borderRadius: BorderRadius.circular(26),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x55000000),
                      blurRadius: 20,
                      offset: Offset(0, 8))
                ],
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.public_rounded, color: lime, size: 20),
                SizedBox(width: 8),
                Text(tr('Kumari People · 3D', 'குமரி மக்கள் · 3D'),
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
        ),
      ]);
}

class _PeopleBanner extends StatelessWidget {
  const _PeopleBanner();
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0E0B16), Color(0xFF2B1466)]),
        ),
        child: Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('Kumari People', 'குமரி மக்கள்'),
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      letterSpacing: -.5,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(
                  tr('Fly over the district in 3D, walk the streets and meet the people who live here.', 'மாவட்டத்தை 3D-யில் பறந்து பாருங்கள், தெருக்களில் நடந்து இங்கு வாழும் மக்களைச் சந்தியுங்கள்.'),
                  style: TextStyle(
                      color: Color(0xCCFFFFFF), fontSize: 12.5, height: 1.35)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                _HeroButton('3D map', Icons.public_rounded,
                    filled: true, onTap: openCityMap),
                _HeroButton('Walk', Icons.directions_walk_rounded,
                    onTap: () => launchUrl(Uri.parse(walkUrl))),
                _HeroButton('Put me on the map', Icons.person_pin_circle_outlined,
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const JoinCityScreen()))),
              ]),
            ]),
          ),
        ]),
      );
}

class _DesktopRail extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _DesktopRail({required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    const items = _AppShellState.navItems;
    return Container(
      width: 92,
      margin: const EdgeInsets.fromLTRB(12, 12, 0, 12),
      decoration: BoxDecoration(
        color: ink,
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
              color: Color(0x33201046), blurRadius: 30, offset: Offset(0, 12))
        ],
      ),
      child: Column(children: [
        const SizedBox(height: 18),
        const AppLogo(size: 56),
        const SizedBox(height: 6),
        const Text('Naanjil',
            style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w900)),
        const SizedBox(height: 14),
        Expanded(
          child: SingleChildScrollView(
            child: Column(children: [
              for (var i = 0; i < items.length; i++)
                _RailButton(
                  item: items[i],
                  active: i == index,
                  create: i == 2,
                  onTap: () => onTap(i),
                ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
      ]),
    );
  }
}

class _RailButton extends StatelessWidget {
  final PillNavItem item;
  final bool active;
  final bool create;
  final VoidCallback onTap;
  const _RailButton(
      {required this.item,
      required this.active,
      required this.create,
      required this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
        child: Semantics(
          button: true,
          label: item.label,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Container(
              width: 72,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: active ? lime : Colors.transparent,
                gradient: create && !active
                    ? const LinearGradient(colors: [green, pulse])
                    : null,
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(item.icon,
                    size: 24,
                    color: active
                        ? ink
                        : (create ? Colors.white : const Color(0xB3FFFFFF))),
                const SizedBox(height: 5),
                Text(item.label,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: active
                            ? ink
                            : (create ? Colors.white : const Color(0xB3FFFFFF)))),
              ]),
            ),
          ),
        ),
      );
}

class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final bool dark;
  const AppHeader({super.key, this.title, this.dark = false});
  @override
  Size get preferredSize => const Size.fromHeight(56);
  @override
  Widget build(BuildContext context) => AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: dark ? Colors.white : Colors.black,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: ColoredBox(
                color:
                    dark ? const Color(0x8F101016) : paint(Color(0xAFFFFFFF))),
          ),
        ),
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 14,
        title: title == null
            ? Row(mainAxisSize: MainAxisSize.min, children: [
                const AppLogo(size: 36),
                const SizedBox(width: 10),
                Text('Naanjil',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                        color: dark ? Colors.white : fore(Colors.black))),
              ])
            : Text(title!,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: dark ? Colors.white : fore(Colors.black))),
        actions: [
          if (title == null)
            IconButton(
              tooltip: tr('Clips', 'காணொளிகள்'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ReelsScreen()),
              ),
              icon: const Icon(Icons.smart_display_outlined, size: 27),
            ),
          IconButton(
            tooltip: tr('Messages', 'செய்திகள்'),
            onPressed: () => openMessages(context),
            icon: const Icon(Icons.send_outlined, size: 26),
          ),
          const SizedBox(width: 4),
        ],
      );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int tab = 0;
  final tabs = ['For you', 'Following', 'Official', 'Problems', 'Travel'];

  /// Everything in the app, in the order people look for it.
  List<Widget> _sections(bool tablet) => [
        _AnimatedDistrictHero(compact: !tablet),
        const _GenZStories(),
        const HomeCategories(),
        const _PeopleBanner(),
        const LiveKumariCard(),
        const SafetyLinks(),
        const EventsSection(),
        const ProblemsSection(),
        Builder(builder: (context) => HomeTourismSection(services: _quickServices(context))),
        const TicketsSection(),
        Builder(builder: (context) => PhotoWall(onShare: () => openSharePhoto(context))),
        const TravelSection(),
        const TransitSection(),
        const ShopsSection(),
        const PriceTiles(),
        const HomeFoodBanner(),
        const SalonsBanner(),
        const LocalEconomySection(),
        const EducationSection(),
        const EverydaySection(),
        const GovSection(),
        const DamsSection(),
        const BoardSection(),
        const _MapPreview(),
        const _OfficialAndRadio(),
        _GenZFeed(tabs: tabs, selected: tab, onSelected: (i) => setState(() => tab = i)),
      ];

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final desktop = constraints.maxWidth >= 1050;
            final tablet = constraints.maxWidth >= 720;
            return Row(children: [
              Expanded(
                child: SafeArea(bottom: false, child: RefreshIndicator(
                  onRefresh: () async {},
                  child: CustomScrollView(slivers: [
                    SliverToBoxAdapter(child: _GenZTopBar(compact: !desktop)),
                    // Built as they scroll into view, so a long page still opens quickly.
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                          tablet ? 16 : 10, 4, tablet ? 16 : 10, 28),
                      sliver: SliverList.builder(
                        itemCount: _sections(tablet).length,
                        itemBuilder: (context, i) => _HomePart(
                            key: ValueKey(i), child: _sections(tablet)[i]),
                      ),
                    ),
                  ]),
                )),
              ),
            ]);
          },
        ),
      );
}

/// One part of the home page. It stays loaded once seen, so scrolling back is instant.
class _HomePart extends StatefulWidget {
  final Widget child;
  const _HomePart({super.key, required this.child});
  @override
  State<_HomePart> createState() => _HomePartState();
}

class _HomePartState extends State<_HomePart> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1280),
        child: Padding(padding: const EdgeInsets.only(bottom: 12), child: SizedBox(width: double.infinity, child: widget.child)),
      ),
    );
  }
}

List<(String, IconData, Color, VoidCallback)> _quickServices(BuildContext context) => [
      ('Hotels & stay', Icons.hotel_rounded, const Color(0xFF7C3AED), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TravelScreen()))),
      ('Rent a vehicle', Icons.directions_car_rounded, const Color(0xFF1D4ED8), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TravelScreen(kind: 'vehicle')))),
      ('Home food', Icons.soup_kitchen_rounded, const Color(0xFF9A3412), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HomeFoodScreen()))),
      ('Hospitals', Icons.local_hospital_rounded, const Color(0xFFDC2626), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DirectoryScreen('hospital')))),
      ('Transit', Icons.directions_bus_rounded, const Color(0xFF2563EB), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TransitScreen()))),
      ('Emergency', Icons.emergency_rounded, const Color(0xFFEA580C), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelplinesScreen()))),
      ('Local news', Icons.newspaper_rounded, const Color(0xFF059669), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LocalNewsScreen()))),
      ('Business', Icons.storefront_rounded, const Color(0xFFDB2777), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LocalEconomyScreen()))),
      ('Transit matrix', Icons.grid_on_rounded, const Color(0xFF0EA5E9), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TransitMatrixScreen()))),
      ('Shops', Icons.shopping_bag_rounded, const Color(0xFF0F766E), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ShopsScreen()))),
      ('Salons', Icons.content_cut_rounded, const Color(0xFF9D2F6B), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SalonsScreen()))),
      ('Dam levels', Icons.water_rounded, const Color(0xFF0369A1), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DamsScreen()))),
      ('Restaurants', Icons.restaurant_rounded, const Color(0xFFB45309), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ShopsScreen(kind: 'food')))),
      ('Festivals', Icons.celebration_rounded, const Color(0xFF9333EA), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EventsScreen()))),
      ('Taste of Kumari', Icons.eco_rounded, const Color(0xFF15803D), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TasteScreen()))),
      ('Police', Icons.local_police_rounded, const Color(0xFF1D4ED8), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DirectoryScreen('police')))),
      ('City map', Icons.map_rounded, const Color(0xFF0891B2), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MapScreen()))),
      ('Text & contrast', Icons.accessibility_new_rounded, const Color(0xFF475569), () => showReadingSettings(context)),
    ];

class _GenZStories extends StatelessWidget {
  const _GenZStories();
  @override
  Widget build(BuildContext context) => _GlassPanel(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 8),
        child: SizedBox(
          height: 92,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final (story, page) in <(Story, Widget Function())>[
              (const Story(name: 'New post', isMine: true), () => const CreatePostScreen()),
              (const Story(name: 'Tourism', assetPath: 'assets/images/vivekananda-rock.jpg'), () => const TourismScreen()),
              (const Story(name: 'Threads', assetPath: 'assets/images/muttom-lighthouse.jpg'), () => const ThreadsScreen()),
              (Story(name: 'Food', photo: tilePhotos['food']), () => const ShopsScreen(kind: 'food')),
              (Story(name: 'Services', photo: tilePhotos['services']), () => const EverydayScreen()),
              (Story(name: 'Problems', photo: tilePhotos['problems']), () => const ProblemsScreen()),
              (Story(name: 'Shops', photo: tilePhotos['shops']), () => const LocalEconomyScreen()),
              (Story(name: 'Events', photo: tilePhotos['events']), () => const EventsScreen()),
              (Story(name: 'Travel', photo: tilePhotos['travel']), () => const TransitScreen()),
            ])
              InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => page())),
                  child: story),
          ]),
        ),
      );
}

class _MapPreview extends StatelessWidget {
  const _MapPreview();
  @override
  Widget build(BuildContext context) => _GlassPanel(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Kanyakumari on the map', 'வரைபடத்தில் கன்னியாகுமரி'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              height: 260,
              child: FlutterMap(
                // A still picture here, so a finger on it scrolls the page.
                options: const MapOptions(
                    initialCenter: LatLng(8.2, 77.4),
                    initialZoom: 10,
                    interactionOptions: InteractionOptions(flags: InteractiveFlag.none)),
                children: [
                  TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.nammakumari.app'),
                  const RichAttributionWidget(
                    attributions: [TextSourceAttribution('OpenStreetMap contributors')],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          AuroraGlassButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MapScreen())),
              icon: Iconsax.map_1,
              label: tr('Open the map', 'வரைபடத்தைத் திற')),
        ]),
      );
}

class _OfficialAndRadio extends StatelessWidget {
  const _OfficialAndRadio();
  @override
  Widget build(BuildContext context) => _GlassPanel(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Official alerts and radio', 'அதிகாரபூர்வ எச்சரிக்கை, வானொலி'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          for (final (icon, title, by, open) in <(IconData, String, String, VoidCallback)>[
            (Icons.warning_amber_rounded, tr('Disaster alerts', 'பேரிடர் எச்சரிக்கை'), 'SACHET, NDMA', () => openLink('https://sachet.ndma.gov.in/')),
            (Icons.cloud_outlined, tr('Weather warnings', 'வானிலை எச்சரிக்கை'), 'India Meteorological Department', () => openLink('https://mausam.imd.gov.in/')),
            (Icons.account_balance_outlined, tr('District notices', 'மாவட்ட அறிவிப்புகள்'), 'kanniyakumari.nic.in', () => openLink('https://kanniyakumari.nic.in/')),
            (Icons.radio_rounded, 'Kumari FM 101.0', 'Akashvani Nagercoil', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FmScreen()))),
          ])
            ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(icon, color: fore(pulse)),
                title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(by),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: open),
        ]),
      );
}

/// Shortcuts near the top of the home page.
class HomeCategories extends StatelessWidget {
  const HomeCategories({super.key});

  static List<(String, String, IconData, Color, Widget Function(BuildContext))> get _all => [
        ('Explore', 'சுற்றிப் பார்', Icons.explore_rounded, const Color(0xFF047857), (c) => const CategoryPage('explore')),
        ('Travel & stay', 'பயணம், தங்குதல்', Icons.directions_bus_rounded, const Color(0xFF1D4ED8), (c) => const CategoryPage('travel')),
        ('Food & shops', 'உணவு, கடைகள்', Icons.shopping_bag_rounded, const Color(0xFFB45309), (c) => const CategoryPage('shops')),
        ('Schools & colleges', 'பள்ளி, கல்லூரி', Icons.school_rounded, const Color(0xFF1B3F8B), (c) => const CategoryPage('education')),
        ('Government services', 'அரசு சேவைகள்', Icons.account_balance_rounded, const Color(0xFF14235E), (c) => const CategoryPage('services')),
        ('Community & safety', 'சமூகம், பாதுகாப்பு', Icons.campaign_rounded, const Color(0xFF8A1C1C), (c) => const CategoryPage('community')),
        ('Events', 'நிகழ்ச்சிகள்', Icons.celebration_rounded, const Color(0xFF6D28D9), (c) => const EventsScreen()),
        ('Holidays', 'விடுமுறை நாட்கள்', Icons.event_available_rounded, const Color(0xFF0B5A35), (c) => const EventsScreen(filter: 'holiday')),
        ('Movies', 'திரைப்படங்கள்', Icons.local_movies_rounded, const Color(0xFF9F1239), (c) => const MoviesScreen()),
        ('Games', 'விளையாட்டு', Icons.sports_esports_rounded, const Color(0xFF6D28D9), (c) => const ShopsScreen(kind: 'games')),
        ('Pixel map', 'பிக்சல் வரைபடம்', Icons.grid_view_rounded, const Color(0xFF0F766E), (c) => const PixelMapOpener()),
        ('Hospitals', 'மருத்துவமனைகள்', Icons.local_hospital_rounded, const Color(0xFFBE123C), (c) => const ShopsScreen(kind: 'hospital')),
        ('Parks & play', 'பூங்கா, விளையாட்டு', Icons.park_rounded, const Color(0xFF15803D), (c) => const ShopsScreen(kind: 'park')),
        ('Sea & rain', 'கடல், மழை', Icons.waves_rounded, const Color(0xFF0E7490), (c) => const SeaScreen()),
        ('Charity', 'தர்மம்', Icons.volunteer_activism_rounded, const Color(0xFF14532D), (c) => const CharityScreen()),
        ('Green Kumari', 'பசுமைக் குமரி', Icons.park_rounded, const Color(0xFF3F6212), (c) => const GreenScreen()),
        ('Emergency help, 24/7', 'அவசர உதவி', Icons.sos_rounded, const Color(0xFFDC2626), (c) => const HelplinesScreen()),
        ('Kumari Hub', 'அனைத்தும்', Icons.apps_rounded, const Color(0xFF475569), (c) => const KumariHubScreen()),
      ];

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => LayoutBuilder(builder: (context, box) {
          final across = box.maxWidth >= 900 ? 9 : box.maxWidth >= 600 ? 6 : 3;
          final width = (box.maxWidth - (across - 1) * 10) / across;
          return Wrap(spacing: 10, runSpacing: 10, children: [
            for (final (en, ta, icon, color, page) in _all)
              SizedBox(
                width: width,
                child: Material(
                  color: color,
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: page)),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 12, 8, 10),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Icon(icon, color: Colors.white, size: 24),
                        const SizedBox(height: 8),
                        // Room for two lines, so every tile in a row is the same height.
                        SizedBox(height: 34 * MediaQuery.textScalerOf(context).scale(10) / 10, child: Text(tr(en, ta),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.2, fontWeight: FontWeight.w800))),
                      ]),
                    ),
                  ),
                ),
              ),
          ]);
        }),
      );
}

/// The pixel-art map is a web page of its own, so this opens it.
class PixelMapOpener extends StatelessWidget {
  const PixelMapOpener({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Pixel Nagercoil', 'பிக்சல் நாகர்கோவில்'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.grid_view_rounded, size: 56, color: fore(Color(0xFF0F766E))),
              const SizedBox(height: 14),
              Text(tr('The district as a pixel-art city map. Search places, turn it, and pin your memories.',
                  'மாவட்டம் பிக்சல் ஓவிய வரைபடமாக. இடங்களைத் தேடுங்கள், திருப்புங்கள், நினைவுகளைக் குறியுங்கள்.'),
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, height: 1.5)),
              const SizedBox(height: 18),
              FilledButton.icon(
                  onPressed: () => launchUrl(Uri.parse(pixelUrl)),
                  icon: const Icon(Icons.map_rounded),
                  label: Text(tr('Open the map', 'வரைபடத்தைத் திற'))),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                  onPressed: () => launchUrl(Uri.parse('https://pixels-of-nagercoil.vercel.app'), mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: Text(tr('Pixels of Nagercoil', 'பிக்சல் நாகர்கோவில்'))),
            ]),
          ),
        ),
      );
}

/// Safety and health first, above what people post.
class SafetyLinks extends StatelessWidget {
  const SafetyLinks({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => Column(children: [
          for (final (title, text, icon, color, page) in <(String, String, IconData, Color, Widget)>[
            (tr('Emergency help, 24/7', 'அவசர உதவி'), tr('Police, ambulance, fire, women and child helplines', 'காவல், ஆம்புலன்ஸ், தீ, பெண்கள், குழந்தைகள் உதவி எண்கள்'),
                Icons.sos_rounded, const Color(0xFFDC2626), const HelplinesScreen()),
            (tr('Hospitals', 'மருத்துவமனைகள்'), tr('Phone numbers and areas', 'தொலைபேசி எண்கள், பகுதிகள்'),
                Icons.local_hospital_rounded, const Color(0xFFBE123C), const ShopsScreen(kind: 'hospital')),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: color,
                borderRadius: BorderRadius.circular(20),
                child: ListTile(
                  leading: Icon(icon, color: Colors.white),
                  title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                  subtitle: Text(text, style: const TextStyle(color: Color(0xFFFFE4E6))),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
                ),
              ),
            ),
        ]),
      );
}

class CategoryPage extends StatelessWidget {
  final String which;
  const CategoryPage(this.which, {super.key});

  List<Widget> _sections(BuildContext context) => switch (which) {
        'explore' => [
            const _PeopleBanner(),
            const LiveKumariCard(),
            const DamsSection(),
            const TicketsSection(),
            HomeTourismSection(services: _quickServices(context)),
            PhotoWall(onShare: () => openSharePhoto(context)),
          ],
        'travel' => const [TravelSection(), TransitSection()],
        'shops' => const [PriceTiles(), ShopsSection(), HomeFoodBanner(), SalonsBanner(), LocalEconomySection()],
        'education' => const [EducationSection()],
        'services' => const [EverydaySection(), GovSection()],
        _ => const [SafetyLinks(), ProblemsSection(), BoardSection()],
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: paint(Color(0xFFF7F4FF)),
        appBar: AppBar(
            title: Text(switch (which) {
          'explore' => tr('Explore', 'சுற்றிப் பார்'),
          'travel' => tr('Travel & stay', 'பயணம், தங்குதல்'),
          'shops' => tr('Food & shops', 'உணவு, கடைகள்'),
          'education' => tr('Schools & colleges', 'பள்ளி, கல்லூரி'),
          'services' => tr('Government services', 'அரசு சேவைகள்'),
          _ => tr('Community & safety', 'சமூகம், பாதுகாப்பு'),
        })),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: ListView(padding: const EdgeInsets.fromLTRB(12, 10, 12, 40), children: [
              for (final section in _sections(context)) ...[section, const SizedBox(height: 12)],
            ]),
          ),
        ),
      );
}

class _GenZTopBar extends StatelessWidget {
  final bool compact;
  const _GenZTopBar({required this.compact});
  @override
  Widget build(BuildContext context) => SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
          child: Row(children: [
            if (compact && MediaQuery.sizeOf(context).width < 900) ...[
              const AppLogo(size: 42),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: paint(Colors.white),
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(color: paint(Color(0xFFE9E3F5))),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x143A1D7A),
                          blurRadius: 16,
                          offset: Offset(0, 6))
                    ],
                  ),
                  child: Row(children: [
                    Icon(Iconsax.search_normal, size: 18, color: fore(ink)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        readOnly: true,
                        onTap: () => openSearch(context),
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          isCollapsed: true,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          hintText: compact
                              ? 'Search Kumari'
                              : 'Search people, places, services, jobs',
                          hintStyle: TextStyle(
                              fontSize: 14,
                              color: fore(Color(0xFF8C8498)),
                              fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                    IconButton(
                        tooltip: tr('Search by voice', 'குரல் தேடல்'),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => openVoice(context),
                        icon: Icon(Icons.mic_rounded, size: 21, color: fore(green))),
                  ]),
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (!compact)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                decoration: BoxDecoration(
                    color: paint(Colors.white),
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(color: paint(Color(0xFFE9E3F5)))),
                child: Row(children: [
                  Icon(Iconsax.location, color: fore(green), size: 16),
                  SizedBox(width: 6),
                  Text(tr('Kanyakumari', 'கன்னியாகுமரி'),
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                ]),
              ),
            const NoticeBell(),
            InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
                child: const UserDot(size: 38)),
          ]),
        ),
      );
}

class _AnimatedDistrictHero extends StatefulWidget {
  final bool compact;
  const _AnimatedDistrictHero({required this.compact});
  @override
  State<_AnimatedDistrictHero> createState() => _AnimatedDistrictHeroState();
}

class _AnimatedDistrictHeroState extends State<_AnimatedDistrictHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 1));
  bool started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (started) return;
    started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.value = 1;
    } else {
      controller.forward();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      PhotoHero(compact: widget.compact, actions: [
                      _HeroButton('Walk the city', Icons.directions_walk_rounded,
                          filled: true,
                          onTap: () => launchUrl(Uri.parse(walkUrl))),
                      _HeroButton('Statue 3D', Icons.view_in_ar_rounded,
                          onTap: () => launchUrl(Uri.parse(statueUrl))),
                      _HeroButton('Plan my day', Icons.auto_awesome_rounded,
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => DayPlannerScreen(fallback: [
                                    for (final p in kumariPlaces)
                                      PlannerStop(
                                          name: p.name,
                                          area: p.area,
                                          category: p.category,
                                          lat: p.mapPoint.latitude,
                                          lng: p.mapPoint.longitude),
                                  ])))),
      ]);
}

class _HeroButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;
  const _HeroButton(this.text, this.icon,
      {this.filled = false, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
              color: filled ? Colors.white : Colors.white.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white38)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 17, color: filled ? ink : Colors.white),
            const SizedBox(width: 7),
            Text(text,
                style: TextStyle(
                    color: filled ? ink : Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800)),
          ]),
        ),
      );
}

class _GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const _GlassPanel(
      {required this.child, this.padding = const EdgeInsets.all(12)});
  @override
  Widget build(BuildContext context) => AuroraGlassSurface(
        padding: padding,
        radius: 26,
        tint: const Color(0xDDFFFFFF),
        child: child,
      );
}

class _GenZFeed extends StatefulWidget {
  final List<String> tabs;
  final int selected;
  final ValueChanged<int> onSelected;
  const _GenZFeed(
      {required this.tabs, required this.selected, required this.onSelected});

  @override
  State<_GenZFeed> createState() => _GenZFeedState();
}

class _GenZFeedState extends State<_GenZFeed> {
  bool loading = false;
  int requestVersion = 0;
  List<PostSummary> posts = const [];

  @override
  void initState() {
    super.initState();
    feedChanged.addListener(_loadFeed);
    _loadFeed();
  }

  @override
  void dispose() {
    feedChanged.removeListener(_loadFeed);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _GenZFeed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) _loadFeed();
  }

  String get tabKey => switch (widget.selected) {
        1 => 'following',
        2 => 'official',
        3 => 'problems',
        4 => 'travel',
        _ => 'for_you',
      };

  Future<void> _loadFeed() async {
    final version = ++requestVersion;
    setState(() => loading = true);
    try {
      final loaded = await ApiClient.instance.getFeed(tab: tabKey);
      if (!mounted || version != requestVersion) return;
      setState(() => posts = loaded);
    } on ApiException {
      // Keep whatever was loaded before.
    } finally {
      if (mounted && version == requestVersion) {
        setState(() => loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => _GlassPanel(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          Row(children: [
            Expanded(
              child: SizedBox(
                height: 38,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.tabs.length,
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => widget.onSelected(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: widget.selected == i
                              ? ink
                              : paint(Color(0xFFF1ECFA)),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(widget.tabs[i],
                            style: TextStyle(
                                color: widget.selected == i
                                    ? lime
                                    : fore(Color(0xFF4B4458)),
                                fontSize: 13,
                                fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
                tooltip: tr('Refresh feed', 'புதுப்பி'),
                onPressed: loading ? null : _loadFeed,
                icon: loading
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Iconsax.refresh, size: 17)),
          ]),
          ...List.generate(
              posts.length,
              (i) => Padding(
                    padding: EdgeInsets.only(top: i == 0 ? 12 : 16),
                    child: _CompactSocialPost(
                      key: ValueKey(posts[i].id),
                      post: posts[i],
                      asset: i.isEven
                          ? 'assets/images/vivekananda-rock.jpg'
                          : 'assets/images/muttom-lighthouse.jpg',
                      accent: i.isEven
                          ? const Color(0xFF2563EB)
                          : const Color(0xFFEC4899),
                    ),
                  )),
          if (posts.isEmpty && !loading)
            EmptyNote(
                icon: Icons.forum_rounded,
                title: tr('No posts here yet', 'இன்னும் பதிவுகள் இல்லை'),
                body: tr('Be the first. Share a photo or tell people what is happening near you.', 'முதலில் நீங்கள் பகிருங்கள். படம் அல்லது அருகில் நடப்பதைச் சொல்லுங்கள்.'),
                actions: [
                  ('Create a post', () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const CreatePostScreen()))),
                ]),
        ]),
      );
}

void _sharePost(BuildContext context, PostSummary post) {
  final text =
      '${post.body}\n\n${post.authorName} on Naanjil\nhttps://namma-kumari-web-2kf8.onrender.com';
  showModalBottomSheet<void>(
    context: context,
    builder: (sheet) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
            leading: Icon(Icons.chat_rounded, color: fore(Color(0xFF15803D))),
            title: Text(tr('Share on WhatsApp', 'WhatsApp-இல் பகிர்')),
            onTap: () {
              Navigator.pop(sheet);
              openLink('https://wa.me/?text=${Uri.encodeComponent(text)}');
            }),
        ListTile(
            leading: const Icon(Icons.copy_rounded),
            title: Text(tr('Copy text and link', 'எழுத்தையும் இணைப்பையும் நகலெடு')),
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              Navigator.pop(sheet);
              await Clipboard.setData(ClipboardData(text: text));
              messenger.showSnackBar(SnackBar(content: Text(tr('Copied', 'நகலெடுக்கப்பட்டது'))));
            }),
        const SizedBox(height: 12),
      ]),
    ),
  );
}

class _CompactSocialPost extends StatefulWidget {
  final PostSummary post;
  final String asset;
  final Color accent;
  const _CompactSocialPost(
      {super.key,
      required this.post,
      required this.asset,
      required this.accent});

  @override
  State<_CompactSocialPost> createState() => _CompactSocialPostState();
}

class _CompactSocialPostState extends State<_CompactSocialPost> {
  late bool liked = widget.post.likedByViewer;
  late bool saved = widget.post.savedByViewer;
  late bool following = widget.post.authorFollowedByViewer;
  bool busy = false;
  late int likeCount = widget.post.likes;
  late int commentCount = widget.post.comments;

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _toggleLike() async {
    if (busy || !await ensureSignedIn(context) || !mounted) return;
    final previous = liked;
    final previousCount = likeCount;
    setState(() {
      liked = !liked;
      likeCount += liked ? 1 : -1;
      busy = true;
    });
    try {
      final result = await ApiClient.instance.toggleLike(widget.post.id);
      if (mounted) {
        setState(() {
          liked = result.active;
          likeCount = result.count;
        });
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        liked = previous;
        likeCount = previousCount;
      });
      _message(error.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _toggleSave() async {
    if (!await ensureSignedIn(context) || !mounted) return;
    final previous = saved;
    setState(() => saved = !saved);
    try {
      final result = await ApiClient.instance.toggleSave(widget.post.id);
      if (mounted) setState(() => saved = result.active);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => saved = previous);
      _message(error.message);
    }
  }

  Future<void> _toggleFollow() async {
    if (!await ensureSignedIn(context) || !mounted) return;
    final previous = following;
    setState(() => following = !following);
    try {
      final result =
          await ApiClient.instance.toggleFollow(widget.post.authorId);
      if (mounted) setState(() => following = result);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => following = previous);
      _message(error.message);
    }
  }

  void _openComments() => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => _PostCommentsSheet(
          post: widget.post,
          onCommentAdded: () => setState(() => commentCount++),
        ),
      );

  String get relativeTime {
    final parsed = DateTime.tryParse(widget.post.createdAt)?.toLocal();
    if (parsed == null) return 'recently';
    final difference = DateTime.now().difference(parsed);
    if (difference.inMinutes < 1) return 'now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m';
    if (difference.inHours < 24) return '${difference.inHours}h';
    return '${difference.inDays}d';
  }

  Widget _action(IconData icon, String name, String? count, VoidCallback onTap,
          {Color color = ink}) =>
      InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 22, color: fore(color), semanticLabel: name),
            if (count != null) ...[
              const SizedBox(width: 6),
              Text(count,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w800)),
            ],
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
            color: paint(Colors.white),
            border: Border.all(color: paint(Color(0xFFEBE5F5))),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x0F3A1D7A),
                  blurRadius: 18,
                  offset: Offset(0, 8))
            ],
            borderRadius: BorderRadius.circular(24)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 8),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [
                      widget.accent,
                      widget.accent.withValues(alpha: .55)
                    ])),
                child: const Icon(Icons.person_rounded,
                    color: Colors.white, size: 24),
              ),
              const SizedBox(width: 11),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Row(children: [
                      Flexible(
                          child: GestureDetector(
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => UserProfileScreen(widget.post.authorId))),
                              child: Text(widget.post.authorName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 15, fontWeight: FontWeight.w900)))),
                      Tick(widget.post.officialSource != null ? 'official' : widget.post.badge),
                    ]),
                    const SizedBox(height: 2),
                    Text(
                        '${widget.post.category} · ${widget.post.location ?? widget.post.authorLocality} · $relativeTime',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: fore(Color(0xFF8C8498)),
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ])),
              if (ApiClient.instance.currentUser?.id != widget.post.authorId)
                GestureDetector(
                  onTap: _toggleFollow,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                        color: following ? paint(Color(0xFFF1ECFA)) : ink,
                        borderRadius: BorderRadius.circular(18)),
                    child: Text(following ? 'Following' : 'Follow',
                        style: TextStyle(
                            color: following ? fore(ink) : lime,
                            fontSize: 12,
                            fontWeight: FontWeight.w900)),
                  ),
                ),
            ]),
          ),
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
              child: Text(widget.post.body,
                  style: const TextStyle(
                      fontSize: 15, height: 1.4, fontWeight: FontWeight.w500))),
          if (widget.post.imageUrl != null)
          GestureDetector(
            onDoubleTap: _toggleLike,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 380),
                child: AspectRatio(
                    aspectRatio: 1.7,
                    child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.network(widget.post.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                ColoredBox(color: paint(Color(0xFFF1ECFA)))))),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 10, 8),
            child: Row(children: [
              _action(liked ? Icons.favorite : Icons.favorite_border, 'Like',
                  '$likeCount', _toggleLike,
                  color: liked ? pulse : ink),
              _action(Icons.mode_comment_outlined, 'Comments', '$commentCount',
                  _openComments),
              _action(Icons.send_outlined, 'Share', null,
                  () => _sharePost(context, widget.post)),
              const Spacer(),
              _action(saved ? Icons.bookmark : Icons.bookmark_border, 'Save', null,
                  _toggleSave,
                  color: saved ? green : ink),
            ]),
          ),
        ]),
      );
}

class _PostCommentsSheet extends StatefulWidget {
  final PostSummary post;
  final VoidCallback onCommentAdded;
  const _PostCommentsSheet(
      {required this.post,
      required this.onCommentAdded});
  @override
  State<_PostCommentsSheet> createState() => _PostCommentsSheetState();
}

class _PostCommentsSheetState extends State<_PostCommentsSheet> {
  final controller = TextEditingController();
  List<CommentSummary> comments = [];
  bool loading = true;
  bool sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final loaded = await ApiClient.instance.getComments(widget.post.id);
      if (mounted) setState(() => comments = loaded);
    } on ApiException {
      // Empty state remains useful if comments cannot be reached.
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _send() async {
    final text = controller.text.trim();
    if (text.isEmpty || sending) return;
    if (!await ensureSignedIn(context) || !mounted) return;
    setState(() => sending = true);
    try {
      final created = await ApiClient.instance.addComment(widget.post.id, text);
      if (!mounted) return;
      setState(() => comments.add(created));
      controller.clear();
      widget.onCommentAdded();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
              left: 16,
              right: 16,
              bottom: MediaQuery.viewInsetsOf(context).bottom + 14),
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * .68,
            child: Column(children: [
              Text(tr('Comments · ${widget.post.authorName}', 'கருத்துகள் · ${widget.post.authorName}'),
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              Expanded(
                child: loading
                    ? const Center(child: CircularProgressIndicator())
                    : comments.isEmpty
                        ? Center(
                            child: Text(tr('Start the conversation.', 'உரையாடலைத் தொடங்குங்கள்.'),
                                style: TextStyle(
                                    fontSize: 12, color: fore(Colors.black45))))
                        : ListView.builder(
                            itemCount: comments.length,
                            itemBuilder: (_, i) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                  radius: 16,
                                  child: Text(comments[i].authorName[0])),
                              title: Text(comments[i].authorName,
                                  style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800)),
                              subtitle: Text(comments[i].body,
                                  style: const TextStyle(fontSize: 11.5)),
                            ),
                          ),
              ),
              Row(children: [
                Expanded(
                    child: TextField(
                  controller: controller,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(hintText: tr('Add a comment…', 'கருத்து எழுதுங்கள்…')),
                )),
                const SizedBox(width: 7),
                IconButton.filled(
                    tooltip: tr('Send comment', 'கருத்தை அனுப்பு'),
                    onPressed: sending ? null : _send,
                    icon: sending
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.send_rounded)),
              ]),
            ]),
          ),
        ),
      );

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}


void openHomeFeature(BuildContext context, String feature) {
  final Widget screen = switch (feature) {
    'Kumari Hub' => const KumariHubScreen(),
    'Threads' => const ThreadsScreen(),
    'Nagercoil FM' => const FmScreen(),
    'Rentals' => const RentalsScreen(),
    'Events' => const EventsScreen(),
    _ => const LocalNewsScreen(),
  };
  Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
}

class HomeSideRail extends StatelessWidget {
  const HomeSideRail({super.key});
  static const features = [
    ('Kumari Hub', Icons.dashboard_customize_outlined),
    ('Threads', Icons.forum_outlined),
    ('Nagercoil FM', Icons.radio_outlined),
    ('Rentals', Icons.home_work_outlined),
    ('Events', Icons.event_outlined),
    ('News', Icons.newspaper_outlined),
  ];
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
            color: Color(0xFF0C0F12),
            border: Border(right: BorderSide(color: Colors.white12))),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Icon(Icons.camera_alt_outlined, color: Colors.white, size: 30),
                SizedBox(width: 9),
                Text('KUMARI',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5)),
              ]),
              const SizedBox(height: 24),
              ...features.map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => openHomeFeature(context, item.$1),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 11),
                          child: Row(children: [
                            Icon(item.$2, color: Colors.white, size: 25),
                            const SizedBox(width: 12),
                            Text(tx(item.$1),
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700)),
                          ]),
                        ),
                      ),
                    ),
                  )),
              const Spacer(),
              Row(children: [
                InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen())),
                child: const UserDot(size: 30)),
                const SizedBox(width: 10),
                Text(ApiClient.instance.currentUser?.fullName ?? 'Guest',
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 11.5)),
              ]),
            ]),
          ),
        ),
      );
}

class HomeShortcutBar extends StatelessWidget {
  const HomeShortcutBar({super.key});
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 66,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          children: HomeSideRail.features
              .map((item) => GestureDetector(
                    onTap: () => openHomeFeature(context, item.$1),
                    child: Container(
                      width: 78,
                      margin: const EdgeInsets.only(right: 7),
                      decoration: BoxDecoration(
                          color: const Color(0xFF20252A),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: Colors.white12)),
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(item.$2, color: Colors.white, size: 21),
                            const SizedBox(height: 4),
                            Text(item.$1,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700)),
                          ]),
                    ),
                  ))
              .toList(),
        ),
      );
}

class KumariHubScreen extends StatelessWidget {
  const KumariHubScreen({super.key});

  static const signature = [
    _HubFeature('Kumari Voice', 'Speak in Tamil, Malayalam or English',
        Icons.mic_rounded, Color(0xFF7C3AED), true),
    _HubFeature('Kumari Pulse', 'District issues, events and announcements',
        Icons.monitor_heart_outlined, Color(0xFFEC4899), true),
    _HubFeature('Kumari Help Network', 'Verified help when you need it',
        Icons.handshake_outlined, Color(0xFF0891B2), true),
    _HubFeature('Development Watch', 'Follow public projects to completion',
        Icons.account_tree_outlined, Color(0xFFF97316), true),
    _HubFeature('Kumari Mobility', 'Routes, stops and transport updates',
        Icons.directions_bus_outlined, Color(0xFF2563EB), true),
  ];

  static const explore = [
    _HubFeature('Kumari Jobs', 'Local jobs and internships', Icons.work_outline,
        Color(0xFF7C3AED), false),
    _HubFeature('Blood Connect', 'Ask for blood or join as a donor',
        Icons.bloodtype_outlined, Color(0xFFDC2626), false),
    _HubFeature('Schools', 'Results, fees, classes and reviews',
        Icons.backpack_outlined, Color(0xFF1B3F8B), false),
    _HubFeature('Colleges', 'Courses, grades and placements',
        Icons.school_outlined, Color(0xFF0B4F3F), false),
    _HubFeature('Tourism Guide', 'Places, routes and local culture',
        Icons.explore_outlined, Color(0xFF059669), false),
    _HubFeature('Citizen Polls', 'Transparent community feedback',
        Icons.how_to_vote_outlined, Color(0xFFDB2777), false),
    _HubFeature('Kumari Market', 'Local prices and availability',
        Icons.storefront_outlined, Color(0xFFEA580C), false),
    _HubFeature('District Alerts', 'Verified weather and safety updates',
        Icons.warning_amber_rounded, Color(0xFFD97706), false),
    _HubFeature('Everyday services', 'Xerox, gas, ATM, repair and more',
        Icons.apps_rounded, Color(0xFF5B2BC4), false),
    _HubFeature('e-Sevai', 'Centres, charges and papers you need',
        Icons.assignment_turned_in_rounded, Color(0xFF0F766E), false),
    _HubFeature('Lost & Found', 'Phones, wallets, keys and pets',
        Icons.search_rounded, Color(0xFF475569), false),
    _HubFeature('Plan my day', 'A route through real places near you',
        Icons.route_rounded, Color(0xFF7C3AED), false),
    _HubFeature('Local economy', 'Shop, stay and grow in Kumari',
        Icons.storefront_rounded, Color(0xFFDB2777), false),
    _HubFeature('Transit matrix', 'Distance, time and bus numbers',
        Icons.grid_on_rounded, Color(0xFF0EA5E9), false),
    _HubFeature('Shops and restaurants', 'Supermarkets, malls, food and more',
        Icons.shopping_bag_rounded, Color(0xFF0F766E), false),
    _HubFeature('Festivals and events', 'Dates, holidays and local events',
        Icons.celebration_rounded, Color(0xFF5B1A6E), false),
    _HubFeature('City problems', 'Post, support, comment and share',
        Icons.campaign_rounded, Color(0xFF8A1C1C), false),
    _HubFeature('Stays and vehicle rental', 'Rooms, packages, cars and bikes',
        Icons.hotel_rounded, Color(0xFF1D4ED8), false),
    _HubFeature('Green Kumari', 'Plant trees and skip plastic',
        Icons.park_rounded, Color(0xFF3F6212), false),
    _HubFeature('Food prices', 'Compare meals and dishes',
        Icons.restaurant_menu_rounded, Color(0xFFB45309), false),
    _HubFeature('Grocery prices', 'Tomato, rice, milk and more',
        Icons.local_grocery_store_rounded, Color(0xFF15803D), false),
    _HubFeature('Movies', 'Theatres and today\'s shows',
        Icons.local_movies_rounded, Color(0xFF9F1239), false),
    _HubFeature('Games', 'Game cafes, VR, turfs and play zones',
        Icons.sports_esports_rounded, Color(0xFF6D28D9), false),
    _HubFeature('Hospitals', 'Names, areas and phone numbers',
        Icons.local_hospital_rounded, Color(0xFFBE123C), false),
    _HubFeature('Parks & play', 'Children\'s parks, grounds and places to relax',
        Icons.park_rounded, Color(0xFF15803D), false),
    _HubFeature('Sea & rain', 'Waves, wind and rain for the harbours',
        Icons.waves_rounded, Color(0xFF0E7490), false),
    _HubFeature('Ask Kumari', 'Ask a question, get an answer from the app',
        Icons.question_answer_rounded, Color(0xFF7C3AED), false),
    _HubFeature('Farm, sea and volunteering', 'Helplines and sites for farmers and fishermen',
        Icons.agriculture_rounded, Color(0xFF3F6212), false),
    _HubFeature('Resume and careers', 'Make a resume, find training and internships',
        Icons.description_rounded, Color(0xFF1D4ED8), false),
    _HubFeature('Charity', 'Give function food to those who need it',
        Icons.volunteer_activism_rounded, Color(0xFF14532D), false),
    _HubFeature('Home food', 'Buy from neighbours, or cook and earn',
        Icons.soup_kitchen_rounded, Color(0xFF9A3412), false),
    _HubFeature('Salons and stylists', 'Prices, reviews and booking',
        Icons.content_cut_rounded, Color(0xFF9D2F6B), false),
    _HubFeature('Dam water levels', 'Every dam in the district, every day',
        Icons.water_rounded, Color(0xFF0369A1), false),
    _HubFeature('Government services', 'Certificates, tax, land and complaints',
        Icons.account_balance_rounded, Color(0xFF14235E), false),
    _HubFeature('Emergency helplines', 'One-tap police, fire, ambulance',
        Icons.sos_rounded, Color(0xFFDC2626), false),
    _HubFeature('Kumari People', 'Explore the district in 3D and meet its people',
        Icons.public_rounded, Color(0xFFFF4D8D), true),
    _HubFeature('Put me on the map', 'Become a character in the 3D city',
        Icons.person_pin_circle_outlined, Color(0xFF7C3AED), false),
  ];

  void _open(BuildContext context, _HubFeature feature) {
    if (feature.title == 'Kumari People') {
      openCityMap();
      return;
    }
    final screen = switch (feature.title) {
      'Kumari Voice' => KumariVoiceScreen(items: searchIndex),
      'Kumari Jobs' => const WorkScreen(),
      'Kumari Help Network' => const ServicesScreen(),
      'Tourism Guide' => const TourismScreen(),
      'Citizen Polls' => const CitizenPollsScreen(),
      'Emergency helplines' => const HelplinesScreen(),
      'Government services' => const GovServicesScreen(),
      'Local economy' => const LocalEconomyScreen(),
      'Transit matrix' => const TransitMatrixScreen(),
      'Dam water levels' => const DamsScreen(),
      'Shops and restaurants' => const ShopsScreen(),
      'Stays and vehicle rental' => const TravelScreen(),
      'Home food' => const HomeFoodScreen(),
      'City problems' => const ProblemsScreen(),
      'Charity' => const CharityScreen(),
      'Resume and careers' => const ResumeScreen(),
      'Ask Kumari' => AssistantScreen(items: searchIndex),
      'Farm, sea and volunteering' => const LivelihoodsScreen(),
      'Sea & rain' => const SeaScreen(),
      'Hospitals' => const ShopsScreen(kind: 'hospital'),
      'Parks & play' => const ShopsScreen(kind: 'park'),
      'Games' => const ShopsScreen(kind: 'games'),
      'Food prices' => const PricesScreen('food'),
      'Grocery prices' => const PricesScreen('grocery'),
      'Movies' => const MoviesScreen(),
      'Green Kumari' => const GreenScreen(),
      'Blood Connect' => const BoardScreen(blood: true),
      'Lost & Found' => const BoardScreen(),
      'Everyday services' => const EverydayScreen(),
      'Schools' => const EducationScreen('school'),
      'Colleges' => const EducationScreen('college'),
      'e-Sevai' => const ESevaiScreen(),
      'Festivals and events' => const EventsScreen(),
      'Salons and stylists' => const SalonsScreen(),
      'Put me on the map' => const JoinCityScreen(),
      'Plan my day' => DayPlannerScreen(fallback: [
          for (final p in kumariPlaces)
            PlannerStop(
                name: p.name,
                area: p.area,
                category: p.category,
                lat: p.mapPoint.latitude,
                lng: p.mapPoint.longitude),
        ]),
      _ => _HubFeatureDetailScreen(feature: feature),
    };
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('Kumari Hub', 'குமரி மையம்')),
              Text(tr('Everything around your district', 'உங்கள் மாவட்டத்தின் அனைத்தும்'),
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
            ],
          ),
          actions: [
            const NoticeBell(),
          ],
        ),
        body: LayoutBuilder(
          builder: (context, constraints) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                    constraints.maxWidth > 700 ? 24 : 14,
                    10,
                    constraints.maxWidth > 700 ? 24 : 14,
                    28),
                children: [
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xE617121F), Color(0xD94C1D95)],
                      ),
                      border: Border.all(color: paint(Color(0x66FFFFFF))),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x337C3AED),
                            blurRadius: 24,
                            offset: Offset(0, 10)),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                              color: Colors.white12,
                              borderRadius: BorderRadius.circular(30)),
                          child: const Text('NAANJIL · LOCAL FIRST',
                              style: TextStyle(
                                  color: Color(0xFFDDD6FE),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1)),
                        ),
                        const SizedBox(height: 12),
                        Text(tr('Your district. One powerful hub.', 'உங்கள் மாவட்டம். ஒரே வலுவான மையம்.'),
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 25,
                                height: 1.05,
                                letterSpacing: -.7,
                                fontWeight: FontWeight.w900)),
                        const SizedBox(height: 7),
                        Text(
                            tr('Find help, understand local updates and take part in your community.', 'உதவி பெறுங்கள், உள்ளூர் செய்திகளை அறியுங்கள், சமூகத்தில் பங்கேற்குங்கள்.'),
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                height: 1.4)),
                        const SizedBox(height: 16),
                        TextField(
                          readOnly: true,
                          onTap: () => openSearch(context),
                          decoration: InputDecoration(
                            hintText: tr('Search anything in Kanyakumari…', 'கன்னியாகுமரியில் எதையும் தேடுங்கள்…'),
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: IconButton(
                              tooltip: tr('Search by voice', 'குரல் தேடல்'),
                              onPressed: () => openVoice(context),
                              icon: Icon(Icons.mic_rounded,
                                  color: fore(Color(0xFF7C3AED))),
                            ),
                            fillColor: paint(Color(0xCFFFFFFF)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _PulsePreview(onTap: () => _open(context, signature[1])),
                  const SizedBox(height: 22),
                  _HubSectionTitle(
                      title: tr('Signature experiences', 'சிறப்பு அம்சங்கள்'),
                      subtitle: tx('Designed specially for Kanyakumari')),
                  const SizedBox(height: 10),
                  _HubGrid(
                      items: signature,
                      wide: constraints.maxWidth >= 760,
                      onTap: (item) => _open(context, item)),
                  const SizedBox(height: 24),
                  _HubSectionTitle(
                      title: tr('Explore local life', 'உள்ளூர் வாழ்வை அறியுங்கள்'),
                      subtitle: tx('Useful services for every day')),
                  const SizedBox(height: 10),
                  _HubGrid(
                      items: explore,
                      wide: constraints.maxWidth >= 760,
                      compact: true,
                      onTap: (item) => _open(context, item)),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                        color: paint(Color(0xFFFFF7E8)),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: paint(Color(0xFFFFD89B)))),
                    child: Row(children: [
                      Icon(Icons.verified_user_outlined,
                          color: fore(Color(0xFFB45309))),
                      SizedBox(width: 11),
                      Expanded(
                          child: Text(
                              tr('Official alerts show the issuing authority and publication time. Community reports are always labelled separately.', 'அதிகாரப்பூர்வ அறிவிப்புகளில் வெளியிட்ட அதிகாரமும் நேரமும் தெரியும். மக்கள் புகார்கள் தனியாகக் குறிக்கப்படும்.'),
                              style: TextStyle(
                                  fontSize: 11.5,
                                  height: 1.4,
                                  color: fore(Color(0xFF7C4A08))))),
                    ]),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _HubFeature {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool signature;
  const _HubFeature(
      this.title, this.subtitle, this.icon, this.color, this.signature);
}

class _HubSectionTitle extends StatelessWidget {
  final String title, subtitle;
  const _HubSectionTitle({required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          Text(subtitle,
              style: TextStyle(fontSize: 11.5, color: fore(Colors.black54))),
        ])),
        Icon(Icons.arrow_forward_rounded, size: 18, color: fore(green)),
      ]);
}

class _HubGrid extends StatelessWidget {
  final List<_HubFeature> items;
  final bool wide, compact;
  final ValueChanged<_HubFeature> onTap;
  const _HubGrid(
      {required this.items,
      required this.wide,
      required this.onTap,
      this.compact = false});
  @override
  Widget build(BuildContext context) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: wide ? 280 : 200,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: wide ? 1.5 : (compact ? 1.12 : .98),
        ),
        itemBuilder: (_, index) {
          final item = items[index];
          return Reveal(
            index: index,
            child: Tilt3D(
              child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => onTap(item),
              child: AuroraGlassSurface(
                padding: const EdgeInsets.all(14),
                radius: 20,
                tint: item.color.withValues(alpha: .08),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                            color: item.color.withValues(alpha: .11),
                            borderRadius: BorderRadius.circular(12)),
                        child: Icon(item.icon, color: item.color, size: 21),
                      ),
                      const Spacer(),
                      if (item.signature)
                        const Icon(Icons.auto_awesome,
                            color: Color(0xFFF59E0B), size: 15),
                    ]),
                    const Spacer(),
                    Text(tx(item.title),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 3),
                    Text(tx(item.subtitle),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 11, height: 1.25, color: fore(Colors.black54))),
                  ],
                ),
              ),
            ),
          ),
            ),
          );
        },
      );
}

class _PulsePreview extends StatelessWidget {
  final VoidCallback onTap;
  const _PulsePreview({required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: AuroraGlassSurface(
            padding: const EdgeInsets.all(16),
            radius: 22,
            tint: const Color(0xA8FFFFFF),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.monitor_heart_outlined, color: pulse),
                SizedBox(width: 8),
                Expanded(
                    child: Text(tr('Kumari Pulse', 'குமரி நாடி'),
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w900))),
                Text(tr('OPEN', 'திற'),
                    style: TextStyle(
                        color: fore(green),
                        fontSize: 10,
                        fontWeight: FontWeight.w900)),
              ]),
              const SizedBox(height: 4),
              Text("What's happening in your district?",
                  style: TextStyle(fontSize: 11.5, color: fore(Colors.black54))),
            ]),
          ),
        ),
      );
}




List<SearchItem>? _index;

/// Everything the Home search box and Kumari Voice can find.
List<SearchItem> get searchIndex => _index ??= [
      ..._appPages,
      for (final g in govServices)
        SearchItem(g.title, g.titleTa, g.icon,
            (c) => _go(c, GovServicesScreen(group: g.group)),
            weight: 8),
      for (final p in kumariPlaces)
        SearchItem(p.name, '${p.category} · ${p.area}', p.icon, (c) {
          final spot = tourSpots.where((s) => s.id == p.id).firstOrNull;
          _go(c, spot != null ? SpotDetailScreen(spot) : PlaceDetailScreen(place: p));
        },
            words: '${spotInfo[p.id]?.ta ?? ''} ${_placeWords[p.category] ?? ''}',
            weight: spotInfo[p.id] != null ? 4 : 1),
    ];

void _go(BuildContext c, Widget page) =>
    Navigator.push(c, MaterialPageRoute(builder: (_) => page));

void openVoice(BuildContext c) =>
    _go(c, KumariVoiceScreen(items: searchIndex));

void openSearch(BuildContext c) =>
    _go(c, SearchScreen(items: searchIndex, onVoice: () => openVoice(c)));

const _placeWords = {
  'Hospitals': 'hospital clinic doctor மருத்துவமனை ആശുപത്രി',
  'Hotels': 'hotel lodge room stay விடுதி ஹோட்டல் ഹോട്ടൽ',
  'Restaurants': 'restaurant food eat உணவகம் சாப்பாடு ഭക്ഷണം റെസ്റ്റോറന്റ്',
  'Shops': 'shop store buy கடை കട',
  'Markets': 'market சந்தை மார்க்கெட் ചന്ത മാർക്കറ്റ്',
  'Schools': 'school பள்ளி സ്കൂൾ',
  'Colleges': 'college கல்லூரி കോളേജ്',
  'Offices': 'police station காவல் നിലയം പോലീസ്',
  'Places': 'place tourist இடம் സ്ഥലം',
};

final _appPages = <SearchItem>[
  SearchItem('Ask Kumari', 'Ask a question, get an answer from the app', Icons.question_answer_rounded,
      (c) => _go(c, AssistantScreen(items: searchIndex)),
      words: 'assistant ask question help guide உதவியாளர் கேள்வி', weight: 11),
  SearchItem('Thiruvalluvar Statue in 3D', 'The statue, glass bridge and beach, in 4K', Icons.view_in_ar_rounded,
      (c) => launchUrl(Uri.parse(statueUrl)),
      words: '3d 4k valluvar statue beach kanyakumari திருவள்ளுவர் சிலை കടൽത്തീരം', weight: 12),
  SearchItem('Emergency help', 'Police 100, fire 101, ambulance 108', Icons.sos_rounded,
      (c) => _go(c, const HelplinesScreen()),
      words: 'accident helpline அவசரம் உதவி ஆம்புலன்ஸ் காவல் போலீஸ் തീ അടിയന്തരം ആംബുലൻസ് പോലീസ്', weight: 20),
  SearchItem('Hospitals', 'Directory with directions', Icons.local_hospital_rounded,
      (c) => _go(c, const DirectoryScreen('hospital')),
      words: 'hospital doctor clinic medical மருத்துவமனை மருத்துவர் டாக்டர் ആശുപത്രി ഡോക്ടർ', weight: 19),
  SearchItem('City problems', 'See, support, comment and share', Icons.forum_rounded,
      (c) => _go(c, const ProblemsScreen()),
      words: 'problem problems complaint complain issue public city நகர பிரச்சனைகள் புகார்கள் പ്രശ്നങ്ങൾ', weight: 13),
  SearchItem('Schools', 'Results, fees, classes, reviews', Icons.backpack_rounded,
      (c) => _go(c, const EducationScreen('school')),
      words: 'school education cbse matriculation state board admission kendriya vidyalaya பள்ளி கல்வி சேர்க்கை സ്കൂൾ', weight: 18),
  SearchItem('Colleges', 'Courses, grades, placements, reviews', Icons.school_rounded,
      (c) => _go(c, const EducationScreen('college')),
      words: 'college education engineering medical arts anna university autonomous admission placement கல்லூரி கல்வி பொறியியல் சேர்க்கை കോളേജ്', weight: 18),
  SearchItem('e-Sevai', 'Centres, charges and papers you need', Icons.assignment_turned_in_rounded,
      (c) => _go(c, const ESevaiScreen()),
      words: 'esevai e sevai certificate community income nativity first graduate legal heir obc residence இ-சேவை சான்றிதழ் சாதி வருமானம் வாரிசு', weight: 17),
  for (final d in dailies)
    if (d.id != 'esevai' && d.id != 'hospital' && d.id != 'problem')
      SearchItem(d.en, d.ta, d.icon, (c) => _go(c, EverydayScreen(query: d.en)),
          words: '${d.words} ${d.ta} ${d.find}', weight: 9),
  SearchItem('Blood needed', 'Ask for blood or join as a donor', Icons.bloodtype_rounded,
      (c) => _go(c, const BoardScreen(blood: true)),
      words: 'blood donor donate donation bank unit இரத்தம் ரத்தம் கொடையாளர் രക്തം രക്തദാനം', weight: 18),
  SearchItem('Lost and found', 'Phones, wallets, keys, bags and pets', Icons.travel_explore_rounded,
      (c) => _go(c, const BoardScreen()),
      words: 'lost found missing wallet phone keys bag தொலைந்தது கிடைத்தது காணவில்லை നഷ്ടപ്പെട്ടു', weight: 14),
  SearchItem('Report a problem', 'Road, water, garbage, streetlight', Icons.campaign_rounded,
      (c) => _go(c, const ReportScreen()),
      words: 'complaint reports pothole drainage electricity broken புகார் குடிநீர் தண்ணீர் சாலை குப்பை தெருவிளக்கு மின்சாரம் பிரச்சனை പരാതി വെള്ളം റോഡ് മാലിന്യം', weight: 15),
  SearchItem('Hotels and places to stay', 'Nearest first', Icons.hotel_rounded,
      (c) => _go(c, const TravelScreen()),
      words: 'hotel lodge room homestay accommodation stay package விடுதி தங்க அறை ஹோட்டல் ഹോട്ടൽ മുറി താമസം', weight: 14),
  SearchItem('Rent a car or bike', 'Prices, details and dates', Icons.directions_car_rounded,
      (c) => _go(c, const TravelScreen(kind: 'vehicle')),
      words: 'vehicle rental rent car bike scooter scooty self drive taxi innova swift package வாடகை வண்டி கார் பைக் ஸ்கூட்டர் വാടക കാർ ബൈക്ക്', weight: 14),
  SearchItem('Home food', 'Cooked at home, or sell your own', Icons.soup_kitchen_rounded,
      (c) => _go(c, const HomeFoodScreen()),
      words: 'home food homemade meals tiffin cook kitchen sell earn money neighbour வீட்டுச் சாப்பாடு சமையல் டிபன் விற்க சம்பாதிக்க വീട്ടിലെ ഭക്ഷണം ഊണ്', weight: 14),
  SearchItem('Supermarkets', 'Groceries near you', Icons.shopping_basket_rounded,
      (c) => _go(c, const ShopsScreen(kind: 'grocery')),
      words: 'supermarket grocery groceries vegetables provision சூப்பர் மார்க்கெட் மளிகை காய்கறி സൂപ്പർമാർക്കറ്റ് പലചരക്ക്', weight: 14),
  SearchItem('Malls', 'Shopping and cinema', Icons.local_mall_rounded,
      (c) => _go(c, const ShopsScreen(kind: 'mall')),
      words: 'mall shopping rajas மால் മാൾ', weight: 13),
  SearchItem('Shops and markets', 'Prices, reviews, routes and orders', Icons.storefront_rounded,
      (c) => _go(c, const ShopsScreen()),
      words: 'shop shopping store buy jewellery electrician கடை சந்தை வாங்க நகை കട ചന്ത', weight: 14),
  SearchItem('Business help and loans', 'Udyam, subsidies, official sites', Icons.trending_up_rounded,
      (c) => _go(c, const LocalEconomyScreen(tab: 2)),
      words: 'business loan msme startup தொழில் கடன் மானியம் വായ്പ ബിസിനസ്', weight: 12),
  SearchItem('Restaurants', 'Places to eat', Icons.restaurant_rounded,
      (c) => _go(c, const ShopsScreen(kind: 'food')),
      words: 'food eat hotel biryani உணவகம் உணவு சாப்பாடு ഭക്ഷണം', weight: 13),
  SearchItem('Police stations', 'Directory with directions', Icons.local_police_rounded,
      (c) => _go(c, const DirectoryScreen('police')),
      words: 'காவல் நிலையம் போலீஸ் പോലീസ് സ്റ്റേഷൻ', weight: 13),
  SearchItem('Buses, trains and tickets', 'Official booking and live status', Icons.directions_bus_rounded,
      (c) => _go(c, const TransitScreen()),
      words: 'bus train ticket railway station பேருந்து ரயில் டிக்கெட் பஸ் ബസ് ട്രെയിൻ ടിക്കറ്റ്', weight: 14),
  SearchItem('Transit matrix', 'Distance, time and bus numbers', Icons.grid_on_rounded,
      (c) => _go(c, const TransitMatrixScreen()),
      words: 'distance route bus number தூரம் பேருந்து எண் ദൂരം ബസ്', weight: 12),
  SearchItem('Salons and stylists', 'Haircut, beard, bridal: prices and booking', Icons.content_cut_rounded,
      (c) => _go(c, const SalonsScreen()),
      words: 'salon saloon hair haircut hairdresser hairstylist barber beard shave beauty parlour spa facial bridal makeup naturals lakme முடி திருத்தகம் சலூன் அழகு நிலையம் பார்லர் முடிவெட்ட தாடி സലൂൺ ബ്യൂട്ടി പാർലർ മുടി', weight: 14),
  SearchItem('Dam water levels', 'Pechiparai, Perunchani, Chittar, Poigai and more', Icons.water_rounded,
      (c) => _go(c, const DamsScreen()),
      words: 'dam dams reservoir level pechiparai perunchani chittar poigai mambazhathuraiyaru mukkadal அணை அணைகள் நீர்மட்டம் பேச்சிப்பாறை பெருஞ்சாணி சிற்றாறு பொய்கை மாம்பழத்துறையாறு முக்கடல் ഡാം അണക്കെട്ട് ജലനിരപ്പ്', weight: 14),
  SearchItem('Tourist places', 'Popular and hidden spots', Icons.explore_rounded,
      (c) => _go(c, const TourismScreen()),
      words: 'tourism beach temple waterfall sunrise visit சுற்றுலா கடற்கரை கோயில் அருவி ടൂറിസം ബീച്ച് ക്ഷേത്രം', weight: 13),
  SearchItem('My documents', 'Your own papers, locked', Icons.lock_person_rounded,
      (c) => _go(c, const DocumentsScreen()),
      words: 'locker digilocker aadhaar store save upload ஆவணங்கள் ஆதார் ரேஷன் രേഖകൾ', weight: 11),
  SearchItem('Government services', 'Certificates, tax, land and complaints', Icons.account_balance_rounded,
      (c) => _go(c, const GovServicesScreen()),
      words: 'அரசு சேவை சான்றிதழ் வரி பட்டா സർക്കാർ സേവനം സർട്ടിഫിക്കറ്റ് നികുതി', weight: 13),
  SearchItem('Festivals and events', 'Dates, holidays and local events', Icons.celebration_rounded,
      (c) => _go(c, const EventsScreen()), words: 'event events holiday holidays function pongal christmas deepavali suchindram mandaikadu திருவிழா நிகழ்ச்சி விடுமுறை பொங்கல் ഉത്സവം അവധി', weight: 14),
  SearchItem('Local food and specialities', 'Taste of Kumari', Icons.eco_rounded,
      (c) => _go(c, const TasteScreen()), words: 'food banana honey சுவை உணவு രുചി', weight: 8),
  SearchItem('Local news', 'Newspapers and district office', Icons.newspaper_rounded,
      (c) => _go(c, const LocalNewsScreen()), words: 'news செய்தி വാർത്ത', weight: 10),
  SearchItem('Jobs', 'Local work and official job sites', Icons.work_rounded,
      (c) => _go(c, const WorkScreen()), words: 'job work employment வேலை ജോലി', weight: 12),
  SearchItem('Plan my day', 'A route through real places', Icons.route_rounded,
      (c) => _go(c, planMyDay()), words: 'trip itinerary பயணம் திட்டம் യാത്ര', weight: 8),
];

SearchItem? savedPlaceItem(String id) {
  final p = kumariPlaces.where((p) => p.id == id).firstOrNull;
  return p == null
      ? null
      : SearchItem(p.name, '${p.category} · ${p.area}', p.icon,
          (c) => _go(c, PlaceDetailScreen(place: p)));
}

DayPlannerScreen planMyDay() => DayPlannerScreen(fallback: [
      for (final p in kumariPlaces)
        PlannerStop(
            name: p.name,
            area: p.area,
            category: p.category,
            lat: p.mapPoint.latitude,
            lng: p.mapPoint.longitude),
    ]);

class _HubFeatureDetailScreen extends StatelessWidget {
  final _HubFeature feature;
  const _HubFeatureDetailScreen({required this.feature});

  List<(String, String, IconData, void Function(BuildContext))> get items =>
      switch (feature.title) {
        'Kumari Pulse' => [
            ('Report a problem', 'Road, water, streetlight and more', Icons.report_problem_outlined, (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const ReportScreen()))),
            ('Local news', 'Newspapers and district office', Icons.newspaper_outlined, (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const LocalNewsScreen()))),
            ('Festivals', 'Yearly events in the district', Icons.event_outlined, (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const EventsScreen()))),
          ],
        'Development Watch' => [
            ('Tamil Nadu tenders', 'Public works, on the state eProcurement site', Icons.account_tree_outlined, (c) => openLink('https://tntenders.gov.in/nicgep/app')),
            ('District notices', 'Kanniyakumari district office', Icons.account_balance_outlined, (c) => openLink('https://kanniyakumari.nic.in/')),
            ('Raise a complaint', 'Official grievance desks', Icons.campaign_outlined, (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const GovServicesScreen(group: 'help')))),
          ],
        'Kumari Mobility' => [
            ('Transit matrix', 'Distance, time and bus numbers', Icons.grid_on_rounded, (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const TransitMatrixScreen()))),
            ('Trains, buses and tickets', 'Official booking and live status', Icons.directions_bus_outlined, (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const TransitScreen()))),
          ],
        'Kumari Market' => [
            ('Daily market prices', 'Agmarknet, Government of India', Icons.eco_outlined, (c) => openLink('https://agmarknet.gov.in/')),
            ('Shops and markets', 'Search and get directions', Icons.storefront_outlined, (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const LocalEconomyScreen()))),
          ],
        'District Alerts' => [
            ('Disaster alerts', 'SACHET, National Disaster Management Authority', Icons.warning_amber_rounded, (c) => openLink('https://sachet.ndma.gov.in/')),
            ('Dam water levels', 'Daily state report for every dam', Icons.water_rounded, (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const DamsScreen()))),
            ('Weather warnings', 'India Meteorological Department', Icons.thunderstorm_outlined, (c) => openLink('https://mausam.imd.gov.in/')),
            ('Emergency numbers', 'Police, fire, ambulance, coast', Icons.sos_rounded, (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const HelplinesScreen()))),
          ],
        _ => [
            ('Tell the police', 'Find the nearest station', Icons.local_police_outlined, (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const DirectoryScreen('police')))),
            ('Ask people nearby', 'Post in Threads without private details', Icons.forum_outlined, (c) => Navigator.push(c, MaterialPageRoute(builder: (_) => const ThreadsScreen()))),
          ],
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tx(feature.title))),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      feature.color,
                      Color.lerp(feature.color, Colors.black, .35)!
                    ]),
                    borderRadius: BorderRadius.circular(26)),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(feature.icon, color: Colors.white, size: 40),
                      const SizedBox(height: 18),
                      Text(tx(feature.title),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w900)),
                      const SizedBox(height: 5),
                      Text(tx(feature.subtitle),
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12)),
                    ]),
              ),
              const SizedBox(height: 18),
              ...items.map((item) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      leading: CircleAvatar(
                          backgroundColor: feature.color.withValues(alpha: .1),
                          child: Icon(item.$3, color: feature.color, size: 21)),
                      title: Text(tx(item.$1),
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800)),
                      subtitle:
                          Text(tx(item.$2), style: const TextStyle(fontSize: 11)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => item.$4(context),
                    ),
                  )),
            ]),
          ),
        ),
      );
}

class Story extends StatelessWidget {
  final String name;
  final Photo? photo;
  final bool isMine;
  final bool verified;
  final bool dark;
  final String? assetPath;
  const Story({
    super.key,
    required this.name,
    this.photo,
    this.isMine = false,
    this.verified = false,
    this.dark = false,
    this.assetPath,
  });
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 78,
        child: Column(
          children: [
            Stack(clipBehavior: Clip.none, children: [
              StoryRing(
                size: 62,
                active: !isMine,
                child: isMine
                    ? const UserDot(size: 56)
                    : CircleAvatar(
                        backgroundColor: paint(const Color(0xFFEDE9FE)),
                        backgroundImage: assetPath == null ? null : AssetImage(assetPath!),
                        child: photo == null
                            ? null
                            : ClipOval(child: SizedBox.expand(child: PhotoFill(photo, size: 330)))),
              ),
              if (isMine)
                Positioned(
                    right: -1,
                    bottom: -1,
                    child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                            color: const Color(0xFF0095F6),
                            shape: BoxShape.circle,
                            border: Border.all(color: paint(Colors.white), width: 2)),
                        child: const Icon(Icons.add,
                            size: 13, color: Colors.white)))
            ]),
            const SizedBox(height: 5),
            Text(
              tx(name),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: dark ? Colors.white : fore(ink)),
            ),
          ],
        ),
      );
}



class ThreadsScreen extends StatefulWidget {
  const ThreadsScreen({super.key});
  @override
  State<ThreadsScreen> createState() => _ThreadsScreenState();
}

class _ThreadsScreenState extends State<ThreadsScreen> {
  final controller = TextEditingController();
  bool posting = false;
  List<ThreadSummary> threads = [];

  @override
  void initState() {
    super.initState();
    loadThreads();
  }

  Future<void> loadThreads() async {
    try {
      final loaded = await ApiClient.instance.getThreads();
      if (mounted) setState(() => threads = loaded);
    } on ApiException {
      // Leave the list empty; the note below explains it.
    }
  }

  Future<void> postThread() async {
    final text = controller.text.trim();
    if (text.isEmpty || posting) return;
    setState(() => posting = true);
    try {
      final created = await ApiClient.instance.createThread(text);
      if (!mounted) return;
      setState(() => threads.insert(0, created));
      controller.clear();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => posting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xE60C0F12),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          flexibleSpace: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: const ColoredBox(color: Color(0x8A0C0F12)),
            ),
          ),
          title: Text(tr('Kumari Threads', 'குமரி உரையாடல்கள்'),
              style: TextStyle(fontWeight: FontWeight.w900)),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const UserDot(size: 40),
                      const SizedBox(width: 10),
                      Expanded(
                          child: TextField(
                        controller: controller,
                        minLines: 2,
                        maxLines: 5,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: tr('What is happening in Nagercoil?', 'நாகர்கோவிலில் என்ன நடக்கிறது?'),
                          hintStyle: const TextStyle(color: Colors.white54),
                          filled: true,
                          fillColor: const Color(0x801D2227),
                          suffixIcon: IconButton(
                              tooltip: tr('Post', 'பதிவிடு'),
                              onPressed: posting ? null : postThread,
                              icon: posting
                                  ? const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white))
                                  : const Icon(Icons.send,
                                      color: Colors.white)),
                        ),
                      )),
                    ]),
              ),
              if (threads.isEmpty)
                EmptyNote(
                    dark: true,
                    icon: Icons.forum_rounded,
                    title: tr('No threads yet', 'இன்னும் உரையாடல்கள் இல்லை'),
                    body: tr('Ask a question or start a local discussion above.', 'மேலே ஒரு கேள்வி கேளுங்கள் அல்லது விவாதம் தொடங்குங்கள்.')),
              ...threads.map((thread) => Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                    child: AuroraGlassSurface(
                      padding: const EdgeInsets.all(14),
                      radius: 18,
                      blur: 18,
                      tint: const Color(0x421D2227),
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                                radius: 18,
                                backgroundColor: const Color(0xFF29333A),
                                child: Text(thread.authorName[0],
                                    style:
                                        const TextStyle(color: Colors.white))),
                            const SizedBox(width: 10),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Row(children: [
                                    Text(thread.authorName,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800)),
                                    const SizedBox(width: 5),
                                    Text('@${thread.username} · now',
                                        style: const TextStyle(
                                            color: Colors.white54,
                                            fontSize: 11)),
                                  ]),
                                  const SizedBox(height: 7),
                                  Text(thread.body,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          height: 1.4)),
                                  const SizedBox(height: 10),
                                  Row(children: [
                                    const Icon(Icons.mode_comment_outlined,
                                        color: Colors.white54, size: 17),
                                    Text('  ${thread.replyCount}',
                                        style: const TextStyle(
                                            color: Colors.white54,
                                            fontSize: 11)),
                                    const SizedBox(width: 28),
                                    const Icon(Icons.repeat,
                                        color: Colors.white54, size: 17),
                                    Text('  ${thread.repostCount}',
                                        style: const TextStyle(
                                            color: Colors.white54,
                                            fontSize: 11)),
                                    const SizedBox(width: 28),
                                    const Icon(Icons.favorite_border,
                                        color: Colors.white54, size: 17),
                                    Text('  ${thread.likeCount}',
                                        style: const TextStyle(
                                            color: Colors.white54,
                                            fontSize: 11)),
                                    const Spacer(),
                                    const Icon(Icons.share_outlined,
                                        color: Colors.white54, size: 17),
                                  ]),
                                ])),
                          ]),
                    ),
                  )),
            ]),
          ),
        ),
      );

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}

class FmScreen extends StatelessWidget {
  const FmScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: night,
        appBar: AppBar(
            backgroundColor: night,
            foregroundColor: Colors.white,
            title: Text(tr('Nagercoil FM', 'நாகர்கோவில் பண்பலை'),
                style: TextStyle(color: Colors.white))),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(children: [
              EmptyNote(
                  dark: true,
                  icon: Icons.radio_rounded,
                  title: 'Kumari FM 101.0',
                  body:
                      tr('Akashvani (All India Radio) Nagercoil. Tune an FM radio to 101.0 MHz. There is no live stream inside this app yet.', 'ஆகாஷவாணி நாகர்கோவில். பண்பலை வானொலியில் 101.0 MHz-ஐத் தேர்வு செய்யவும். செயலிக்குள் நேரலை இன்னும் இல்லை.'),
                  actions: [
                    ('Open Akashvani', () => openLink('https://akashvani.gov.in/')),
                  ]),
            ]),
          ),
        ),
      );
}


class RentalsScreen extends StatelessWidget {
  const RentalsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Rent in Nagercoil', 'நாகர்கோவிலில் வாடகைக்கு')), actions: [
          IconButton(tooltip: tr('My posts', 'என் பதிவுகள்'), icon: const Icon(Icons.list_alt_rounded), onPressed: () async {
            if (await ensureSignedIn(context) && context.mounted) {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const MyListingsScreen()));
            }
          }),
        ]),
        floatingActionButton: FloatingActionButton.extended(
            onPressed: () => postListing(context, job: false),
            icon: const Icon(Icons.add_rounded),
            label: Text(tr('List a place', 'இடத்தைப் பட்டியலிடு'))),
        body: FutureBuilder<List<RentalSummary>>(
          future: ApiClient.instance.getRentals(),
          builder: (context, snapshot) {
            final items = snapshot.hasData
                ? snapshot.data!
                    .map((item) => (
                          item.title,
                          item.locality,
                          item.price,
                          item.details,
                          item.type == 'PG'
                              ? Iconsax.building
                              : item.type == 'Shops'
                                  ? Iconsax.shop
                                  : Iconsax.home_2,
                          item.phone,
                        ))
                    .toList()
                : const <(String, String, String, String, IconData, String)>[];
            return ListView(padding: const EdgeInsets.only(bottom: 90), children: [
              if (items.isEmpty)
                EmptyNote(
                    icon: Icons.home_work_rounded,
                    title: tr('No rentals listed yet', 'வாடகைப் பட்டியல் இன்னும் இல்லை'),
                    body: tr('Homes, PGs and shops from real owners will show here. For a short stay, see hotels near you.', 'உரிமையாளர்களின் வீடுகள், விடுதிகள், கடைகள் இங்கே தெரியும். குறுகிய தங்கலுக்கு அருகிலுள்ள விடுதிகளைப் பாருங்கள்.'),
                    actions: [
                      ('Find a hotel', () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => const LocalEconomyScreen(tab: 1)))),
                    ]),
              ...items.map((item) => Card(
                    margin: const EdgeInsets.fromLTRB(12, 7, 12, 3),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => showModalBottomSheet(
                        context: context,
                        showDragHandle: true,
                        builder: (_) => Padding(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                            Icon(item.$5, size: 55, color: fore(green)),
                            const SizedBox(height: 10),
                            Text(item.$1,
                                style: const TextStyle(
                                    fontSize: 19, fontWeight: FontWeight.w900)),
                            Text('${item.$2} · ${item.$4}',
                                style: TextStyle(color: fore(Colors.black54))),
                            const SizedBox(height: 8),
                            Text(item.$3,
                                style: TextStyle(
                                    color: fore(green),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800)),
                            const SizedBox(height: 14),
                            Text(
                                tr('See the place and check the owner before you pay anything.', 'பணம் கொடுக்கும் முன் இடத்தைப் பார்த்து உரிமையாளரைச் சரிபாருங்கள்.')),
                            if (item.$6.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                  onPressed: () => openLink('tel:${item.$6}'),
                                  icon: const Icon(Icons.call_rounded),
                                  label: Text(tr('Call ${item.$6}', '${item.$6} அழை'))),
                            ],
                          ]),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(children: [
                          Container(
                              width: 82,
                              height: 72,
                              decoration: BoxDecoration(
                                  color: paint(Color(0xFFE6F0EB)),
                                  borderRadius: BorderRadius.circular(12)),
                              child: Icon(item.$5, size: 36, color: fore(green))),
                          const SizedBox(width: 11),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(item.$1,
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800)),
                                Text(item.$2,
                                    style: TextStyle(
                                        fontSize: 11.5, color: fore(Colors.black54))),
                                const SizedBox(height: 5),
                                Text(item.$3,
                                    style: TextStyle(
                                        color: fore(green),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800)),
                                Text(item.$4,
                                    style: const TextStyle(fontSize: 11)),
                              ])),
                          const Icon(Icons.chevron_right),
                        ]),
                      ),
                    ),
                  )),
            ]);
          },
        ),
      );
}

class LocalNewsScreen extends StatelessWidget {
  const LocalNewsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('Nagercoil Today', 'இன்றைய நாகர்கோவில்'))),
        body: FutureBuilder<List<NewsSummary>>(
          future: ApiClient.instance.getNews(),
          builder: (context, snapshot) {
            final cards = snapshot.hasData
                ? snapshot.data!
                    .map((item) => _NewsCard(item.category, item.title,
                        item.summary, Iconsax.note_1))
                    .toList()
                : const <Widget>[];
            if (cards.isEmpty) {
              return ListView(children: [
                EmptyNote(
                    icon: Icons.newspaper_rounded,
                    title: tr('Read today’s local news', 'இன்றைய உள்ளூர் செய்திகளைப் படிக்க'),
                    body: tr('These open real news about Kanniyakumari from newspapers and the district office.', 'இவை செய்தித்தாள்களிலும் மாவட்ட அலுவலகத்திலும் உள்ள கன்னியாகுமரி செய்திகளைத் திறக்கும்.'),
                    actions: [
                      ('Latest news', () => openLink(
                          'https://news.google.com/search?q=Kanniyakumari%20district&hl=en-IN&gl=IN&ceid=IN%3Aen')),
                      ('தமிழ் செய்திகள்', () => openLink(
                          'https://news.google.com/search?q=கன்னியாகுமரி&hl=ta&gl=IN&ceid=IN%3Ata')),
                      ('District office', () => openLink('https://kanniyakumari.nic.in/')),
                    ]),
              ]);
            }
            return ListView(padding: const EdgeInsets.all(12), children: cards);
          },
        ),
      );
}

class _NewsCard extends StatelessWidget {
  final String category, title, summary;
  final IconData icon;
  const _NewsCard(this.category, this.title, this.summary, this.icon);
  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                    color: paint(Color(0xFFE6F0EB)),
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: fore(green), size: 30)),
            const SizedBox(width: 11),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(category.toUpperCase(),
                      style: TextStyle(
                          color: fore(green),
                          fontSize: 10,
                          fontWeight: FontWeight.w900)),
                  const SizedBox(height: 3),
                  Text(title,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(summary,
                      style: TextStyle(
                          fontSize: 11, color: fore(Colors.black54), height: 1.3)),
                ])),
          ]),
        ),
      );
}






class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            titleSpacing: 12,
            title: Container(
                height: 38,
                decoration: BoxDecoration(
                    color: paint(Color(0xFFF1F1F1)),
                    borderRadius: BorderRadius.circular(10)),
                child: TextField(
                    decoration: InputDecoration(
                        prefixIcon: Icon(Icons.search, color: fore(Colors.black54)),
                        hintText: tr('Search Kanyakumari', 'கன்னியாகுமரியில் தேடு'),
                        hintStyle: TextStyle(fontSize: 14),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 9))))),
        body: CustomScrollView(slivers: [
          SliverToBoxAdapter(
              child: SizedBox(
                  height: 44,
                  child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 5),
                      children: const [
                        ExploreChip('For you'),
                        ExploreChip('Tourism'),
                        ExploreChip('Services'),
                        ExploreChip('Food'),
                        ExploreChip('Civic'),
                        ExploreChip('Jobs'),
                        ExploreChip('Events')
                      ]))),
          SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3, mainAxisSpacing: 2, crossAxisSpacing: 2),
            delegate: SliverChildListDelegate(const [
              ExploreMediaTile('SUNRISE', Icons.wb_sunny_outlined,
                  [Color(0xFFF08A5D), Color(0xFF8C5B8D)],
                  assetPath: 'assets/images/kanyakumari-sunrise.jpg'),
              ExploreMediaTile('LOCAL FOOD', Icons.restaurant_outlined,
                  [Color(0xFFB85C38), Color(0xFFF1A65A)]),
              ExploreMediaTile('THIRPARAPPU', Icons.waterfall_chart_outlined,
                  [Color(0xFF176B87), Color(0xFF64CCC5)]),
              ExploreMediaTile('SERVICE', Icons.handyman_outlined,
                  [Color(0xFF5D4037), Color(0xFFA1887F)]),
              ExploreMediaTile('VIVEKANANDA', Icons.temple_hindu_outlined,
                  [Color(0xFF1B4965), Color(0xFF5FA8D3)],
                  assetPath: 'assets/images/vivekananda-rock.jpg'),
              ExploreMediaTile('JOBS', Icons.work_outline,
                  [Color(0xFF355070), Color(0xFF6D597A)]),
              ExploreMediaTile('MUTTOM', Icons.waves_outlined,
                  [Color(0xFF006D77), Color(0xFF83C5BE)],
                  assetPath: 'assets/images/muttom-lighthouse.jpg'),
              ExploreMediaTile('EVENTS', Icons.celebration_outlined,
                  [Color(0xFF9D4EDD), Color(0xFFFF6D00)]),
              ExploreMediaTile('CIVIC', Icons.campaign_outlined,
                  [Color(0xFF164B3A), Color(0xFF57A773)]),
              ExploreMediaTile('PALACE', Icons.account_balance_outlined,
                  [Color(0xFF6F4E37), Color(0xFFC19A6B)]),
              ExploreMediaTile('CREATORS', Icons.videocam_outlined,
                  [Color(0xFF7B2CBF), Color(0xFFE85D75)]),
              ExploreMediaTile('MARKET', Icons.storefront_outlined,
                  [Color(0xFF2A9D8F), Color(0xFFE9C46A)]),
            ]),
          ),
        ]),
      );
}

class ExploreChip extends StatelessWidget {
  final String label;
  const ExploreChip(this.label, {super.key});
  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
          border: Border.all(color: paint(Color(0xFFDDDDDD))),
          borderRadius: BorderRadius.circular(9)),
      child: Text(label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)));
}

class ExploreMediaTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Color> colors;
  final String? assetPath;
  const ExploreMediaTile(this.title, this.icon, this.colors,
      {super.key, this.assetPath});
  @override
  Widget build(BuildContext context) => Container(
      decoration: assetPath == null
          ? BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: colors))
          : null,
      child: Stack(fit: StackFit.expand, children: [
        if (assetPath != null) Image.asset(assetPath!, fit: BoxFit.cover),
        if (assetPath != null)
          const DecoratedBox(
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0xA6000000)]))),
        if (assetPath == null)
          Icon(icon, size: 58, color: Colors.white.withValues(alpha: .18)),
        Positioned(
            left: 8,
            right: 5,
            bottom: 8,
            child: Text(title,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    shadows: [Shadow(blurRadius: 5, color: Colors.black38)]))),
        const Positioned(
            right: 6,
            top: 6,
            child:
                Icon(Icons.collections_outlined, size: 15, color: Colors.white))
      ]));
}

class KumariPlace {
  final String id;
  final String name;
  final String area;
  final String category;
  final String description;
  final String rating;
  final String reviews;
  final String price;
  final IconData icon;
  final String? assetPath;
  final double x;
  final double y;
  final LatLng? point;
  final String? address;
  final String? phone;
  final String? website;
  final String? hours;
  final String? videoUrl;
  final Photo? photo;

  const KumariPlace({
    required this.id,
    required this.name,
    required this.area,
    required this.category,
    required this.description,
    required this.rating,
    required this.reviews,
    required this.price,
    required this.icon,
    required this.x,
    required this.y,
    this.assetPath,
    this.point,
    this.address,
    this.phone,
    this.website,
    this.hours,
    this.videoUrl,
    this.photo,
  });

  /// Builds a place that exists only on the server (imported or community-added).
  factory KumariPlace.fromRemote(PlaceSummary remote) {
    final lat = remote.latitude ?? 8.1833;
    final lng = remote.longitude ?? 77.4119;
    return KumariPlace(
      id: remote.id,
      name: remote.name,
      area: remote.locality,
      category: remote.category,
      description: remote.summary,
      rating: remote.rating > 0 ? remote.rating.toStringAsFixed(1) : '',
      reviews: remote.reviewCount.toString(),
      price: remote.priceRange,
      icon: placeCategoryIcon(remote.category),
      x: ((lng - 77.2) / 0.4).clamp(0.05, 0.95).toDouble(),
      y: (1 - (lat - 8.0) / 0.45).clamp(0.05, 0.95).toDouble(),
      point: LatLng(lat, lng),
      address: remote.address,
      phone: remote.phone,
      website: remote.website,
      hours: remote.hours,
      videoUrl: remote.videoUrl,
    );
  }

  KumariPlace merge(PlaceSummary remote) => KumariPlace(
        id: remote.id,
        name: remote.name,
        area: remote.locality,
        category: remote.category,
        description: remote.summary,
        rating: remote.rating > 0 ? remote.rating.toStringAsFixed(1) : '',
        reviews: remote.reviewCount >= 1000
            ? '${(remote.reviewCount / 1000).toStringAsFixed(1)}K'
            : remote.reviewCount.toString(),
        price: remote.priceRange,
        icon: icon,
        x: x,
        y: y,
        assetPath: assetPath,
        point: remote.latitude != null && remote.longitude != null
            ? LatLng(remote.latitude!, remote.longitude!)
            : point,
        address: remote.address,
        phone: remote.phone,
        website: remote.website,
        hours: remote.hours,
        videoUrl: remote.videoUrl,
        photo: photo,
      );

  LatLng get mapPoint => point ?? switch (id) {
        'l1' => const LatLng(8.0780, 77.5551),
        'l2' => const LatLng(8.1235, 77.3204),
        'l3' => const LatLng(8.3921, 77.2594),
        'l4' => const LatLng(8.0851, 77.5485),
        'l5' => const LatLng(8.1833, 77.4119),
        'l6' => const LatLng(8.1910, 77.4180),
        'l7' => const LatLng(8.2041, 77.3047),
        'l8' => const LatLng(8.1786, 77.4302),
        'l9' => const LatLng(8.1761, 77.4210),
        'l10' => const LatLng(8.1809, 77.4075),
        'l11' => const LatLng(8.2001, 77.4298),
        _ => const LatLng(8.1833, 77.4119),
      };
}

IconData placeCategoryIcon(String category) => switch (category) {
      'Places' => Icons.place_outlined,
      'Shops' => Icons.storefront_outlined,
      'Markets' => Icons.shopping_cart_outlined,
      'Schools' => Icons.school_outlined,
      'Colleges' => Icons.account_balance_outlined,
      'Hospitals' => Icons.local_hospital_outlined,
      'Offices' => Icons.apartment_outlined,
      'Restaurants' => Icons.restaurant_outlined,
      'Banks' => Icons.account_balance_wallet_outlined,
      'Worship' => Icons.temple_hindu_outlined,
      'Transport' => Icons.directions_bus_outlined,
      'Hotels' => Icons.hotel_outlined,
      _ => Icons.home_outlined,
    };

KumariPlace _realPlace(String id, String name, String area, String category,
        String description, double lat, double lng,
        {String phone = '', Photo? photo}) =>
    KumariPlace(
        id: id,
        name: name,
        area: area,
        category: category,
        description: description,
        rating: '',
        reviews: '',
        price: '',
        icon: placeCategoryIcon(category),
        x: ((lng - 77.2) / 0.4).clamp(0.05, 0.95).toDouble(),
        y: (1 - (lat - 8.0) / 0.45).clamp(0.05, 0.95).toDouble(),
        point: LatLng(lat, lng),
        phone: phone.isEmpty ? null : phone,
        photo: photo);

const _listingCategories = {
  'hotel': 'Hotels',
  'hospital': 'Hospitals',
  'food': 'Restaurants',
  'police': 'Offices',
};

/// Built-in places: tourist spots, shops and services from OpenStreetMap.
final kumariPlaces = <KumariPlace>[
  for (final s in tourSpots)
    _realPlace(s.id, s.name, s.area, 'Places', s.blurb, s.lat, s.lng,
        photo: spotPhotos[s.id]?.first),
  for (final s in shops)
    _realPlace('shop-${s.name}', s.name, s.area,
        s.kind == 'market' ? 'Markets' : 'Shops', s.area, s.lat, s.lng),
  for (final l in listings)
    if (_listingCategories[l.cat] != null)
      _realPlace('${l.cat}-${l.name}', l.name, 'Kanniyakumari district',
          _listingCategories[l.cat]!, '', l.lat, l.lng, phone: l.phone),
  ..._campuses,
];

const _campuses = [
  KumariPlace(
      id: 'l8',
      name: 'S.L.B. Government School',
      area: 'Nagercoil',
      category: 'Schools',
      description:
          'Established government higher secondary school in central Nagercoil.',
      rating: '',
      reviews: '',
      price: '',
      icon: Icons.school_outlined,
      x: .48,
      y: .61),
  KumariPlace(
      id: 'l9',
      name: 'St. Joseph Convent School',
      area: 'Nagercoil',
      category: 'Schools',
      description:
          'Well-known local school with academics and extracurricular activities.',
      rating: '',
      reviews: '',
      price: '',
      icon: Icons.school_outlined,
      x: .31,
      y: .67),
  KumariPlace(
      id: 'l10',
      name: 'Scott Christian College',
      area: 'Nagercoil',
      category: 'Colleges',
      description:
          'Historic autonomous college offering arts, science and research programmes.',
      rating: '',
      reviews: '',
      price: '',
      icon: Icons.account_balance_outlined,
      x: .39,
      y: .53),
  KumariPlace(
      id: 'l11',
      name: 'Pioneer Kumaraswamy College',
      area: 'Nagercoil',
      category: 'Colleges',
      description:
          'Local higher-education campus with undergraduate programmes.',
      rating: '',
      reviews: '',
      price: '',
      icon: Icons.account_balance_outlined,
      x: .57,
      y: .46),
];

class ServicesScreen extends StatefulWidget {
  /// Which kind of worker to show first: 0 is all.
  final int start;
  const ServicesScreen({super.key, this.start = 0});
  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  final search = TextEditingController();
  late int selected = widget.start;
  bool loading = true;
  final categories = const [
    'All',
    'Electrician',
    'Plumber',
    'Cleaning',
    'AC repair',
    'Mechanic',
    'Carpenter',
    'Painter'
  ];
  List<ProviderSummary> providers = const [];

  @override
  void initState() {
    super.initState();
    search.addListener(_refreshView);
    _loadProviders();
  }

  void _refreshView() => setState(() {});

  Future<void> _loadProviders() async {
    setState(() => loading = true);
    try {
      final loaded = await ApiClient.instance.getProviders(
        category: selected == 0 ? null : categories[selected],
      );
      if (mounted) setState(() => providers = loaded);
    } on ApiException {
      // The empty note below explains there is nothing to show.
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  List<ProviderSummary> get visible {
    final query = search.text.trim().toLowerCase();
    return providers.where((item) {
      final categoryMatches = selected == 0 ||
          item.category
              .toLowerCase()
              .contains(categories[selected].toLowerCase());
      final textMatches = query.isEmpty ||
          item.name.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query) ||
          item.locality.toLowerCase().contains(query);
      return categoryMatches && textMatches;
    }).toList();
  }

  IconData _iconFor(String category) {
    final value = category.toLowerCase();
    if (value.contains('electric')) return Icons.electrical_services_outlined;
    if (value.contains('plumb')) return Icons.plumbing_outlined;
    if (value.contains('clean')) return Icons.cleaning_services_outlined;
    if (value.contains('ac')) return Icons.ac_unit_outlined;
    if (value.contains('mechanic')) return Icons.car_repair_outlined;
    return Icons.handyman_outlined;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('Kumari Help Network', 'குமரி உதவி வலையமைப்பு')),
                Text(tr('Local professionals', 'உள்ளூர் தொழிலாளர்கள்'),
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
              ]),
          actions: [
            TextButton.icon(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const MyBookingsScreen())),
                icon: const Icon(Iconsax.calendar_tick, size: 17),
                label: Text(tr('Bookings', 'முன்பதிவுகள்'), style: TextStyle(fontSize: 11))),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: RefreshIndicator(
              onRefresh: _loadProviders,
              child: ListView(padding: const EdgeInsets.all(14), children: [
                AuroraGlassSurface(
                  padding: const EdgeInsets.all(14),
                  child: Column(children: [
                    TextField(
                      controller: search,
                      decoration: InputDecoration(
                          prefixIcon: Icon(Iconsax.search_normal),
                          hintText: tr('Search electricians, plumbers, repairs…', 'மின்பணியாளர், குழாய் பணியாளர், பழுது தேடுங்கள்…')),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 38,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: categories.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 6),
                        itemBuilder: (_, i) => ChoiceChip(
                          label: Text(categories[i]),
                          selected: selected == i,
                          showCheckmark: false,
                          onSelected: (_) {
                            setState(() => selected = i);
                            _loadProviders();
                          },
                        ),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                      child: Text(tr('Available professionals', 'கிடைக்கும் தொழிலாளர்கள்'),
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w900))),
                  if (loading)
                    const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: 7),
                  Text(tr('${visible.length} results', '${visible.length} முடிவுகள்'),
                      style:
                          TextStyle(fontSize: 11, color: fore(Colors.black45))),
                ]),
                const SizedBox(height: 8),
                ...visible.map((provider) => _ProviderCard(
                      provider: provider,
                      icon: _iconFor(provider.category),
                    )),
                if (visible.isEmpty && !loading)
                  EmptyNote(
                      icon: Icons.handyman_rounded,
                      title: tr('No workers listed yet', 'தொழிலாளர்கள் இன்னும் பட்டியலில் இல்லை'),
                      body: tr('Electricians, plumbers and other workers will show here after they join and are checked. Until then, look for a shop nearby.', 'தொழிலாளர்கள் சேர்ந்து சரிபார்க்கப்பட்டதும் இங்கே தெரிவார்கள். அதுவரை அருகிலுள்ள கடையைப் பாருங்கள்.'),
                      actions: [
                        ('Find a shop', () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const LocalEconomyScreen()))),
                      ]),
              ]),
            ),
          ),
        ),
      );

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }
}

class _ProviderCard extends StatelessWidget {
  final ProviderSummary provider;
  final IconData icon;
  const _ProviderCard({required this.provider, required this.icon});
  @override
  Widget build(BuildContext context) => AuroraGlassSurface(
        margin: const EdgeInsets.only(bottom: 9),
        padding: EdgeInsets.zero,
        radius: 20,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => _ProviderBookingSheet(provider: provider)),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [Color(0xFF7C3AED), Color(0xFF4F8CFF)]),
                    borderRadius: BorderRadius.circular(17)),
                child: Icon(icon, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 11),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Row(children: [
                      Flexible(
                          child: Text(provider.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w900))),
                      if (provider.verified) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified, size: 14, color: auroraBlue),
                      ]
                    ]),
                    Text('${provider.category} · ${provider.locality}',
                        style: TextStyle(
                            fontSize: 11, color: fore(Colors.black54))),
                    const SizedBox(height: 6),
                    Wrap(spacing: 8, runSpacing: 3, children: [
                      Text(provider.rating == 0 ? 'New' : '${provider.rating} / 5',
                          style: TextStyle(
                              color: fore(Color(0xFFD97706)),
                              fontSize: 11,
                              fontWeight: FontWeight.w800)),
                      Text(tr('${provider.jobsCompleted} jobs', '${provider.jobsCompleted} வேலைகள்'),
                          style: const TextStyle(fontSize: 11)),
                      Text(provider.availability,
                          style: TextStyle(
                              color: fore(Color(0xFF059669)),
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ]),
                  ])),
              const SizedBox(width: 8),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(
                    provider.startingPrice == null
                        ? 'Quote'
                        : '₹${provider.startingPrice}+',
                    style: TextStyle(
                        color: fore(green),
                        fontSize: 12,
                        fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Icon(Icons.chevron_right, color: fore(Colors.black38)),
              ]),
            ]),
          ),
        ),
      );
}

class _ProviderBookingSheet extends StatefulWidget {
  final ProviderSummary provider;
  const _ProviderBookingSheet({required this.provider});
  @override
  State<_ProviderBookingSheet> createState() => _ProviderBookingSheetState();
}

class _ProviderBookingSheetState extends State<_ProviderBookingSheet> {
  final description = TextEditingController();
  final locality = TextEditingController(text: 'Nagercoil');
  bool sending = false;

  Future<void> _book() async {
    if (description.text.trim().length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr('Describe the work in at least 10 characters.', 'வேலையைக் குறைந்தது 10 எழுத்துகளில் விவரிக்கவும்.'))));
      return;
    }
    setState(() => sending = true);
    try {
      final booking = await ApiClient.instance.createBooking(
        providerId: widget.provider.id,
        serviceType: widget.provider.category,
        description: description.text,
        locality: locality.text,
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('Request sent · ${booking.providerName}', 'கோரிக்கை அனுப்பப்பட்டது · ${booking.providerName}'))));
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              20, 4, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleAvatar(
                  backgroundColor: Color(0x1F7C3AED),
                  child: Icon(Icons.handyman_outlined, color: fore(green))),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(widget.provider.name,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w900)),
                    Text(
                        '${widget.provider.category} · ${widget.provider.availability}',
                        style: TextStyle(
                            fontSize: 11.5, color: fore(Colors.black54))),
                  ])),
            ]),
            const SizedBox(height: 14),
            Text(widget.provider.description,
                style: const TextStyle(fontSize: 12, height: 1.4)),
            const SizedBox(height: 7),
            Text(tr('Service area: ${widget.provider.serviceArea}', 'சேவைப் பகுதி: ${widget.provider.serviceArea}'),
                style: TextStyle(fontSize: 11, color: fore(Colors.black54))),
            if (widget.provider.averageResponseMinutes != null)
              Text(
                  'Typical response: about ${widget.provider.averageResponseMinutes} minutes',
                  style: TextStyle(fontSize: 11, color: fore(Colors.black54))),
            const SizedBox(height: 16),
            TextField(
              controller: description,
              maxLines: 4,
              decoration: InputDecoration(
                  labelText: tr('What help do you need?', 'உங்களுக்கு என்ன உதவி வேண்டும்?'),
                  hintText: tr('Describe the problem and preferred timing', 'பிரச்சனையையும் விரும்பும் நேரத்தையும் எழுதுங்கள்')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: locality,
              decoration: InputDecoration(
                  labelText: tr('Service locality', 'சேவை வேண்டிய ஊர்'),
                  prefixIcon: Icon(Iconsax.location)),
            ),
            const SizedBox(height: 14),
            Text(
                tr('Your contact details are shared only after you submit this request. Price is confirmed by the provider before work begins.', 'கோரிக்கை அனுப்பிய பிறகே உங்கள் தொடர்பு விவரம் பகிரப்படும். வேலை தொடங்கும் முன் தொழிலாளர் விலையை உறுதி செய்வார்.'),
                style: TextStyle(fontSize: 11, color: fore(Colors.black45))),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: sending ? null : _book,
                icon: sending
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send_outlined),
                label: Text(tr('Request this provider', 'இவரைக் கோரு')),
              ),
            ),
          ]),
        ),
      );

  @override
  void dispose() {
    description.dispose();
    locality.dispose();
    super.dispose();
  }
}

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});
  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  List<BookingSummary> bookings = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final loaded = await ApiClient.instance.getBookings();
      if (mounted) setState(() => bookings = loaded);
    } on ApiException catch (exception) {
      if (mounted) setState(() => error = exception.message);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _cancel(BookingSummary booking) => _move(booking, 'cancelled');

  /// A job booked with me, not one I booked.
  bool _isMyJob(BookingSummary b) => b.workerUserId != null && b.workerUserId == ApiClient.instance.currentUser?.id;

  Widget _bookingActions(BookingSummary b) {
    final job = _isMyJob(b);
    final open = b.status == 'confirmed' || b.status == 'in_progress';
    final other = job ? b.customerId : b.workerUserId;
    Widget act(String label, String status) => TextButton(onPressed: () => _move(b, status), child: Text(label));
    return Wrap(spacing: 8, children: [
      if (job && b.status == 'requested') ...[act('Accept', 'confirmed'), act('Decline', 'declined')],
      if (job && b.status == 'confirmed') act('Start work', 'in_progress'),
      if (job && b.status == 'in_progress') act('Mark done', 'completed'),
      if (!job && (b.status == 'requested' || b.status == 'confirmed'))
        TextButton.icon(onPressed: () => _cancel(b), icon: const Icon(Icons.close, size: 15), label: Text(tr('Cancel request', 'கோரிக்கையை ரத்து செய்'))),
      if (open && other != null && other.isNotEmpty)
        TextButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(other, job ? b.customerName : b.providerName))),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15),
            label: Text(tr('Message', 'செய்தி'))),
    ]);
  }

  Future<void> _move(BookingSummary booking, String status) async {
    try {
      final updated = await ApiClient.instance.setBookingStatus(booking.id, status);
      if (!mounted) return;
      setState(() {
        final index = bookings.indexWhere((item) => item.id == booking.id);
        if (index >= 0) bookings[index] = updated;
      });
    } on ApiException catch (exception) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(exception.message)));
      }
    }
  }

  Color _statusColor(String status) => switch (status) {
        'completed' => const Color(0xFF059669),
        'confirmed' || 'in_progress' => const Color(0xFF2563EB),
        'cancelled' || 'declined' => const Color(0xFFDC2626),
        _ => const Color(0xFFD97706),
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('My service bookings', 'என் சேவை முன்பதிவுகள்'))),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(tr('Book a worker', 'தொழிலாளரை முன்பதிவு செய்'), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16))),
                TextButton.icon(
                    onPressed: () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => const JoinWorkerScreen()));
                      if (mounted) await _load();
                    },
                    icon: const Icon(Icons.badge_outlined, size: 17),
                    label: Text(tr('Join as a worker', 'தொழிலாளராகச் சேர்'))),
              ]),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final (i, kind) in const [(1, 'Electrician'), (2, 'Plumber'), (3, 'Cleaning'), (4, 'AC repair'), (5, 'Mechanic'), (6, 'Carpenter'), (7, 'Painter'), (0, 'All workers')])
                  ActionChip(
                      label: Text(kind),
                      onPressed: () async {
                        await Navigator.push(context, MaterialPageRoute(builder: (_) => ServicesScreen(start: i)));
                        if (mounted) await _load();
                      }),
              ]),
            ]),
          ),
        ),
        body: RefreshIndicator(
          onRefresh: _load,
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : error != null
                  ? ListView(padding: const EdgeInsets.all(28), children: [
                      Icon(Icons.lock_outline, size: 42, color: fore(green)),
                      const SizedBox(height: 12),
                      Text(error!, textAlign: TextAlign.center),
                    ])
                  : bookings.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(28),
                          children: [
                              Icon(Iconsax.calendar_remove,
                                  size: 46, color: fore(green)),
                              SizedBox(height: 12),
                              Text(tr('No service bookings yet.', 'சேவை முன்பதிவுகள் இன்னும் இல்லை.'),
                                  textAlign: TextAlign.center),
                            ])
                      : ListView.builder(
                          padding: const EdgeInsets.all(14),
                          itemCount: bookings.length,
                          itemBuilder: (_, i) {
                            final booking = bookings[i];
                            final color = _statusColor(booking.status);
                            return AuroraGlassSurface(
                              margin: const EdgeInsets.only(bottom: 9),
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(children: [
                                      Expanded(
                                          child: Text(booking.providerName,
                                              style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight:
                                                      FontWeight.w900))),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                            color: color.withValues(alpha: .1),
                                            borderRadius:
                                                BorderRadius.circular(20)),
                                        child: Text(
                                            booking.status
                                                .replaceAll('_', ' ')
                                                .toUpperCase(),
                                            style: TextStyle(
                                                color: color,
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w900)),
                                      ),
                                    ]),
                                    const SizedBox(height: 4),
                                    Text(
                                        '${booking.serviceType} · ${booking.locality}',
                                        style: TextStyle(
                                            fontSize: 11,
                                            color: fore(Colors.black54))),
                                    const SizedBox(height: 8),
                                    Text(booking.description,
                                        style: const TextStyle(
                                            fontSize: 11.5, height: 1.35)),
                                    if (booking.quotedPrice != null) ...[
                                      const SizedBox(height: 7),
                                      Text(tr('Quote: ₹${booking.quotedPrice}', 'விலை: ₹${booking.quotedPrice}'),
                                          style: TextStyle(
                                              color: fore(green),
                                              fontWeight: FontWeight.w800)),
                                    ],
                                    if (_isMyJob(booking)) Text(tr('Job from ${booking.customerName}', '${booking.customerName} கேட்ட வேலை'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                                    _bookingActions(booking),
                                  ]),
                            );
                          },
                        ),
        ),
      );
}

class WorkScreen extends StatefulWidget {
  const WorkScreen({super.key});
  @override
  State<WorkScreen> createState() => _WorkScreenState();
}

class _WorkScreenState extends State<WorkScreen> {
  int selected = 0;
  final filters = const ['All', 'Jobs', 'Services', 'Part-time'];
  List<_WorkItem> listings = const [];

  @override
  void initState() {
    super.initState();
    _loadWork();
  }

  Future<void> _loadWork() async {
    try {
      final loaded = await ApiClient.instance.getWork();
      if (!mounted) return;
      setState(() {
        listings = loaded
            .map((item) => _WorkItem(
                item.title,
                item.company,
                item.category,
                item.locality,
                item.pay,
                item.category == 'Services'
                    ? Iconsax.setting_2
                    : Iconsax.briefcase,
                item.description,
                item.verified,
                item.phone,
                item.takesApplications ? item.id : ''))
            .toList();
      });
    } on ApiException {
      // The empty note below points to official job sites.
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = selected == 0
        ? listings
        : listings.where((item) => item.type == filters[selected]).toList();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: paint(Color(0x96FFFFFF)),
        surfaceTintColor: Colors.transparent,
        title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('Work in Nagercoil', 'நாகர்கோவிலில் வேலை'),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text(tr('Local jobs, services and flexible work', 'உள்ளூர் வேலைகளும் சேவைகளும்'),
                  style: TextStyle(fontSize: 11.5, color: fore(Colors.black54))),
            ]),
        actions: [
          IconButton(tooltip: tr('My posts', 'என் பதிவுகள்'), icon: const Icon(Icons.list_alt_rounded), onPressed: () async {
            if (await ensureSignedIn(context) && context.mounted) {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const MyListingsScreen()));
            }
          }),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () => postListing(context, job: true),
          icon: const Icon(Icons.add_rounded),
          label: Text(tr('Post a job', 'வேலையை அறிவி'))),
      body: ListView(padding: const EdgeInsets.only(bottom: 90), children: [
        SizedBox(
          height: 46,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            scrollDirection: Axis.horizontal,
            itemCount: filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, i) => ChoiceChip(
              label: Text(filters[i]),
              selected: selected == i,
              showCheckmark: false,
              onSelected: (_) => setState(() => selected = i),
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.fromLTRB(12, 4, 12, 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [deepGreen, green]),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Row(children: [
            CircleAvatar(
                backgroundColor: Colors.white24,
                foregroundColor: Colors.white,
                child: Icon(Icons.location_on_outlined)),
            SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(tr('Nagercoil opportunities', 'நாகர்கோவில் வாய்ப்புகள்'),
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w800)),
                  Text(tr('Jobs and part-time work near you', 'அருகிலுள்ள முழுநேர, பகுதிநேர வேலைகள்'),
                      style: TextStyle(color: Colors.white70, fontSize: 11)),
                ])),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(tr('${visible.length} opportunities', '${visible.length} வாய்ப்புகள்'),
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 4),
        if (visible.isEmpty)
          EmptyNote(
              icon: Icons.work_rounded,
              title: tr('No local jobs posted yet', 'உள்ளூர் வேலைகள் இன்னும் இல்லை'),
              body: tr('Until employers post here, use the official job sites.', 'முதலாளிகள் பதிவிடும் வரை அரசு வேலைவாய்ப்புத் தளங்களைப் பயன்படுத்துங்கள்.'),
              actions: [
                ('Tamil Nadu employment office',
                    () => openLink('https://www.tnvelaivaaippu.gov.in/')),
                ('National Career Service',
                    () => openLink('https://www.ncs.gov.in/')),
              ]),
        ...visible.map((item) => _WorkCard(item: item)),
        const SizedBox(height: 20),
      ]),
    );
  }
}

class _WorkItem {
  final String title, company, type, locality, pay;
  final IconData icon;
  final String description;
  final bool verified;
  final String phone;
  /// Set only for posts that take applications in the app.
  final String applyId;
  const _WorkItem(
      this.title, this.company, this.type, this.locality, this.pay, this.icon,
      [this.description = '', this.verified = false, this.phone = '', this.applyId = '']);
}

class _WorkCard extends StatelessWidget {
  final _WorkItem item;
  const _WorkCard({required this.item});
  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        elevation: 0,
        color: paint(Color(0xA8FFFFFF)),
        shape: RoundedRectangleBorder(
            side: BorderSide(color: paint(Color(0xBFFFFFFF)), width: 1.1),
            borderRadius: BorderRadius.circular(14)),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => showModalBottomSheet(
            context: context,
            showDragHandle: true,
            builder: (_) => Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                CircleAvatar(radius: 27, child: Icon(item.icon)),
                const SizedBox(height: 10),
                Text(tx(item.title),
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
                Text('${item.company} · ${item.locality}',
                    style:
                        TextStyle(color: fore(Colors.black54), fontSize: 12)),
                const SizedBox(height: 10),
                Text(item.pay,
                    style: TextStyle(
                        color: fore(green), fontWeight: FontWeight.w800)),
                if (item.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(item.description,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12)),
                ],
                if (item.phone.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                      onPressed: () => openLink('tel:${item.phone}'),
                      icon: const Icon(Icons.call_rounded),
                      label: Text(tr('Call ${item.phone}', '${item.phone} அழை'))),
                ],
                if (item.applyId.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                      onPressed: () => applyForJob(context, item.applyId, item.title),
                      icon: const Icon(Icons.send_rounded),
                      label: Text(tr('Apply in the app', 'செயலியில் விண்ணப்பி'))),
                ],
              ]),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              CircleAvatar(
                  radius: 23,
                  backgroundColor: paint(Color(0xFFE7F1EC)),
                  foregroundColor: green,
                  child: Icon(item.icon)),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(tx(item.title),
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w800)),
                    Text('${item.company} · ${item.locality}',
                        style: TextStyle(
                            fontSize: 11, color: fore(Colors.black54))),
                    const SizedBox(height: 5),
                    Text(item.pay,
                        style: TextStyle(
                            fontSize: 11.5,
                            color: fore(green),
                            fontWeight: FontWeight.w700)),
                  ])),
              Chip(
                  label: Text(item.type),
                  labelStyle: const TextStyle(fontSize: 10),
                  visualDensity: VisualDensity.compact),
            ]),
          ),
        ),
      );
}

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  int filter = 0;
  final filters = const [
    'Home',
    'Places',
    'Shops',
    'Markets',
    'Schools',
    'Colleges',
    'Hospitals',
    'Offices',
    'Restaurants',
    'Banks',
    'Worship',
    'Transport',
    'Hotels',
  ];
  List<KumariPlace> places = kumariPlaces;
  String query = '';

  @override
  void initState() {
    super.initState();
    _loadPlaces();
  }

  Future<void> _loadPlaces() async {
    try {
      final remote = await ApiClient.instance.getPlaces();
      if (!mounted) return;
      final fallbackById = {for (final place in kumariPlaces) place.id: place};
      setState(() {
        if (remote.isEmpty) return;
        final seen = {for (final item in remote) item.id};
        places = [
          for (final item in remote)
            fallbackById[item.id]?.merge(item) ?? KumariPlace.fromRemote(item),
          for (final place in kumariPlaces)
            if (!seen.contains(place.id)) place,
        ];
      });
    } on ApiException {
      // Bundled places stay available when the API is offline.
    }
  }

  List<KumariPlace> get visible {
    final Iterable<KumariPlace> base = filter == 0
        ? places
        : places.where((place) => place.category == filters[filter]);
    final term = query.trim().toLowerCase();
    if (term.isEmpty) return base.toList();
    return base
        .where((place) =>
            place.name.toLowerCase().contains(term) ||
            place.area.toLowerCase().contains(term) ||
            place.description.toLowerCase().contains(term))
        .toList();
  }

  Future<void> _openAdd() async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => const AddPlaceScreen()));
  }

  void openPlace(KumariPlace place) {
    final spot = tourSpots.where((s) => s.id == place.id).firstOrNull;
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => spot != null
                ? SpotDetailScreen(spot)
                : PlaceDetailScreen(place: place)));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 900) return _legacyBuild(context);
          return Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: paint(Color(0x9EFFFFFF)),
              foregroundColor: ink,
              title: Row(children: [
                Icon(Iconsax.map_1, color: pulse),
                SizedBox(width: 9),
                Text(tr('Kumari Guide', 'குமரி வழிகாட்டி'),
                    style: TextStyle(color: fore(ink), fontWeight: FontWeight.w900)),
              ]),
              actions: [
                SizedBox(
                  width: 260,
                  child: TextField(
                    onChanged: (value) => setState(() => query = value),
                    style: TextStyle(color: fore(ink)),
                    decoration: InputDecoration(
                        hintText: tr('Search places in Kumari', 'குமரியில் இடங்களைத் தேடு'),
                        hintStyle: TextStyle(color: fore(Colors.black45)),
                        prefixIcon:
                            Icon(Iconsax.search_normal, color: fore(Colors.black54)),
                        fillColor: paint(Color(0xA8FFFFFF))),
                  ),
                ),
                IconButton(
                    tooltip: tr('Add a place', 'ஓர் இடத்தைச் சேர்'),
                    onPressed: _openAdd,
                    icon: Icon(Icons.add_location_alt_outlined,
                        color: fore(ink))),
                const SizedBox(width: 14),
              ],
            ),
            body: Column(children: [
              Container(
                height: 52,
                color: paint(Color(0x73FFFFFF)),
                child: ListView.separated(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
                  scrollDirection: Axis.horizontal,
                  itemCount: filters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 7),
                  itemBuilder: (_, i) => ChoiceChip(
                    label: Text(filters[i]),
                    selected: filter == i,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => filter = i),
                  ),
                ),
              ),
              Expanded(
                child: Row(children: [
                  Expanded(
                    flex: 6,
                    child: Column(children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                        child: Row(children: [
                          Text(
                              filter == 0
                                  ? tr('Top places around you', 'உங்கள் அருகிலுள்ள சிறந்த இடங்கள்')
                                  : filters[filter],
                              style: TextStyle(
                                  color: fore(ink),
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900)),
                          const Spacer(),
                          Text(tr('${visible.length} results', '${visible.length} முடிவுகள்'),
                              style: TextStyle(
                                  color: fore(Colors.black45), fontSize: 11.5)),
                        ]),
                      ),
                      Expanded(
                        child: GridView.builder(
                          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 1.48,
                          ),
                          itemCount: visible.length,
                          itemBuilder: (_, i) => _MapGuideCard(
                              place: visible[i],
                              onTap: () => openPlace(visible[i])),
                        ),
                      ),
                    ]),
                  ),
                  Expanded(
                    flex: 5,
                    child: const bool.fromEnvironment('OFFLINE_MAP')
                        ? _DesktopMapCanvas(places: visible, onTap: openPlace)
                        : _LiveMapCanvas(places: visible, onTap: openPlace),
                  ),
                ]),
              ),
            ]),
          );
        },
      );

  Widget _legacyBuild(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('Explore Kumari', 'குமரியைச் சுற்றிப் பார்'),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text(tr('Places, shops & markets', 'இடங்கள், கடைகள், சந்தைகள்'),
                  style: TextStyle(fontSize: 11.5, color: fore(Colors.black54))),
            ],
          ),
        ),
        body: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    onChanged: (value) => setState(() => query = value),
                    decoration: InputDecoration(
                        hintText: tr('Search shops, schools, offices, places…', 'கடை, பள்ளி, அலுவலகம், இடம் தேடுங்கள்…'),
                        prefixIcon: Icon(Icons.search)),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                    tooltip: tr('Add a place', 'ஓர் இடத்தைச் சேர்'),
                    onPressed: _openAdd,
                    icon: const Icon(Icons.add_location_alt_outlined)),
              ]),
            ),
            SizedBox(
              height: 46,
              child: ListView.separated(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                scrollDirection: Axis.horizontal,
                itemCount: filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (_, i) => ChoiceChip(
                  avatar: Icon(placeCategoryIcon(filters[i]), size: 16),
                  label: Text(filters[i]),
                  selected: filter == i,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => filter = i),
                ),
              ),
            ),
            if (!const bool.fromEnvironment('OFFLINE_MAP'))
              SizedBox(
                height: 300,
                child: _LiveMapCanvas(places: visible, onTap: openPlace),
              ),
            if (const bool.fromEnvironment('OFFLINE_MAP'))
              Container(
                height: 300,
                margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: paint(Color(0xFFE9F1E7)),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: paint(Color(0xFFD6E2D2))),
                ),
                child: LayoutBuilder(builder: (_, constraints) {
                  return Stack(children: [
                    Positioned(
                        right: -38,
                        bottom: -20,
                        child: CircleAvatar(
                            radius: 112, backgroundColor: paint(Color(0xFFBCE1E8)))),
                    Positioned(
                      left: -20,
                      top: 135,
                      child: Transform.rotate(
                        angle: -.18,
                        child: Container(
                            width: constraints.maxWidth + 55,
                            height: 8,
                            color: paint(Colors.white.withValues(alpha: .9))),
                      ),
                    ),
                    Positioned(
                      left: 95,
                      top: -20,
                      child: Transform.rotate(
                        angle: .34,
                        child: Container(
                            width: 8,
                            height: 340,
                            color: paint(Colors.white.withValues(alpha: .85))),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      bottom: 10,
                      child: Row(children: [
                        Icon(Icons.waves, size: 15, color: fore(Color(0xFF32879A))),
                        SizedBox(width: 4),
                        Text(tr('INDIAN OCEAN', 'இந்தியப் பெருங்கடல்'),
                            style: TextStyle(
                                fontSize: 10,
                                color: fore(Color(0xFF32879A)),
                                fontWeight: FontWeight.w800)),
                      ]),
                    ),
                    ...visible.map((place) => Positioned(
                          left: place.x * (constraints.maxWidth - 54),
                          top: place.y * 240,
                          child: GestureDetector(
                            onTap: () => openPlace(place),
                            child: Column(children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: filter == 0 ? green : deepGreen,
                                  shape: BoxShape.circle,
                                  border:
                                      Border.all(color: paint(Colors.white), width: 3),
                                  boxShadow: const [
                                    BoxShadow(
                                        color: Colors.black26, blurRadius: 6)
                                  ],
                                ),
                                child: Icon(place.icon,
                                    size: 18, color: Colors.white),
                              ),
                              Container(
                                constraints: const BoxConstraints(maxWidth: 78),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 5, vertical: 2),
                                decoration: BoxDecoration(
                                    color: paint(Colors.white),
                                    borderRadius: BorderRadius.circular(5)),
                                child: Text(place.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700)),
                              )
                            ]),
                          ),
                        )),
                  ]);
                }),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(children: [
                Text(filter == 0 ? tr('Popular around you', 'அருகில் பிரபலமானவை') : filters[filter],
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800)),
                const Spacer(),
                Text(tr('${visible.length} results', '${visible.length} முடிவுகள்'),
                    style:
                        TextStyle(fontSize: 11.5, color: fore(Colors.black54))),
              ]),
            ),
            const SizedBox(height: 6),
            ...visible.take(150).map((place) =>
                _PlaceResultCard(place: place, onTap: () => openPlace(place))),
            if (visible.length > 150)
              Padding(
                padding: EdgeInsets.all(14),
                child: Text(tr('Showing the first 150. Search or pick a category to narrow down.', 'முதல் 150 காட்டப்படுகின்றன. தேடவும் அல்லது வகையைத் தேர்வு செய்யவும்.'),
                    style: TextStyle(fontSize: 12, color: fore(Colors.black54))),
              ),
            const SizedBox(height: 18),
          ],
        ),
      );
}

class _MapGuideCard extends StatelessWidget {
  final KumariPlace place;
  final VoidCallback onTap;
  const _MapGuideCard({required this.place, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFF1C2022),
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(fit: StackFit.expand, children: [
            if (place.photo != null)
              PhotoFill(place.photo, size: 500)
            else if (place.assetPath != null)
              Image.asset(place.assetPath!, fit: BoxFit.cover)
            else
              Container(
                  decoration: const BoxDecoration(
                      gradient: LinearGradient(
                          colors: [Color(0xFF32254C), Color(0xFF161A1D)])),
                  child: Icon(place.icon, color: Colors.white24, size: 70)),
            const DecoratedBox(
                decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xEE000000)]))),
            Positioned(
              top: 9,
              right: 9,
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: const BoxDecoration(
                    color: Colors.black54, shape: BoxShape.circle),
                child:
                    const Icon(Iconsax.bookmark, color: Colors.white, size: 15),
              ),
            ),
            Positioned(
              left: 11,
              right: 11,
              bottom: 10,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                              color: brand(green),
                              borderRadius: BorderRadius.circular(10)),
                          child: Text(place.category.toUpperCase(),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900))),
                      const Spacer(),
                      if (place.rating.isNotEmpty)
                        const Icon(Iconsax.star1, color: Colors.amber, size: 13),
                      Text(' ${place.rating}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800)),
                    ]),
                    const SizedBox(height: 5),
                    Text(place.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w900)),
                    Row(children: [
                      const Icon(Iconsax.location,
                          color: Colors.white60, size: 11),
                      const SizedBox(width: 3),
                      Text(
                          place.price.isEmpty
                              ? place.area
                              : '${place.area} · ${place.price}',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 10)),
                    ]),
                  ]),
            ),
          ]),
        ),
      );
}

class _LiveMapCanvas extends StatefulWidget {
  final List<KumariPlace> places;
  final ValueChanged<KumariPlace> onTap;
  const _LiveMapCanvas({required this.places, required this.onTap});
  @override
  State<_LiveMapCanvas> createState() => _LiveMapCanvasState();
}

class _LiveMapCanvasState extends State<_LiveMapCanvas> {
  final controller = MapController();
  LatLng? me;

  void zoom(double delta) {
    final camera = controller.camera;
    controller.move(camera.center, camera.zoom + delta);
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        FlutterMap(
          mapController: controller,
          options: const MapOptions(
            initialCenter: LatLng(8.1833, 77.4119),
            initialZoom: 10.5,
            minZoom: 7,
            maxZoom: 18,
          ),
          children: [
            ColorFiltered(
              colorFilter: const ColorFilter.matrix([
                .35,
                0,
                0,
                0,
                8,
                0,
                .38,
                0,
                0,
                10,
                0,
                0,
                .45,
                0,
                15,
                0,
                0,
                0,
                1,
                0,
              ]),
              child: TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'in.nammakumari.app',
              ),
            ),
            _PlacePins(places: widget.places, onTap: widget.onTap),
            if (me != null)
              MarkerLayer(markers: [
                Marker(
                    point: me!,
                    width: 24,
                    height: 24,
                    child: Semantics(
                      label: tr('You are here', 'நீங்கள் இங்கே'),
                      child: Container(
                          decoration: BoxDecoration(
                              color: const Color(0xFF2563EB),
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: paint(Colors.white), width: 4))),
                    )),
              ]),
            RichAttributionWidget(
              attributions: [
                TextSourceAttribution(
                  'OpenStreetMap contributors',
                  onTap: () => launchUrl(
                      Uri.parse('https://www.openstreetmap.org/copyright')),
                ),
              ],
            ),
          ],
        ),
        Positioned(
          right: 15,
          bottom: 18,
          child: Column(children: [
            _MapControl(
                icon: Iconsax.gps,
                onTap: () async {
                  final here = await findMe(context);
                  if (here == null || !mounted) return;
                  setState(() => me = here);
                  controller.move(here, 14);
                }),
            const SizedBox(height: 7),
            _MapControl(icon: Iconsax.add, onTap: () => zoom(1)),
            const SizedBox(height: 7),
            _MapControl(icon: Iconsax.minus, onTap: () => zoom(-1)),
          ]),
        ),
        Positioned(
          left: 16,
          top: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
                color: const Color(0xE6171A1C),
                borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              Icon(Iconsax.map_1, color: aqua, size: 15),
              SizedBox(width: 6),
              Text(tr('LIVE KUMARI MAP', 'குமரி வரைபடம்'),
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .8)),
            ]),
          ),
        ),
      ]);
}

/// Groups places that would overlap on screen at [zoom].
List<List<KumariPlace>> groupPlaces(List<KumariPlace> places, double zoom,
    {double gap = 52}) {
  final world = 256 * math.pow(2, zoom);
  final cells = <(int, int), List<(double, double, List<KumariPlace>)>>{};
  final groups = <List<KumariPlace>>[];
  for (final place in places) {
    final p = place.mapPoint;
    final sin = math.sin(p.latitude * math.pi / 180);
    final x = (p.longitude + 180) / 360 * world;
    final y =
        (.5 - math.log((1 + sin) / (1 - sin)) / (4 * math.pi)) * world;
    final cx = (x / gap).floor(), cy = (y / gap).floor();
    List<KumariPlace>? home;
    var nearest = gap * gap;
    for (var dx = -1; dx <= 1; dx++) {
      for (var dy = -1; dy <= 1; dy++) {
        for (final g in cells[(cx + dx, cy + dy)] ?? const []) {
          final d = (g.$1 - x) * (g.$1 - x) + (g.$2 - y) * (g.$2 - y);
          if (d < nearest) {
            nearest = d;
            home = g.$3;
          }
        }
      }
    }
    if (home != null) {
      home.add(place);
    } else {
      final group = [place];
      groups.add(group);
      cells.putIfAbsent((cx, cy), () => []).add((x, y, group));
    }
  }
  return groups;
}

class _PlacePins extends StatelessWidget {
  final List<KumariPlace> places;
  final ValueChanged<KumariPlace> onTap;
  const _PlacePins({required this.places, required this.onTap});

  void _openGroup(BuildContext context, MapController map, double zoom,
      List<KumariPlace> group) {
    final points = [for (final p in group) p.mapPoint];
    final spread = LatLngBounds.fromPoints(points);
    final tiny = (spread.north - spread.south).abs() < .0004 &&
        (spread.east - spread.west).abs() < .0004;
    if (zoom < 17 && !tiny) {
      map.move(spread.center, math.min(zoom + 2, 18));
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
          children: [
            for (final p in group)
              ListTile(
                  leading: Icon(p.icon, color: fore(green)),
                  title: Text(p.name,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('${p.category} · ${p.area}'),
                  onTap: () {
                    Navigator.pop(sheet);
                    onTap(p);
                  }),
          ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final zoom = MapCamera.of(context).zoom;
    final map = MapController.of(context);
    return MarkerLayer(markers: [
      // Half steps keep groups steady during a pinch.
      for (final group in groupPlaces(places, (zoom * 2).floor() / 2))
        Marker(
          point: group.first.mapPoint,
          width: group.length == 1 ? 44 : 50,
          height: group.length == 1 ? 44 : 50,
          child: Semantics(
            button: true,
            label: group.length == 1
                ? group.first.name
                : '${group.length} places',
            child: GestureDetector(
              onTap: () => group.length == 1
                  ? onTap(group.first)
                  : _openGroup(context, map, zoom, group),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: group.length == 1 ? green : brand(lime),
                    shape: BoxShape.circle,
                    border: Border.all(color: paint(Colors.white), width: 3)),
                child: group.length == 1
                    ? Icon(group.first.icon, color: Colors.white, size: 19)
                    : Text('${group.length}',
                        style: const TextStyle(
                            color: ink,
                            fontSize: 14,
                            fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        ),
    ]);
  }
}

class _DesktopMapCanvas extends StatelessWidget {
  final List<KumariPlace> places;
  final ValueChanged<KumariPlace> onTap;
  const _DesktopMapCanvas({required this.places, required this.onTap});
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFF252A2C),
          border: Border(left: BorderSide(color: Colors.white12)),
        ),
        child: LayoutBuilder(builder: (_, constraints) {
          return Stack(children: [
            const Positioned(
                right: -100,
                bottom: -80,
                child: CircleAvatar(
                    radius: 240, backgroundColor: Color(0xFF173642))),
            ...List.generate(7, (i) {
              return Positioned(
                left: -80.0,
                top: 65.0 + (i * 92),
                child: Transform.rotate(
                  angle: i.isEven ? -.18 : .12,
                  child: Container(
                      width: constraints.maxWidth + 170,
                      height: i == 3 ? 10 : 5,
                      color: const Color(0xFF545B5E)),
                ),
              );
            }),
            ...List.generate(5, (i) {
              return Positioned(
                left: 80.0 + (i * 105),
                top: -90,
                child: Transform.rotate(
                  angle: .22,
                  child: Container(
                      width: 5,
                      height: constraints.maxHeight + 180,
                      color: const Color(0xFF454C4F)),
                ),
              );
            }),
            Positioned(
                left: 18,
                top: 18,
                child: Text(tr('KANYAKUMARI DISTRICT', 'கன்னியாகுமரி மாவட்டம்'),
                    style: TextStyle(
                        color: Colors.white38,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5))),
            ...places.map((place) => Positioned(
                  left: place.x * (constraints.maxWidth - 60),
                  top: place.y * (constraints.maxHeight - 85),
                  child: GestureDetector(
                    onTap: () => onTap(place),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [pulse, green]),
                        shape: BoxShape.circle,
                        border: Border.all(color: paint(Colors.white), width: 3),
                        boxShadow: const [
                          BoxShadow(color: Colors.black45, blurRadius: 10)
                        ],
                      ),
                      child: Icon(place.icon, color: Colors.white, size: 18),
                    ),
                  ),
                )),
            Positioned(
              left: 16,
              bottom: 16,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                    color: const Color(0xDD171A1C),
                    borderRadius: BorderRadius.circular(10)),
                child: Row(children: [
                  Icon(Iconsax.map_1, color: aqua, size: 15),
                  SizedBox(width: 6),
                  Text(tr('Explore map', 'வரைபடத்தைப் பார்'),
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800)),
                ]),
              ),
            ),
          ]);
        }),
      );
}

class _MapControl extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _MapControl({required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: AuroraGlassSurface(
            radius: 13,
            blur: 18,
            padding: EdgeInsets.zero,
            tint: const Color(0x80171A1C),
            child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(icon, color: Colors.white, size: 19)),
          ),
        ),
      );
}

class _PlaceResultCard extends StatelessWidget {
  final KumariPlace place;
  final VoidCallback onTap;
  const _PlaceResultCard({required this.place, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 76,
                height: 68,
                child: place.photo != null
                    ? PhotoFill(place.photo, size: 330)
                    : place.assetPath == null
                    ? Container(
                        color: paint(Color(0xFFE3EFEA)),
                        child: Icon(place.icon, color: fore(green), size: 30))
                    : Image.asset(place.assetPath!, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(place.name,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w800)),
                    Text('${place.category} · ${place.area}',
                        style: TextStyle(
                            fontSize: 11, color: fore(Colors.black54))),
                    const SizedBox(height: 5),
                    Row(children: [
                      if (place.rating.isNotEmpty) ...[
                        const Icon(Icons.star, color: Colors.amber, size: 14),
                        Text(' ${place.rating} (${place.reviews})',
                            style: const TextStyle(fontSize: 11.5)),
                      ],
                      const SizedBox(width: 10),
                      Text(place.price,
                          style: TextStyle(
                              color: fore(green),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800)),
                    ])
                  ]),
            ),
            Icon(Icons.chevron_right, color: fore(Colors.black38)),
          ]),
        ),
      );
}

class PlaceDetailScreen extends StatelessWidget {
  final KumariPlace place;
  const PlaceDetailScreen({super.key, required this.place});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 230,
          pinned: true,
          foregroundColor: Colors.white,
          backgroundColor: deepGreen,
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(fit: StackFit.expand, children: [
              place.assetPath == null
                  ? Container(
                      decoration: const BoxDecoration(
                          gradient: LinearGradient(colors: [green, deepGreen])),
                      child: Icon(place.icon, size: 100, color: Colors.white24))
                  : Image.asset(place.assetPath!, fit: BoxFit.cover),
              const DecoratedBox(
                  decoration: BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.black12, Color(0xCC000000)]))),
              Positioned(
                  left: 16,
                  right: 16,
                  bottom: 18,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(place.name,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900)),
                        Text('${place.area} · ${place.category}',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12)),
                      ])),
            ]),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                if (place.rating.isNotEmpty)
                  _PlaceMetric(
                    Icons.star, place.rating, '${place.reviews} reviews'),
                if (place.price.isNotEmpty)
                  _PlaceMetric(
                    Icons.payments_outlined, place.price, 'Typical price'),
                _PlaceMetric(Icons.schedule, place.hours ?? tr('Hours not listed', 'நேரம் குறிப்பிடப்படவில்லை'),
                    'Opening hours'),
              ]),
              const SizedBox(height: 16),
              Text(place.description,
                  style: const TextStyle(fontSize: 12, height: 1.5)),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                    child: FilledButton.icon(
                        onPressed: () => launchUrl(
                            Uri.parse(
                                'https://www.google.com/maps/dir/?api=1&destination=${place.mapPoint.latitude},${place.mapPoint.longitude}'),
                            mode: LaunchMode.externalApplication),
                        icon: const Icon(Icons.directions_outlined),
                        label: Text(tr('Directions', 'வழி')))),
                const SizedBox(width: 8),
                Expanded(
                    child: SavePlaceButton(place.id)),
              ]),
              if (place.address != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(place.address!,
                      style: TextStyle(fontSize: 12, color: fore(Colors.black54))),
                ),
              Wrap(spacing: 8, runSpacing: 4, children: [
                if (place.phone != null)
                  TextButton.icon(
                      onPressed: () => launchUrl(Uri(
                          scheme: 'tel',
                          path: place.phone!.replaceAll(RegExp(r'[^0-9+]'), ''))),
                      icon: const Icon(Icons.call_outlined, size: 18),
                      label: Text(place.phone!)),
                if (place.website != null &&
                    place.website!.startsWith('https://'))
                  TextButton.icon(
                      onPressed: () => launchUrl(Uri.parse(place.website!),
                          mode: LaunchMode.externalApplication),
                      icon: const Icon(Icons.language, size: 18),
                      label: Text(tr('Website', 'இணையதளம்'))),
                if (place.videoUrl != null &&
                    place.videoUrl!.startsWith('https://'))
                  TextButton.icon(
                      onPressed: () => launchUrl(Uri.parse(place.videoUrl!),
                          mode: LaunchMode.externalApplication),
                      icon: const Icon(Icons.play_circle_outline, size: 18),
                      label: Text(tr('Watch video', 'காணொளி பார்'))),
              ]),
              const SizedBox(height: 20),
              _PlaceReviews(placeId: place.id),
            ]),
          ),
        )
      ]),
    );
  }
}

class _PlaceMetric extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _PlaceMetric(this.icon, this.value, this.label);
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Icon(icon, size: 19, color: fore(green)),
          const SizedBox(height: 4),
          Text(value,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, color: fore(Colors.black54))),
        ]),
      );
}

class _PlaceReviews extends StatefulWidget {
  final String placeId;
  const _PlaceReviews({required this.placeId});
  @override
  State<_PlaceReviews> createState() => _PlaceReviewsState();
}

class _PlaceReviewsState extends State<_PlaceReviews> {
  List<PlaceReviewSummary>? reviews;
  String? error;
  bool canReview = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await ApiClient.instance.getPlaceReviews(widget.placeId);
      if (!mounted) return;
      setState(() {
        reviews = items;
        error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        // Bundled sample places are not in the database, so they cannot be reviewed.
        canReview = e.statusCode != 404;
        reviews = e.statusCode == 404 ? const [] : null;
        error = e.statusCode == 404 ? null : e.message;
      });
    }
  }

  Future<void> _write() async {
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ReviewSheet(placeId: widget.placeId),
    );
    if (done == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = reviews;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
          child: Text(tr('Visitor reviews', 'பார்வையாளர் கருத்துகள்'),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        ),
        if (canReview)
          TextButton.icon(
              onPressed: _write,
              icon: const Icon(Icons.rate_review_outlined, size: 18),
              label: Text(tr('Write a review', 'கருத்து எழுது'))),
      ]),
      const SizedBox(height: 6),
      if (error != null)
        Text(error!, style: TextStyle(color: fore(Colors.black54)))
      else if (items == null)
        const Center(child: CircularProgressIndicator())
      else if (items.isEmpty)
        Text(
            canReview
                ? tr('No reviews yet. Be the first to share what you thought.', 'இன்னும் கருத்துகள் இல்லை. முதலில் நீங்கள் எழுதுங்கள்.')
                : tr('Reviews open once this place is added to the community directory.', 'இந்த இடம் சமூகப் பட்டியலில் சேர்ந்ததும் கருத்து எழுதலாம்.'),
            style: TextStyle(color: fore(Colors.black54)))
      else
        for (final r in items)
          _ReviewCard(
              name: r.authorName,
              rating: r.rating.toStringAsFixed(1),
              review: r.body),
    ]);
  }
}

class _ReviewSheet extends StatefulWidget {
  final String placeId;
  const _ReviewSheet({required this.placeId});
  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  int stars = 5;
  final body = TextEditingController();
  bool busy = false;
  String? error;

  @override
  void dispose() {
    body.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (body.text.trim().length < 3) {
      setState(() => error = 'Please write at least a few words.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ApiClient.instance
          .addPlaceReview(widget.placeId, stars.toDouble(), body.text);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            18, 4, 18, 18 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tr('Rate this place', 'இந்த இடத்தை மதிப்பிடு'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: '$i of 5',
                onPressed: () => setState(() => stars = i),
                icon: Icon(i <= stars ? Icons.star_rounded : Icons.star_border_rounded,
                    color: Colors.amber, size: 34),
              ),
          ]),
          TextField(
            controller: body,
            maxLines: 3,
            maxLength: 1000,
            decoration:
                InputDecoration(hintText: tr('What was it like?', 'எப்படி இருந்தது?')),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(error!, style: const TextStyle(color: Colors.red)),
            ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
                onPressed: busy ? null : _submit,
                child: Text(busy ? 'Posting…' : 'Post review')),
          ),
        ]),
      );
}

class _ReviewCard extends StatelessWidget {
  final String name;
  final String rating;
  final String review;
  const _ReviewCard(
      {required this.name, required this.rating, required this.review});
  @override
  Widget build(BuildContext context) => AuroraGlassSurface(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(11),
        radius: 15,
        blur: 16,
        tint: const Color(0x9EFFFFFF),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(
                radius: 13, child: Text(name.isEmpty ? '?' : name[0])),
            const SizedBox(width: 8),
            Text(name,
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            const Spacer(),
            const Icon(Icons.star, size: 13, color: Colors.amber),
            Text(rating, style: const TextStyle(fontSize: 11.5)),
          ]),
          const SizedBox(height: 7),
          Text(review, style: const TextStyle(fontSize: 11.5, height: 1.4)),
        ]),
      );
}

class ServiceCard extends StatelessWidget {
  final String name, type, place, rating, price;
  const ServiceCard({
    super.key,
    required this.name,
    required this.type,
    required this.place,
    required this.rating,
    required this.price,
  });
  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.all(12),
          leading: CircleAvatar(
            radius: 25,
            backgroundColor: paint(Color(0xFFF3E9DF)),
            foregroundColor: Colors.brown,
            child: Icon(Icons.handyman),
          ),
          title: Row(
            children: [
              Flexible(
                child: Text(
                  name,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.verified, color: Colors.brown, size: 14),
            ],
          ),
          subtitle: Text(
            '$type · $place\n$rating / 5 · $price',
            style: const TextStyle(fontSize: 11.5, height: 1.6),
          ),
          trailing: const Icon(Icons.chevron_right),
        ),
      );
}

class PlaceCard extends StatelessWidget {
  final String name, category, distance;
  const PlaceCard({
    super.key,
    required this.name,
    required this.category,
    required this.distance,
  });
  @override
  Widget build(BuildContext context) => Card(
        child: SizedBox(
          height: 106,
          child: Row(
            children: [
              Container(
                width: 105,
                decoration: BoxDecoration(
                  color: paint(Color(0xFFE3F0ED)),
                  borderRadius:
                      BorderRadius.horizontal(left: Radius.circular(18)),
                ),
                child: Center(
                  child: Icon(Icons.landscape, size: 38, color: fore(green)),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        category,
                        style:
                            TextStyle(fontSize: 11, color: fore(Colors.black54)),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        distance,
                        style: TextStyle(
                          fontSize: 11,
                          color: fore(green),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}



class ReelsScreen extends StatefulWidget {
  final bool embedded;
  const ReelsScreen({super.key, this.embedded = false});
  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  int selected = 0;
  static const filters = ['All', 'Popular', 'Hidden'];

  @override
  Widget build(BuildContext context) {
    final visible = [
      for (final spot in tourSpots)
        if ((spotPhotos[spot.id]?.isNotEmpty ?? false) &&
            (selected == 0 || spot.hidden == (selected == 2)))
          ReelItem(key: ValueKey(spot.id), spot: spot, photo: spotPhotos[spot.id]!.first)
    ];
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: PageView(
                key: ValueKey(selected),
                scrollDirection: Axis.vertical,
                children: visible),
          ),
        ),
        SafeArea(
          child: Column(children: [
            Row(children: [
              if (!widget.embedded)
                IconButton(
                    tooltip: tr('Back', 'பின்செல்'),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back,
                        color: Colors.white, size: 28))
              else
                const SizedBox(width: 12),
              Expanded(
                  child: Text(tr('Kumari in photos', 'படங்களில் குமரி'),
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900))),
              IconButton(
                  tooltip: tr('Share a photo', 'படம் பகிர்'),
                  onPressed: () => openSharePhoto(context),
                  icon: const Icon(Icons.camera_alt_outlined,
                      color: Colors.white, size: 27)),
            ]),
            Wrap(spacing: 6, children: [
              for (var i = 0; i < filters.length; i++)
                ChoiceChip(
                  label: Text(filters[i]),
                  selected: selected == i,
                  showCheckmark: false,
                  selectedColor: Colors.white,
                  backgroundColor: Colors.black54,
                  side: const BorderSide(color: Colors.white38),
                  labelStyle: TextStyle(
                      fontSize: 13,
                      color: selected == i ? fore(Colors.black) : Colors.white),
                  onSelected: (_) => setState(() => selected = i),
                ),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class ReelItem extends StatelessWidget {
  final TourSpot spot;
  final Photo photo;
  const ReelItem({super.key, required this.spot, required this.photo});

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        PhotoFill(photo, size: 1280, preview: true),
        const DecoratedBox(
            decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0, .25, .5, 1],
                    colors: [
              Color(0xA6000000),
              Colors.transparent,
              Colors.transparent,
              Color(0xE6000000)
            ]))),
        Positioned(
          left: 18,
          right: 18,
          bottom: 110,
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(spot.name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        height: 1.15,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(spot.blurb,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 14.5, height: 1.4)),
                const SizedBox(height: 14),
                FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: brand(lime), foregroundColor: ink),
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => SpotDetailScreen(spot))),
                    icon: const Icon(Icons.location_on_rounded, size: 18),
                    label: Text(tr('See this place', 'இந்த இடத்தைப் பார்'))),
                const SizedBox(height: 10),
                Text(tr('Photo: ${photo.credit}', 'படம்: ${photo.credit}'),
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
        ),
      ]);
}




class MessageTile extends StatelessWidget {
  final String name, message, time;
  final bool unread;
  const MessageTile(
    this.name,
    this.message,
    this.time,
    this.unread, {
    super.key,
  });
  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.all(12),
          leading: CircleAvatar(
            backgroundColor: paint(Color(0xFFE4F1EC)),
            child: Text(
              name[0],
              style: TextStyle(color: fore(green), fontWeight: FontWeight.bold),
            ),
          ),
          title: Text(
            name,
            style: TextStyle(
              fontSize: 12,
              fontWeight: unread ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
          subtitle: Text(
            message,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11.5),
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(time, style: const TextStyle(fontSize: 10)),
              if (unread)
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: brand(green),
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      );
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  const _Action({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(vertical: 5),
        leading: CircleAvatar(
          backgroundColor: paint(Color(0xFFE2F2EC)),
          foregroundColor: fore(green),
          child: Icon(icon),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11.5)),
        trailing: const Icon(Icons.chevron_right),
      );
}
