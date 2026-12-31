import 'package:flutter_test/flutter_test.dart';
import 'package:namma_kumari/resume_pdf.dart';

void main() {
  test('makes a PDF from the form', () async {
    final bytes = await buildResume({'name': 'Test Person', 'phone': '9876543210', 'skills': 'Typing\nDriving'});
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });

  test('knows which letters the PDF can print', () {
    expect(printable('B.Com, 72%\n2026'), isTrue);
    expect(printable('தமிழ்'), isFalse);
  });
}
