import 'dart:async';
import 'dart:js_interop';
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
