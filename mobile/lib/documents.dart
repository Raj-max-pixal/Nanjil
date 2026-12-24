import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'city_prefs.dart';
import 'core/api_client.dart';
import 'empty_state.dart';
import 'platform/web_tools.dart';
import 'ui/auth_prompt.dart';
import 'vault_crypto.dart';
import 'theme.dart';

const _ink = Color(0xFF17121F);
const _muted = Color(0xFF5B5468);
const _lime = Color(0xFFC8FF4D);
const _maxFile = 5 * 1024 * 1024 - 64;

const _kinds = <String, (String, String, IconData)>{
  'birth': ('Birth certificate', 'பிறப்புச் சான்றிதழ்', Icons.child_friendly_rounded),
  'community': ('Community certificate', 'சாதிச் சான்றிதழ்', Icons.groups_rounded),
  'income': ('Income certificate', 'வருமானச் சான்றிதழ்', Icons.payments_rounded),
  'nativity': ('Nativity certificate', 'இருப்பிடச் சான்றிதழ்', Icons.home_rounded),
  'aadhaar': ('Aadhaar', 'ஆதார்', Icons.fingerprint_rounded),
  'pan': ('PAN card', 'பான் அட்டை', Icons.credit_card_rounded),
  'voter': ('Voter ID', 'வாக்காளர் அட்டை', Icons.how_to_vote_rounded),
  'licence': ('Driving licence', 'ஓட்டுநர் உரிமம்', Icons.directions_car_rounded),
  'ration': ('Ration card', 'ரேஷன் அட்டை', Icons.shopping_basket_rounded),
  'marks': ('Marksheet', 'மதிப்பெண் சான்றிதழ்', Icons.school_rounded),
  'land': ('Patta or property paper', 'பட்டா, சொத்து ஆவணம்', Icons.landscape_rounded),
  'other': ('Other document', 'பிற ஆவணம்', Icons.description_rounded),
};

(String, String, IconData) _kind(String k) => _kinds[k] ?? _kinds['other']!;

/// The open locker. Kept in memory only, and forgotten after ten minutes.
class _Session {
  static VaultCrypto? _crypto;
  static String? _user;
  static DateTime _until = DateTime(0);

  static VaultCrypto? get crypto {
    if (_crypto == null ||
        _user != ApiClient.instance.currentUser?.id ||
        DateTime.now().isAfter(_until)) {
      lock();
    } else {
      _until = DateTime.now().add(const Duration(minutes: 10));
    }
    return _crypto;
  }

  static void open(VaultCrypto c) {
    _crypto = c;
    _user = ApiClient.instance.currentUser?.id;
    _until = DateTime.now().add(const Duration(minutes: 10));
  }

  static void lock() {
    _crypto = null;
    _user = null;
  }
}

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});
  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  final _password = TextEditingController(), _again = TextEditingController();
  VaultData? _vault;
  List<(String, DocumentDetails?)> _docs = const [];
  String _error = '';
  bool _busy = false, _failed = false, _hide = true, _understood = false;

  @override
  void initState() {
    super.initState();
    if (ApiClient.instance.currentUser != null) _load();
  }

  @override
  void dispose() {
    _password.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final v = await ApiClient.instance.getVault();
      final crypto = _Session.crypto;
      final docs = <(String, DocumentDetails?)>[];
      if (crypto != null) {
        for (final d in v.documents) {
          DocumentDetails? details;
          try {
            details = await crypto.openDetails(d.id, d.meta);
          } catch (_) {
            // Shown as unreadable instead of hiding it.
          }
          docs.add((d.id, details));
        }
      }
      if (mounted) {
        setState(() {
          _vault = v;
          _docs = docs;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _run(Future<String?> Function() work) async {
    setState(() {
      _busy = true;
      _error = '';
    });
    String? problem;
    try {
      problem = await work();
    } on ApiException catch (e) {
      problem = e.message;
    } catch (_) {
      problem = tr('Something went wrong. Try again.', 'பிழை ஏற்பட்டது. மீண்டும் முயலவும்.');
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _error = problem ?? '';
      });
    }
  }

  Future<String?> _create() async {
    final p = _password.text;
    if (p.length < 10) {
      return tr('Use at least 10 characters. A few words together work well.',
          'குறைந்தது 10 எழுத்துகள் தேவை. சில சொற்களைச் சேர்த்து எழுதலாம்.');
    }
    if (p != _again.text) {
      return tr('The two passwords are different.', 'இரண்டு கடவுச்சொற்களும் வேறுபடுகின்றன.');
    }
    if (!_understood) {
      return tr('Tick the box to confirm you will remember it.',
          'நினைவில் வைத்திருப்பதை உறுதி செய்யப் பெட்டியைத் தேர்வு செய்யவும்.');
    }
    final (crypto, data) = await VaultCrypto.create(p);
    await ApiClient.instance.createVault(data);
    _Session.open(crypto);
    _password.clear();
    _again.clear();
    await _load();
    return null;
  }

  Future<String?> _unlock() async {
    final crypto = await VaultCrypto.unlock(_password.text, _vault!.key!);
    if (crypto == null) {
      return tr('That is not the right document password.', 'ஆவணக் கடவுச்சொல் தவறு.');
    }
    _Session.open(crypto);
    _password.clear();
    await _load();
    return null;
  }

  Future<void> _add() async {
    final added = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => const _AddDocumentScreen()));
    if (added == true || _Session.crypto == null) await _load();
  }

  Future<void> _view(String id, DocumentDetails d) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => _DocumentScreen(id: id, details: d)));
    await _load();
  }

  Future<void> _deleteAll() async {
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: Text(tr('Delete the whole locker?', 'பெட்டகம் முழுவதையும் நீக்கவா?')),
              content: Text(tr(
                  'All documents stored here will be deleted. This cannot be undone. Your originals elsewhere are not affected.',
                  'இங்குள்ள அனைத்து ஆவணங்களும் நீக்கப்படும். திரும்பப் பெற முடியாது. வேறு இடத்தில் உள்ள அசல்கள் பாதிக்கப்படாது.')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(tr('Keep my locker', 'வைத்திரு'))),
                FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(tr('Delete everything', 'அனைத்தையும் நீக்கு'))),
              ],
            ));
    if (ok != true) return;
    await _run(() async {
      await ApiClient.instance.deleteVault();
      _Session.lock();
      await _load();
      return null;
    });
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: tamilOn,
        builder: (context, _, __) => Scaffold(
          backgroundColor: paint(Color(0xFFF6F4FA)),
          appBar: AppBar(
              title: Text(tr('My documents', 'என் ஆவணங்கள்')),
              actions: [
                if (_vault != null && _Session.crypto != null)
                  IconButton(
                      tooltip: tr('Lock now', 'பூட்டு'),
                      onPressed: () {
                        _Session.lock();
                        setState(() => _docs = const []);
                      },
                      icon: const Icon(Icons.lock_rounded)),
                const Padding(
                    padding: EdgeInsets.only(right: 12),
                    child: Center(child: LangToggle())),
              ]),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                  children: _body()),
            ),
          ),
        ),
      );

  List<Widget> _body() {
    if (ApiClient.instance.currentUser == null) {
      return [
        EmptyNote(
            dark: true,
            icon: Icons.folder_shared_rounded,
            title: tr('Your papers, always with you', 'உங்கள் ஆவணங்கள், எப்போதும் உங்களுடன்'),
            body: tr(
                'Keep copies of your birth certificate, ration card and other papers. They are locked on your phone before they are saved, so nobody else can open them.',
                'பிறப்புச் சான்றிதழ், ரேஷன் அட்டை போன்றவற்றின் நகல்களை வைத்திருங்கள். சேமிக்கும் முன் உங்கள் கைப்பேசியிலேயே பூட்டப்படும்; வேறு யாரும் திறக்க முடியாது.'),
            actions: [
              (tr('Sign in to start', 'தொடங்க உள்நுழைக'), () async {
                if (await ensureSignedIn(context) && mounted) await _load();
              }),
            ])
      ];
    }
    if (_failed) {
      return [
        EmptyNote(
            icon: Icons.wifi_off_rounded,
            title: tr('Your documents did not load', 'ஆவணங்கள் ஏற்றப்படவில்லை'),
            body: tr('Check your connection and try again.', 'இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.'),
            actions: [(tr('Try again', 'மீண்டும் முயல்க'), _load)])
      ];
    }
    final v = _vault;
    if (v == null) {
      return const [
        Padding(
            padding: EdgeInsets.all(48),
            child: Center(child: CircularProgressIndicator()))
      ];
    }
    if (_Session.crypto == null) return _gate(v.key == null);
    return [
      FilledButton.icon(
          onPressed: _busy ? null : _add,
          icon: const Icon(Icons.add_rounded),
          label: Text(tr('Add a document', 'ஆவணத்தைச் சேர்'))),
      const SizedBox(height: 14),
      if (_docs.isEmpty)
        Text(
            tr('Nothing here yet. Start with your birth certificate or ration card.',
                'இன்னும் எதுவும் இல்லை. பிறப்புச் சான்றிதழ் அல்லது ரேஷன் அட்டையுடன் தொடங்குங்கள்.'),
            style: TextStyle(fontSize: 15, color: fore(_muted))),
      for (final (id, d) in _docs)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: paint(Colors.white),
            borderRadius: BorderRadius.circular(20),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              leading: Icon(
                  d == null ? Icons.broken_image_outlined : _kind(d.kind).$3,
                  size: 28,
                  color: fore(Color(0xFF7C3AED))),
              title: Text(
                  d == null
                      ? tr('Cannot be opened', 'திறக்க முடியவில்லை')
                      : tr(_kind(d.kind).$1, _kind(d.kind).$2),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800)),
              subtitle: d == null || d.name.isEmpty ? null : Text(d.name),
              trailing: d == null
                  ? IconButton(
                      tooltip: tr('Delete', 'நீக்கு'),
                      onPressed: () => _run(() async {
                            await ApiClient.instance.deleteDocument(id);
                            await _load();
                            return null;
                          }),
                      icon: const Icon(Icons.delete_outline_rounded))
                  : const Icon(Icons.chevron_right_rounded),
              onTap: d == null ? null : () => _view(id, d),
            ),
          ),
        ),
      _errorText(),
      const SizedBox(height: 16),
      Text(
          tr('These are your own copies. An office may ask for the original or for the DigiLocker version. The locker closes by itself after 10 minutes.',
              'இவை உங்கள் சொந்த நகல்கள். அலுவலகங்கள் அசலை அல்லது டிஜிலாக்கர் பதிப்பைக் கேட்கலாம். 10 நிமிடங்களில் பெட்டகம் தானாகப் பூட்டப்படும்.'),
          style: TextStyle(fontSize: 13.5, height: 1.5, color: fore(_muted))),
      Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
              onPressed: _busy ? null : _deleteAll,
              child: Text(tr('Delete my locker', 'என் பெட்டகத்தை நீக்கு')))),
    ];
  }

  Widget _errorText() => _error.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Semantics(
            liveRegion: true,
            child: Text(_error,
                style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: fore(Color(0xFFB91C1C)))),
          ));

  List<Widget> _gate(bool isNew) => [
        Icon(isNew ? Icons.enhanced_encryption_rounded : Icons.lock_rounded,
            size: 40, color: fore(const Color(0xFF7C3AED))),
        const SizedBox(height: 12),
        Text(
            isNew
                ? tr('Set up your locker', 'பெட்டகத்தை அமைக்கவும்')
                : tr('Unlock your documents', 'ஆவணங்களைத் திறக்கவும்'),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(
            isNew
                ? tr('Choose a document password, different from your sign-in password. You set it once.',
                    'உள்நுழைவுக் கடவுச்சொல்லில் இருந்து வேறுபட்ட ஆவணக் கடவுச்சொல்லைத் தேர்வு செய்யவும். ஒருமுறை அமைத்தால் போதும்.')
                : tr('Enter your document password.', 'ஆவணக் கடவுச்சொல்லை உள்ளிடவும்.'),
            style: TextStyle(fontSize: 15, height: 1.5, color: fore(_muted))),
        const SizedBox(height: 18),
        TextField(
          controller: _password,
          obscureText: _hide,
          enabled: !_busy,
          onSubmitted: (_) => isNew ? null : _run(_unlock),
          decoration: InputDecoration(
              labelText: tr('Document password', 'ஆவணக் கடவுச்சொல்'),
              suffixIcon: IconButton(
                  tooltip: _hide ? tr('Show', 'காட்டு') : tr('Hide', 'மறை'),
                  onPressed: () => setState(() => _hide = !_hide),
                  icon: Icon(_hide
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined))),
        ),
        if (isNew) ...[
          const SizedBox(height: 10),
          TextField(
              controller: _again,
              obscureText: _hide,
              enabled: !_busy,
              decoration: InputDecoration(
                  labelText: tr('Type it again', 'மீண்டும் உள்ளிடவும்'))),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _understood,
            onChanged:
                _busy ? null : (v) => setState(() => _understood = v ?? false),
            title: Text(
                tr('I will remember this password. Nobody can reset it, and without it my documents cannot be opened.',
                    'இந்தக் கடவுச்சொல்லை நினைவில் வைத்திருப்பேன். இதை யாரும் மாற்றித் தர முடியாது; இது இல்லாமல் ஆவணங்களைத் திறக்க முடியாது.'),
                style: const TextStyle(fontSize: 14.5, height: 1.4)),
          ),
        ],
        _errorText(),
        const SizedBox(height: 16),
        FilledButton(
            onPressed: _busy ? null : () => _run(isNew ? _create : _unlock),
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        color: _lime, strokeWidth: 2))
                : Text(isNew
                    ? tr('Create my locker', 'பெட்டகத்தை உருவாக்கு')
                    : tr('Unlock', 'திற'))),
        if (!isNew)
          Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                  onPressed: _busy ? null : _deleteAll,
                  child: Text(tr('Forgot it? Delete the locker and start again',
                      'மறந்துவிட்டதா? பெட்டகத்தை நீக்கி மீண்டும் தொடங்கவும்')))),
      ];
}

class _AddDocumentScreen extends StatefulWidget {
  const _AddDocumentScreen();
  @override
  State<_AddDocumentScreen> createState() => _AddDocumentScreenState();
}

class _AddDocumentScreenState extends State<_AddDocumentScreen> {
  final _name = TextEditingController();
  String _type = 'birth', _error = '', _file = '';
  Uint8List? _bytes;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() => _error = '');
    try {
      final r = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
          withData: true);
      final f = r?.files.single;
      final bytes = f?.bytes;
      if (f == null || bytes == null || !mounted) return;
      setState(() {
        if (documentMime(bytes) == null) {
          _error = tr('Choose a PDF, JPG or PNG file.', 'PDF, JPG அல்லது PNG கோப்பைத் தேர்ந்தெடுக்கவும்.');
        } else if (bytes.length > _maxFile) {
          _error = tr('This file is over 5 MB. Choose a smaller one.', 'கோப்பு 5 MB-க்கு மேல் உள்ளது. சிறியதைத் தேர்ந்தெடுக்கவும்.');
        } else {
          _bytes = bytes;
          _file = f.name;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = tr('That file could not be opened.', 'கோப்பைத் திறக்க முடியவில்லை.'));
      }
    }
  }

  Future<void> _save() async {
    final bytes = _bytes, crypto = _Session.crypto;
    if (crypto == null) return Navigator.pop(context, false);
    if (bytes == null) {
      setState(() => _error = tr('Choose the file first.', 'முதலில் கோப்பைத் தேர்ந்தெடுக்கவும்.'));
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final id = VaultCrypto.newId();
      final details =
          DocumentDetails(_type, _name.text.trim(), documentMime(bytes)!);
      await ApiClient.instance.addDocument(
          id: id,
          meta: await crypto.sealDetails(id, details),
          data: await crypto.sealFile(id, bytes));
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = tr('The document was not saved. Try again.', 'ஆவணம் சேமிக்கப்படவில்லை. மீண்டும் முயலவும்.'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: paint(Color(0xFFF6F4FA)),
        appBar: AppBar(title: Text(tr('Add a document', 'ஆவணத்தைச் சேர்'))),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
                children: [
                  DropdownButtonFormField<String>(
                    value: _type,
                    isExpanded: true,
                    decoration: InputDecoration(
                        labelText: tr('What is it?', 'என்ன ஆவணம்?')),
                    items: [
                      for (final k in _kinds.entries)
                        DropdownMenuItem(
                            value: k.key,
                            child: Text(tr(k.value.$1, k.value.$2),
                                overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged:
                        _busy ? null : (v) => setState(() => _type = v ?? _type),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                      controller: _name,
                      maxLength: 60,
                      decoration: InputDecoration(
                          labelText: tr('Whose is it? (optional)', 'யாருடையது? (விருப்பம்)'))),
                  const SizedBox(height: 6),
                  Material(
                    color: paint(Color(0xFFE6DFF6)),
                    borderRadius: BorderRadius.circular(22),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: _busy ? null : _pick,
                      child: Padding(
                        padding: const EdgeInsets.all(26),
                        child: Column(children: [
                          Icon(
                              _bytes == null
                                  ? Icons.upload_file_rounded
                                  : Icons.check_circle_rounded,
                              size: 34,
                              color: fore(Color(0xFF4C1D95))),
                          const SizedBox(height: 10),
                          Text(
                              _bytes == null
                                  ? tr('Choose a PDF or photo', 'PDF அல்லது படத்தைத் தேர்ந்தெடுக்க')
                                  : _file,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          Text(tr('Up to 5 MB', '5 MB வரை'),
                              style: TextStyle(color: fore(_muted))),
                        ]),
                      ),
                    ),
                  ),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(_error,
                          style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: fore(Color(0xFFB91C1C)))),
                    ),
                  const SizedBox(height: 18),
                  FilledButton(
                      onPressed: _busy ? null : _save,
                      child: Text(_busy
                          ? tr('Locking and saving…', 'பூட்டிச் சேமிக்கிறது…')
                          : tr('Save to my locker', 'பெட்டகத்தில் சேமி'))),
                ]),
          ),
        ),
      );
}

class _DocumentScreen extends StatefulWidget {
  final String id;
  final DocumentDetails details;
  const _DocumentScreen({required this.id, required this.details});
  @override
  State<_DocumentScreen> createState() => _DocumentScreenState();
}

class _DocumentScreenState extends State<_DocumentScreen> {
  Uint8List? _bytes;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final crypto = _Session.crypto;
    try {
      if (crypto == null) throw const ApiException('Unlock your locker again.');
      final sealed = await ApiClient.instance.getDocument(widget.id);
      final bytes = await crypto.openFile(widget.id, sealed);
      if (mounted) setState(() => _bytes = bytes);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = tr('This document could not be opened.', 'ஆவணத்தைத் திறக்க முடியவில்லை.'));
      }
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: Text(tr('Delete this document?', 'இந்த ஆவணத்தை நீக்கவா?')),
              content: Text(tr('This cannot be undone.', 'இதைத் திரும்பப் பெற முடியாது.')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(tr('Keep it', 'வைத்திரு'))),
                FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(tr('Delete document', 'ஆவணத்தை நீக்கு'))),
              ],
            ));
    if (ok != true) return;
    try {
      await ApiClient.instance.deleteDocument(widget.id);
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.details, bytes = _bytes;
    final title = tr(_kind(d.kind).$1, _kind(d.kind).$2);
    final pdf = d.mime == 'application/pdf';
    final ext = pdf ? 'pdf' : d.mime == 'image/png' ? 'png' : 'jpg';
    return Scaffold(
      backgroundColor: paint(Color(0xFFF6F4FA)),
      appBar: AppBar(title: Text(title), actions: [
        IconButton(
            tooltip: tr('Delete', 'நீக்கு'),
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline_rounded)),
        const SizedBox(width: 6),
      ]),
      body: _error.isNotEmpty
          ? Center(child: Text(_error))
          : bytes == null
              ? const Center(child: CircularProgressIndicator())
              : Column(children: [
                  Expanded(
                    child: pdf
                        ? Center(
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                Icon(Icons.picture_as_pdf_rounded,
                                    size: 64, color: fore(Color(0xFFB91C1C))),
                                const SizedBox(height: 10),
                                Text(d.name.isEmpty ? title : d.name,
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: fore(_ink))),
                              ]))
                        : InteractiveViewer(
                            maxScale: 6,
                            child: Center(child: Image.memory(bytes))),
                  ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            if (pdf)
                              FilledButton.icon(
                                  onPressed: () => openBytes(bytes, d.mime),
                                  icon: const Icon(Icons.open_in_new_rounded),
                                  label: Text(tr('Open PDF', 'PDF திற'))),
                            OutlinedButton.icon(
                                onPressed: () {
                                  if (downloadBytes(
                                      bytes, d.mime, '${d.kind}.$ext')) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                            content: Text(tr(
                                                'Saved to Downloads. That copy is not locked.',
                                                'பதிவிறக்கப்பட்டது. அந்த நகல் பூட்டப்படவில்லை.'))));
                                  }
                                },
                                icon: const Icon(Icons.download_rounded),
                                label: Text(tr('Download', 'பதிவிறக்கு'))),
                          ]),
                    ),
                  ),
                ]),
    );
  }
}
