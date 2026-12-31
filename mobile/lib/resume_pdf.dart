// Turns the resume form into a one or two page PDF.
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// The form's fields, in the order they appear on the page after the name.
const resumeSections = <String, String>{
  'about': 'Profile',
  'education': 'Education',
  'skills': 'Skills',
  'work': 'Experience and projects',
  'languages': 'Languages',
};

/// The PDF's built-in font has English letters only.
bool printable(String text) => text.runes.every((r) => r == 10 || r == 13 || r == 9 || (r >= 32 && r < 256));

Future<Uint8List> buildResume(Map<String, String> data) {
  String get(String key) => (data[key] ?? '').trim();
  final doc = pw.Document();
  doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(48),
      build: (_) => [
            pw.Text(get('name'), style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Text([get('phone'), get('email'), get('town')].where((v) => v.isNotEmpty).join('  |  '), style: const pw.TextStyle(fontSize: 11)),
            pw.Divider(),
            for (final e in resumeSections.entries)
              if (get(e.key).isNotEmpty) ...[
                pw.SizedBox(height: 10),
                pw.Text(e.value, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 4),
                for (final line in get(e.key).split('\n')) pw.Text(line, style: const pw.TextStyle(fontSize: 11, lineSpacing: 2)),
              ],
          ]));
  return doc.save();
}
