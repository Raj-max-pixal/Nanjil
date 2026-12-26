import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Removes a used sign-in code from the address bar and history.
void cleanAddressBar() =>
    web.window.history.replaceState(null, '', web.window.location.pathname);

String _url(Uint8List bytes, String mime) {
  final url = web.URL.createObjectURL(
      web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mime)));
  // Long enough to open or save, then the browser forgets the file.
  Timer(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
  return url;
}

bool openBytes(Uint8List bytes, String mime) =>
    web.window.open(_url(bytes, mime), '_blank') != null;

bool downloadBytes(Uint8List bytes, String mime, String name) {
  final link = web.HTMLAnchorElement()
    ..href = _url(bytes, mime)
    ..download = name;
  web.document.body!.append(link);
  link.click();
  link.remove();
  return true;
}

/// Browser alerts, from web/push.js.
extension type _Push(JSObject _) implements JSObject {
  external JSPromise<JSString> check();
  external JSPromise<JSString> start(JSString key);
  external JSPromise<JSString> stop();
}

@JS('kumariPush')
external _Push? get _push;

Future<String> pushState() async =>
    (await _push?.check().toDart)?.toDart ?? 'unsupported';
Future<String> startPush(String key) async =>
    (await _push?.start(key.toJS).toDart)?.toDart ?? '';
Future<String> stopPush() async => (await _push?.stop().toDart)?.toDart ?? '';

/// Opens the phone's own share menu. False where there is none.
Future<bool> shareLink(String text, String url) async {
  final nav = web.window.navigator;
  if (!nav.has('share')) return false;
  try {
    await nav.share(web.ShareData(text: text, url: url)).toDart;
  } catch (_) {
    // Closing the menu also lands here.
  }
  return true;
}

/// Only the Android app fetches alerts by itself.
const phoneAlerts = false;
Future<bool> firstAsk() async => false;
Future<String> askAlerts() async => 'no';
Future<String> phoneKey() async => '';
Future<void> savePhone(String key, String server, String now) async {}
Future<void> checkAlerts() async {}
Future<void> openAlertSettings() async {}
void onAlertTap(void Function(String page) then) {}

/// Only the Android app is opened by links. A web page reads its own address.
Future<Uri?> firstLink() async => null;
void onLink(void Function(Uri) then) {}
