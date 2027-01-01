// ignore_for_file: avoid_print, depend_on_referenced_packages
// Opens the whole app against a private test server and presses every button.
// Not part of the normal tests: see .github/workflows/buttons.yml.
import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:namma_kumari/core/api_client.dart';
import 'package:namma_kumari/board.dart';
import 'package:namma_kumari/charity.dart';
import 'package:namma_kumari/city_guide.dart';
import 'package:namma_kumari/city_prefs.dart';
import 'package:namma_kumari/community_photos.dart';
import 'package:namma_kumari/compose.dart';
import 'package:namma_kumari/documents.dart';
import 'package:namma_kumari/events.dart';
import 'package:namma_kumari/everyday.dart';
import 'package:namma_kumari/friends.dart';
import 'package:namma_kumari/gov_services.dart';
import 'package:namma_kumari/green.dart';
import 'package:namma_kumari/helplines_screen.dart';
import 'package:namma_kumari/main.dart';
import 'package:namma_kumari/notices.dart';
import 'package:namma_kumari/polls.dart';
import 'package:namma_kumari/prices.dart';
import 'package:namma_kumari/problems.dart';
import 'package:namma_kumari/profiles.dart';
import 'package:namma_kumari/salon_owner.dart';
import 'package:namma_kumari/sea.dart';
import 'package:namma_kumari/transit_matrix.dart';
import 'package:namma_kumari/workers.dart';
import 'package:namma_kumari/theme.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

final env = Platform.environment;
final shard = int.parse(env['SHARD'] ?? '0'), shards = int.parse(env['SHARDS'] ?? '1');
final guest = env['MODE'] == 'guest';
// Pages deep inside the app, opened straight away so there is time to press everything on them.
final direct = env['MODE'] == 'direct', admin = env['MODE'] == 'admin';
var friend = '';
final pages = <String, Widget Function()>{
  if (direct) ...{
    '@services': () => const GovServicesScreen(),
    '@documents': () => const DocumentsScreen(),
    '@movies': () => const MoviesScreen(),
    '@work': () => const WorkScreen(),
    '@jobs': () => const MyBookingsScreen(),
    '@join-worker': () => const JoinWorkerScreen(),
    '@fm': () => const FmScreen(),
    '@charity': () => const CharityScreen(),
    '@green': () => const GreenScreen(),
    '@messages': () => const FriendsScreen(),
    '@chat': () => ChatScreen(friend, 'Bala Test'),
    '@friends-map': () => const FriendsMapScreen(),
    '@friends': () => const FriendsScreen(),
    '@polls': () => const CitizenPollsScreen(),
    '@alerts': () => const NoticesScreen(),
    '@person': () => UserProfileScreen(friend),
    '@tick': () => const GetTickScreen(),
    '@esevai': () => const ESevaiScreen(),
    '@everyday': () => const EverydayScreen(),
    '@taste': () => const TasteScreen(),
    '@news': () => const LocalNewsScreen(),
    '@questions': () => const ThreadsScreen(),
    '@helplines': () => const HelplinesScreen(),
    '@sea': () => const SeaScreen(),
    '@post': () => const CreatePostScreen(),
    '@report': () => const ReportScreen(),
    '@photo': () => const SharePhotoScreen(),
    '@transit': () => const TransitMatrixScreen(),
  },
  if (admin) ...{
    '@review-board': () => const ReviewBoardScreen(),
    '@review-charity': () => const ReviewCharityScreen(),
    '@review-events': () => const ReviewEventsScreen(),
    '@review-photos': () => const ReviewPhotosScreen(),
    '@review-problems': () => const ReviewProblemsScreen(),
    '@review-salons': () => const ReviewSalonsScreen(),
    '@review-ticks': () => const ReviewTicksScreen(),
    '@desk': () => const SalonDeskScreen(),
  },
};
final minutes = int.parse(env['MINUTES'] ?? '20');
const local = '127.0.0.1:8099';

final issues = <String>{};
final links = <String, String>{};
final counts = <String, int>{};
var trail = <String>[];
var requests = 0, open = 0, effects = 0;

void count(String k) => counts[k] = (counts[k] ?? 0) + 1;
void note(String kind, String what) {
  what = what.replaceAll('\n', ' ~ ').replaceAll(RegExp(r'[0-9a-f]{8}-[0-9a-f-]{27}'), '#');
  if (issues.add('$kind|$what')) print('ISSUE $kind | $what | ${trail.join(' > ')}');
}

class _Net extends http.BaseClient {
  final _real = IOClient(HttpClient());
  @override
  Future<http.StreamedResponse> send(http.BaseRequest r) async {
    requests++;
    open++;
    try {
      final reply = await _real.send(r).timeout(const Duration(seconds: 20));
      final bytes = await reply.stream.toBytes();
      if (reply.statusCode >= 400) {
        final body = String.fromCharCodes(bytes.take(260));
        note(r.url.authority == local ? 'api-${reply.statusCode}' : 'outside-${reply.statusCode}', '${r.method} ${r.url.host == '127.0.0.1' ? r.url.path : r.url} $body');
      }
      return http.StreamedResponse(Stream.value(bytes), reply.statusCode, headers: reply.headers, request: r, reasonPhrase: reply.reasonPhrase);
    } finally {
      open--;
    }
  }
}

class _Links extends UrlLauncherPlatform {
  @override
  LinkDelegate? get linkDelegate => null;
  @override
  Future<bool> canLaunch(String url) async => true;
  @override
  Future<bool> supportsMode(PreferredLaunchMode mode) async => true;
  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    effects++;
    links.putIfAbsent(url, () => trail.join(' > '));
    return true;
  }
}

class Target {
  final String label, group;
  final Offset at;
  final int nth;
  Target(this.label, this.group, this.at, this.nth);
}

String words(Element e, {int max = 90}) {
  final out = StringBuffer();
  void walk(Element x) {
    final w = x.widget;
    if (w is Offstage && w.offstage) return;
    if (w is RichText) out.write('${w.text.toPlainText(includePlaceholders: false)} ');
    if (w is Tooltip && w.message != null) out.write('[${w.message}] ');
    if (w is Semantics && w.properties.label != null) out.write('{${w.properties.label}} ');
    if (out.length < max * 2) x.visitChildren(walk);
  }

  walk(e);
  final t = out.toString().replaceAll(RegExp(r'[\uE000-\uF8FF]|[\u{F0000}-\u{FFFFD}]', unicode: true), '').replaceAll(RegExp(r'\s+'), ' ').trim();
  return t.length > max ? t.substring(0, max) : t;
}

String above(Element e) {
  String? found;
  e.visitAncestorElements((a) {
    final w = a.widget;
    if (w is Tooltip && w.message != null) found = '[${w.message}]';
    if (w is Semantics && (w.properties.label ?? '').isNotEmpty) found = '{${w.properties.label}}';
    return found == null && a.size == e.size;
  });
  return found ?? '';
}

void main() {
  testWidgets('every button', timeout: Timeout.none, (tester) async {
    print('START ${env['MODE']} ${env['SHARD']}'); // shows the test really began
    HttpOverrides.global = null;
    UrlLauncherPlatform.instance = _Links();
    FlutterSecureStorage.setMockInitialValues({});
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method.startsWith('Clipboard') || c.method.startsWith('Share')) effects++;
      return null;
    });
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (c) async => '/tmp');
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      final lib = d.library ?? '';
      if (lib.contains('image resource')) return count('image');
      final s = d.toString();
      final where = RegExp(r'lib/[\w/]+\.dart:\d+(:\d+)?').allMatches(s).map((m) => m[0]).toSet().take(4).join(', ');
      if (s.contains('google_fonts') || s.contains('GoogleFonts')) return count('font');
      note('app-error', '${d.exceptionAsString().split('\n').take(2).join(' ')} @ $where');
    };
    tester.view.devicePixelRatio = 1;
    final wide = env['MODE'] == 'desktop';
    final tall = Size(wide ? 1280 : 390, 7000);
    tester.view.physicalSize = tall;
    final clock = Stopwatch()..start();

    Future<void> settle([int least = 3]) async {
      for (var i = 0; i < 60; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 8)));
        await tester.pump(const Duration(milliseconds: 160));
        if (i >= least && open == 0) break;
      }
      await tester.pump(const Duration(milliseconds: 400));
      tester.takeException();
    }

    String screenKey() {
      final names = <String>[];
      void walk(Element e) {
        final w = e.widget;
        if (w is Offstage && w.offstage) return;
        final n = w.runtimeType.toString();
        if (RegExp(r'(Screen|Page|Sheet|Dialog|Shell|Viewer|WithPeople)$').hasMatch(n) && !n.startsWith('_Modal')) names.add(n);
        e.visitChildren(walk);
      }

      walk(tester.binding.rootElement!);
      const shell = {'AppShell', 'HomeScreen', 'ReelsScreen', 'KumariHubScreen', '_MapWithPeople', 'MapScreen', 'MapInteractiveViewer', 'ProfileScreen', 'DisplayFeatureSubScreen', 'BottomSheet', 'SalonPage'};
      final own = names.toSet().where((n) => !shell.contains(n)).join('/');
      return own.isEmpty && names.contains('BottomSheet') ? 'BottomSheet' : own;
    }

    List<Target> targets() {
      final out = <Target>[], seen = <Rect>{}, times = <String, int>{};
      final bounds = Offset.zero & tester.view.physicalSize;
      for (final e in find.byWidgetPredicate((w) => (w is InkResponse && w.onTap != null) || (w is GestureDetector && (w.onTap != null)) || (w is Switch && w.onChanged != null) || (w is Checkbox && w.onChanged != null)).evaluate()) {
        final box = e.renderObject;
        if (box is! RenderBox || !box.attached || !box.hasSize || box.size.isEmpty) continue;
        final rect = box.localToGlobal(Offset.zero) & box.size;
        if (rect.size.height > 3000 || !bounds.contains(rect.center) || !seen.add(Rect.fromLTWH(rect.left.roundToDouble(), rect.top.roundToDouble(), rect.width.roundToDouble(), rect.height.roundToDouble()))) continue;
        final hit = HitTestResult();
        tester.binding.hitTestInView(hit, rect.center, tester.view.viewId);
        var ok = false;
        e.visitChildren((c) {});
        for (final h in hit.path) {
          if (h.target is RenderObject) {
            RenderObject? r = h.target as RenderObject;
            while (r != null && !ok) {
              if (identical(r, box)) ok = true;
              r = r.parent;
            }
          }
          if (ok) break;
        }
        if (!ok) continue;
        var label = words(e);
        if (label.isEmpty) label = above(e);
        final chain = <String>[];
        var editing = false;
        e.visitAncestorElements((a) {
          final n = a.widget.runtimeType.toString();
          if (n == 'EditableText' || n == 'TextField') editing = true;
          if (!n.startsWith('_') || n.length > 14) chain.add(n);
          return chain.length < 40;
        });
        if (editing || rect.size == const Size(22, 22)) continue;
        if (label.isEmpty && chain.contains('SwitchListTile')) label = '(switch)';
        if (label.isEmpty) {
          note('no-label', '${rect.width.round()}x${rect.height.round()} ${chain.where((n) => RegExp(r'(Screen|Card|Page|Sheet|Bar|Button|Tile|Box|Head)$').hasMatch(n) && !n.startsWith('_Render')).take(4).join('<')} on ${screenKey()}');
          label = '(no label)';
        }
        final nth = times[label] = (times[label] ?? -1) + 1;
        out.add(Target(label, chain.take(26).join('<'), rect.center, nth));
      }
      return out;
    }

    String look() {
      final b = StringBuffer(screenKey());
      void walk(Element e) {
        final w = e.widget;
        if (w is Offstage && w.offstage) return;
        if (w is RichText) b.write(w.text.toPlainText());
        if (w is Switch) b.write(w.value);
        if (w is Checkbox) b.write(w.value);
        if (w is ChoiceChip) b.write(w.selected);
        if (w is DecoratedBox) b.write(w.decoration.hashCode);
        if (w is EditableText) b.write('${w.controller.text}${w.focusNode.hasFocus}');
        if (w is Material) b.write(w.color?.toARGB32());
        if (w is Image) b.write(w.image.hashCode);
        if (w is Transform) b.write(w.transform.hashCode);
        final r = e is RenderObjectElement ? e.renderObject : null;
        if (r is RenderBox && r.hasSize) b.write('${r.size.width.round()},${r.size.height.round()}');
        e.visitChildren(walk);
      }

      walk(tester.binding.rootElement!);
      return b.toString();
    }

    // Words that nearly vanish into what is behind them.
    void readable(String theme) {
      double ratio(Color a, Color b) {
        final x = a.computeLuminance() + .05, y = b.computeLuminance() + .05;
        return x > y ? x / y : y / x;
      }

      for (final e in find.byType(RichText).evaluate()) {
        final w = e.widget as RichText;
        final text = w.text.toPlainText();
        TextStyle? st = w.text.style;
        if (st?.color == null && w.text is TextSpan) {
          w.text.visitChildren((c) {
            st = c.style ?? st;
            return st?.color == null;
          });
        }
        final color = st?.color;
        if (color == null || color.a < .2 || text.trim().isEmpty) continue;
        Color? back;
        var gradient = false, chip = false;
        e.visitAncestorElements((a) {
          final w = a.widget;
          Color? c;
          if (w is RawChip || w is InputDecorator || w is Dialog || w is ButtonStyleButton && !w.enabled) chip = true;
          if (w is DecoratedBox && w.decoration is BoxDecoration) {
            final d = w.decoration as BoxDecoration;
            if (d.gradient != null || d.image != null) gradient = true;
            c = d.color;
          } else if (w is ColoredBox) {
            c = w.color;
          } else if (w is Material && w.type != MaterialType.transparency) {
            c = w.color;
          } else if (w is Stack && back == null) {
            gradient = true;
          }
          if (c != null && c.a > .75) back = c;
          return back == null && !gradient && !chip;
        });
        if (gradient || chip || back == null) continue;
        final x = ratio(Color.alphaBlend(color, back!), back!);
        if (x < 2.4) {
          final isIcon = text.length == 1 && text.codeUnitAt(0) > 0xDFFF || (st?.fontFamily ?? '').contains('con');
          final chain = <String>[];
          e.visitAncestorElements((a) {
            final n = a.widget.runtimeType.toString();
            if (RegExp(r'(Screen|Card|Sheet|Box|Head|Tile|Panel|Section|Bar|Button|Chip)$').hasMatch(n) && !RegExp(r'^(SizedBox|DecoratedBox|ColoredBox|ConstrainedBox|_)').hasMatch(n)) chain.add(n);
            return chain.length < 3;
          });
          note('faint-$theme', '${isIcon ? 'icon' : '"${text.length > 40 ? text.substring(0, 40) : text}"'} #${color.toARGB32().toRadixString(16)} on #${back!.toARGB32().toRadixString(16)} (${x.toStringAsFixed(1)}) in ${chain.join('<')}');
        }
      }
    }

    final saved = <String, String>{};
    Future<void> boot() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      tamilOn.value = false;
      textScale.value = 1;
      highContrast.value = false;
      if (skin.value != skins.first) await chooseSkin(skins.first);
      if (saved.isNotEmpty) FlutterSecureStorage.setMockInitialValues({...saved});
      await tester.pumpWidget(NammaKumariApp(key: UniqueKey()));
      await settle(4);
      if (guest) {
        await tester.pump(const Duration(seconds: 2));
        await settle();
        final skip = targets().where((t) => t.label.contains('Skip'));
        if (skip.isNotEmpty) {
          await tester.tapAt(skip.first.at);
          await settle();
        }
      }
    }

    Future<bool> press(String label, int nth) async {
      if (pages[label] case final page?) {
        unawaited(tester.state<NavigatorState>(find.byType(Navigator).first).push(MaterialPageRoute<void>(builder: (_) => page())));
        await tester.pump();
        return true;
      }
      final t = targets().where((t) => t.label == label && t.nth == nth);
      if (t.isEmpty) return false;
      await tester.tapAt(t.first.at);
      return true;
    }

    Future<bool> replay(List<(String, int)> path) async {
      await boot();
      for (final (l, n) in path) {
        if (!await press(l, n)) return false;
        await settle();
      }
      return true;
    }

    Future<int> fill() async {
      var n = 0;
      for (final e in find.byType(EditableText).evaluate().toList()) {
        final w = e.widget as EditableText;
        if (w.readOnly || w.controller.text.isNotEmpty) continue;
        final num = w.keyboardType == TextInputType.phone ? '9000000000' : (w.keyboardType == TextInputType.number || w.keyboardType == const TextInputType.numberWithOptions()) ? '25' : w.keyboardType == TextInputType.url ? 'https://example.org' : null;
        await tester.enterText(find.byWidget(w), num ?? 'Test words for this box');
        n++;
      }
      await settle();
      return n;
    }

    await http.runWithClient(() async {
      if (!guest) {
        await tester.runAsync(() => ApiClient.instance.login(admin ? 'admin' : 'qa_anu', admin ? env['ADMIN_PASSWORD']! : 'Testing-only-1234'));
        if (direct) {
          final all = (await tester.runAsync(ApiClient.instance.getFriends))!['friends'] as List<dynamic>;
          friend = ((all.first as Map<String, dynamic>)['user'] as Map<String, dynamic>)['id'] as String;
        }
        for (final k in ['ready', 'access_token', 'refresh_token', 'user']) {
          final v = await const FlutterSecureStorage().read(key: k);
          if (v != null) saved[k] = v;
        }
        print('SIGNED IN ${saved.keys}');
      }
      final queue = Queue<List<(String, int)>>()..addAll([
          if (pages.isEmpty) [],
          for (final (i, name) in pages.keys.indexed)
            if (i % shards == shard) [(name, 0)],
        ]);
      final visits = <String, int>{};
      final skip = RegExp(r'sign out|log out|delete my account|delete account', caseSensitive: false);
      while (queue.isNotEmpty && clock.elapsed.inMinutes < minutes) {
        final path = queue.removeFirst();
        trail = path.isEmpty ? ['home'] : [for (final p in path) p.$1];
        if (!await replay(path)) {
          count('unreachable');
          continue;
        }
        final key = screenKey();
        // The same page at real sizes, to catch anything that does not fit.
        for (final s in const [Size(320, 600), Size(390, 844), Size(820, 1180), Size(1280, 800)]) {
          trail.add('at ${s.width.round()} wide');
          tester.view.physicalSize = s;
          await tester.pump(const Duration(milliseconds: 100));
          await tester.pump(const Duration(milliseconds: 400));
          tester.takeException();
          trail.removeLast();
        }
        tester.view.physicalSize = tall;
        await settle();
        readable('classic');
        for (final id in const ['midnight', 'glacier', 'blush', 'navy']) {
          await chooseSkin(skins.firstWhere((s) => s.id == id));
          for (var i = 0; i < 6; i++) {
            await tester.pump(const Duration(milliseconds: 200));
          }
          readable(id);
        }
        await chooseSkin(skins.first);
        await settle();
        final all = words(tester.binding.rootElement!, max: 6000);
        final sad = RegExp(r'[^.!?]{0,60}(did not load|[Cc]ould not|went wrong|[Tt]ry again)[^.!?]{0,60}').firstMatch(all);
        if (sad != null) note('says-error', '${sad[0]} on $key');
        final groups = <String, int>{};
        var list = targets().where((t) => (groups[t.group] = (groups[t.group] ?? 0) + 1) <= 14 && t.nth < 2).toList();
        if (path.isEmpty) list = [for (var i = 0; i < list.length; i++) if (i % shards == shard) list[i]];
        print('SCREEN ${list.length} $key | ${trail.join(' > ')} | ${clock.elapsed.inSeconds}s');
        final boxes = find.byType(EditableText).evaluate().where((e) => !(e.widget as EditableText).readOnly).length;
        for (final filled in [false, if (boxes > 0) true]) {
          for (final t in list) {
            if (clock.elapsed.inMinutes >= minutes) break;
            if (skip.hasMatch(t.label)) {
              count('skipped');
              continue;
            }
            trail = [for (final p in path) p.$1, if (filled) '(form filled)', t.label];
            if (env['TRACE'] == '1') print('PRESS ${trail.join(' > ')} | ${clock.elapsed.inSeconds}s');
            await replay(path);
            if (filled) await fill();
            final before = look(), r0 = requests, e0 = effects;
            if (!await press(t.label, t.nth)) {
              count('missed');
              continue;
            }
            count('pressed');
            await settle();
            final after = look();
            if (after == before && requests == r0 && effects == e0) note('no-effect', '${t.label} on $key');
            final next = screenKey();
            final tab = RegExp(r'^\W*(Clips|Hub|Map|Profile)\W*$').hasMatch(t.label) && path.isEmpty;
            if ((tab || next != key && next.isNotEmpty) && !t.label.contains('Back') && path.length < 5 && !filled) {
              final many = visits[tab ? t.label : next] = (visits[tab ? t.label : next] ?? 0) + 1;
              if (many <= 2) queue.add([...path, (t.label, t.nth)]);
            }
          }
        }
      }
      print('LEFT ${queue.length} | $counts | ${clock.elapsed.inSeconds}s');
      links.forEach((u, w) => print('LINK $u | $w'));
    }, _Net.new);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 5));
    FlutterError.onError = old;
    tester.view.reset();
  });
}
