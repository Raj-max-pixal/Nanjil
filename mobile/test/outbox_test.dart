import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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

  test('a saved report is still there when read again, until it is dropped', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    FlutterSecureStorage.setMockInitialValues({});
    final first = await keepReport({'title': 'first'});
    await Future.wait([keepReport({'title': 'second'}), keepReport({'title': 'third'})]);
    expect([for (final r in await waitingReports()) r['title']], ['first', 'second', 'third']);
    await dropReport(first);
    expect([for (final r in await waitingReports()) r['title']], ['second', 'third']);
  });

  test('a server that is still waking counts as not arrived', () {
    expect(neverArrived(const ApiException('x', statusCode: 503)), isTrue);
    expect(neverArrived(const ApiException('x', statusCode: 422)), isFalse);
  });
}
