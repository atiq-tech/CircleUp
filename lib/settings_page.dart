import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart' as xls;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

const _settingsGreen = Color(0xFF0D705F);
const _settingsMint = Color(0xFFE7EFED);
const _photoChunkLength = 30000;

const _columns = <_BackupColumn>[
  _BackupColumn('Friend ID', 'id'),
  _BackupColumn('Name', 'name'),
  _BackupColumn('Birthday', 'birthday'),
  _BackupColumn('Phone number', 'phone'),
  _BackupColumn('Blood group', 'bloodGroup'),
  _BackupColumn('Spouse name', 'spouse'),
  _BackupColumn('Present address', 'presentAddress'),
  _BackupColumn('Permanent address', 'permanentAddress'),
  _BackupColumn('Work organization', 'work'),
  _BackupColumn('CSR organization', 'csr'),
  _BackupColumn('Hobby', 'hobby'),
  _BackupColumn('Reference', 'reference'),
  _BackupColumn('Facebook link', 'facebook'),
  _BackupColumn('LinkedIn link', 'linkedin'),
  _BackupColumn('Remarks', 'remarks'),
];

class _BackupColumn {
  const _BackupColumn(this.label, this.key);
  final String label;
  final String key;
}

class FriendsSettingsPage extends StatefulWidget {
  const FriendsSettingsPage({
    super.key,
    required this.collection,
    required this.friendCount,
    required this.firebaseReady,
  });

  final CollectionReference<Map<String, dynamic>> collection;
  final int friendCount;
  final bool firebaseReady;

  @override
  State<FriendsSettingsPage> createState() => _FriendsSettingsPageState();
}

class _FriendsSettingsPageState extends State<FriendsSettingsPage> {
  bool _working = false;
  String? _workingText;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _settingsMint,
      appBar: AppBar(
        backgroundColor: _settingsMint,
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              _heroCard(),
              const SizedBox(height: 24),
              const Text('Your data', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text('Back up, restore, or download your saved friends.', style: TextStyle(color: Colors.blueGrey.shade700)),
              const SizedBox(height: 16),
              _importCard(),
              const SizedBox(height: 12),
              _exportCard(),
              const SizedBox(height: 18),
              _privacyNote(),
            ],
          ),
          if (_working)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: .12),
                child: Center(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: _settingsGreen)),
                        const SizedBox(width: 14),
                        Text(_workingText ?? 'Please wait…'),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _heroCard() => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [_settingsGreen, Color(0xFF15947A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [BoxShadow(color: _settingsGreen.withValues(alpha: .2), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 52, height: 52, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.settings_backup_restore_rounded, color: Colors.white, size: 28)),
            const SizedBox(width: 14),
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('CircleUp backup', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)), SizedBox(height: 4), Text('Your friend list, ready when you need it.', style: TextStyle(color: Colors.white70, fontSize: 12))])),
          ]),
          const SizedBox(height: 20),
          Row(children: [
            const Icon(Icons.people_alt_outlined, color: Colors.white70, size: 18),
            const SizedBox(width: 8),
            Text('${widget.friendCount} ${widget.friendCount == 1 ? 'friend' : 'friends'} saved', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            const Spacer(),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(20)), child: Row(children: [Icon(widget.firebaseReady ? Icons.cloud_done_outlined : Icons.cloud_off_outlined, color: Colors.white, size: 15), const SizedBox(width: 5), Text(widget.firebaseReady ? 'Cloud connected' : 'Demo mode', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600))])),
          ]),
        ]),
      );

  Widget _importCard() => _actionCard(
        icon: Icons.file_download_outlined,
        iconColor: const Color(0xFF2962C9),
        iconBackground: const Color(0xFFEAF0FF),
        title: 'Import a backup',
        subtitle: 'Restore from a CircleUp CSV or Excel file.',
        trailing: const Icon(Icons.chevron_right_rounded, color: Colors.blueGrey),
        onTap: widget.firebaseReady && !_working ? _importBackup : null,
      );

  Widget _exportCard() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFD0DCDA))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFFE7F5F1), borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.ios_share_rounded, color: _settingsGreen)),
            const SizedBox(width: 12),
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Download your data', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)), SizedBox(height: 3), Text('Choose a format to save your friend list.', style: TextStyle(fontSize: 12, color: Colors.blueGrey))])),
          ]),
          const SizedBox(height: 15),
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: widget.firebaseReady && !_working ? _exportCsv : null, icon: const Icon(Icons.table_rows_outlined, size: 18), label: const Text('CSV'), style: OutlinedButton.styleFrom(foregroundColor: _settingsGreen, side: const BorderSide(color: _settingsGreen), padding: const EdgeInsets.symmetric(vertical: 12)))),
            const SizedBox(width: 10),
            Expanded(child: FilledButton.icon(onPressed: widget.firebaseReady && !_working ? _exportExcel : null, icon: const Icon(Icons.grid_on_rounded, size: 18), label: const Text('Excel'), style: FilledButton.styleFrom(backgroundColor: _settingsGreen, padding: const EdgeInsets.symmetric(vertical: 12)))),
          ]),
        ]),
      );

  Widget _actionCard({required IconData icon, required Color iconColor, required Color iconBackground, required String title, required String subtitle, required Widget trailing, required VoidCallback? onTap}) =>
      Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFD0DCDA))),
            child: Row(children: [
              Container(width: 42, height: 42, decoration: BoxDecoration(color: iconBackground, borderRadius: BorderRadius.circular(13)), child: Icon(icon, color: iconColor)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)), const SizedBox(height: 3), Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.blueGrey))])),
              trailing,
            ]),
          ),
        ),
      );

  Widget _privacyNote() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: const Color(0xFFEFF5F3), borderRadius: BorderRadius.circular(15)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.lock_outline_rounded, size: 19, color: _settingsGreen),
          const SizedBox(width: 10),
          Expanded(child: Text('Imports merge into your current list. Matching Friend IDs are updated, new rows are added, and existing friends are never removed. Your backup includes contact details and profile photos.', style: TextStyle(color: Colors.blueGrey.shade800, fontSize: 12, height: 1.4))),
        ]),
      );

  Future<List<Map<String, dynamic>>> _readFriends() async {
    final snapshot = await widget.collection.orderBy('name').get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      final row = <String, dynamic>{'id': doc.id};
      for (final column in _columns.skip(1)) {
        final value = data[column.key];
        if (column.key == 'birthday') {
          row[column.key] = _dateOnly(value);
        } else {
          row[column.key] = value?.toString() ?? '';
        }
      }
      row['photoData'] = data['photoData']?.toString() ?? '';
      return row;
    }).toList();
  }

  List<String> _headers(List<Map<String, dynamic>> rows) {
    final longestPhoto = rows.fold<int>(0, (longest, row) => math.max(longest, (row['photoData'] as String? ?? '').length));
    final photoParts = (longestPhoto + _photoChunkLength - 1) ~/ _photoChunkLength;
    return [
      ..._columns.map((column) => column.label),
      for (var part = 1; part <= photoParts; part++) 'Photo data part $part',
    ];
  }

  List<String> _rowValues(Map<String, dynamic> row, List<String> headers) => headers.map((header) {
        final partMatch = RegExp(r'^Photo data part (\d+)$').firstMatch(header);
        if (partMatch != null) {
          final part = int.parse(partMatch.group(1)!) - 1;
          final photo = row['photoData'] as String? ?? '';
          final start = part * _photoChunkLength;
          return start >= photo.length ? '' : photo.substring(start, math.min(start + _photoChunkLength, photo.length));
        }
        final column = _columns.firstWhere((item) => item.label == header);
        return row[column.key]?.toString() ?? '';
      }).toList();

  Future<void> _exportCsv() async {
    await _runBusy('Preparing CSV backup…', () async {
      final rows = await _readFriends();
      final headers = _headers(rows);
      final table = <List<String>>[headers, ...rows.map((row) => _rowValues(row, headers))];
      final csvText = const ListToCsvConverter().convert(table);
      final bytes = Uint8List.fromList(utf8.encode('\uFEFF$csvText'));
      final saved = await FilePicker.saveFile(
        fileName: '$_backupName.csv',
        bytes: bytes,
        type: FileType.custom,
        allowedExtensions: const ['csv'],
        dialogTitle: 'Save CSV backup',
      );
      if (saved != null && mounted) await _showResult('CSV downloaded', 'Your CSV backup has been saved.');
    });
  }

  Future<void> _exportExcel() async {
    await _runBusy('Preparing Excel backup…', () async {
      final rows = await _readFriends();
      final headers = _headers(rows);
      final workbook = xls.Excel.createExcel();
      workbook.rename('Sheet1', 'Friends');
      final sheet = workbook['Friends'];
      final allRows = <List<String>>[headers, ...rows.map((row) => _rowValues(row, headers))];
      final headerStyle = xls.CellStyle(
        backgroundColorHex: xls.ExcelColor.fromHexString('#0D705F'),
        fontColorHex: xls.ExcelColor.fromHexString('#FFFFFF'),
        bold: true,
      );
      for (var rowIndex = 0; rowIndex < allRows.length; rowIndex++) {
        for (var columnIndex = 0; columnIndex < headers.length; columnIndex++) {
          final cell = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: columnIndex, rowIndex: rowIndex));
          cell.value = xls.TextCellValue(allRows[rowIndex][columnIndex]);
          if (rowIndex == 0) cell.cellStyle = headerStyle;
        }
      }
      final result = workbook.save();
      if (result == null) throw StateError('Could not create the Excel file.');
      final saved = await FilePicker.saveFile(
        fileName: '$_backupName.xlsx',
        bytes: Uint8List.fromList(result),
        type: FileType.custom,
        allowedExtensions: const ['xlsx'],
        dialogTitle: 'Save Excel backup',
      );
      if (saved != null && mounted) await _showResult('Excel downloaded', 'Your Excel backup has been saved.');
    });
  }

  Future<void> _importBackup() async {
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['csv', 'xlsx'],
        allowMultiple: false,
        withData: true,
      );
      if (picked == null || picked.files.isEmpty || !mounted) return;
      final file = picked.files.single;
      final extension = (file.extension ?? '').toLowerCase();
      if (extension != 'csv' && extension != 'xlsx') {
        await _showResult('Unsupported file', 'Choose a .csv or .xlsx backup file.');
        return;
      }
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        await _showResult('Could not read file', 'The selected file is empty or could not be opened.');
        return;
      }
      final rows = extension == 'csv' ? _parseCsv(bytes) : _parseExcel(bytes);
      final parsed = _rowsToFriends(rows);
      if (parsed.rows.isEmpty) {
        await _showResult('No friends imported', parsed.skipped == 0 ? 'The selected file has no friend rows.' : 'No rows contained all four required fields: name, work organization, phone number, and birthday.');
        return;
      }
      if (!mounted) return;
      final shouldImport = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Import backup?'),
          content: Text('${parsed.rows.length} valid ${parsed.rows.length == 1 ? 'friend' : 'friends'} found${parsed.skipped > 0 ? '; ${parsed.skipped} incomplete rows will be skipped' : ''}. Matching Friend IDs will be updated, and new rows will be added. Nothing will be deleted.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), style: FilledButton.styleFrom(backgroundColor: _settingsGreen), child: const Text('Import')),
          ],
        ),
      );
      if (shouldImport != true || !mounted) return;
      await _runBusy('Importing friends…', () async {
        await _writeRows(parsed.rows);
        if (mounted) await _showResult('Import complete', '${parsed.rows.length} friends imported.${parsed.skipped > 0 ? ' ${parsed.skipped} incomplete rows were skipped.' : ''}');
      });
    } catch (error) {
      if (mounted) await _showResult('Import failed', _friendlyError(error));
    }
  }

  List<List<String>> _parseCsv(Uint8List bytes) {
    final text = utf8.decode(bytes, allowMalformed: true);
    final rows = const CsvToListConverter(shouldParseNumbers: false).convert(text);
    return rows.map((row) => row.map((cell) => cell?.toString() ?? '').toList()).toList();
  }

  List<List<String>> _parseExcel(Uint8List bytes) {
    final workbook = xls.Excel.decodeBytes(bytes);
    if (workbook.tables.isEmpty) throw const FormatException('The Excel file does not contain a worksheet.');
    final sheet = workbook.tables.values.first;
    return sheet.rows.map((row) => row.map(_cellText).toList()).toList();
  }

  String _cellText(xls.Data? cell) {
    final value = cell?.value;
    if (value == null) return '';
    return switch (value) {
      xls.TextCellValue() => value.value.toString(),
      xls.IntCellValue() => value.value.toString(),
      xls.DoubleCellValue() => value.value.toString(),
      xls.BoolCellValue() => value.value.toString(),
      xls.DateCellValue() => _dateOnly(value.asDateTimeLocal()),
      xls.DateTimeCellValue() => _dateOnly(value.asDateTimeLocal()),
      xls.FormulaCellValue() => value.formula,
      xls.TimeCellValue() => '',
    };
  }

  _ParsedBackup _rowsToFriends(List<List<String>> sourceRows) {
    if (sourceRows.length < 2) return const _ParsedBackup([], 0);
    final headers = sourceRows.first.map(_mapHeader).toList();
    for (final required in const ['name', 'work', 'phone', 'birthday']) {
      if (!headers.contains(required)) {
        throw FormatException('The file is missing the required "$required" column. Export a CircleUp backup template first.');
      }
    }
    final rows = <Map<String, dynamic>>[];
    var skipped = 0;
    for (final source in sourceRows.skip(1)) {
      if (source.every((value) => value.trim().isEmpty)) continue;
      final row = <String, dynamic>{};
      for (var i = 0; i < headers.length && i < source.length; i++) {
        final key = headers[i];
        if (key.isEmpty) continue;
        if (key.startsWith('photoDataPart')) {
          row[key] = source[i].trim();
        } else if (key == 'birthday') {
          row[key] = _normalizeBirthday(source[i]);
        } else {
          row[key] = source[i].trim();
        }
      }
      final complete = (row['name'] as String? ?? '').isNotEmpty &&
          (row['work'] as String? ?? '').isNotEmpty &&
          (row['phone'] as String? ?? '').isNotEmpty &&
          (row['birthday'] as String? ?? '').isNotEmpty;
      if (!complete) {
        skipped++;
        continue;
      }
      final photoParts = row.keys.where((key) => key.startsWith('photoDataPart')).toList()
        ..sort((a, b) => int.parse(a.substring('photoDataPart'.length)).compareTo(int.parse(b.substring('photoDataPart'.length))));
      if (row.containsKey('photoData')) {
        row['photoData'] = row['photoData'] as String? ?? '';
      } else if (photoParts.isNotEmpty) {
        row['photoData'] = photoParts.map((key) => row[key] as String? ?? '').join();
      }
      for (final key in photoParts) {
        row.remove(key);
      }
      final photo = row['photoData'] as String?;
      if (photo != null && photo.isNotEmpty) {
        try {
          if (base64Decode(photo).length > 700000) {
            skipped++;
            continue;
          }
        } on FormatException {
          skipped++;
          continue;
        }
      }
      rows.add(row);
    }
    return _ParsedBackup(rows, skipped);
  }

  String _mapHeader(String header) {
    final normalized = header.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
    final photoMatch = RegExp(r'^photodatapart(\d+)$').firstMatch(normalized);
    if (photoMatch != null) return 'photoDataPart${photoMatch.group(1)}';
    const map = <String, String>{
      'id': 'id', 'friendid': 'id',
      'name': 'name', 'fullname': 'name', 'friendname': 'name',
      'birthday': 'birthday', 'dateofbirth': 'birthday',
      'phone': 'phone', 'phonenumber': 'phone',
      'bloodgroup': 'bloodGroup',
      'spouse': 'spouse', 'spousename': 'spouse',
      'presentaddress': 'presentAddress', 'permanentaddress': 'permanentAddress',
      'work': 'work', 'workorganization': 'work', 'organization': 'work',
      'csr': 'csr', 'csrorganization': 'csr',
      'hobby': 'hobby', 'reference': 'reference',
      'facebook': 'facebook', 'facebooklink': 'facebook',
      'linkedin': 'linkedin', 'linkedinlink': 'linkedin',
      'remarks': 'remarks', 'photodata': 'photoData',
    };
    return map[normalized] ?? '';
  }

  String _normalizeBirthday(String value) {
    final text = value.trim();
    if (text.isEmpty) return '';
    final iso = DateTime.tryParse(text);
    if (iso != null) return _dateOnly(iso);
    final usDate = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(text);
    if (usDate != null) {
      final month = int.parse(usDate.group(1)!);
      final day = int.parse(usDate.group(2)!);
      final year = int.parse(usDate.group(3)!);
      final parsed = DateTime(year, month, day);
      if (parsed.year == year && parsed.month == month && parsed.day == day) return _dateOnly(parsed);
    }
    return '';
  }

  Future<void> _writeRows(List<Map<String, dynamic>> rows) async {
    for (var start = 0; start < rows.length; start += 400) {
      final batch = FirebaseFirestore.instance.batch();
      final end = math.min(start + 400, rows.length);
      for (final imported in rows.sublist(start, end)) {
        final row = Map<String, dynamic>.from(imported);
        final id = row.remove('id') as String?;
        final ref = id != null && id.isNotEmpty && !id.contains('/')
            ? widget.collection.doc(id)
            : widget.collection.doc();
        row['updatedAt'] = FieldValue.serverTimestamp();
        batch.set(ref, row, SetOptions(merge: true));
      }
      await batch.commit();
    }
  }

  Future<void> _runBusy(String message, Future<void> Function() action) async {
    if (_working) return;
    setState(() {
      _working = true;
      _workingText = message;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) await _showResult('Could not finish', _friendlyError(error));
    } finally {
      if (mounted) setState(() { _working = false; _workingText = null; });
    }
  }

  Future<void> _showResult(String title, String message) => showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            FilledButton(onPressed: () => Navigator.pop(dialogContext), style: FilledButton.styleFrom(backgroundColor: _settingsGreen), child: const Text('OK')),
          ],
        ),
      );

  String _friendlyError(Object error) {
    if (error is FirebaseException) return error.message ?? error.code;
    if (error is FormatException) return error.message;
    return error.toString();
  }

  String get _backupName {
    final now = DateTime.now();
    String two(int value) => value.toString().padLeft(2, '0');
    return 'circleup_backup_${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}';
  }
}

class _ParsedBackup {
  const _ParsedBackup(this.rows, this.skipped);
  final List<Map<String, dynamic>> rows;
  final int skipped;
}

DateTime? _parseDate(dynamic value) {
  if (value is Timestamp) return value.toDate().toLocal();
  if (value is DateTime) return value.toLocal();
  if (value is String) return DateTime.tryParse(value)?.toLocal();
  return null;
}

String _dateOnly(dynamic value) {
  final date = _parseDate(value);
  if (date == null) return value?.toString() ?? '';
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
