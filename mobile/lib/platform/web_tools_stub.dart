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
Future<String> pushState() async => 'unsupported';
Future<String> startPush(String key) async => '';
Future<String> stopPush() async => '';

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
  _tools.setMethodCallHandler((call) async {
    if (call.method == 'link') then(Uri.parse(call.arguments as String));
  });
}
