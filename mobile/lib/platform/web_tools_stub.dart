import 'dart:typed_data';

/// Outside a browser these do nothing.
void cleanAddressBar() {}
bool openBytes(Uint8List bytes, String mime) => false;
bool downloadBytes(Uint8List bytes, String mime, String name) => false;
Future<String> pushState() async => 'unsupported';
Future<String> startPush(String key) async => '';
Future<String> stopPush() async => '';
Future<bool> shareLink(String text, String url) async => false;
