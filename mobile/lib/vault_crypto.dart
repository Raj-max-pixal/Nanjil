import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Locks documents on this device before they are sent anywhere.
///
/// A random key encrypts the documents (AES-256-GCM). That key is itself
/// encrypted with one made from the person's document password
/// (PBKDF2-SHA-256). The server only ever sees the encrypted results.
class VaultCrypto {
  static const defaultIterations = 600000;
  static final _aes = AesGcm.with256bits();

  final SecretKey _key;
  VaultCrypto._(this._key);

  static Uint8List randomBytes(int n) {
    final r = Random.secure();
    return Uint8List.fromList(List.generate(n, (_) => r.nextInt(256)));
  }

  static String newId() => [
        for (final b in randomBytes(16)) b.toRadixString(16).padLeft(2, '0')
      ].join();

  static Future<SecretKey> _fromPassword(
          String password, List<int> salt, int iterations) =>
      Pbkdf2(
              macAlgorithm: Hmac.sha256(),
              iterations: iterations,
              bits: 256)
          .deriveKey(
              secretKey: SecretKey(utf8.encode(password)), nonce: salt);

  static Future<Uint8List> _seal(
      SecretKey key, List<int> data, String purpose) async {
    final box = await _aes.encrypt(data,
        secretKey: key, nonce: randomBytes(12), aad: utf8.encode(purpose));
    return box.concatenation();
  }

  static Future<Uint8List> _open(
      SecretKey key, List<int> sealed, String purpose) async {
    final box = SecretBox.fromConcatenation(sealed,
        nonceLength: 12, macLength: 16);
    return Uint8List.fromList(await _aes.decrypt(box,
        secretKey: key, aad: utf8.encode(purpose)));
  }

  /// A new locker, and what the server needs to keep for it.
  static Future<(VaultCrypto, VaultKeyData)> create(String password,
      {int iterations = defaultIterations}) async {
    final salt = randomBytes(16), master = randomBytes(32);
    final outer = await _fromPassword(password, salt, iterations);
    final wrapped = await _seal(outer, master, 'vault-key');
    return (
      VaultCrypto._(SecretKey(master)),
      VaultKeyData(base64Encode(salt), iterations, base64Encode(wrapped))
    );
  }

  /// Null when the password is wrong.
  static Future<VaultCrypto?> unlock(String password, VaultKeyData k) async {
    final outer =
        await _fromPassword(password, base64Decode(k.salt), k.iterations);
    try {
      return VaultCrypto._(SecretKey(
          await _open(outer, base64Decode(k.wrappedKey), 'vault-key')));
    } on SecretBoxAuthenticationError {
      return null;
    }
  }

  Future<Uint8List> sealFile(String id, Uint8List bytes) =>
      _seal(_key, bytes, 'file:$id');
  Future<Uint8List> openFile(String id, Uint8List sealed) =>
      _open(_key, sealed, 'file:$id');

  Future<String> sealDetails(String id, DocumentDetails d) async =>
      base64Encode(
          await _seal(_key, utf8.encode(jsonEncode(d.toJson())), 'meta:$id'));
  Future<DocumentDetails> openDetails(String id, String sealed) async =>
      DocumentDetails.fromJson(jsonDecode(utf8.decode(
              await _open(_key, base64Decode(sealed), 'meta:$id')))
          as Map<String, dynamic>);
}

class VaultKeyData {
  final String salt, wrappedKey;
  final int iterations;
  const VaultKeyData(this.salt, this.iterations, this.wrappedKey);
  factory VaultKeyData.fromJson(Map<String, dynamic> j) => VaultKeyData(
      j['salt'] as String, j['iterations'] as int, j['wrapped_key'] as String);
  Map<String, dynamic> toJson() =>
      {'salt': salt, 'iterations': iterations, 'wrapped_key': wrappedKey};
}

class DocumentDetails {
  final String kind, name, mime;
  const DocumentDetails(this.kind, this.name, this.mime);
  factory DocumentDetails.fromJson(Map<String, dynamic> j) => DocumentDetails(
      j['kind'] as String, j['name'] as String, j['mime'] as String);
  Map<String, dynamic> toJson() => {'kind': kind, 'name': name, 'mime': mime};
}

/// Decides the file type from its first bytes, never from its name.
String? documentMime(Uint8List b) {
  bool starts(List<int> sig) =>
      b.length > sig.length &&
      [for (var i = 0; i < sig.length; i++) b[i] == sig[i]].every((x) => x);
  if (starts(const [0x25, 0x50, 0x44, 0x46])) return 'application/pdf';
  if (starts(const [0xFF, 0xD8, 0xFF])) return 'image/jpeg';
  if (starts(const [0x89, 0x50, 0x4E, 0x47])) return 'image/png';
  return null;
}
