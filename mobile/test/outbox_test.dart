import 'package:flutter_test/flutter_test.dart';
import 'package:namma_kumari/core/api_client.dart';
import 'package:namma_kumari/outbox.dart';

void main() {
  test('keeps what could not be sent and drops what was', () async {
    final sent = <String>[];
    final (left, problem) = await sendAll([
      {'title': 'a'},
      {'title': 'refused'},
      {'title': 'b'},
      {'title': 'offline'},
      {'title': 'c'},
    ], (r) async {
      if (r['title'] == 'refused') throw const ApiException('No phone numbers.', statusCode: 422);
      if (r['title'] == 'offline') throw const ApiException('Cannot reach Naanjil.');
      sent.add('${r['title']}');
    });
    expect(sent, ['a', 'b']);
    expect([for (final r in left) r['title']], ['refused', 'offline', 'c']);
    expect(problem, 'Cannot reach Naanjil.');
  });
}
