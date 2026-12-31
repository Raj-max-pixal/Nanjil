// Resume builder and career links. The draft stays on this device.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:printing/printing.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'resume_pdf.dart';
import 'salons.dart' show SalonBox, SalonPage, saySalon;
import 'spot_detail_screen.dart' show openLink;

const _store = FlutterSecureStorage();

class ResumeScreen extends StatefulWidget {
  const ResumeScreen({super.key});
  @override
  State<ResumeScreen> createState() => _ResumeScreenState();
}

class _ResumeScreenState extends State<ResumeScreen> {
  static const _keys = ['name', 'phone', 'email', 'town', 'about', 'education', 'skills', 'work', 'languages'];
  final _fields = {for (final k in _keys) k: TextEditingController()};
  final String _owner = 'resume:${ApiClient.instance.currentUser?.id ?? 'guest'}';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final text = await _store.read(key: _owner);
      if (text == null || !mounted) return;
      final saved = jsonDecode(text) as Map<String, dynamic>;
      for (final k in _keys) {
        _fields[k]!.text = '${saved[k] ?? ''}';
      }
    } catch (_) {
      // An unreadable draft just leaves the form empty.
    }
  }

  Map<String, String> get _data => {for (final k in _keys) k: _fields[k]!.text};

  Future<void> _save() => _store.write(key: _owner, value: jsonEncode(_data));

  Future<void> _download() async {
    final data = _data;
    if (data['name']!.trim().isEmpty || data['phone']!.trim().isEmpty) {
      saySalon(context, tr('Add your name and phone number first.', 'முதலில் பெயரும் எண்ணும் சேர்க்கவும்.'));
      return;
    }
    if (!data.values.every(printable)) {
      saySalon(context, tr('The PDF can only use English letters. Please change the other characters.', 'PDF-இல் ஆங்கில எழுத்துகள் மட்டுமே. மாற்றவும்.'));
      return;
    }
    setState(() => _busy = true);
    try {
      await _save();
      await Printing.sharePdf(bytes: await buildResume(data), filename: 'resume.pdf');
    } catch (_) {
      if (mounted) saySalon(context, tr('The PDF could not be made on this device.', 'PDF உருவாக்க முடியவில்லை.'));
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _field(String key, String label, {int lines = 1, int max = 100, TextInputType? keys}) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
          controller: _fields[key],
          onChanged: (_) => _save(),
          keyboardType: keys,
          minLines: lines,
          maxLines: lines == 1 ? 1 : 10,
          maxLength: max,
          decoration: InputDecoration(labelText: label, counterText: '', alignLabelWithHint: true)));

  Widget _career(String title, String detail, String url) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(detail),
      trailing: const Icon(Icons.open_in_new_rounded, size: 18),
      onTap: () => openLink(url));

  @override
  Widget build(BuildContext context) => SalonPage(title: tr('Resume and careers', 'தன்விவரமும் வேலையும்'), children: [
        Text(tr('Write in English. Your draft is saved only on this device.', 'ஆங்கிலத்தில் எழுதவும். வரைவு இந்த சாதனத்தில் மட்டும்.')),
        const SizedBox(height: 10),
        _field('name', 'Full name'),
        _field('phone', 'Phone', max: 20, keys: TextInputType.phone),
        _field('email', 'Email', keys: TextInputType.emailAddress),
        _field('town', 'Town'),
        _field('about', 'About you, in two or three lines', lines: 3, max: 400),
        _field('education', 'Education, one line each: course, school, year, marks', lines: 3, max: 800),
        _field('skills', 'Skills', lines: 2, max: 400),
        _field('work', 'Work, internships and projects', lines: 4, max: 1500),
        _field('languages', 'Languages'),
        FilledButton.icon(onPressed: _busy ? null : _download, icon: const Icon(Icons.picture_as_pdf_rounded), label: Text(tr('Get my resume as PDF', 'PDF ஆகப் பெறு'))),
        const SizedBox(height: 16),
        SalonBox(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tr('Jobs, training and internships', 'வேலை, பயிற்சி'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          _career('Naan Mudhalvan', 'Tamil Nadu courses, internships and apprenticeships', 'https://naanmudhalvan.tn.gov.in/'),
          _career('National Career Service', 'Job search and career counselling', 'https://www.ncs.gov.in/'),
          _career('TN employment office', 'Register with the employment exchange', 'https://www.tnvelaivaaippu.gov.in/'),
          _career('Skill India', 'Skill training courses', 'https://www.skillindia.gov.in/'),
        ])),
      ]);
}
