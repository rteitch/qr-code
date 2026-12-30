import 'package:flutter_test/flutter_test.dart';
import 'package:qr_scanner_pro/core/database/database_helper.dart';
import 'package:qr_scanner_pro/features/history/providers/history_provider.dart';
import 'package:qr_scanner_pro/models/scan_history.dart';
import 'package:sqflite/sqflite.dart';

class _FakeDatabaseHelper implements DatabaseHelper {
  final List<ScanHistory> _rows = [];
  int _nextId = 1;

  @override
  Future<Database> get database => throw UnimplementedError();

  @override
  Future<void> close() async {}

  @override
  Future<List<ScanHistory>> getAllScans({int limit = 500}) async {
    final sorted = [..._rows]
      ..sort((a, b) => b.scannedAt.compareTo(a.scannedAt));
    return sorted.take(limit).toList();
  }

  @override
  Future<int> insertScan(ScanHistory scan) async {
    final id = _nextId++;
    _rows.add(scan.copyWith(id: id));
    return id;
  }

  @override
  Future<int> deleteScan(int id) async {
    final before = _rows.length;
    _rows.removeWhere((r) => r.id == id);
    return before - _rows.length;
  }

  @override
  Future<int> deleteAllScans() async {
    final count = _rows.length;
    _rows.clear();
    return count;
  }
}

void main() {
  test('HistoryNotifier adds, deduplicates rapid repeats, deletes, and restores without loading flicker', () async {
    final fakeDb = _FakeDatabaseHelper();
    final notifier = HistoryNotifier(fakeDb);
    await Future<void>.delayed(Duration.zero);

    final now = DateTime(2026, 12, 30, 10, 0, 0);
    await notifier.addScan(
      ScanHistory(content: 'https://example.com', type: 'URL', scannedAt: now),
    );
    expect(notifier.state.isLoading, isFalse);
    expect(notifier.state.scans.length, 1);
    final saved = notifier.state.scans.first;
    expect(saved.id, isNotNull);

    // Rapid duplicate within 1 second is ignored
    await notifier.addScan(
      ScanHistory(
        content: 'https://example.com',
        type: 'URL',
        scannedAt: now.add(const Duration(seconds: 1)),
      ),
    );
    expect(notifier.state.scans.length, 1);

    // Delete & restore (Undo)
    await notifier.deleteScan(saved.id!);
    expect(notifier.state.scans, isEmpty);
    expect(notifier.state.isLoading, isFalse);

    await notifier.restoreScan(saved);
    expect(notifier.state.scans.length, 1);
    expect(notifier.state.scans.first.content, 'https://example.com');
    expect(notifier.state.scans.first.id, isNot(saved.id));
  });
}
