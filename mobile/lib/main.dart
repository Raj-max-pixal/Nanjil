import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax/iconsax.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'add_place_screen.dart';
import 'core/api_client.dart';
import 'city_guide.dart';
import 'city_prefs.dart';
import 'day_planner.dart';
import 'helplines_screen.dart';
import 'join_city_screen.dart';
import 'tourism_screen.dart';
import 'ui/auth_prompt.dart';
import 'ui/gen_z.dart';

void main() => runApp(const NammaKumariApp());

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
const walkUrl = 'https://namma-kumari-web-2kf8.onrender.com/walk/index.html?lat=8.1777&lng=77.4344';

class NammaKumariApp extends StatelessWidget {
  const NammaKumariApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Namma Kumari',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: green,
            primary: green,
            secondary: pulse,
            tertiary: aqua,
            surface: const Color(0xFFFFFBFF),
            onSurface: ink,
          ),
          scaffoldBackgroundColor: Colors.transparent,
          useMaterial3: true,
          visualDensity: VisualDensity.compact,
          textTheme: GoogleFonts.plusJakartaSansTextTheme(
              ThemeData(brightness: Brightness.light).textTheme),
          pageTransitionsTheme: const PageTransitionsTheme(builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
            TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
          }),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xD9FFFFFF),
            surfaceTintColor: Colors.transparent,
            foregroundColor: ink,
            elevation: 0,
            scrolledUnderElevation: 0,
            titleTextStyle: TextStyle(
                color: ink,
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: -.6),
          ),
          cardTheme: const CardThemeData(
            elevation: 0,
            color: Colors.white,
            surfaceTintColor: Colors.transparent,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(24)),
              side: BorderSide(color: Color(0xFFEBE5F5), width: 1),
            ),
          ),
          inputDecorationTheme: const InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            isDense: true,
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(18)),
              borderSide: BorderSide(color: Color(0xFFE5DEF2)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(18)),
              borderSide: BorderSide(color: Color(0xFFE5DEF2)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(18)),
              borderSide: BorderSide(color: ink, width: 1.6),
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: ink,
              foregroundColor: lime,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 22),
              elevation: 0,
              textStyle: const TextStyle(
                  fontWeight: FontWeight.w800, fontSize: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: green,
              textStyle: const TextStyle(
                  fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: ink,
              backgroundColor: Colors.white,
              minimumSize: const Size(48, 48),
              textStyle: const TextStyle(
                  fontWeight: FontWeight.w800, fontSize: 14),
              side: const BorderSide(color: ink, width: 1.4),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
            ),
          ),
          chipTheme: const ChipThemeData(
            backgroundColor: Color(0xFFF1ECFA),
            selectedColor: ink,
            side: BorderSide.none,
            labelStyle: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: Color(0xFF4B4458)),
            secondaryLabelStyle: TextStyle(
                color: lime, fontWeight: FontWeight.w800, fontSize: 12),
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            shape: StadiumBorder(),
          ),
          bottomNavigationBarTheme: const BottomNavigationBarThemeData(
            backgroundColor: Color(0xCCFFFFFF),
            selectedItemColor: green,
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
          bottomSheetTheme: const BottomSheetThemeData(
            backgroundColor: Color(0xE6FFFFFF),
            modalBackgroundColor: Color(0xE6FFFFFF),
            surfaceTintColor: Colors.transparent,
            showDragHandle: true,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(34))),
          ),
          dialogTheme: const DialogThemeData(
            backgroundColor: Color(0xEFFFFFFF),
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
            child: ReadingPrefs(child: AuroraAppBackdrop(child: child!)),
          );
        },
        home: const AuthGate(),
      );
}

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
    final effectiveTint =
        highContrast ? Color.alphaBlend(const Color(0xD9FFFFFF), tint) : tint;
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
                  Color.alphaBlend(const Color(0x26FFFFFF), effectiveTint),
                  effectiveTint.withValues(
                      alpha: effectiveTint.a * (highContrast ? .96 : .72)),
                ],
              ),
              border: Border.all(color: const Color(0xBFFFFFFF), width: 1.1),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x164C1D95),
                    blurRadius: 24,
                    offset: Offset(0, 10)),
                BoxShadow(
                    color: Color(0x66FFFFFF),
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
                              widget.onPressed == null ? Colors.black26 : ink,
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

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) {
    if (Uri.base.queryParameters.containsKey('preview')) {
      return const AppShell();
    }
    return FutureBuilder<bool>(
      future: ApiClient.instance.restoreSession(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
              body: Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircleAvatar(
                radius: 31,
                backgroundColor: green,
                child: Text('ந',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w900))),
            SizedBox(height: 16),
            CircularProgressIndicator(strokeWidth: 2),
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
  final fullName = TextEditingController();
  final locality = TextEditingController(text: 'Nagercoil');

  Future<void> submit({bool demo = false}) async {
    setState(() => loading = true);
    try {
      if (demo) {
        await ApiClient.instance.login('maria', 'Citizen@123');
      } else if (registerMode) {
        await ApiClient.instance.register(
          username: username.text,
          fullName: fullName.text,
          password: password.text,
          locality: locality.text,
        );
      } else {
        await ApiClient.instance.login(username.text, password.text);
      }
      if (!mounted) return;
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const AppShell()));
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(fit: StackFit.expand, children: [
          Image.asset('assets/images/kanyakumari-sunrise.png',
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
                    const Text('நம்ம குமரி',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            shadows: [
                              Shadow(blurRadius: 12, color: Colors.black45)
                            ])),
                    const Text('NAMMA KUMARI',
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
                                  ? 'Join your district'
                                  : 'Welcome back',
                              style: const TextStyle(
                                  fontSize: 19, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 5),
                          Text(
                              registerMode
                                  ? 'Create your citizen profile'
                                  : 'People, places and progress—together.',
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.black54)),
                          const SizedBox(height: 12),
                          if (registerMode) ...[
                            TextField(
                                controller: fullName,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                    prefixIcon: Icon(Icons.person_outline),
                                    hintText: 'Full name')),
                            const SizedBox(height: 10),
                          ],
                          TextField(
                              controller: username,
                              autocorrect: false,
                              decoration: const InputDecoration(
                                  prefixIcon: Icon(Icons.alternate_email),
                                  hintText: 'Username')),
                          const SizedBox(height: 10),
                          TextField(
                              controller: password,
                              obscureText: hidePassword,
                              decoration: InputDecoration(
                                  prefixIcon: const Icon(Icons.lock_outline),
                                  hintText: 'Password',
                                  suffixIcon: IconButton(
                                      onPressed: () => setState(
                                          () => hidePassword = !hidePassword),
                                      icon: Icon(hidePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined)))),
                          if (registerMode) ...[
                            const SizedBox(height: 10),
                            TextField(
                                controller: locality,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                    prefixIcon:
                                        Icon(Icons.location_on_outlined),
                                    hintText: 'Locality')),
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
                                  ? 'Already have an account? Sign in'
                                  : 'New to Namma Kumari? Create account')),
                          if (!registerMode) ...[
                            const Row(children: [
                              Expanded(child: Divider()),
                              Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 10),
                                  child: Text('OR',
                                      style: TextStyle(
                                          fontSize: 11, color: Colors.black45))),
                              Expanded(child: Divider()),
                            ]),
                            TextButton.icon(
                                onPressed:
                                    loading ? null : () => submit(demo: true),
                                icon: const Icon(Icons.explore_outlined),
                                label: const Text('Enter with demo citizen')),
                            TextButton(
                                onPressed: loading
                                    ? null
                                    : () => Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) => const AppShell())),
                                child:
                                    const Text('Preview without connecting')),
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
        builder: (_) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Create',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                _Action(
                  icon: Icons.campaign_outlined,
                  title: 'Report a civic problem',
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
                  title: 'Share a community post',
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
                  title: 'Request a local service',
                  subtitle: 'Describe what you need and receive responses',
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
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.public_rounded, color: lime, size: 20),
                SizedBox(width: 8),
                Text('People of Kumari · 3D',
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
              const Text('People of Kumari',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      letterSpacing: -.5,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              const Text(
                  'Fly over the district in 3D, walk the streets and meet the people who live here.',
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
        const _KumariLogo(size: 46),
        const SizedBox(height: 18),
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
                    dark ? const Color(0x8F101016) : const Color(0xAFFFFFFF)),
          ),
        ),
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 14,
        title: title == null
            ? Text('Namma Kumari',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                    color: dark ? Colors.white : Colors.black))
            : Text(title!,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: dark ? Colors.white : Colors.black)),
        actions: [
          if (title == null)
            IconButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ReelsScreen()),
              ),
              icon: const Icon(Icons.smart_display_outlined, size: 27),
            ),
          if (title == null)
            IconButton(
                onPressed: () {},
                icon: const Icon(Icons.favorite_border, size: 27)),
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MessagesScreen()),
            ),
            icon: const Badge(
                smallSize: 7, child: Icon(Icons.send_outlined, size: 26)),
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
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final desktop = constraints.maxWidth >= 1050;
            final tablet = constraints.maxWidth >= 720;
            return Row(children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {},
                  child: CustomScrollView(slivers: [
                    SliverToBoxAdapter(child: _GenZTopBar(compact: !desktop)),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                          tablet ? 16 : 10, 4, tablet ? 16 : 10, 28),
                      sliver: SliverToBoxAdapter(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1280),
                            child: Column(children: [
                              _AnimatedDistrictHero(compact: !tablet),
                              const SizedBox(height: 12),
                              const _PeopleBanner(),
                              const SizedBox(height: 12),
                              const _GenZStories(),
                              const SizedBox(height: 12),
                              const _HubRibbon(),
                              const SizedBox(height: 12),
                              const LiveKumariCard(),
                              const SizedBox(height: 12),
                              HomeTourismSection(services: [
                                ('Hotels & stay', Icons.hotel_rounded, const Color(0xFF7C3AED), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DirectoryScreen('hotel')))),
                                ('Hospitals', Icons.local_hospital_rounded, const Color(0xFFDC2626), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DirectoryScreen('hospital')))),
                                ('Transit', Icons.directions_bus_rounded, const Color(0xFF2563EB), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TransitScreen()))),
                                ('Emergency', Icons.emergency_rounded, const Color(0xFFEA580C), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelplinesScreen()))),
                                ('Local news', Icons.newspaper_rounded, const Color(0xFF059669), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LocalNewsScreen()))),
                                ('Business', Icons.storefront_rounded, const Color(0xFFDB2777), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ServicesScreen()))),
                                ('Restaurants', Icons.restaurant_rounded, const Color(0xFFB45309), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DirectoryScreen('food')))),
                                ('Festivals', Icons.celebration_rounded, const Color(0xFF9333EA), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FestivalsScreen()))),
                                ('Taste of Kumari', Icons.eco_rounded, const Color(0xFF15803D), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TasteScreen()))),
                                ('Police', Icons.local_police_rounded, const Color(0xFF1D4ED8), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DirectoryScreen('police')))),
                                ('City map', Icons.map_rounded, const Color(0xFF0891B2), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MapScreen()))),
                                ('Text & contrast', Icons.accessibility_new_rounded, const Color(0xFF475569), () => showReadingSettings(context)),
                              ]),
                              const SizedBox(height: 12),
                              if (desktop)
                                Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                          flex: 6,
                                          child: _GenZFeed(
                                              tabs: tabs,
                                              selected: tab,
                                              onSelected: (i) =>
                                                  setState(() => tab = i))),
                                      const SizedBox(width: 12),
                                      const Expanded(
                                          flex: 5, child: _ExplorePreview()),
                                      const SizedBox(width: 12),
                                      const SizedBox(
                                          width: 250,
                                          child: _DistrictRightRail()),
                                    ])
                              else ...[
                                _GenZFeed(
                                    tabs: tabs,
                                    selected: tab,
                                    onSelected: (i) => setState(() => tab = i)),
                                const SizedBox(height: 12),
                                const _ExplorePreview(),
                                const SizedBox(height: 12),
                                const _DistrictRightRail(),
                              ],
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ]);
          },
        ),
      );
}

class _GenZSideNav extends StatelessWidget {
  const _GenZSideNav();
  @override
  Widget build(BuildContext context) {
    const items = [
      ('Home', Iconsax.home),
      ('Kumari Hub', Iconsax.category),
      ('Clips / Reels', Iconsax.video_play),
      ('Threads', Iconsax.message),
      ('Explore Map', Iconsax.map_1),
      ('Services', Iconsax.setting_2),
      ('Work & Jobs', Iconsax.briefcase),
      ('Rentals', Iconsax.home_2),
      ('Events', Iconsax.calendar_1),
      ('News', Iconsax.note_1),
      ('FM Station', Iconsax.music),
      ('Messages', Iconsax.send_1),
      ('Profile', Iconsax.profile_circle),
    ];
    return Container(
      width: 190,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xDF211052), Color(0xD94B1BB7), Color(0xE617113B)],
        ),
        border: Border(right: BorderSide(color: Color(0x55FFFFFF))),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 15, 12, 12),
          child: Column(children: [
            const Row(children: [
              _KumariLogo(size: 42),
              SizedBox(width: 9),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('Namma Kumari',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w900)),
                    Text('ONE DISTRICT · ONE APP',
                        style: TextStyle(
                            color: Colors.white54,
                            fontSize: 6,
                            letterSpacing: .8)),
                  ])),
            ]),
            const SizedBox(height: 18),
            ...List.generate(items.length, (i) {
              final item = items[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Material(
                  color: i == 0 ? const Color(0x24FFFFFF) : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(11),
                    onTap: () {
                      if (item.$1 == 'Kumari Hub') {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const KumariHubScreen()));
                      } else if (item.$1 == 'Explore Map') {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const MapScreen()));
                      } else if (item.$1 == 'Work & Jobs') {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const WorkScreen()));
                      } else if (item.$1 == 'Services') {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ServicesScreen()));
                      } else if (item.$1 == 'Threads') {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ThreadsScreen()));
                      } else if (item.$1 == 'Rentals') {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const RentalsScreen()));
                      } else if (item.$1 == 'Events') {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const EventsScreen()));
                      } else if (item.$1 == 'News') {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const LocalNewsScreen()));
                      } else if (item.$1 == 'FM Station') {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const FmScreen()));
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      child: Row(children: [
                        Icon(item.$2, color: Colors.white, size: 17),
                        const SizedBox(width: 10),
                        Text(item.$1,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700)),
                        const Spacer(),
                        if (item.$1 == 'Kumari Hub')
                          Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                  color: pulse,
                                  borderRadius: BorderRadius.circular(20)),
                              child: const Text('NEW',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 5,
                                      fontWeight: FontWeight.w900))),
                      ]),
                    ),
                  ),
                ),
              );
            }),
            const Spacer(),
            Container(
              height: 82,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  image: const DecorationImage(
                      image:
                          AssetImage('assets/images/kanyakumari-sunrise.png'),
                      fit: BoxFit.cover),
                  borderRadius: BorderRadius.circular(16)),
              child: const Align(
                alignment: Alignment.bottomLeft,
                child: Text('Explore\nKanyakumari →',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        height: 1.15,
                        fontWeight: FontWeight.w900,
                        shadows: [Shadow(blurRadius: 8)])),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _KumariLogo extends StatelessWidget {
  final double size;
  const _KumariLogo({this.size = 38});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * .3),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFF4D8D),
                Color(0xFF7C3AED),
                Color(0xFF22D3EE)
              ]),
          boxShadow: const [
            BoxShadow(color: Color(0x407C3AED), blurRadius: 12)
          ],
        ),
        child: Icon(Icons.waves_rounded, color: Colors.white, size: size * .58),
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
              const _KumariLogo(size: 42),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(color: const Color(0xFFE9E3F5)),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x143A1D7A),
                          blurRadius: 16,
                          offset: Offset(0, 6))
                    ],
                  ),
                  child: Row(children: [
                    const Icon(Iconsax.search_normal, size: 18, color: ink),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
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
                          hintStyle: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF8C8498),
                              fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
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
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(color: const Color(0xFFE9E3F5))),
                child: const Row(children: [
                  Icon(Iconsax.location, color: green, size: 16),
                  SizedBox(width: 6),
                  Text('Kanyakumari',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                  Icon(Icons.keyboard_arrow_down, size: 17),
                ]),
              ),
            IconButton(
                onPressed: () {},
                icon: const Badge(
                    smallSize: 8, child: Icon(Iconsax.notification, size: 23))),
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [green, pulse])),
              child: const Text('MS',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w900)),
            ),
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
  Widget build(BuildContext context) => Tilt3D(
        radius: 24,
        maxTilt: .08,
        child: AnimatedBuilder(
        animation: controller,
        builder: (_, __) => Container(
          height: widget.compact ? 236 : 250,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment(-1 + controller.value * .35, -1),
              end: Alignment(1, .8 - controller.value * .25),
              colors: const [
                Color(0xFF36126C),
                Color(0xFF7C3AED),
                Color(0xFFFF4D8D),
                Color(0xFFFFA85C)
              ],
            ),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x327C3AED),
                  blurRadius: 24,
                  offset: Offset(0, 10))
            ],
          ),
          child: Stack(children: [
            Positioned.fill(
                child: Opacity(
                    opacity: .45,
                    child: Image.asset('assets/images/kanyakumari-sunrise.png',
                        fit: BoxFit.cover))),
            Positioned(
                right: -30 + controller.value * 16,
                top: -55,
                child: Container(
                    width: 190,
                    height: 190,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: Colors.white10))),
            Container(
                decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [
              Color(0xDA2B0A57),
              Color(0x3A2B0A57),
              Colors.transparent
            ]))),
            Padding(
              padding: EdgeInsets.all(widget.compact ? 18 : 26),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                          color: lime,
                          borderRadius: BorderRadius.circular(20)),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.circle, size: 8, color: ink),
                        SizedBox(width: 6),
                        Text('LIVE IN KUMARI',
                            style: TextStyle(
                                color: ink,
                                fontSize: 12,
                                letterSpacing: .8,
                                fontWeight: FontWeight.w900)),
                      ]),
                    ),
                    const SizedBox(height: 10),
                    Text('Your city,\nall in one place.',
                        style: TextStyle(
                            color: Colors.white,
                            height: 1.02,
                            fontSize: widget.compact ? 27 : 38,
                            letterSpacing: -1.4,
                            fontWeight: FontWeight.w900)),
                    const SizedBox(height: 14),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      _HeroButton('Walk the city', Icons.directions_walk_rounded,
                          filled: true,
                          onTap: () => launchUrl(Uri.parse(walkUrl))),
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
                    ]),
                  ]),
            ),
          ]),
        ),
      ),
      );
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

class _HeroPill extends StatelessWidget {
  final String text;
  final IconData icon;
  const _HeroPill(this.text, this.icon);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .18),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white24)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: Colors.white, size: 11),
          const SizedBox(width: 4),
          Text(text,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700)),
        ]),
      );
}

class _GenZStories extends StatelessWidget {
  const _GenZStories();
  @override
  Widget build(BuildContext context) => _GlassPanel(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 8),
        child: SizedBox(
          height: 92,
          child: ListView(scrollDirection: Axis.horizontal, children: const [
            Story(
                name: 'Your story',
                initials: 'MS',
                isMine: true,
                assetPath: 'assets/images/kanyakumari-sunrise.png'),
            Story(
                name: 'District',
                initials: 'KK',
                verified: true,
                assetPath: 'assets/images/vivekananda-rock.png'),
            Story(
                name: 'Nagercoil',
                initials: 'NG',
                assetPath: 'assets/images/muttom-lighthouse.png'),
            Story(name: 'Food', initials: '🍛'),
            Story(name: 'Problems', initials: '⚠'),
            Story(name: 'Shops', initials: '🛍'),
            Story(name: 'College', initials: '🎓'),
            Story(name: 'Events', initials: '🎉'),
            Story(name: 'Travel', initials: '🌴'),
          ]),
        ),
      );
}

class _HubRibbon extends StatelessWidget {
  const _HubRibbon();
  @override
  Widget build(BuildContext context) {
    const items = [
      ('Voice', Icons.mic_rounded, Color(0xFF7C3AED)),
      ('Pulse', Icons.monitor_heart_outlined, Color(0xFFEC4899)),
      ('Help', Icons.handshake_outlined, Color(0xFF0891B2)),
      ('Development', Icons.bar_chart_rounded, Color(0xFFF97316)),
      ('Mobility', Icons.directions_bus_outlined, Color(0xFF2563EB)),
      ('Blood', Icons.bloodtype_outlined, Color(0xFFDC2626)),
      ('Education', Icons.school_outlined, Color(0xFF4F46E5)),
      ('Tourism', Icons.explore_outlined, Color(0xFF059669)),
      ('Polls', Icons.how_to_vote_outlined, Color(0xFFDB2777)),
    ];
    return _GlassPanel(
      padding: const EdgeInsets.fromLTRB(13, 11, 8, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(
              child: Text('Kumari Hub',
                  style: TextStyle(
                      fontSize: 20,
                      letterSpacing: -.5,
                      fontWeight: FontWeight.w900))),
          TextButton(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const KumariHubScreen())),
              child: const Text('View all →',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900))),
        ]),
        SizedBox(
          height: 98,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 7),
            itemBuilder: (_, i) {
              final item = items[i];
              return InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => item.$1 == 'Tourism'
                            ? const TourismScreen()
                            : const KumariHubScreen())),
                child: Container(
                  width: 92,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: item.$3.withValues(alpha: .10),
                      border: Border.all(color: item.$3.withValues(alpha: .22)),
                      borderRadius: BorderRadius.circular(20)),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(item.$2, color: item.$3, size: 30),
                        const SizedBox(height: 8),
                        Text(item.$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w800)),
                      ]),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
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
  List<PostSummary> posts = const [
    PostSummary(
      id: 'fallback-district',
      authorId: 'district',
      authorName: 'Kanyakumari District',
      username: 'kk_updates',
      badge: 'official',
      authorLocality: 'Nagercoil',
      category: 'Government Updates',
      body:
          'Nagercoil Government Higher Secondary School will reopen tomorrow.',
      location: 'Nagercoil',
      imageUrl: null,
      likes: 248,
      comments: 31,
      createdAt: '2026-11-15T08:00:00Z',
      officialSource: 'District Collectorate',
    ),
    PostSummary(
      id: 'fallback-community',
      authorId: 'ramesh',
      authorName: 'Ramesh Kumar',
      username: 'ramesh_civic',
      badge: 'volunteer',
      authorLocality: 'Vadasery',
      category: 'Public Issues',
      body: 'Road damage near Vadasery. Community report is open for updates.',
      location: 'Vadasery',
      imageUrl: null,
      likes: 84,
      comments: 12,
      createdAt: '2026-11-15T05:00:00Z',
      officialSource: null,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadFeed();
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
      setState(() {
        if (loaded.isNotEmpty) posts = loaded;
      });
    } on ApiException {
      // Preserve the curated feed while offline.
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
                              : const Color(0xFFF1ECFA),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(widget.tabs[i],
                            style: TextStyle(
                                color: widget.selected == i
                                    ? lime
                                    : const Color(0xFF4B4458),
                                fontSize: 13,
                                fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
                tooltip: 'Refresh feed',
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
                          ? 'assets/images/vivekananda-rock.png'
                          : 'assets/images/muttom-lighthouse.png',
                      accent: i.isEven
                          ? const Color(0xFF2563EB)
                          : const Color(0xFFEC4899),
                    ),
                  )),
          if (posts.isEmpty && !loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('No posts in this feed yet.',
                  style: TextStyle(fontSize: 11.5, color: Colors.black45)),
            ),
        ]),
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

  bool get isPreviewPost => widget.post.id.startsWith('fallback-');

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _toggleLike() async {
    if (busy) return;
    final previous = liked;
    final previousCount = likeCount;
    setState(() {
      liked = !liked;
      likeCount += liked ? 1 : -1;
      busy = true;
    });
    if (isPreviewPost) {
      setState(() => busy = false);
      _message('Preview reaction saved locally. Sign in to sync it.');
      return;
    }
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
      if (error.message.contains('sign in')) {
        _message('Like saved for this preview. Sign in to sync it.');
      } else {
        setState(() {
          liked = previous;
          likeCount = previousCount;
        });
        _message(error.message);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _toggleSave() async {
    final previous = saved;
    setState(() => saved = !saved);
    if (isPreviewPost) {
      _message(
          saved ? 'Saved in this preview.' : 'Removed from preview saves.');
      return;
    }
    try {
      final result = await ApiClient.instance.toggleSave(widget.post.id);
      if (mounted) setState(() => saved = result.active);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.message.contains('sign in')) {
        _message('Saved for this preview. Sign in to sync it.');
      } else {
        setState(() => saved = previous);
        _message(error.message);
      }
    }
  }

  Future<void> _toggleFollow() async {
    final previous = following;
    setState(() => following = !following);
    if (isPreviewPost) {
      _message(following
          ? 'Following in this preview.'
          : 'Unfollowed in this preview.');
      return;
    }
    try {
      final result =
          await ApiClient.instance.toggleFollow(widget.post.authorId);
      if (mounted) setState(() => following = result);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.message.contains('sign in')) {
        _message('Followed for this preview. Sign in to sync it.');
      } else {
        setState(() => following = previous);
        _message(error.message);
      }
    }
  }

  void _openComments() => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => _PostCommentsSheet(
          post: widget.post,
          previewOnly: isPreviewPost,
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

  Widget _action(IconData icon, String? count, VoidCallback onTap,
          {Color color = ink}) =>
      InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 22, color: color),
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
            color: Colors.white,
            border: Border.all(color: const Color(0xFFEBE5F5)),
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
                          child: Text(widget.post.authorName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w900))),
                      if (widget.post.officialSource != null ||
                          widget.post.badge != 'citizen') ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified,
                            color: Color(0xFF3B82F6), size: 16),
                      ],
                    ]),
                    const SizedBox(height: 2),
                    Text(
                        '${widget.post.category} · ${widget.post.location ?? widget.post.authorLocality} · $relativeTime',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Color(0xFF8C8498),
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
                        color: following ? const Color(0xFFF1ECFA) : ink,
                        borderRadius: BorderRadius.circular(18)),
                    child: Text(following ? 'Following' : 'Follow',
                        style: TextStyle(
                            color: following ? ink : lime,
                            fontSize: 12,
                            fontWeight: FontWeight.w900)),
                  ),
                ),
              const SizedBox(width: 2),
              const Icon(Icons.more_horiz, size: 22),
            ]),
          ),
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
              child: Text(widget.post.body,
                  style: const TextStyle(
                      fontSize: 15, height: 1.4, fontWeight: FontWeight.w500))),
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
                        child: widget.post.imageUrl == null
                            ? Image.asset(widget.asset, fit: BoxFit.cover)
                            : Image.network(widget.post.imageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Image.asset(
                                    widget.asset,
                                    fit: BoxFit.cover)))),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 10, 8),
            child: Row(children: [
              _action(liked ? Icons.favorite : Icons.favorite_border,
                  '$likeCount', _toggleLike,
                  color: liked ? pulse : ink),
              _action(Icons.mode_comment_outlined, '$commentCount',
                  _openComments),
              _action(Icons.send_outlined, null,
                  () => _message('Share options opened.')),
              const Spacer(),
              _action(saved ? Icons.bookmark : Icons.bookmark_border, null,
                  _toggleSave,
                  color: saved ? green : ink),
            ]),
          ),
        ]),
      );
}

class _PostCommentsSheet extends StatefulWidget {
  final PostSummary post;
  final bool previewOnly;
  final VoidCallback onCommentAdded;
  const _PostCommentsSheet(
      {required this.post,
      required this.previewOnly,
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
    if (widget.previewOnly) {
      setState(() => loading = false);
      return;
    }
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
    setState(() => sending = true);
    if (widget.previewOnly) {
      controller.clear();
      widget.onCommentAdded();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Preview comment added locally. Sign in to sync.')));
        setState(() => sending = false);
      }
      return;
    }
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
              Text('Comments · ${widget.post.authorName}',
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              Expanded(
                child: loading
                    ? const Center(child: CircularProgressIndicator())
                    : comments.isEmpty
                        ? const Center(
                            child: Text('Start the conversation.',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.black45)))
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
                  decoration: const InputDecoration(hintText: 'Add a comment…'),
                )),
                const SizedBox(width: 7),
                IconButton.filled(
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

class _ExplorePreview extends StatelessWidget {
  const _ExplorePreview();
  @override
  Widget build(BuildContext context) => _GlassPanel(
        padding: const EdgeInsets.all(10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('Explore Kanyakumari',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
                  Text('Places, services, shops, schools & more',
                      style: TextStyle(fontSize: 10, color: Colors.black45)),
                ])),
            IconButton(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const MapScreen())),
                icon: const Icon(Icons.open_in_full, size: 18)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 382,
              child: FlutterMap(
                options: const MapOptions(
                    initialCenter: LatLng(8.1833, 77.4119), initialZoom: 10.2),
                children: [
                  TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.nammakumari.app'),
                  MarkerLayer(markers: const [
                    Marker(
                        point: LatLng(8.1833, 77.4119),
                        width: 42,
                        height: 42,
                        child:
                            _MapBubble(Icons.location_city, Color(0xFF7C3AED))),
                    Marker(
                        point: LatLng(8.0883, 77.5385),
                        width: 42,
                        height: 42,
                        child: _MapBubble(Icons.explore, Color(0xFFEC4899))),
                    Marker(
                        point: LatLng(8.125, 77.325),
                        width: 42,
                        height: 42,
                        child: _MapBubble(Icons.restaurant, Color(0xFF0891B2))),
                  ]),
                  const RichAttributionWidget(
                    attributions: [TextSourceAttribution('OpenStreetMap')],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          AuroraGlassButton(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const MapScreen())),
              icon: Iconsax.map_1,
              label: 'Open interactive map'),
        ]),
      );
}

class _MapBubble extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _MapBubble(this.icon, this.color);
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 7)]),
        child: Icon(icon, color: Colors.white, size: 18),
      );
}

class _DistrictRightRail extends StatelessWidget {
  const _DistrictRightRail();
  @override
  Widget build(BuildContext context) => Column(children: [
        _GlassPanel(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.monitor_heart_outlined, color: green, size: 18),
              SizedBox(width: 6),
              Text('District live status',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
            ]),
            const SizedBox(height: 10),
            const Row(children: [
              _StatusTile('24', 'Open', Icons.warning_amber, Color(0xFFEC4899)),
              _StatusTile('186', 'Resolved', Icons.check_circle_outline,
                  Color(0xFF10B981)),
              _StatusTile(
                  '12', 'Events', Icons.event_outlined, Color(0xFF7C3AED)),
            ]),
            const SizedBox(height: 7),
            const Text('Illustrative preview figures',
                style: TextStyle(fontSize: 9.5, color: Colors.black38)),
          ]),
        ),
        const SizedBox(height: 10),
        _GlassPanel(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.notifications_active_outlined, color: pulse, size: 18),
              SizedBox(width: 6),
              Text('Latest alerts',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
            ]),
            const SizedBox(height: 5),
            const _AlertRow(Icons.cloud_outlined, 'Heavy rain warning',
                'District authority · 2h'),
            const _AlertRow(Icons.school_outlined, 'School reopening',
                'Verified notice · 2h'),
            const _AlertRow(Icons.construction_outlined, 'Road work · Vadasery',
                'Traffic notice · 4h'),
          ]),
        ),
        const SizedBox(height: 10),
        _GlassPanel(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.graphic_eq_rounded, color: green),
              SizedBox(width: 7),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('FM Kumari 90.4',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w900)),
                    Text("Kanyakumari's own FM",
                        style: TextStyle(fontSize: 9.5, color: Colors.black45)),
                  ])),
              Text('● LIVE',
                  style: TextStyle(
                      color: pulse, fontSize: 9.5, fontWeight: FontWeight.w900)),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              InkWell(
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const FmScreen())),
                child: const CircleAvatar(
                    backgroundColor: green,
                    child: Icon(Icons.play_arrow_rounded, color: Colors.white)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 0; i < 18; i++)
                      Container(
                        width: 2,
                        height: 7.0 + (i % 5) * 3,
                        color: i.isEven ? green : const Color(0xFFC4B5FD),
                      ),
                  ],
                ),
              ),
            ]),
          ]),
        ),
      ]);
}

class _StatusTile extends StatelessWidget {
  final String value, label;
  final IconData icon;
  final Color color;
  const _StatusTile(this.value, this.label, this.icon, this.color);
  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          margin: const EdgeInsets.only(right: 5),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
              color: color.withValues(alpha: .09),
              borderRadius: BorderRadius.circular(11)),
          child: Column(children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 3),
            Text(value,
                style: TextStyle(
                    color: color, fontSize: 12, fontWeight: FontWeight.w900)),
            Text(label,
                style: const TextStyle(fontSize: 6, color: Colors.black54)),
          ]),
        ),
      );
}

class _AlertRow extends StatelessWidget {
  final IconData icon;
  final String title, meta;
  const _AlertRow(this.icon, this.title, this.meta);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F2),
                  borderRadius: BorderRadius.circular(9)),
              child: Icon(icon, color: pulse, size: 15)),
          const SizedBox(width: 7),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 10, fontWeight: FontWeight.w800)),
                Text(meta,
                    style: const TextStyle(fontSize: 6, color: Colors.black45)),
              ])),
          const Icon(Icons.chevron_right, size: 14, color: Colors.black38),
        ]),
      );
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
                            Text(item.$1,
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
              const Row(children: [
                CircleAvatar(
                    radius: 15,
                    backgroundColor: green,
                    child: Text('MS',
                        style: TextStyle(color: Colors.white, fontSize: 10))),
                SizedBox(width: 10),
                Text('Maria Selvi',
                    style: TextStyle(color: Colors.white70, fontSize: 11.5)),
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
    _HubFeature('Blood Connect', 'Consent-based donor network',
        Icons.bloodtype_outlined, Color(0xFFDC2626), false),
    _HubFeature('Education Hub', 'Scholarships, exams and courses',
        Icons.school_outlined, Color(0xFF2563EB), false),
    _HubFeature('Tourism Guide', 'Places, routes and local culture',
        Icons.explore_outlined, Color(0xFF059669), false),
    _HubFeature('Citizen Polls', 'Transparent community feedback',
        Icons.how_to_vote_outlined, Color(0xFFDB2777), false),
    _HubFeature('Kumari Market', 'Local prices and availability',
        Icons.storefront_outlined, Color(0xFFEA580C), false),
    _HubFeature('District Alerts', 'Verified weather and safety updates',
        Icons.warning_amber_rounded, Color(0xFFD97706), false),
    _HubFeature('Lost & Found', 'Secure local recovery notices',
        Icons.search_rounded, Color(0xFF475569), false),
    _HubFeature('Plan my day', 'A route through real places near you',
        Icons.route_rounded, Color(0xFF7C3AED), false),
    _HubFeature('Emergency helplines', 'One-tap police, fire, ambulance',
        Icons.sos_rounded, Color(0xFFDC2626), false),
    _HubFeature('People of Kumari', 'Explore the district in 3D and meet its people',
        Icons.public_rounded, Color(0xFFFF4D8D), true),
    _HubFeature('Put me on the map', 'Become a character in the 3D city',
        Icons.person_pin_circle_outlined, Color(0xFF7C3AED), false),
  ];

  void _open(BuildContext context, _HubFeature feature) {
    if (feature.title == 'People of Kumari') {
      openCityMap();
      return;
    }
    final screen = switch (feature.title) {
      'Kumari Voice' => const KumariVoiceScreen(),
      'Kumari Jobs' => const WorkScreen(),
      'Kumari Help Network' => const ServicesScreen(),
      'Tourism Guide' => const TourismScreen(),
      'Citizen Polls' => const CitizenPollsScreen(),
      'Emergency helplines' => const HelplinesScreen(),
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
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Kumari Hub'),
              Text('Everything around your district',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
            ],
          ),
          actions: [
            IconButton(
                onPressed: () {},
                icon: const Badge(
                    smallSize: 7, child: Icon(Icons.notifications_none))),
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
                      border: Border.all(color: const Color(0x66FFFFFF)),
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
                          child: const Text('NAMMA KUMARI · LOCAL FIRST',
                              style: TextStyle(
                                  color: Color(0xFFDDD6FE),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1)),
                        ),
                        const SizedBox(height: 12),
                        const Text('Your district. One powerful hub.',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 25,
                                height: 1.05,
                                letterSpacing: -.7,
                                fontWeight: FontWeight.w900)),
                        const SizedBox(height: 7),
                        const Text(
                            'Find help, understand local updates and take part in your community.',
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                height: 1.4)),
                        const SizedBox(height: 16),
                        TextField(
                          readOnly: true,
                          onTap: () => showSearch(
                              context: context,
                              delegate: _HubSearchDelegate(
                                  [...signature, ...explore], _open)),
                          decoration: InputDecoration(
                            hintText: 'Search anything in Kanyakumari…',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: IconButton(
                              onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const KumariVoiceScreen())),
                              icon: const Icon(Icons.mic_rounded,
                                  color: Color(0xFF7C3AED)),
                            ),
                            fillColor: const Color(0xCFFFFFFF),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _PulsePreview(onTap: () => _open(context, signature[1])),
                  const SizedBox(height: 22),
                  const _HubSectionTitle(
                      title: 'Signature experiences',
                      subtitle: 'Designed specially for Kanyakumari'),
                  const SizedBox(height: 10),
                  _HubGrid(
                      items: signature,
                      wide: constraints.maxWidth >= 760,
                      onTap: (item) => _open(context, item)),
                  const SizedBox(height: 24),
                  const _HubSectionTitle(
                      title: 'Explore local life',
                      subtitle: 'Useful services for every day'),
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
                        color: const Color(0xFFFFF7E8),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFFFD89B))),
                    child: const Row(children: [
                      Icon(Icons.verified_user_outlined,
                          color: Color(0xFFB45309)),
                      SizedBox(width: 11),
                      Expanded(
                          child: Text(
                              'Official alerts show the issuing authority and publication time. Community reports are always labelled separately.',
                              style: TextStyle(
                                  fontSize: 11.5,
                                  height: 1.4,
                                  color: Color(0xFF7C4A08)))),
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
              style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
        ])),
        const Icon(Icons.arrow_forward_rounded, size: 18, color: green),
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
                    Text(item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 3),
                    Text(item.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11, height: 1.25, color: Colors.black54)),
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
              const Row(children: [
                Icon(Icons.monitor_heart_outlined, color: pulse),
                SizedBox(width: 8),
                Expanded(
                    child: Text('Kumari Pulse',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w900))),
                Text('VIEW LIVE',
                    style: TextStyle(
                        color: green,
                        fontSize: 10,
                        fontWeight: FontWeight.w900)),
              ]),
              const SizedBox(height: 4),
              const Text("What's happening in your district?",
                  style: TextStyle(fontSize: 11.5, color: Colors.black54)),
              const SizedBox(height: 14),
              const Row(children: [
                _PulseMetric('24', 'Open reports', Color(0xFFEC4899)),
                _PulseMetric('12', 'Local events', Color(0xFF7C3AED)),
                _PulseMetric('86', 'Providers', Color(0xFF0891B2)),
              ]),
              const SizedBox(height: 8),
              const Text('Illustrative figures · not live district data',
                  style: TextStyle(fontSize: 10, color: Colors.black38)),
            ]),
          ),
        ),
      );
}

class _PulseMetric extends StatelessWidget {
  final String value, label;
  final Color color;
  const _PulseMetric(this.value, this.label, this.color);
  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          margin: const EdgeInsets.only(right: 7),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          decoration: BoxDecoration(
              color: color.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(14)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value,
                style: TextStyle(
                    color: color, fontSize: 19, fontWeight: FontWeight.w900)),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10, color: Colors.black54)),
          ]),
        ),
      );
}

class _HubSearchDelegate extends SearchDelegate<void> {
  final List<_HubFeature> features;
  final void Function(BuildContext, _HubFeature) open;
  _HubSearchDelegate(this.features, this.open);
  @override
  String get searchFieldLabel => 'Services, updates, places…';
  @override
  List<Widget> buildActions(BuildContext context) => [
        if (query.isNotEmpty)
          IconButton(
              onPressed: () => query = '', icon: const Icon(Icons.close)),
      ];
  @override
  Widget buildLeading(BuildContext context) => IconButton(
      onPressed: () => close(context, null),
      icon: const Icon(Icons.arrow_back));
  @override
  Widget buildResults(BuildContext context) => _results(context);
  @override
  Widget buildSuggestions(BuildContext context) => _results(context);
  Widget _results(BuildContext context) {
    final normalized = query.toLowerCase();
    final matches = features
        .where((item) =>
            item.title.toLowerCase().contains(normalized) ||
            item.subtitle.toLowerCase().contains(normalized))
        .toList();
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: matches.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, index) {
        final item = matches[index];
        return ListTile(
          leading: CircleAvatar(
              backgroundColor: item.color.withValues(alpha: .1),
              child: Icon(item.icon, color: item.color)),
          title: Text(item.title,
              style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(item.subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            close(context, null);
            open(context, item);
          },
        );
      },
    );
  }
}

class KumariVoiceScreen extends StatefulWidget {
  const KumariVoiceScreen({super.key});
  @override
  State<KumariVoiceScreen> createState() => _KumariVoiceScreenState();
}

class _KumariVoiceScreenState extends State<KumariVoiceScreen> {
  int language = 0;
  bool listening = false;
  final languages = const ['தமிழ்', 'മലയാളം', 'English'];
  final prompts = const [
    'எங்கள் பகுதியில் குடிநீர் வரவில்லை.',
    'എനിക്ക് അടുത്തുള്ള ആശുപത്രി കണ്ടെത്തൂ.',
    'Find an electrician available now.',
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xE617121F),
        appBar: AppBar(
            backgroundColor: const Color(0xB817121F),
            foregroundColor: Colors.white,
            title: const Text('Kumari Voice')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(children: [
                  const Spacer(),
                  const Text('Speak naturally',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  const Text(
                      'Find services, report a problem or ask about your district.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white60, fontSize: 12)),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 7,
                    children: List.generate(
                        languages.length,
                        (i) => ChoiceChip(
                              label: Text(languages[i]),
                              selected: language == i,
                              onSelected: (_) => setState(() => language = i),
                              selectedColor: const Color(0xFFDDD6FE),
                              backgroundColor: Colors.white10,
                              labelStyle: TextStyle(
                                  color: language == i
                                      ? const Color(0xFF4C1D95)
                                      : Colors.white),
                              side: BorderSide.none,
                            )),
                  ),
                  const SizedBox(height: 34),
                  GestureDetector(
                    onTap: () => setState(() => listening = !listening),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: listening ? 124 : 108,
                      height: listening ? 124 : 108,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                            colors: [Color(0xFF7C3AED), Color(0xFFFF4D8D)]),
                        boxShadow: [
                          BoxShadow(
                              color: const Color(0xFFFF4D8D)
                                  .withValues(alpha: listening ? .45 : .2),
                              blurRadius: listening ? 42 : 20,
                              spreadRadius: listening ? 8 : 1),
                        ],
                      ),
                      child: Icon(listening ? Icons.stop_rounded : Icons.mic,
                          color: Colors.white, size: 48),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(listening ? 'Listening… tap to stop' : 'Tap to speak',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white12)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('TRY SAYING',
                              style: TextStyle(
                                  color: Color(0xFFC4B5FD),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1)),
                          const SizedBox(height: 7),
                          Text('“${prompts[language]}”',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  height: 1.4)),
                        ]),
                  ),
                  const Spacer(),
                  const Text(
                      'Voice recognition UI preview · microphone processing will require explicit permission.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white38, fontSize: 10)),
                ]),
              ),
            ),
          ),
        ),
      );
}

class _HubFeatureDetailScreen extends StatelessWidget {
  final _HubFeature feature;
  const _HubFeatureDetailScreen({required this.feature});

  List<(String, String, IconData)> get items => switch (feature.title) {
        'Kumari Pulse' => const [
            (
              'Heavy rain advisory',
              'District authority · Updated 20 min ago',
              Icons.cloud_outlined
            ),
            (
              '24 open community reports',
              'Road, water and streetlight issues',
              Icons.report_problem_outlined
            ),
            (
              '12 upcoming events',
              'Festivals, sports and local programs',
              Icons.event_outlined
            ),
          ],
        'Kumari Help Network' => const [
            (
              'Electricians available now',
              'Verified providers · 15–30 min',
              Icons.electrical_services_outlined
            ),
            (
              'Hospitals & ambulances',
              'Emergency contacts near you',
              Icons.local_hospital_outlined
            ),
            (
              '24-hour medical shops',
              'Call before visiting',
              Icons.medication_outlined
            ),
            (
              'Vehicle mechanics',
              'Roadside help and service area',
              Icons.car_repair_outlined
            ),
          ],
        'Development Watch' => const [
            (
              'Vadasery drainage upgrade',
              '68% · Public Works Department',
              Icons.water_damage_outlined
            ),
            (
              'Beach Road streetlights',
              '42% · Municipal project',
              Icons.lightbulb_outline
            ),
            (
              'Water supply improvement',
              'Tender announced · Source attached',
              Icons.water_drop_outlined
            ),
          ],
        'Kumari Mobility' => const [
            (
              'Nagercoil → Kanyakumari',
              'Stops and published timetable',
              Icons.directions_bus_outlined
            ),
            (
              'Vadasery → Marthandam',
              'Route information',
              Icons.route_outlined
            ),
            (
              'Transport updates',
              'Verified disruptions and notices',
              Icons.campaign_outlined
            ),
          ],
        'Blood Connect' => const [
            (
              'Find a blood group',
              'Search participating, available donors',
              Icons.search
            ),
            (
              'Create an urgent request',
              'Hospital details and consent required',
              Icons.bloodtype_outlined
            ),
            (
              'Become a voluntary donor',
              'Control your availability and privacy',
              Icons.volunteer_activism_outlined
            ),
          ],
        'Education Hub' => const [
            (
              'Scholarships',
              'Verified eligibility and deadlines',
              Icons.workspace_premium_outlined
            ),
            (
              'Exam & admission updates',
              'Schools, colleges and government exams',
              Icons.assignment_outlined
            ),
            (
              'Courses & internships',
              'Free learning and local opportunities',
              Icons.school_outlined
            ),
          ],
        'Kumari Market' => const [
            (
              'Vegetable prices',
              'Daily local market submissions',
              Icons.eco_outlined
            ),
            (
              'Fish market',
              'Availability and indicative prices',
              Icons.set_meal_outlined
            ),
            (
              'Local producers',
              'Farmers and fishers selling nearby',
              Icons.storefront_outlined
            ),
          ],
        'District Alerts' => const [
            (
              'Weather & coastal alerts',
              'Issuing authority shown clearly',
              Icons.thunderstorm_outlined
            ),
            (
              'Road closures',
              'Verified transport and police notices',
              Icons.wrong_location_outlined
            ),
            (
              'School & power updates',
              'Publication time and original source',
              Icons.campaign_outlined
            ),
          ],
        _ => const [
            (
              'Report a lost item',
              'Hide sensitive personal information',
              Icons.add_circle_outline
            ),
            (
              'Browse found items',
              'Secure claim and verification process',
              Icons.manage_search
            ),
          ],
      };

  String get note => switch (feature.title) {
        'Kumari Pulse' =>
          'Dashboard figures shown in this preview are illustrative, not live district data.',
        'Development Watch' =>
          'Budgets and progress must be backed by reliable public records.',
        'Kumari Mobility' =>
          'No vehicle is shown as live unless authorized tracking data is available.',
        'Blood Connect' =>
          'Donor phone numbers stay private until the donor gives consent.',
        'District Alerts' =>
          'Citizen reports are never presented as official emergency alerts.',
        _ => 'Information is labelled by source and verification status.',
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(feature.title)),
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
                      Text(feature.title,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w900)),
                      const SizedBox(height: 5),
                      Text(feature.subtitle,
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
                      title: Text(item.$1,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800)),
                      subtitle:
                          Text(item.$2, style: const TextStyle(fontSize: 11)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text('${item.$1} details are next.'))),
                    ),
                  )),
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                    color: const Color(0xFFF2EEF8),
                    borderRadius: BorderRadius.circular(16)),
                child: Row(children: [
                  const Icon(Icons.info_outline, size: 18, color: green),
                  const SizedBox(width: 9),
                  Expanded(
                      child: Text(note,
                          style: const TextStyle(
                              color: Colors.black54,
                              fontSize: 11,
                              height: 1.35))),
                ]),
              ),
            ]),
          ),
        ),
      );
}

class CitizenPollsScreen extends StatefulWidget {
  const CitizenPollsScreen({super.key});
  @override
  State<CitizenPollsScreen> createState() => _CitizenPollsScreenState();
}

class _CitizenPollsScreenState extends State<CitizenPollsScreen> {
  int? vote;
  final options = const [
    ('Repair the bus-stand approach road', 46),
    ('Improve public toilets', 31),
    ('Add more streetlights', 23),
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Citizen Polls')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(padding: const EdgeInsets.all(16), children: [
              const Text('COMMUNITY PULSE',
                  style: TextStyle(
                      color: green,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2)),
              const SizedBox(height: 8),
              const Text('Which local facility needs attention first?',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
              const SizedBox(height: 5),
              const Text('342 community participants · closes in 2 days',
                  style: TextStyle(fontSize: 11.5, color: Colors.black54)),
              const SizedBox(height: 18),
              ...List.generate(options.length, (i) {
                final selected = vote == i;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: () => setState(() => vote = i),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                          color:
                              selected ? const Color(0xFFEDE9FE) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color:
                                  selected ? green : const Color(0xFFE5E0EC))),
                      child: Row(children: [
                        Icon(
                            selected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color: selected ? green : Colors.black38),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text(options[i].$1,
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700))),
                        if (vote != null)
                          Text('${options[i].$2}%',
                              style: const TextStyle(
                                  color: green,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900)),
                      ]),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
              FilledButton(
                  onPressed: vote == null
                      ? null
                      : () => ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content:
                                  Text('Your community vote was recorded.'))),
                  child: const Text('Submit community vote')),
              const SizedBox(height: 14),
              const Text(
                  'Community polls are non-binding and are not government decisions or official elections. Results are shown transparently.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Colors.black45)),
            ]),
          ),
        ),
      );
}

class Story extends StatelessWidget {
  final String name;
  final String initials;
  final bool isMine;
  final bool verified;
  final bool dark;
  final String? assetPath;
  const Story({
    super.key,
    required this.name,
    required this.initials,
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
                child: CircleAvatar(
                    backgroundColor: const Color(0xFFEDE9FE),
                    backgroundImage:
                        assetPath == null ? null : AssetImage(assetPath!),
                    child: assetPath == null
                        ? Text(initials,
                            style: TextStyle(
                                fontSize: initials.length > 2 ? 19 : 14,
                                color: green,
                                fontWeight: FontWeight.w800))
                        : null),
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
                            border: Border.all(color: Colors.white, width: 2)),
                        child: const Icon(Icons.add,
                            size: 13, color: Colors.white)))
            ]),
            const SizedBox(height: 5),
            Text(
              name,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: dark ? Colors.white : ink),
            ),
          ],
        ),
      );
}

class DarkHomePost extends StatefulWidget {
  final String name, handle, caption, location, asset, likes, comments;
  final bool verified;
  const DarkHomePost({
    super.key,
    required this.name,
    required this.handle,
    required this.caption,
    required this.location,
    required this.asset,
    required this.likes,
    required this.comments,
    this.verified = false,
  });
  @override
  State<DarkHomePost> createState() => _DarkHomePostState();
}

class _DarkHomePostState extends State<DarkHomePost> {
  bool liked = false;
  bool saved = false;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        color: Colors.black,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 9, 8, 8),
            child: Row(children: [
              CircleAvatar(
                  radius: 17, backgroundImage: AssetImage(widget.asset)),
              const SizedBox(width: 9),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Row(children: [
                      Flexible(
                          child: Text(widget.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800))),
                      if (widget.verified) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified,
                            size: 14, color: Color(0xFF4BA3FF))
                      ]
                    ]),
                    Text('${widget.location} · 12m',
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 11)),
                  ])),
              const Icon(Icons.more_horiz, color: Colors.white),
            ]),
          ),
          AspectRatio(
              aspectRatio: 1.3,
              child: Image.asset(widget.asset, fit: BoxFit.cover)),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 11),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                GestureDetector(
                    onTap: () => setState(() => liked = !liked),
                    child: Icon(liked ? Icons.favorite : Icons.favorite_border,
                        color: liked ? const Color(0xFFED4956) : Colors.white,
                        size: 25)),
                const SizedBox(width: 16),
                const Icon(Icons.mode_comment_outlined,
                    color: Colors.white, size: 23),
                const SizedBox(width: 16),
                const Icon(Icons.send_outlined, color: Colors.white, size: 23),
                const Spacer(),
                GestureDetector(
                    onTap: () => setState(() => saved = !saved),
                    child: Icon(saved ? Icons.bookmark : Icons.bookmark_border,
                        color: Colors.white, size: 25)),
              ]),
              const SizedBox(height: 7),
              Text('${widget.likes} likes',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text.rich(TextSpan(
                  style: const TextStyle(
                      color: Colors.white, fontSize: 12, height: 1.35),
                  children: [
                    TextSpan(
                        text: '${widget.handle} ',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    TextSpan(text: widget.caption),
                  ])),
              const SizedBox(height: 4),
              Text('View all ${widget.comments} comments',
                  style: const TextStyle(color: Colors.white54, fontSize: 11.5)),
            ]),
          ),
        ]),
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
  List<ThreadSummary> threads = const [
    ThreadSummary(
        id: 'fallback-1',
        authorName: 'Arun Kumar',
        username: 'arun_civic',
        body:
            'Has anyone reported the damaged railing near the old railway bridge?',
        replyCount: 18,
        repostCount: 4,
        likeCount: 31),
    ThreadSummary(
        id: 'fallback-2',
        authorName: 'Maria Selvi',
        username: 'maria_nagercoil',
        body: 'The new evening bus timing from Vadasery was very useful today.',
        replyCount: 11,
        repostCount: 2,
        likeCount: 46),
  ];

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
      // Keep the bundled discussion preview while offline.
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
          title: const Text('Kumari Threads',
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
                      const CircleAvatar(
                          backgroundColor: green,
                          child: Text('MS',
                              style: TextStyle(
                                  color: Colors.white, fontSize: 11.5))),
                      const SizedBox(width: 10),
                      Expanded(
                          child: TextField(
                        controller: controller,
                        minLines: 2,
                        maxLines: 5,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'What is happening in Nagercoil?',
                          hintStyle: const TextStyle(color: Colors.white54),
                          filled: true,
                          fillColor: const Color(0x801D2227),
                          suffixIcon: IconButton(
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

class FmScreen extends StatefulWidget {
  const FmScreen({super.key});
  @override
  State<FmScreen> createState() => _FmScreenState();
}

class _FmScreenState extends State<FmScreen> {
  int station = 0;
  bool playing = false;
  List<FmSummary> stations = const [
    FmSummary('fm-local-1', 'Kumari FM', '91.2', 'Local music & city updates',
        null, true),
    FmSummary('fm-local-2', 'Nagercoil Radio', '93.5',
        'Tamil hits and dedications', null, true),
    FmSummary('fm-local-3', 'Nanjil Voice', '101.4',
        'Talk, culture and community', null, true),
  ];

  @override
  void initState() {
    super.initState();
    _loadStations();
  }

  Future<void> _loadStations() async {
    try {
      final loaded = await ApiClient.instance.getFmStations();
      if (mounted && loaded.isNotEmpty) {
        setState(() {
          stations = loaded;
          station = 0;
          playing = false;
        });
      }
    } on ApiException {
      // Keep the curated local stations available while the API is offline.
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = stations[station];
    return Scaffold(
      backgroundColor: const Color(0xE6101419),
      appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          flexibleSpace: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: const ColoredBox(color: Color(0x8A101419)),
            ),
          ),
          title: const Text('Nagercoil FM')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFF6D28D9), Color(0xFFDB2777)]),
              borderRadius: BorderRadius.circular(24)),
          child: Column(children: [
            const Icon(Icons.graphic_eq, color: Colors.white, size: 70),
            Text(current.name,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w900)),
            Text('${current.frequency} FM · LIVE',
                style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
            const SizedBox(height: 16),
            SizedBox(
              width: 58,
              height: 58,
              child: AuroraGlassSurface(
                radius: 29,
                padding: EdgeInsets.zero,
                blur: 18,
                tint: const Color(0xCFFFFFFF),
                child: IconButton(
                    onPressed: () => setState(() => playing = !playing),
                    icon: Icon(playing ? Icons.pause : Icons.play_arrow,
                        color: Colors.black, size: 29)),
              ),
            ),
            const SizedBox(height: 9),
            Text(playing ? 'Playing now' : 'Tap to listen',
                style: const TextStyle(color: Colors.white, fontSize: 11.5)),
          ]),
        ),
        const SizedBox(height: 20),
        const Text('Local stations',
            style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        ...List.generate(stations.length, (i) {
          final item = stations[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AuroraGlassSurface(
              padding: EdgeInsets.zero,
              radius: 17,
              blur: 18,
              tint: station == i
                  ? const Color(0x427C3AED)
                  : const Color(0x321D2227),
              child: ListTile(
                onTap: () => setState(() {
                  station = i;
                  playing = true;
                }),
                leading: CircleAvatar(
                    backgroundColor: station == i ? green : Colors.white12,
                    foregroundColor: Colors.white,
                    child: const Icon(Icons.radio)),
                title: Text(item.name,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700)),
                subtitle: Text(item.description,
                    style:
                        const TextStyle(color: Colors.white54, fontSize: 11.5)),
                trailing: Text(item.frequency,
                    style: const TextStyle(color: Colors.white70)),
              ),
            ),
          );
        }),
      ]),
    );
  }
}

class RentalsScreen extends StatelessWidget {
  const RentalsScreen({super.key});
  static const rentals = [
    (
      '2 BHK Family Home',
      'Ramanputhoor',
      '₹12,000 / month',
      '2 bed · 2 bath',
      Icons.home_outlined
    ),
    (
      'Women’s PG',
      'Vadasery',
      '₹6,500 / month',
      'Food · Wi-Fi · Security',
      Icons.bed_outlined
    ),
    (
      'Student Hostel',
      'College Road',
      '₹4,800 / month',
      'Shared room · Mess',
      Icons.apartment_outlined
    ),
    (
      'Shop for Rent',
      'Clock Tower',
      '₹18,000 / month',
      '420 sq ft · Main road',
      Icons.store_outlined
    ),
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Rent in Nagercoil')),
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
                        ))
                    .toList()
                : rentals;
            return ListView(children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                    decoration: InputDecoration(
                        hintText: 'Search homes, PG, hostels or shops',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: IconButton(
                            onPressed: () {}, icon: const Icon(Icons.tune)))),
              ),
              SizedBox(
                height: 42,
                child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: const [
                      ChoiceChip(label: Text('Everything'), selected: true),
                      SizedBox(width: 6),
                      ChoiceChip(label: Text('Homes'), selected: false),
                      SizedBox(width: 6),
                      ChoiceChip(label: Text('Hostels'), selected: false),
                      SizedBox(width: 6),
                      ChoiceChip(label: Text('PG'), selected: false),
                      SizedBox(width: 6),
                      ChoiceChip(label: Text('Shops'), selected: false),
                    ]),
              ),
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
                            Icon(item.$5, size: 55, color: green),
                            const SizedBox(height: 10),
                            Text(item.$1,
                                style: const TextStyle(
                                    fontSize: 19, fontWeight: FontWeight.w900)),
                            Text('${item.$2} · ${item.$4}',
                                style: const TextStyle(color: Colors.black54)),
                            const SizedBox(height: 8),
                            Text(item.$3,
                                style: const TextStyle(
                                    color: green,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800)),
                            const SizedBox(height: 14),
                            const Text(
                                'Verified listing · Available now · No brokerage shown by owner'),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                                onPressed: () {},
                                icon: const Icon(Icons.phone_outlined),
                                label: const Text('Contact owner')),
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
                                  color: const Color(0xFFE6F0EB),
                                  borderRadius: BorderRadius.circular(12)),
                              child: Icon(item.$5, size: 36, color: green)),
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
                                    style: const TextStyle(
                                        fontSize: 11.5, color: Colors.black54)),
                                const SizedBox(height: 5),
                                Text(item.$3,
                                    style: const TextStyle(
                                        color: green,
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

class EventsScreen extends StatelessWidget {
  const EventsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Upcoming in Nagercoil')),
        body: FutureBuilder<List<EventSummary>>(
          future: ApiClient.instance.getEvents(),
          builder: (context, snapshot) {
            final cards = snapshot.hasData
                ? snapshot.data!.map((item) {
                    final date = DateTime.tryParse(item.startsAt);
                    return _EventCard(
                        date?.day.toString() ?? 'UP',
                        date == null ? 'NEXT' : 'MONTH ${date.month}',
                        item.title,
                        '${item.venue} · ${item.locality}',
                        Iconsax.calendar_1);
                  }).toList()
                : const [
                    _EventCard('16', 'NOV', 'Nanjil Food & Culture Festival',
                        'Town Hall Ground · 4:00 PM', Iconsax.calendar_1),
                    _EventCard('18', 'NOV', 'Kumari Startup Meetup',
                        'District Library Hall · 10:00 AM', Iconsax.people),
                    _EventCard('22', 'NOV', 'Beach Clean-up Drive',
                        'Sanguthurai Beach · 6:30 AM', Iconsax.heart),
                  ];
            return ListView(padding: const EdgeInsets.all(12), children: cards);
          },
        ),
      );
}

class _EventCard extends StatelessWidget {
  final String day, month, title, details;
  final IconData icon;
  const _EventCard(this.day, this.month, this.title, this.details, this.icon);
  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          onTap: () {},
          contentPadding: const EdgeInsets.all(12),
          leading: Container(
              width: 50,
              decoration: BoxDecoration(
                  color: const Color(0xFFE8F2EE),
                  borderRadius: BorderRadius.circular(10)),
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(day,
                        style: const TextStyle(
                            color: green,
                            fontSize: 19,
                            fontWeight: FontWeight.w900)),
                    Text(month,
                        style: const TextStyle(
                            color: green,
                            fontSize: 10,
                            fontWeight: FontWeight.w800)),
                  ])),
          title: Text(title,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          subtitle: Text(details, style: const TextStyle(fontSize: 11)),
          trailing: Icon(icon, color: green),
        ),
      );
}

class LocalNewsScreen extends StatelessWidget {
  const LocalNewsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Nagercoil Today')),
        body: FutureBuilder<List<NewsSummary>>(
          future: ApiClient.instance.getNews(),
          builder: (context, snapshot) {
            final cards = snapshot.hasData
                ? snapshot.data!
                    .map((item) => _NewsCard(item.category, item.title,
                        item.summary, Iconsax.note_1))
                    .toList()
                : const [
                    _NewsCard(
                        'City',
                        'Traffic diversion announced near Vadasery junction',
                        'Temporary changes will be active during evening road work.',
                        Iconsax.routing),
                    _NewsCard(
                        'Weather',
                        'Moderate rain expected across Kanyakumari district',
                        'Residents are advised to follow verified local updates.',
                        Iconsax.cloud),
                    _NewsCard(
                        'Transport',
                        'Additional buses planned for weekend travellers',
                        'Special services will connect Nagercoil and Kanyakumari.',
                        Iconsax.bus),
                  ];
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
                    color: const Color(0xFFE6F0EB),
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: green, size: 30)),
            const SizedBox(width: 11),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(category.toUpperCase(),
                      style: const TextStyle(
                          color: green,
                          fontSize: 10,
                          fontWeight: FontWeight.w900)),
                  const SizedBox(height: 3),
                  Text(title,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(summary,
                      style: const TextStyle(
                          fontSize: 11, color: Colors.black54, height: 1.3)),
                ])),
          ]),
        ),
      );
}

class OfficialCard extends StatelessWidget {
  const OfficialCard({super.key});
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 9),
            child: Row(children: [
              const CircleAvatar(
                  backgroundColor: Color(0xFFE2F0F8),
                  foregroundColor: Colors.blue,
                  child: Icon(Icons.apartment)),
              const SizedBox(width: 10),
              const Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Row(children: [
                      Flexible(
                          child: Text('Kanyakumari District Updates',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 12))),
                      SizedBox(width: 5),
                      Icon(Icons.verified, color: Colors.blue, size: 15)
                    ]),
                    Text('Kanyakumari District · 42m',
                        style: TextStyle(fontSize: 11.5, color: Colors.black54)),
                  ])),
              IconButton(onPressed: () {}, icon: const Icon(Icons.more_horiz)),
            ]),
          ),
          const PostMedia(
              title: 'RAIN\nALERT',
              subtitle: 'KANYAKUMARI DISTRICT',
              icon: Icons.cloudy_snowing,
              colors: [Color(0xFF173C5A), Color(0xFF498FA6)],
              official: true),
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 7, 12, 11),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _SocialBar(likes: '248', comments: '31'),
              SizedBox(height: 8),
              Text('248 likes',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              SizedBox(height: 5),
              Text.rich(TextSpan(
                  style: TextStyle(
                      fontSize: 12, height: 1.35, color: Colors.black),
                  children: [
                    TextSpan(
                        text: 'kk_updates ',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    TextSpan(
                        text:
                            'Heavy rain is forecast this evening. Avoid low-lying roads and follow verified district advisories.')
                  ])),
              SizedBox(height: 5),
              Text('View all 31 comments',
                  style: TextStyle(fontSize: 12, color: Colors.black54)),
              SizedBox(height: 4),
              Text('Official source · District Disaster Management',
                  style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF1677A6),
                      fontWeight: FontWeight.w600)),
            ]),
          ),
        ],
      );
}

class PostCard extends StatelessWidget {
  final String name, handle, body, location, likes, comments;
  final String mediaTitle;
  final IconData mediaIcon;
  final List<Color> colors;
  final String? assetPath;
  final String? badge;
  const PostCard({
    super.key,
    required this.name,
    required this.handle,
    required this.body,
    required this.location,
    required this.likes,
    required this.comments,
    required this.mediaTitle,
    required this.mediaIcon,
    required this.colors,
    this.assetPath,
    this.badge,
  });
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 7, 8, 6),
            child: Row(children: [
              CircleAvatar(
                  radius: 17,
                  backgroundColor: const Color(0xFFE7EEE9),
                  child: Text(name[0],
                      style: const TextStyle(
                          color: deepGreen, fontWeight: FontWeight.bold))),
              const SizedBox(width: 8),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Row(children: [
                      Text(name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 12)),
                      if (badge != null) ...[
                        const SizedBox(width: 5),
                        const Icon(Icons.verified,
                            color: Colors.green, size: 14)
                      ]
                    ]),
                    Text('$location · 2h',
                        style: const TextStyle(
                            fontSize: 11.5, color: Colors.black54)),
                  ])),
              const Icon(Icons.more_horiz),
            ]),
          ),
          PostMedia(
              title: mediaTitle,
              subtitle: location.toUpperCase(),
              icon: mediaIcon,
              colors: colors,
              assetPath: assetPath),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 9),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _SocialBar(likes: likes, comments: comments),
              const SizedBox(height: 5),
              Text('$likes likes',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text.rich(TextSpan(
                  style: const TextStyle(
                      fontSize: 12, height: 1.3, color: Colors.black),
                  children: [
                    TextSpan(
                        text: '$handle ',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    TextSpan(text: body)
                  ])),
              const SizedBox(height: 3),
              Text('View all $comments comments',
                  style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ]),
          ),
        ],
      );
}

class PostMedia extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  final List<Color> colors;
  final bool official;
  final String? assetPath;
  const PostMedia(
      {super.key,
      required this.title,
      required this.subtitle,
      required this.icon,
      required this.colors,
      this.official = false,
      this.assetPath});
  @override
  Widget build(BuildContext context) => AspectRatio(
      aspectRatio: 1.75,
      child: Container(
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
                          colors: [Colors.transparent, Color(0xB3000000)]))),
            if (assetPath == null)
              Positioned(
                  right: -20,
                  bottom: -20,
                  child: Icon(icon,
                      size: 150, color: Colors.white.withValues(alpha: .12))),
            Positioned(
                left: 18,
                right: 18,
                bottom: 18,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (official)
                        Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 5),
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20)),
                            child: const Text('OFFICIAL UPDATE',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF1677A6)))),
                      Text(title,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              fontWeight: FontWeight.w900,
                              height: .9,
                              letterSpacing: -1.5)),
                      const SizedBox(height: 5),
                      Text(subtitle,
                          style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.6))
                    ]))
          ])));
}

class _SocialBar extends StatefulWidget {
  final String likes, comments;
  const _SocialBar({required this.likes, required this.comments});
  @override
  State<_SocialBar> createState() => _SocialBarState();
}

class _SocialBarState extends State<_SocialBar> {
  bool liked = false;
  bool saved = false;
  @override
  Widget build(BuildContext context) => Row(
        children: [
          GestureDetector(
            onTap: () => setState(() => liked = !liked),
            child: AnimatedScale(
              scale: liked ? 1.12 : 1,
              duration: const Duration(milliseconds: 180),
              child: Icon(liked ? Icons.favorite : Icons.favorite_border,
                  size: 24,
                  color: liked ? const Color(0xFFED4956) : Colors.black),
            ),
          ),
          const SizedBox(width: 15),
          const Icon(Icons.mode_comment_outlined, size: 22),
          const SizedBox(width: 15),
          const Icon(Icons.send_outlined, size: 22),
          const Spacer(),
          GestureDetector(
            onTap: () => setState(() => saved = !saved),
            child:
                Icon(saved ? Icons.bookmark : Icons.bookmark_border, size: 24),
          ),
        ],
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
                    color: const Color(0xFFF1F1F1),
                    borderRadius: BorderRadius.circular(10)),
                child: const TextField(
                    decoration: InputDecoration(
                        prefixIcon: Icon(Icons.search, color: Colors.black54),
                        hintText: 'Search Kanyakumari',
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
                  assetPath: 'assets/images/kanyakumari-sunrise.png'),
              ExploreMediaTile('LOCAL FOOD', Icons.restaurant_outlined,
                  [Color(0xFFB85C38), Color(0xFFF1A65A)]),
              ExploreMediaTile('THIRPARAPPU', Icons.waterfall_chart_outlined,
                  [Color(0xFF176B87), Color(0xFF64CCC5)]),
              ExploreMediaTile('SERVICE', Icons.handyman_outlined,
                  [Color(0xFF5D4037), Color(0xFFA1887F)]),
              ExploreMediaTile('VIVEKANANDA', Icons.temple_hindu_outlined,
                  [Color(0xFF1B4965), Color(0xFF5FA8D3)],
                  assetPath: 'assets/images/vivekananda-rock.png'),
              ExploreMediaTile('JOBS', Icons.work_outline,
                  [Color(0xFF355070), Color(0xFF6D597A)]),
              ExploreMediaTile('MUTTOM', Icons.waves_outlined,
                  [Color(0xFF006D77), Color(0xFF83C5BE)],
                  assetPath: 'assets/images/muttom-lighthouse.png'),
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
          border: Border.all(color: const Color(0xFFDDDDDD)),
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
      rating: remote.rating > 0 ? remote.rating.toStringAsFixed(1) : 'New',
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
        rating: remote.rating.toStringAsFixed(1),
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

const kumariPlaces = [
  KumariPlace(
      id: 'l1',
      name: 'Vivekananda Rock Memorial',
      area: 'Kanyakumari',
      category: 'Places',
      description:
          'Iconic sea memorial with panoramic views where three seas meet.',
      rating: '4.8',
      reviews: '18.4K',
      price: '₹20–₹50',
      icon: Icons.temple_hindu_outlined,
      assetPath: 'assets/images/vivekananda-rock.png',
      x: .55,
      y: .81),
  KumariPlace(
      id: 'l2',
      name: 'Muttom Lighthouse',
      area: 'Muttom',
      category: 'Places',
      description:
          'Clifftop lighthouse, quiet beach and one of Kumari’s best sunsets.',
      rating: '4.6',
      reviews: '3.2K',
      price: 'Free',
      icon: Icons.wb_twilight_outlined,
      assetPath: 'assets/images/muttom-lighthouse.png',
      x: .18,
      y: .48),
  KumariPlace(
      id: 'l3',
      name: 'Thirparappu Falls',
      area: 'Thirparappu',
      category: 'Places',
      description:
          'Family-friendly waterfall with bathing area and riverside temple.',
      rating: '4.5',
      reviews: '9.7K',
      price: '₹10–₹30',
      icon: Icons.waterfall_chart_outlined,
      assetPath: 'assets/images/kanyakumari-sunrise.png',
      x: .63,
      y: .16),
  KumariPlace(
      id: 'l4',
      name: 'Cape Road Bazaar',
      area: 'Kanyakumari',
      category: 'Shops',
      description:
          'Shell crafts, souvenirs, local snacks and colourful coastal finds.',
      rating: '4.3',
      reviews: '1.8K',
      price: '₹50+',
      icon: Icons.shopping_bag_outlined,
      x: .69,
      y: .72),
  KumariPlace(
      id: 'l5',
      name: 'Nagercoil Handicrafts',
      area: 'Nagercoil',
      category: 'Shops',
      description:
          'Locally made palm-leaf products, textiles and traditional gifts.',
      rating: '4.4',
      reviews: '860',
      price: '₹100+',
      icon: Icons.store_outlined,
      x: .35,
      y: .58),
  KumariPlace(
      id: 'l6',
      name: 'Vadasery Market',
      area: 'Nagercoil',
      category: 'Markets',
      description:
          'Busy local market for fresh produce, flowers, spices and daily goods.',
      rating: '4.2',
      reviews: '2.6K',
      price: '₹20+',
      icon: Icons.storefront_outlined,
      x: .43,
      y: .49),
  KumariPlace(
      id: 'l7',
      name: 'Monday Market',
      area: 'Thingal Nagar',
      category: 'Markets',
      description:
          'A well-known weekly market with produce, clothing and street food.',
      rating: '4.1',
      reviews: '1.2K',
      price: '₹20+',
      icon: Icons.local_mall_outlined,
      x: .2,
      y: .29),
  KumariPlace(
      id: 'l8',
      name: 'S.L.B. Government School',
      area: 'Nagercoil',
      category: 'Schools',
      description:
          'Established government higher secondary school in central Nagercoil.',
      rating: '4.3',
      reviews: '420',
      price: 'Government',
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
      rating: '4.5',
      reviews: '610',
      price: 'Contact school',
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
      rating: '4.5',
      reviews: '2.1K',
      price: 'See courses',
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
      rating: '4.2',
      reviews: '740',
      price: 'See courses',
      icon: Icons.account_balance_outlined,
      x: .57,
      y: .46),
];

class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key});
  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  final search = TextEditingController();
  int selected = 0;
  bool loading = true;
  final categories = const [
    'All',
    'Electrician',
    'Plumber',
    'Cleaning',
    'AC repair',
    'Mechanic'
  ];
  List<ProviderSummary> providers = const [
    ProviderSummary(
      id: 's1',
      name: 'Johnson Electricals',
      category: 'Electrician',
      locality: 'Nagercoil',
      availability: 'Available today',
      description: 'Residential electrical repairs and safety inspections.',
      serviceArea: 'Nagercoil and nearby localities',
      rating: 4.9,
      jobsCompleted: 126,
      startingPrice: 350,
      averageResponseMinutes: 30,
      available: true,
      verified: true,
    ),
    ProviderSummary(
      id: 's2',
      name: 'Devi Home Care',
      category: 'Cleaning',
      locality: 'Vadasery',
      availability: 'Tomorrow',
      description: 'Home cleaning and move-in deep cleaning.',
      serviceArea: 'Vadasery and Nagercoil',
      rating: 4.8,
      jobsCompleted: 89,
      startingPrice: 600,
      averageResponseMinutes: 180,
      available: true,
      verified: true,
    ),
    ProviderSummary(
      id: 's3',
      name: 'Kumari AC Services',
      category: 'AC repair',
      locality: 'Marthandam',
      availability: 'Available today',
      description: 'AC installation, repair and maintenance.',
      serviceArea: 'Marthandam and western Kanyakumari',
      rating: 4.7,
      jobsCompleted: 211,
      startingPrice: 450,
      averageResponseMinutes: 45,
      available: true,
      verified: true,
    ),
  ];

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
      if (mounted && loaded.isNotEmpty) setState(() => providers = loaded);
    } on ApiException {
      // Curated verified providers remain usable offline.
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
          title: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Kumari Help Network'),
                Text('Verified local professionals',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
              ]),
          actions: [
            TextButton.icon(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const MyBookingsScreen())),
                icon: const Icon(Iconsax.calendar_tick, size: 17),
                label: const Text('Bookings', style: TextStyle(fontSize: 11))),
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
                      decoration: const InputDecoration(
                          prefixIcon: Icon(Iconsax.search_normal),
                          hintText: 'Search electricians, plumbers, repairs…'),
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
                  const Expanded(
                      child: Text('Available professionals',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w900))),
                  if (loading)
                    const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: 7),
                  Text('${visible.length} results',
                      style:
                          const TextStyle(fontSize: 11, color: Colors.black45)),
                ]),
                const SizedBox(height: 8),
                ...visible.map((provider) => _ProviderCard(
                      provider: provider,
                      icon: _iconFor(provider.category),
                    )),
                if (visible.isEmpty && !loading)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Text('No providers match this search.',
                        textAlign: TextAlign.center),
                  ),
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
                        style: const TextStyle(
                            fontSize: 11, color: Colors.black54)),
                    const SizedBox(height: 6),
                    Wrap(spacing: 8, runSpacing: 3, children: [
                      Text('★ ${provider.rating}',
                          style: const TextStyle(
                              color: Color(0xFFD97706),
                              fontSize: 11,
                              fontWeight: FontWeight.w800)),
                      Text('${provider.jobsCompleted} jobs',
                          style: const TextStyle(fontSize: 11)),
                      Text(provider.availability,
                          style: const TextStyle(
                              color: Color(0xFF059669),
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
                    style: const TextStyle(
                        color: green,
                        fontSize: 12,
                        fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                const Icon(Icons.chevron_right, color: Colors.black38),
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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Describe the work in at least 10 characters.')));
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
          SnackBar(content: Text('Request sent · ${booking.providerName}')));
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
              const CircleAvatar(
                  backgroundColor: Color(0x1F7C3AED),
                  child: Icon(Icons.handyman_outlined, color: green)),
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
                        style: const TextStyle(
                            fontSize: 11.5, color: Colors.black54)),
                  ])),
            ]),
            const SizedBox(height: 14),
            Text(widget.provider.description,
                style: const TextStyle(fontSize: 12, height: 1.4)),
            const SizedBox(height: 7),
            Text('Service area: ${widget.provider.serviceArea}',
                style: const TextStyle(fontSize: 11, color: Colors.black54)),
            if (widget.provider.averageResponseMinutes != null)
              Text(
                  'Typical response: about ${widget.provider.averageResponseMinutes} minutes',
                  style: const TextStyle(fontSize: 11, color: Colors.black54)),
            const SizedBox(height: 16),
            TextField(
              controller: description,
              maxLines: 4,
              decoration: const InputDecoration(
                  labelText: 'What help do you need?',
                  hintText: 'Describe the problem and preferred timing'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: locality,
              decoration: const InputDecoration(
                  labelText: 'Service locality',
                  prefixIcon: Icon(Iconsax.location)),
            ),
            const SizedBox(height: 14),
            const Text(
                'Your contact details are shared only after you submit this request. Price is confirmed by the provider before work begins.',
                style: TextStyle(fontSize: 11, color: Colors.black45)),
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
                label: const Text('Request this provider'),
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

  Future<void> _cancel(BookingSummary booking) async {
    try {
      final updated = await ApiClient.instance.cancelBooking(booking.id);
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
        appBar: AppBar(title: const Text('My service bookings')),
        body: RefreshIndicator(
          onRefresh: _load,
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : error != null
                  ? ListView(padding: const EdgeInsets.all(28), children: [
                      const Icon(Icons.lock_outline, size: 42, color: green),
                      const SizedBox(height: 12),
                      Text(error!, textAlign: TextAlign.center),
                    ])
                  : bookings.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(28),
                          children: const [
                              Icon(Iconsax.calendar_remove,
                                  size: 46, color: green),
                              SizedBox(height: 12),
                              Text('No service bookings yet.',
                                  textAlign: TextAlign.center),
                            ])
                      : ListView.builder(
                          padding: const EdgeInsets.all(14),
                          itemCount: bookings.length,
                          itemBuilder: (_, i) {
                            final booking = bookings[i];
                            final color = _statusColor(booking.status);
                            final cancellable = booking.status == 'requested' ||
                                booking.status == 'confirmed';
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
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: Colors.black54)),
                                    const SizedBox(height: 8),
                                    Text(booking.description,
                                        style: const TextStyle(
                                            fontSize: 11.5, height: 1.35)),
                                    if (booking.quotedPrice != null) ...[
                                      const SizedBox(height: 7),
                                      Text('Quote: ₹${booking.quotedPrice}',
                                          style: const TextStyle(
                                              color: green,
                                              fontWeight: FontWeight.w800)),
                                    ],
                                    if (cancellable) ...[
                                      const SizedBox(height: 9),
                                      TextButton.icon(
                                          onPressed: () => _cancel(booking),
                                          icon:
                                              const Icon(Icons.close, size: 15),
                                          label: const Text('Cancel request')),
                                    ],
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
  List<_WorkItem> listings = const [
    _WorkItem('Front Desk Executive', 'Coastal Care Hospital', 'Jobs',
        'Nagercoil', '₹14K–₹18K / month', Icons.badge_outlined),
    _WorkItem('Flutter Developer', 'Kumari Digital Studio', 'Jobs', 'Nagercoil',
        '₹25K–₹40K / month', Icons.code),
    _WorkItem('Electrician Required', 'Vadasery Home Services', 'Services',
        'Vadasery', '₹700 / visit', Icons.electrical_services_outlined),
    _WorkItem('Weekend Event Assistant', 'Town Hall Events', 'Part-time',
        'Nagercoil', '₹800 / day', Icons.celebration_outlined),
    _WorkItem('Delivery Partner', 'Kumari Local Mart', 'Part-time', 'Nagercoil',
        '₹18K + incentives', Icons.delivery_dining_outlined),
    _WorkItem('Home Tutor – Mathematics', 'Independent family', 'Services',
        'Ramanputhoor', '₹400 / hour', Icons.menu_book_outlined),
  ];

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
                item.verified))
            .toList();
      });
    } on ApiException {
      // Keep curated listings available offline.
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = selected == 0
        ? listings
        : listings.where((item) => item.type == filters[selected]).toList();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0x96FFFFFF),
        surfaceTintColor: Colors.transparent,
        title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Work in Nagercoil',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text('Local jobs, services and flexible work',
                  style: TextStyle(fontSize: 11.5, color: Colors.black54)),
            ]),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.bookmark_border))
        ],
      ),
      body: ListView(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search work in Nagercoil',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                  onPressed: () {}, icon: const Icon(Icons.tune_outlined)),
            ),
          ),
        ),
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
          child: const Row(children: [
            CircleAvatar(
                backgroundColor: Colors.white24,
                foregroundColor: Colors.white,
                child: Icon(Icons.location_on_outlined)),
            SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text('Nagercoil opportunities',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w800)),
                  Text('New listings are verified before publishing',
                      style: TextStyle(color: Colors.white70, fontSize: 11)),
                ])),
            Text('18 new',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text('${visible.length} opportunities',
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 4),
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
  const _WorkItem(
      this.title, this.company, this.type, this.locality, this.pay, this.icon,
      [this.description = '', this.verified = false]);
}

class _WorkCard extends StatelessWidget {
  final _WorkItem item;
  const _WorkCard({required this.item});
  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        elevation: 0,
        color: const Color(0xA8FFFFFF),
        shape: RoundedRectangleBorder(
            side: const BorderSide(color: Color(0xBFFFFFFF), width: 1.1),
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
                Text(item.title,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
                Text('${item.company} · ${item.locality}',
                    style:
                        const TextStyle(color: Colors.black54, fontSize: 12)),
                const SizedBox(height: 10),
                Text(item.pay,
                    style: const TextStyle(
                        color: green, fontWeight: FontWeight.w800)),
                if (item.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(item.description,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12)),
                ],
                const SizedBox(height: 16),
                FilledButton(
                    onPressed: () {},
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(44)),
                    child: const Text('View contact & apply')),
              ]),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              CircleAvatar(
                  radius: 23,
                  backgroundColor: const Color(0xFFE7F1EC),
                  foregroundColor: green,
                  child: Icon(item.icon)),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(item.title,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w800)),
                    Text('${item.company} · ${item.locality}',
                        style: const TextStyle(
                            fontSize: 11, color: Colors.black54)),
                    const SizedBox(height: 5),
                    Text(item.pay,
                        style: const TextStyle(
                            fontSize: 11.5,
                            color: green,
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
        places = remote.map((item) {
          final base = fallbackById[item.id];
          return base != null ? base.merge(item) : KumariPlace.fromRemote(item);
        }).toList();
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

  void openPlace(KumariPlace place) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PlaceDetailScreen(place: place)),
      );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 900) return _legacyBuild(context);
          return Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: const Color(0x9EFFFFFF),
              foregroundColor: ink,
              title: const Row(children: [
                Icon(Iconsax.map_1, color: pulse),
                SizedBox(width: 9),
                Text('Kumari Guide',
                    style: TextStyle(color: ink, fontWeight: FontWeight.w900)),
              ]),
              actions: [
                SizedBox(
                  width: 260,
                  child: TextField(
                    onChanged: (value) => setState(() => query = value),
                    style: const TextStyle(color: ink),
                    decoration: const InputDecoration(
                        hintText: 'Search places in Kumari',
                        hintStyle: TextStyle(color: Colors.black45),
                        prefixIcon:
                            Icon(Iconsax.search_normal, color: Colors.black54),
                        fillColor: Color(0xA8FFFFFF)),
                  ),
                ),
                IconButton(
                    tooltip: 'Add a place',
                    onPressed: _openAdd,
                    icon: const Icon(Icons.add_location_alt_outlined,
                        color: ink)),
                const SizedBox(width: 14),
              ],
            ),
            body: Column(children: [
              Container(
                height: 52,
                color: const Color(0x73FFFFFF),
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
                                  ? 'Top places around you'
                                  : filters[filter],
                              style: const TextStyle(
                                  color: ink,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900)),
                          const Spacer(),
                          Text('${visible.length} results',
                              style: const TextStyle(
                                  color: Colors.black45, fontSize: 11.5)),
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
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Explore Kumari',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text('Places, shops & markets',
                  style: TextStyle(fontSize: 11.5, color: Colors.black54)),
            ],
          ),
          actions: [
            IconButton(onPressed: () {}, icon: const Icon(Iconsax.gps))
          ],
        ),
        body: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    onChanged: (value) => setState(() => query = value),
                    decoration: const InputDecoration(
                        hintText: 'Search shops, schools, offices, places…',
                        prefixIcon: Icon(Icons.search)),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                    tooltip: 'Add a place',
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
                  color: const Color(0xFFE9F1E7),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFD6E2D2)),
                ),
                child: LayoutBuilder(builder: (_, constraints) {
                  return Stack(children: [
                    const Positioned(
                        right: -38,
                        bottom: -20,
                        child: CircleAvatar(
                            radius: 112, backgroundColor: Color(0xFFBCE1E8))),
                    Positioned(
                      left: -20,
                      top: 135,
                      child: Transform.rotate(
                        angle: -.18,
                        child: Container(
                            width: constraints.maxWidth + 55,
                            height: 8,
                            color: Colors.white.withValues(alpha: .9)),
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
                            color: Colors.white.withValues(alpha: .85)),
                      ),
                    ),
                    const Positioned(
                      left: 12,
                      bottom: 10,
                      child: Row(children: [
                        Icon(Icons.waves, size: 15, color: Color(0xFF32879A)),
                        SizedBox(width: 4),
                        Text('INDIAN OCEAN',
                            style: TextStyle(
                                fontSize: 10,
                                color: Color(0xFF32879A),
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
                                      Border.all(color: Colors.white, width: 3),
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
                                    color: Colors.white,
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
                Text(filter == 0 ? 'Popular around you' : filters[filter],
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w800)),
                const Spacer(),
                Text('${visible.length} results',
                    style:
                        const TextStyle(fontSize: 11.5, color: Colors.black54)),
              ]),
            ),
            const SizedBox(height: 6),
            ...visible.take(150).map((place) =>
                _PlaceResultCard(place: place, onTap: () => openPlace(place))),
            if (visible.length > 150)
              const Padding(
                padding: EdgeInsets.all(14),
                child: Text('Showing the first 150. Search or pick a category to narrow down.',
                    style: TextStyle(fontSize: 12, color: Colors.black54)),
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
            if (place.assetPath != null)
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
                              color: green,
                              borderRadius: BorderRadius.circular(10)),
                          child: Text(place.category.toUpperCase(),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900))),
                      const Spacer(),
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
                      Text('${place.area} · ${place.price}',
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
            MarkerLayer(
              markers: widget.places
                  .map((place) => Marker(
                        point: place.mapPoint,
                        width: 48,
                        height: 48,
                        child: GestureDetector(
                          onTap: () => widget.onTap(place),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient:
                                  const LinearGradient(colors: [pulse, green]),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: const [
                                BoxShadow(color: Colors.black54, blurRadius: 10)
                              ],
                            ),
                            child:
                                Icon(place.icon, color: Colors.white, size: 19),
                          ),
                        ),
                      ))
                  .toList(),
            ),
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
                onTap: () =>
                    controller.move(const LatLng(8.1833, 77.4119), 13)),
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
            child: const Row(children: [
              Icon(Iconsax.map_1, color: aqua, size: 15),
              SizedBox(width: 6),
              Text('LIVE KUMARI MAP',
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
            const Positioned(
                left: 18,
                top: 18,
                child: Text('KANYAKUMARI DISTRICT',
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
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: const [
                          BoxShadow(color: Colors.black45, blurRadius: 10)
                        ],
                      ),
                      child: Icon(place.icon, color: Colors.white, size: 18),
                    ),
                  ),
                )),
            Positioned(
              right: 15,
              bottom: 18,
              child: Column(children: [
                _MapControl(icon: Iconsax.gps, onTap: () {}),
                const SizedBox(height: 7),
                _MapControl(icon: Iconsax.add, onTap: () {}),
                const SizedBox(height: 7),
                _MapControl(icon: Iconsax.minus, onTap: () {}),
              ]),
            ),
            Positioned(
              left: 16,
              bottom: 16,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                    color: const Color(0xDD171A1C),
                    borderRadius: BorderRadius.circular(10)),
                child: const Row(children: [
                  Icon(Iconsax.map_1, color: aqua, size: 15),
                  SizedBox(width: 6),
                  Text('Explore map',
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
                child: place.assetPath == null
                    ? Container(
                        color: const Color(0xFFE3EFEA),
                        child: Icon(place.icon, color: green, size: 30))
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
                        style: const TextStyle(
                            fontSize: 11, color: Colors.black54)),
                    const SizedBox(height: 5),
                    Row(children: [
                      const Icon(Icons.star, color: Colors.amber, size: 14),
                      Text(' ${place.rating} (${place.reviews})',
                          style: const TextStyle(fontSize: 11.5)),
                      const SizedBox(width: 10),
                      Text(place.price,
                          style: const TextStyle(
                              color: green,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800)),
                    ])
                  ]),
            ),
            const Icon(Icons.chevron_right, color: Colors.black38),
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
                _PlaceMetric(
                    Icons.star, place.rating, '${place.reviews} reviews'),
                _PlaceMetric(
                    Icons.payments_outlined, place.price, 'Typical price'),
                _PlaceMetric(Icons.schedule, place.hours ?? 'Hours not listed',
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
                        label: const Text('Directions'))),
                const SizedBox(width: 8),
                Expanded(
                    child: OutlinedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.bookmark_border),
                        label: const Text('Save'))),
              ]),
              if (place.address != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(place.address!,
                      style: const TextStyle(fontSize: 12, color: Colors.black54)),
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
                      label: const Text('Website')),
                if (place.videoUrl != null &&
                    place.videoUrl!.startsWith('https://'))
                  TextButton.icon(
                      onPressed: () => launchUrl(Uri.parse(place.videoUrl!),
                          mode: LaunchMode.externalApplication),
                      icon: const Icon(Icons.play_circle_outline, size: 18),
                      label: const Text('Watch video')),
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
          Icon(icon, size: 19, color: green),
          const SizedBox(height: 4),
          Text(value,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, color: Colors.black54)),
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
        const Expanded(
          child: Text('Visitor reviews',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        ),
        if (canReview)
          TextButton.icon(
              onPressed: _write,
              icon: const Icon(Icons.rate_review_outlined, size: 18),
              label: const Text('Write a review')),
      ]),
      const SizedBox(height: 6),
      if (error != null)
        Text(error!, style: const TextStyle(color: Colors.black54))
      else if (items == null)
        const Center(child: CircularProgressIndicator())
      else if (items.isEmpty)
        Text(
            canReview
                ? 'No reviews yet. Be the first to share what you thought.'
                : 'Reviews open once this place is added to the community directory.',
            style: const TextStyle(color: Colors.black54))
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
          const Text('Rate this place',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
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
                const InputDecoration(hintText: 'What was it like?'),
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
          leading: const CircleAvatar(
            radius: 25,
            backgroundColor: Color(0xFFF3E9DF),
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
            '$type · $place\n★ $rating · $price',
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
                decoration: const BoxDecoration(
                  color: Color(0xFFE3F0ED),
                  borderRadius:
                      BorderRadius.horizontal(left: Radius.circular(18)),
                ),
                child: const Center(
                  child: Icon(Icons.landscape, size: 38, color: green),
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
                            const TextStyle(fontSize: 11, color: Colors.black54),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        distance,
                        style: const TextStyle(
                          fontSize: 11,
                          color: green,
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

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  int step = 0;
  bool submitting = false;
  String category = 'Road damage';
  final title = TextEditingController();
  final description = TextEditingController();

  List<Widget> get content {
    if (step == 0) {
      return [
        const Text(
          'What is the problem?',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 7),
        const Text(
          'Choose the closest category. You can add details next.',
          style: TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 20),
        RadioGroup<String>(
          groupValue: category,
          onChanged: (next) => setState(() => category = next!),
          child: Column(
            children: [
              'Road damage',
              'Garbage',
              'Water supply',
              'Drainage',
              'Electricity',
              'Streetlight',
              'Public transport',
              'Other',
            ]
                .map(
                  (value) => RadioListTile<String>(
                    value: value,
                    title: Text(value),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    tileColor: const Color(0x9EFFFFFF),
                  ),
                )
                .toList(),
          ),
        ),
      ];
    }
    if (step == 1) {
      return [
        const Text(
          'Add clear details',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: title,
          decoration: const InputDecoration(
            labelText: 'Short title',
            hintText: 'Example: Deep pothole near school',
          ),
        ),
        const SizedBox(height: 13),
        TextField(
          controller: description,
          maxLines: 5,
          decoration: const InputDecoration(
            labelText: 'What happened?',
            hintText: 'Describe the location and safety impact',
          ),
        ),
        const SizedBox(height: 13),
        const Card(
          child: ListTile(
            leading: Icon(Icons.add_a_photo_outlined, color: green),
            title: Text('Add photo or video'),
            subtitle: Text('Do not include faces unless necessary'),
            trailing: Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: ListTile(
            leading: const Icon(Icons.my_location, color: green),
            title: const Text('Use current location'),
            subtitle: const Text(
              'You control whether precise location is shared',
            ),
            trailing: Switch(value: true, onChanged: (_) {}),
          ),
        ),
      ];
    }
    return [
      const Text(
        'Review and submit',
        style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 18),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                category,
                style: const TextStyle(
                  color: green,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                title.text.isEmpty ? 'Untitled report' : title.text,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                description.text.isEmpty
                    ? 'No description provided'
                    : description.text,
              ),
              const SizedBox(height: 12),
              const Row(
                children: [
                  Icon(Icons.location_on_outlined, size: 17),
                  Text(' Current location · private precision'),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 13),
      Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF1D6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: Color(0xFFA56500)),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'This starts as a community-submitted report. We will clearly tell you if a government department officially acknowledges it.',
                style: TextStyle(fontSize: 12, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  Future<void> continueFlow() async {
    if (step < 2) {
      if (step == 1 &&
          (title.text.trim().length < 5 ||
              description.text.trim().length < 10)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Add a clear title and description to continue.')));
        return;
      }
      setState(() => step++);
      return;
    }
    setState(() => submitting = true);
    try {
      final receipt = await ApiClient.instance.createComplaint(
        title: title.text.trim(),
        category: category,
        description: description.text.trim(),
        locality: 'Nagercoil',
      );
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.check_circle, color: green, size: 44),
          title: const Text('Report submitted'),
          content: Text(
            'Reference ${receipt.reference}\n\nThis is currently community submitted. You can track every update from your profile.',
          ),
          actions: [
            FilledButton(
              onPressed: () =>
                  Navigator.popUntil(context, (route) => route.isFirst),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Report a problem'),
          backgroundColor: const Color(0x96FFFFFF),
          surfaceTintColor: Colors.transparent,
        ),
        body: SafeArea(
          child: Column(
            children: [
              LinearProgressIndicator(value: (step + 1) / 3),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: content,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed: submitting ? null : continueFlow,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : Text(step < 2 ? 'Continue' : 'Submit report'),
                ),
              ),
            ],
          ),
        ),
      );

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    super.dispose();
  }
}

class ReelsScreen extends StatefulWidget {
  final bool embedded;
  const ReelsScreen({super.key, this.embedded = false});
  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  int selected = 0;
  final filters = const ['All', 'Problems', 'Travel', 'Food', 'Dresses'];

  @override
  Widget build(BuildContext context) {
    final clips = const [
      ReelItem(
          category: 'Problems',
          asset: 'assets/images/muttom-lighthouse.png',
          user: 'nagercoil_watch',
          caption:
              'The old railway bridge needs a safety inspection before monsoon.',
          location: 'Nagercoil Railway Bridge',
          likes: '2,841'),
      ReelItem(
          category: 'Travel',
          asset: 'assets/images/vivekananda-rock.png',
          user: 'kumari_travel',
          caption:
              'Morning visit to Nagaraja Temple — a peaceful place in the city.',
          location: 'Nagaraja Temple, Nagercoil',
          likes: '9,214'),
      ReelItem(
          category: 'Food',
          asset: 'assets/images/kanyakumari-sunrise.png',
          user: 'nanjil_foodie',
          caption:
              'The Nanjil biryani here was flavourful and served piping hot! 🍛',
          location: 'Nanjil Biryani House, Nagercoil',
          likes: '6,730',
          shopLabel: 'Order food',
          shopUrl: 'https://www.google.com/search?q=Nanjil+biryani+Nagercoil'),
      ReelItem(
          category: 'Dresses',
          asset: 'assets/images/muttom-lighthouse.png',
          user: 'kumari_style',
          caption: 'New festive cotton collection from a local Nagercoil shop.',
          location: 'Cape Fashion Street, Nagercoil',
          likes: '4,128',
          shopLabel: 'Shop similar',
          shopUrl:
              'https://www.flipkart.com/clothing-and-accessories/pr?sid=clo'),
    ];
    final visible = selected == 0
        ? clips
        : clips.where((clip) => clip.category == filters[selected]).toList();
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: PageView(
              scrollDirection: Axis.vertical,
              children: visible,
            ),
          ),
        ),
        SafeArea(
          child: Column(children: [
            Row(children: [
              if (!widget.embedded)
                IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back,
                        color: Colors.white, size: 28))
              else
                const SizedBox(width: 12),
              const Expanded(
                  child: Text('Clips',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900))),
              IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.camera_alt_outlined,
                      color: Colors.white, size: 27)),
            ]),
            SizedBox(
              height: 38,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                scrollDirection: Axis.horizontal,
                itemCount: filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (_, i) => ChoiceChip(
                  label: Text(filters[i]),
                  selected: selected == i,
                  showCheckmark: false,
                  selectedColor: Colors.white,
                  backgroundColor: Colors.black54,
                  side: const BorderSide(color: Colors.white38),
                  labelStyle: TextStyle(
                      fontSize: 11.5,
                      color: selected == i ? Colors.black : Colors.white),
                  onSelected: (_) => setState(() => selected = i),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class ReelItem extends StatefulWidget {
  final String category, asset, user, caption, location, likes;
  final String? shopLabel, shopUrl;
  const ReelItem(
      {super.key,
      required this.category,
      required this.asset,
      required this.user,
      required this.caption,
      required this.location,
      required this.likes,
      this.shopLabel,
      this.shopUrl});
  @override
  State<ReelItem> createState() => _ReelItemState();
}

class _ReelItemState extends State<ReelItem> {
  bool liked = false;

  void _openLocation() => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MapScreen()),
      );

  Future<void> _openShop() async {
    final rawUrl = widget.shopUrl;
    if (rawUrl == null) return;
    final opened = await launchUrl(Uri.parse(rawUrl),
        mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the shop link.')));
    }
  }

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        Image.asset(widget.asset, fit: BoxFit.cover),
        const DecoratedBox(
            decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [
              0,
              .55,
              1
            ],
                    colors: [
              Color(0x33000000),
              Colors.transparent,
              Color(0xCC000000)
            ]))),
        Positioned(
            left: 14,
            right: 72,
            bottom: 32,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const CircleAvatar(
                    radius: 17,
                    backgroundColor: Colors.white,
                    child: Text('ந',
                        style: TextStyle(
                            color: green, fontWeight: FontWeight.w900))),
                const SizedBox(width: 9),
                Text(widget.user,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800)),
                const SizedBox(width: 4),
                const Icon(Icons.verified, color: Colors.white, size: 14),
                const SizedBox(width: 10),
                AuroraGlassSurface(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    radius: 12,
                    blur: 16,
                    tint: const Color(0x42000000),
                    child: const Text('Follow',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700))),
              ]),
              const SizedBox(height: 10),
              Text(widget.caption,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 12, height: 1.35)),
              const SizedBox(height: 7),
              GestureDetector(
                onTap: _openLocation,
                child: AuroraGlassSurface(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                  radius: 18,
                  blur: 16,
                  tint: const Color(0x52000000),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.location_on,
                        color: Colors.white, size: 14),
                    const SizedBox(width: 3),
                    Flexible(
                        child: Text(widget.location,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 11.5))),
                    const SizedBox(width: 3),
                    const Icon(Icons.open_in_new,
                        color: Colors.white70, size: 11),
                  ]),
                ),
              ),
              if (widget.shopLabel != null) ...[
                const SizedBox(height: 7),
                GestureDetector(
                  onTap: _openShop,
                  child: AuroraGlassSurface(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    radius: 14,
                    blur: 18,
                    tint: const Color(0xCFFFFFFF),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.shopping_bag_outlined,
                          color: Colors.black, size: 15),
                      const SizedBox(width: 5),
                      Text(widget.shopLabel!,
                          style: const TextStyle(
                              color: Colors.black,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_outward,
                          color: Colors.black, size: 12),
                    ]),
                  ),
                ),
              ],
            ])),
        Positioned(
            right: 10,
            bottom: 30,
            child: AuroraGlassSurface(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              radius: 26,
              blur: 18,
              tint: const Color(0x42000000),
              child: Column(children: [
                GestureDetector(
                    onTap: () => setState(() => liked = !liked),
                    child: Icon(liked ? Icons.favorite : Icons.favorite_border,
                        color: liked ? const Color(0xFFED4956) : Colors.white,
                        size: 31)),
                const SizedBox(height: 3),
                Text(widget.likes,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 18),
                const Icon(Icons.mode_comment_outlined,
                    color: Colors.white, size: 29),
                const Text('324',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 18),
                const Icon(Icons.send_outlined, color: Colors.white, size: 29),
                const SizedBox(height: 18),
                const Icon(Icons.more_horiz, color: Colors.white, size: 28),
                const SizedBox(height: 18),
                Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: Colors.white, width: 2),
                        image: DecorationImage(
                            image: AssetImage(widget.asset),
                            fit: BoxFit.cover))),
              ]),
            )),
      ]);
}

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});
  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  int selected = 0;
  String category = 'Community';
  bool sharing = false;
  final caption = TextEditingController();
  final assets = const [
    'assets/images/kanyakumari-sunrise.png',
    'assets/images/muttom-lighthouse.png',
    'assets/images/vivekananda-rock.png'
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            backgroundColor: const Color(0x96FFFFFF),
            surfaceTintColor: Colors.transparent,
            title: const Text('New post',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            actions: [
              TextButton(
                  onPressed: sharing ? null : _sharePost,
                  child: sharing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Share',
                          style: TextStyle(
                              color: Color(0xFF0095F6),
                              fontWeight: FontWeight.w800)))
            ]),
        body: ListView(children: [
          AspectRatio(
              aspectRatio: 1.18,
              child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Image.asset(assets[selected],
                      key: ValueKey(selected), fit: BoxFit.cover))),
          SizedBox(
              height: 76,
              child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.all(8),
                  itemBuilder: (_, i) => GestureDetector(
                      onTap: () => setState(() => selected = i),
                      child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 60,
                          decoration: BoxDecoration(
                              border: Border.all(
                                  color: selected == i
                                      ? const Color(0xFF0095F6)
                                      : Colors.transparent,
                                  width: 3),
                              borderRadius: BorderRadius.circular(8),
                              image: DecorationImage(
                                  image: AssetImage(assets[i]),
                                  fit: BoxFit.cover)))),
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemCount: assets.length)),
          Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: TextField(
                  controller: caption,
                  maxLines: 4,
                  decoration: const InputDecoration(
                      hintText: 'Write a caption…',
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none))),
          const Divider(),
          SizedBox(
              height: 44,
              child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  children: ['Community', 'Tourism', 'Local news', 'Events']
                      .map((item) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                              label: Text(item),
                              selected: category == item,
                              showCheckmark: false,
                              onSelected: (_) =>
                                  setState(() => category = item))))
                      .toList())),
          const ListTile(
              leading: Icon(Icons.location_on_outlined),
              title: Text('Add location'),
              trailing: Icon(Icons.chevron_right)),
          const ListTile(
              leading: Icon(Icons.person_add_alt),
              title: Text('Tag people'),
              trailing: Icon(Icons.chevron_right)),
        ]),
      );

  Future<void> _sharePost() async {
    final body = caption.text.trim();
    if (body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Write a caption before sharing.')));
      return;
    }
    setState(() => sharing = true);
    try {
      await ApiClient.instance.createPost(body: body, category: category);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Post shared with your community')));
      Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => sharing = false);
    }
  }

  @override
  void dispose() {
    caption.dispose();
    super.dispose();
  }
}

class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const AppHeader(title: 'Messages'),
        body: ListView(
          padding: const EdgeInsets.all(12),
          children: const [
            TextField(
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search conversations',
              ),
            ),
            SizedBox(height: 12),
            MessageTile(
              'Johnson Electricals',
              'I can visit tomorrow after 10 AM.',
              '9:42 AM',
              true,
            ),
            MessageTile(
              'Namma Kumari Support',
              'Your verification document was received.',
              'Yesterday',
              false,
            ),
            MessageTile(
              'Arun Kumar',
              'Thanks, I have added the report reference.',
              'Mon',
              false,
            ),
          ],
        ),
      );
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
            backgroundColor: const Color(0xFFE4F1EC),
            child: Text(
              name[0],
              style: const TextStyle(color: green, fontWeight: FontWeight.bold),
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
                  decoration: const BoxDecoration(
                    color: green,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      );
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final user = ApiClient.instance.currentUser;
    final username = user?.username ?? 'maria_nagercoil';
    final fullName = user?.fullName ?? 'Maria Selvi';
    final locality = user?.locality ?? 'Nagercoil';
    final initials = fullName
        .split(' ')
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    return Scaffold(
      appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Row(children: [
            const Icon(Icons.lock_outline, size: 14),
            const SizedBox(width: 5),
            Text(username,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const Icon(Icons.keyboard_arrow_down, size: 18)
          ]),
          actions: [
            IconButton(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const CreatePostScreen())),
                icon: Icon(Icons.add_box_outlined,
                    color: Colors.black, size: 27)),
            IconButton(
                onPressed: () => showModalBottomSheet(
                    context: context,
                    showDragHandle: true,
                    builder: (sheetContext) => SafeArea(
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                              const ListTile(
                                  leading: Icon(Icons.settings_outlined),
                                  title: Text('Settings and privacy'),
                                  trailing: Icon(Icons.chevron_right)),
                              const ListTile(
                                  leading: Icon(Icons.verified_outlined),
                                  title: Text('Verification status'),
                                  trailing: Icon(Icons.chevron_right)),
                              const ListTile(
                                  leading: Icon(Icons.help_outline),
                                  title: Text('Help and safety'),
                                  trailing: Icon(Icons.chevron_right)),
                              ListTile(
                                  leading: const Icon(Icons.logout,
                                      color: Color(0xFFB42318)),
                                  title: const Text('Log out',
                                      style: TextStyle(
                                          color: Color(0xFFB42318),
                                          fontWeight: FontWeight.w700)),
                                  onTap: () async {
                                    await ApiClient.instance.logout();
                                    if (!context.mounted) return;
                                    Navigator.pushAndRemoveUntil(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                const LoginScreen()),
                                        (_) => false);
                                  }),
                            ]))),
                icon: Icon(Icons.menu, color: Colors.black, size: 28))
          ]),
      body: CustomScrollView(slivers: [
        SliverToBoxAdapter(
            child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        CircleAvatar(
                            radius: 36,
                            backgroundColor: const Color(0xFFE2F0EA),
                            child: Text(initials,
                                style: const TextStyle(
                                    color: green,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800))),
                        const Spacer(),
                        const _Count('12', 'Posts'),
                        const Spacer(),
                        const _Count('286', 'Followers'),
                        const Spacer(),
                        const _Count('149', 'Following'),
                        const SizedBox(width: 8)
                      ]),
                      const SizedBox(height: 12),
                      Text(fullName,
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(
                          'Community · $locality 📍\nSharing the people, places and progress of Kumari.',
                          style: const TextStyle(fontSize: 12, height: 1.35)),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(child: _ProfileButton('Edit profile', () {})),
                        const SizedBox(width: 6),
                        Expanded(child: _ProfileButton('Share profile', () {})),
                        const SizedBox(width: 6),
                        SizedBox(
                            width: 38,
                            child: _ProfileButton('', () {},
                                icon: Icons.person_add_outlined))
                      ]),
                      const SizedBox(height: 16),
                      SizedBox(
                          height: 70,
                          child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const ProfileHighlight(
                                    Icons.campaign_outlined, 'Reports'),
                                const ProfileHighlight(
                                    Icons.handyman_outlined, 'Bookings'),
                                const ProfileHighlight(
                                    Icons.bookmark_border, 'Saved'),
                                ProfileHighlight(
                                    Icons.forum_outlined, 'Threads',
                                    onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                const ThreadsScreen()))),
                                const ProfileHighlight(
                                    Icons.settings_outlined, 'Settings')
                              ])),
                      const SizedBox(height: 8),
                    ]))),
        SliverPersistentHeader(pinned: true, delegate: _ProfileTabsDelegate()),
        SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3, mainAxisSpacing: 2, crossAxisSpacing: 2),
            delegate: SliverChildListDelegate(const [
              ProfileGridTile(
                  Icons.waves_outlined, [Color(0xFF006D77), Color(0xFF83C5BE)]),
              ProfileGridTile(Icons.wb_sunny_outlined,
                  [Color(0xFFE76F51), Color(0xFFF4A261)]),
              ProfileGridTile(Icons.temple_hindu_outlined,
                  [Color(0xFF264653), Color(0xFF2A9D8F)]),
              ProfileGridTile(Icons.celebration_outlined,
                  [Color(0xFF9D4EDD), Color(0xFFFF6D00)]),
              ProfileGridTile(
                  Icons.park_outlined, [Color(0xFF386641), Color(0xFFA7C957)]),
              ProfileGridTile(Icons.restaurant_outlined,
                  [Color(0xFF7F5539), Color(0xFFDDB892)]),
              ProfileGridTile(Icons.directions_bus_outlined,
                  [Color(0xFF1D3557), Color(0xFF457B9D)]),
              ProfileGridTile(Icons.volunteer_activism_outlined,
                  [Color(0xFF9B2226), Color(0xFFEE9B00)]),
              ProfileGridTile(Icons.landscape_outlined,
                  [Color(0xFF3A5A40), Color(0xFFA3B18A)]),
            ])),
      ]),
    );
  }
}

class _ProfileButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final IconData? icon;
  const _ProfileButton(this.text, this.onTap, {this.icon});
  @override
  Widget build(BuildContext context) => SizedBox(
      height: 34,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: AuroraGlassSurface(
            radius: 12,
            blur: 16,
            padding: EdgeInsets.zero,
            tint: const Color(0x91FFFFFF),
            child: Center(
                child: icon == null
                    ? Text(text,
                        style: const TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.w700))
                    : Icon(icon, size: 17)),
          ),
        ),
      ));
}

class ProfileHighlight extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const ProfileHighlight(this.icon, this.label, {super.key, this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
      onTap: onTap,
      child: SizedBox(
          width: 55,
          child: Column(children: [
            SizedBox(
              width: 48,
              height: 48,
              child: AuroraGlassSurface(
                  padding: const EdgeInsets.all(12),
                  radius: 24,
                  blur: 16,
                  tint: const Color(0x91FFFFFF),
                  child: Icon(icon, color: green, size: 21)),
            ),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 11))
          ])));
}

class ProfileGridTile extends StatelessWidget {
  final IconData icon;
  final List<Color> colors;
  const ProfileGridTile(this.icon, this.colors, {super.key});
  @override
  Widget build(BuildContext context) => Container(
      decoration: BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors)),
      child: Icon(icon, size: 48, color: Colors.white.withValues(alpha: .65)));
}

class _ProfileTabsDelegate extends SliverPersistentHeaderDelegate {
  @override
  double get minExtent => 46;
  @override
  double get maxExtent => 46;
  @override
  Widget build(
          BuildContext context, double shrinkOffset, bool overlapsContent) =>
      AuroraGlassSurface(
          radius: 0,
          padding: EdgeInsets.zero,
          tint: const Color(0xB8FFFFFF),
          child: const Row(children: [
            Expanded(child: Center(child: Icon(Icons.grid_on, size: 22))),
            Expanded(
                child: Center(
                    child: Icon(Icons.smart_display_outlined, size: 24))),
            Expanded(
                child: Center(child: Icon(Icons.person_pin_outlined, size: 24)))
          ]));
  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) =>
      false;
}

class _Count extends StatelessWidget {
  final String value, label;
  const _Count(this.value, this.label);
  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
          Text(label,
              style: const TextStyle(fontSize: 11, color: Colors.black54)),
        ],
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
          backgroundColor: const Color(0xFFE2F2EC),
          foregroundColor: green,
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
