import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// The Android app does these through MainActivity. In tests they do nothing.
const _tools = MethodChannel('naanjil/tools');

void cleanAddressBar() {}

bool _do(String what, Uint8List bytes, String mime, String name) {
  if (!Platform.isAndroid) return false;
  unawaited(_tools.invokeMethod<bool>(what, {'bytes': bytes, 'mime': mime, 'name': name}).then((_) {}, onError: (_) {}));
  return true;
}

bool openBytes(Uint8List bytes, String mime) => _do('open', bytes, mime, mime == 'application/pdf' ? 'document.pdf' : 'document');
bool downloadBytes(Uint8List bytes, String mime, String name) => _do('save', bytes, mime, name);

Future<T?> _ask<T>(String what, [Map<String, Object?>? args]) async {
  if (!Platform.isAndroid) return null;
  try {
    return await _tools.invokeMethod<T>(what, args);
  } catch (_) {
    return null;
  }
}

/// The app fetches its own alerts, so it needs no browser push service.
bool get phoneAlerts => Platform.isAndroid;

/// 'on', 'off' or 'blocked'.
Future<String> pushState() async => await _ask<String>('alertState') ?? 'unsupported';
Future<String> startPush(String key) async => '';

/// Turns alerts off on this phone and gives back the key it used.
Future<String> stopPush() async => await _ask<String>('stopAlerts') ?? '';

/// True once: Android's own question is shown unasked only the first time.
Future<bool> firstAsk() async => await _ask<bool>('firstAsk') ?? false;

/// 'yes', 'no', or 'settings' when only the phone's settings can allow it.
Future<String> askAlerts() async => await _ask<String>('askAlerts') ?? 'no';
Future<String> phoneKey() async => await _ask<String>('phoneKey') ?? '';
Future<void> savePhone(String key, String server, String now) => _ask<bool>('savePhone', {'key': key, 'server': server, 'now': now});
Future<void> checkAlerts() => _ask<bool>('checkAlerts');
Future<void> openAlertSettings() => _ask<bool>('alertSettings');

void Function(Uri)? _link;
void Function(String)? _tap;

void _listen() => _tools.setMethodCallHandler((call) async {
      // The answer says whether it was used. If not, the phone keeps it for the start.
      final use = call.method == 'link' ? _link : _tap;
      if ((call.method == 'link' ? _link : _tap) == null) return false;
      call.method == 'link' ? _link!(Uri.parse(call.arguments as String)) : _tap!(call.arguments as String);
      return true;
    });

/// Calls [then] with the page to open when someone taps an alert.
void onAlertTap(void Function(String page) then) {
  if (!Platform.isAndroid) return;
  // One tap can arrive twice while the app is starting.
  String? last;
  void open(String page) {
    if (page == last) return;
    last = page;
    Future<void>.delayed(const Duration(seconds: 4), () => last = null);
    then(page);
  }

  _tap = open;
  _listen();
  _ask<String>('firstAlert').then((page) {
    if (page != null) open(page);
  });
}

Future<bool> shareLink(String text, String url) async {
  if (!Platform.isAndroid) return false;
  try {
    return await _tools.invokeMethod<bool>('share', {'text': '$text\n$url'}) ?? false;
  } catch (_) {
    return false;
  }
}

/// The link that opened the app after a social sign-in, if one did.
Future<Uri?> firstLink() async {
  if (!Platform.isAndroid) return null;
  try {
    return Uri.tryParse(await _tools.invokeMethod<String>('firstLink') ?? '');
  } catch (_) {
    return null;
  }
}

/// Calls [then] each time a social sign-in comes back to the open app.
void onLink(void Function(Uri) then) {
  if (!Platform.isAndroid) return;
  _link = then;
  _listen();
}
