import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import 'firebase_options.dart';
import 'settings_page.dart';

const _green = Color(0xFF0D705F);
const _background = Color(0xFFE7EFED);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var firebaseReady = false;
  String? firebaseError;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    await FirebaseAuth.instance.signInAnonymously();
    firebaseReady = true;
  } catch (error) {
    firebaseError = error.toString();
  }
  runApp(CircleUpApp(firebaseReady: firebaseReady, firebaseError: firebaseError));
}

class CircleUpApp extends StatelessWidget {
  const CircleUpApp({super.key, required this.firebaseReady, this.firebaseError});
  final bool firebaseReady;
  final String? firebaseError;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Friends',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: _green),
          scaffoldBackgroundColor: _background,
          fontFamily: 'Roboto',
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: Color(0xFFD0DCDA))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: Color(0xFFD0DCDA))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: _green, width: 2)),
          ),
        ),
        home: FriendsHome(firebaseReady: firebaseReady, firebaseError: firebaseError),
      );
}

class Friend {
  Friend({this.id, this.name = '', this.birthday, this.phone = '', this.bloodGroup = 'Not set', this.spouse = '', this.presentAddress = '', this.permanentAddress = '', this.work = '', this.csr = '', this.hobby = '', this.reference = '', this.facebook = '', this.linkedin = '', this.remarks = '', this.photoData = ''});
  String? id;
  String name;
  DateTime? birthday;
  String phone, bloodGroup, spouse, presentAddress, permanentAddress, work, csr, hobby, reference, facebook, linkedin, remarks, photoData;

  factory Friend.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? {};
    return Friend(id: doc.id, name: m['name'] ?? '', birthday: _readBirthday(m['birthday']), phone: m['phone'] ?? '', bloodGroup: m['bloodGroup'] ?? 'Not set', spouse: m['spouse'] ?? '', presentAddress: m['presentAddress'] ?? '', permanentAddress: m['permanentAddress'] ?? '', work: m['work'] ?? '', csr: m['csr'] ?? '', hobby: m['hobby'] ?? '', reference: m['reference'] ?? '', facebook: m['facebook'] ?? '', linkedin: m['linkedin'] ?? '', remarks: m['remarks'] ?? '', photoData: m['photoData'] ?? '');
  }
  Map<String, dynamic> toMap() => {'name': name, 'birthday': birthday == null ? null : _birthdayKey(birthday!), 'phone': phone, 'bloodGroup': bloodGroup, 'spouse': spouse, 'presentAddress': presentAddress, 'permanentAddress': permanentAddress, 'work': work, 'csr': csr, 'hobby': hobby, 'reference': reference, 'facebook': facebook, 'linkedin': linkedin, 'remarks': remarks, 'photoData': photoData, 'updatedAt': FieldValue.serverTimestamp()};
  String get initials => name.trim().isEmpty ? '?' : name.trim().split(RegExp(r'\s+')).take(2).map((e) => e[0]).join().toUpperCase();
}

class FriendsHome extends StatefulWidget {
  const FriendsHome({super.key, required this.firebaseReady, this.firebaseError});
  final bool firebaseReady;
  final String? firebaseError;
  @override
  State<FriendsHome> createState() => _FriendsHomeState();
}

class _FriendsHomeState extends State<FriendsHome> {
  String query = '', blood = 'All blood';
  bool dark = false;
  int _friendCount = 0;
  final demoFriends = <Friend>[
    Friend(id: 'demo1', name: 'Rafiq Ahmed', work: 'Grameen Bank', bloodGroup: 'B+'),
    Friend(id: 'demo2', name: 'Sabbir Hasan', work: 'Square Pharmaceuticals', bloodGroup: 'A−'),
    Friend(id: 'demo3', name: 'Tasnim Akter', work: 'BRAC', bloodGroup: 'O+'),
  ];

  CollectionReference<Map<String, dynamic>> get _friends => FirebaseFirestore.instance.collection('users').doc(FirebaseAuth.instance.currentUser!.uid).collection('friends');

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: dark ? ThemeData.dark().copyWith(scaffoldBackgroundColor: const Color(0xFF182220), colorScheme: ColorScheme.fromSeed(seedColor: _green, brightness: Brightness.dark)) : Theme.of(context),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.teal.shade200,
          title: const Text('Friends', style: TextStyle(fontWeight: FontWeight.w700)),
          actions: [
            IconButton.filledTonal(onPressed: widget.firebaseReady ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => FriendsSettingsPage(collection: _friends, friendCount: _friendCount, firebaseReady: true))) : null, tooltip: 'Settings', icon: const Icon(Icons.settings_outlined)),
            IconButton.filledTonal(onPressed: () => setState(() => dark = !dark), tooltip: 'Change theme', icon: const Icon(Icons.contrast)),
            const SizedBox(width: 8),
            Padding(padding: const EdgeInsets.only(right: 12), child: FilledButton(onPressed: () => _openForm(context), style: FilledButton.styleFrom(backgroundColor: _green), child: const Text('Add friend'))),
          ],
        ),
        body: SafeArea(child: widget.firebaseReady ? StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(stream: _friends.orderBy('name').snapshots(), builder: (context, snapshot) {
          if (snapshot.hasError) return _homeBody(context, snapshot.data?.docs.map(Friend.fromDoc).toList() ?? [], '${snapshot.error}');
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: _green));
          return _homeBody(context, snapshot.data!.docs.map(Friend.fromDoc).toList(), null);
        }) : _homeBody(context, demoFriends, 'Firebase setup required: ${widget.firebaseError ?? 'configuration missing'}'),),
      ),
    );
  }

  Widget _homeBody(BuildContext context, List<Friend> friends, String? issue) {
    _friendCount = friends.length;
    final today = DateTime.now().toLocal();
    final birthdays = friends.where((f) {
      final birthday = f.birthday?.toLocal();
      return birthday != null && birthday.month == today.month && birthday.day == today.day;
    }).toList();
    final shown = friends.where((f) => (f.name.toLowerCase().contains(query.toLowerCase()) || f.phone.contains(query) || f.work.toLowerCase().contains(query.toLowerCase())) && (blood == 'All blood' || f.bloodGroup == blood)).toList();
    return ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 22), children: [
      if (issue != null) Container(margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.amber.shade100, borderRadius: BorderRadius.circular(10)), child: Text(widget.firebaseReady ? 'Could not load friends: $issue' : 'Demo preview • Firebase is not connected yet', style: const TextStyle(fontSize: 12))),
      if (birthdays.isNotEmpty)
        _BirthdayTicker(names: birthdays.map((friend) => friend.name).toList()),
      if (birthdays.isEmpty) const SizedBox(height: 4),
      Row(children: [Expanded(child: TextField(onChanged: (v) => setState(() => query = v), decoration: const InputDecoration(hintText: 'Search name, work or phone', isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 6)))), const SizedBox(width: 8), SizedBox(width: 102, child: DropdownButtonFormField<String>(initialValue: blood, isExpanded: true, itemHeight: null, menuMaxHeight: 240, decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 9, vertical: 6)), items: ['All blood', 'Not set', 'A+', 'A−', 'B+', 'B−', 'AB+', 'AB−', 'O+', 'O−'].map((v) => DropdownMenuItem(value: v, child: SizedBox(height: 25, child: Align(alignment: Alignment.centerLeft, child: Text(v, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)))))).toList(), onChanged: (v) => setState(() => blood = v ?? 'All blood')))]),
      const SizedBox(height: 12),
      if (shown.isEmpty) Padding(padding: const EdgeInsets.only(top: 40), child: Center(child: Text(friends.isEmpty ? 'No friends yet. Tap Add friend to begin.' : 'No matching friends.', style: TextStyle(color: Colors.grey.shade700)))) ,
      ...shown.map((friend) => _friendCard(context, friend)),
    ]);
  }

  Widget _friendCard(BuildContext context, Friend f) => Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFD0DCDA))), child: InkWell(borderRadius: BorderRadius.circular(16), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FriendDetails(friend: f, firebaseReady: widget.firebaseReady, onEdit: () => _openForm(context, friend: f), onDelete: () => _delete(f)))), child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [_Avatar(friend: f, size: 52), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(f.name, style: const TextStyle(fontWeight: FontWeight.w600)), const SizedBox(height: 3), Text(f.work, style: TextStyle(color: Colors.blueGrey.shade700, fontSize: 13))])), Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: const Color(0xFFFCE9E8), borderRadius: BorderRadius.circular(20)), child: Text(f.bloodGroup == 'Not set' ? '—' : f.bloodGroup, style: const TextStyle(color: Colors.red, fontSize: 12)))]))));

  Future<void> _openForm(BuildContext context, {Friend? friend}) async {
    final saved = await Navigator.push<Friend>(context, MaterialPageRoute(builder: (_) => FriendForm(friend: friend, firebaseReady: widget.firebaseReady)));
    if (saved == null || !mounted) return;
    if (!widget.firebaseReady) {
      setState(() {
        if (friend == null) {
          saved.id = 'demo${DateTime.now().microsecondsSinceEpoch}';
          demoFriends.add(saved);
        } else {
          final i = demoFriends.indexWhere((e) => e.id == friend.id);
          if (i >= 0) demoFriends[i] = saved;
        }
      });
    }
    await _showPopup(
      this.context,
      friend == null ? 'Friend added' : 'Friend updated',
      friend == null
          ? '${saved.name} was added successfully.'
          : '${saved.name} was updated successfully.',
    );
  }

  Future<void> _delete(Friend f) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Delete friend?'), content: Text('Delete ${f.name} from your friends?'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red)))]));
    if (!mounted || ok != true) return;
    if (widget.firebaseReady) {
      await _friends.doc(f.id).delete();
    } else {
      setState(() => demoFriends.removeWhere((e) => e.id == f.id));
    }
    if (!mounted) return;
    Navigator.pop(context);
    await _showPopup(context, 'Friend deleted', '${f.name} was deleted successfully.');
  }

  Future<void> _showPopup(BuildContext context, String title, String message) =>
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: FilledButton.styleFrom(backgroundColor: _green),
              child: const Text('OK'),
            ),
          ],
        ),
      );
}

class _BirthdayTicker extends StatefulWidget {
  const _BirthdayTicker({required this.names});
  final List<String> names;

  @override
  State<_BirthdayTicker> createState() => _BirthdayTickerState();
}

class _BirthdayTickerState extends State<_BirthdayTicker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.names.length == 1
        ? 'Today is ${widget.names.first}\'s birthday!  🎂'
        : '${widget.names.join(', ')} have birthdays today!  🎂';
    const style = TextStyle(color: Colors.white, fontWeight: FontWeight.w600);

    return Container(
      height: 48,
      margin: const EdgeInsets.only(top: 12, bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: _green,
        borderRadius: BorderRadius.circular(14),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final painter = TextPainter(
            text: TextSpan(text: message, style: style),
            textDirection: Directionality.of(context),
          )..layout();
          final textWidth = painter.width;
          final repeatedTextWidth = textWidth + 36;

          return ClipRect(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final x = -repeatedTextWidth * _controller.value;
                return Transform.translate(
                  offset: Offset(x, 0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: textWidth,
                        height: constraints.maxHeight,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(message, maxLines: 1, softWrap: false, style: style),
                        ),
                      ),
                      const SizedBox(width: 36),
                      SizedBox(
                        width: textWidth,
                        height: constraints.maxHeight,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(message, maxLines: 1, softWrap: false, style: style),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.friend, required this.size});
  final Friend friend;
  final double size;
  @override
  Widget build(BuildContext context) => CircleAvatar(radius: size / 2, backgroundColor: _green, backgroundImage: friend.photoData.isEmpty ? null : MemoryImage(base64Decode(friend.photoData)), child: friend.photoData.isEmpty ? Text(friend.initials, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: size * .32)) : null);
}

class FriendDetails extends StatelessWidget {
  const FriendDetails({super.key, required this.friend, required this.firebaseReady, required this.onEdit, required this.onDelete});
  final Friend friend;
  final bool firebaseReady;
  final VoidCallback onEdit, onDelete;
  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[('Birthday', _date(friend.birthday)), ('Phone number', friend.phone), ('Spouse name', friend.spouse), ('Present address', friend.presentAddress), ('Permanent address', friend.permanentAddress), ('Work organization', friend.work), ('CSR organization', friend.csr), ('Hobby', friend.hobby), ('Reference', friend.reference), ('Facebook link', friend.facebook), ('LinkedIn link', friend.linkedin), ('Remarks', friend.remarks)];
    return Scaffold(appBar: AppBar(
      backgroundColor: Colors.teal.shade200,
      title: const Text('User Info', style: TextStyle(fontWeight: FontWeight.w700)), actions: [TextButton(onPressed: onEdit, child: const Text('Edit')), const SizedBox(width: 8)]), body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 22), children: [Center(child: _Avatar(friend: friend, size: 84)), const SizedBox(height: 6), Center(child: Text(friend.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700))), Center(child: Container(margin: const EdgeInsets.only(top: 6, bottom: 16), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFFCE9E8), borderRadius: BorderRadius.circular(20)), child: Text('Blood group ${friend.bloodGroup}', style: const TextStyle(color: Colors.red, fontSize: 11)))), Row(mainAxisAlignment: MainAxisAlignment.center, children: [_action('Call', friend.phone.isNotEmpty, () => _launch(context, 'tel:${friend.phone}'), primary: true), _action('Facebook', friend.facebook.isNotEmpty, () => _launch(context, friend.facebook)), _action('LinkedIn', friend.linkedin.isNotEmpty, () => _launch(context, friend.linkedin))]), const SizedBox(height: 12), Card(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0xFFD0DCDA))), clipBehavior: Clip.antiAlias, child: Column(children: rows.map((r) => _detailRow(r.$1, r.$2)).toList())), const SizedBox(height: 8), OutlinedButton(onPressed: onDelete, style: OutlinedButton.styleFrom(foregroundColor: Colors.red), child: const Text('Delete friend'))])));
  }
  Widget _action(String label, bool enabled, VoidCallback onTap, {bool primary = false}) => Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: FilledButton.tonal(onPressed: enabled ? onTap : null, style: FilledButton.styleFrom(backgroundColor: primary ? _green : Colors.white, foregroundColor: primary ? Colors.white : Colors.blue, side: primary ? null : const BorderSide(color: Color(0xFFD0DCDA))), child: Text(label)));
  Widget _detailRow(String title, String value) => Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9), decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFD0DCDA)))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade600)), const SizedBox(height: 2), Text(value.isEmpty ? '—' : value, style: const TextStyle(fontSize: 13))]));
}

class FriendForm extends StatefulWidget {
  const FriendForm({super.key, this.friend, required this.firebaseReady});
  final Friend? friend;
  final bool firebaseReady;
  @override
  State<FriendForm> createState() => _FriendFormState();
}

class _FriendFormState extends State<FriendForm> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> c = {};
  late String blood;
  DateTime? birthday;
  String? birthdayError;
  XFile? pickedPhoto;
  bool saving = false;
  bool get editing => widget.friend != null;

  @override
  void initState() {
    super.initState();
    final f = widget.friend ?? Friend();
    birthday = f.birthday; blood = f.bloodGroup;
    final values = {'name': f.name, 'phone': f.phone, 'spouse': f.spouse, 'presentAddress': f.presentAddress, 'permanentAddress': f.permanentAddress, 'work': f.work, 'csr': f.csr, 'hobby': f.hobby, 'reference': f.reference, 'facebook': f.facebook, 'linkedin': f.linkedin, 'remarks': f.remarks};
    for (final e in values.entries) { c[e.key] = TextEditingController(text: e.value); }
  }
  @override
  void dispose() { for (final x in c.values) { x.dispose(); } super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.teal.shade200,
        title: Text(editing ? 'Edit friend' : 'New friend', style: const TextStyle(fontWeight: FontWeight.w700))),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
            children: [
              Row(children: [
                if (pickedPhoto == null)
                  _Avatar(friend: Friend(name: c['name']!.text, photoData: widget.friend?.photoData ?? ''), size: 56)
                else
                  ClipOval(child: Image.file(File(pickedPhoto!.path), width: 56, height: 56, fit: BoxFit.cover)),
                const SizedBox(width: 10),
                OutlinedButton(onPressed: _pickImage, child: const Text('Choose photo')),
              ]),
              const SizedBox(height: 8),
              _text('Friend name (required)', 'name', required: true),
              _datePicker(),
              _text('Phone number (required)', 'phone', required: true, keyboard: TextInputType.phone),
              _bloodPicker(),
              _text('Spouse name', 'spouse'),
              _text('Present address', 'presentAddress', lines: 2),
              _text('Permanent address', 'permanentAddress', lines: 2),
              _text('Work organization (required)', 'work', required: true),
              _text('CSR organization', 'csr'),
              _text('Hobby', 'hobby'),
              _text('Reference', 'reference'),
              _text('Facebook link', 'facebook', hint: 'https://'),
              _text('LinkedIn link', 'linkedin', hint: 'https://'),
              _text('Remarks', 'remarks', lines: 2),
              const SizedBox(height: 4),
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: saving ? null : () => Navigator.pop(context), child: const Text('Cancel'))),
                const SizedBox(width: 8),
                Expanded(child: FilledButton(onPressed: saving ? null : _save, style: FilledButton.styleFrom(backgroundColor: _green), child: Text(saving ? 'Saving…' : 'Save friend'))),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _text(String label, String key, {bool required = false, int lines = 1, TextInputType? keyboard, String? hint}) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500)), const SizedBox(height: 3), TextFormField(controller: c[key], maxLines: lines, keyboardType: keyboard, decoration: InputDecoration(hintText: hint, isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6)), validator: required ? (v) => v == null || v.trim().isEmpty ? '${label.replaceAll(' (required)', '')} is required' : null : null)]));
  Widget _datePicker() => Padding(padding: const EdgeInsets.only(bottom: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Birthday (required)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500)), const SizedBox(height: 3), InkWell(onTap: () async { final d = await showDatePicker(context: context, initialDate: birthday ?? DateTime(1990), firstDate: DateTime(1900), lastDate: DateTime.now()); if (d != null) setState(() { birthday = d; birthdayError = null; }); }, child: InputDecorator(decoration: InputDecoration(isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), errorText: birthdayError, suffixIcon: const Icon(Icons.calendar_today, size: 16)), child: Text(birthday == null ? 'mm/dd/yyyy' : _date(birthday!))))]));
  Widget _bloodPicker() => Padding(padding: const EdgeInsets.only(bottom: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Blood group', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500)), const SizedBox(height: 3), DropdownButtonFormField<String>(initialValue: blood, isExpanded: true, itemHeight: null, menuMaxHeight: 240, decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 6)), items: ['Not set', 'A+', 'A−', 'B+', 'B−', 'AB+', 'AB−', 'O+', 'O−'].map((e) => DropdownMenuItem(value: e, child: SizedBox(height: 25, child: Align(alignment: Alignment.centerLeft, child: Text(e))))).toList(), onChanged: (v) => setState(() => blood = v ?? 'Not set'))]));
  Future<void> _pickImage() async { final image = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 400, maxHeight: 400, imageQuality: 60); if (image != null) setState(() => pickedPhoto = image); }
  Future<void> _save() async {
    final formValid = _formKey.currentState!.validate();
    final missing = <String>[];
    if (c['name']!.text.trim().isEmpty) missing.add('Friend name');
    if (c['work']!.text.trim().isEmpty) missing.add('Work organization');
    if (c['phone']!.text.trim().isEmpty) missing.add('Phone number');
    if (birthday == null) missing.add('Birthday');
    if (!formValid || missing.isNotEmpty) {
      setState(() => birthdayError = birthday == null ? 'Birthday is required' : null);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Required information'),
          content: Text('Please provide: ${missing.join(', ')}.'),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: FilledButton.styleFrom(backgroundColor: _green),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }
    setState(() => saving = true);
    final f = widget.friend ?? Friend();
    f.name = c['name']!.text.trim(); f.birthday = birthday; f.bloodGroup = blood;
    f.phone = c['phone']!.text.trim(); f.spouse = c['spouse']!.text.trim(); f.presentAddress = c['presentAddress']!.text.trim(); f.permanentAddress = c['permanentAddress']!.text.trim(); f.work = c['work']!.text.trim(); f.csr = c['csr']!.text.trim(); f.hobby = c['hobby']!.text.trim(); f.reference = c['reference']!.text.trim(); f.facebook = c['facebook']!.text.trim(); f.linkedin = c['linkedin']!.text.trim(); f.remarks = c['remarks']!.text.trim();
    try {
      if (widget.firebaseReady) {
        if (pickedPhoto != null) {
          final bytes = await pickedPhoto!.readAsBytes();
          if (bytes.length > 700000) throw StateError('Please choose a smaller profile photo.');
          f.photoData = base64Encode(bytes);
        }
        final coll = FirebaseFirestore.instance.collection('users').doc(FirebaseAuth.instance.currentUser!.uid).collection('friends');
        if (f.id == null) { final doc = await coll.add(f.toMap()); f.id = doc.id; } else { await coll.doc(f.id).set(f.toMap(), SetOptions(merge: true)); }
      }
      if (mounted) Navigator.pop(context, f);
    } catch (e) {
      if (mounted) { setState(() => saving = false); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save friend: $e'))); }
    }
  }
}

DateTime? _readBirthday(dynamic value) {
  if (value is Timestamp) return value.toDate().toLocal();
  if (value is DateTime) return value.toLocal();
  if (value is String) return DateTime.tryParse(value)?.toLocal();
  return null;
}

String _birthdayKey(DateTime value) {
  final local = value.toLocal();
  final year = local.year.toString().padLeft(4, '0');
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

String _date(DateTime? value) => value == null ? '—' : '${value.day} ${['January','February','March','April','May','June','July','August','September','October','November','December'][value.month - 1]} ${value.year}';
Future<void> _launch(BuildContext context, String value) async {
  final uri = Uri.tryParse(value.contains(':') ? value : 'https://$value');
  if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open this link')));
  }
}

