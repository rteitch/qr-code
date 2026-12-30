import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../../../models/scan_history.dart';

class HistoryState {
  final List<ScanHistory> scans;
  final bool isLoading;
  final String? error;

  const HistoryState({
    this.scans = const [],
    this.isLoading = false,
    this.error,
  });

  HistoryState copyWith({
    List<ScanHistory>? scans,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return HistoryState(
      scans: scans ?? this.scans,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class HistoryNotifier extends StateNotifier<HistoryState> {
  final DatabaseHelper _dbHelper;

  HistoryNotifier(this._dbHelper) : super(const HistoryState()) {
    loadScans();
  }

  Future<void> loadScans() async {
    if (state.scans.isEmpty) {
      state = state.copyWith(isLoading: true, clearError: true);
    }
    try {
      final scans = await _dbHelper.getAllScans();
      state = state.copyWith(scans: scans, isLoading: false, clearError: true);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Gagal memuat riwayat: $e',
      );
    }
  }

  Future<void> addScan(ScanHistory scan) async {
    // Avoid duplicate entry if the exact same QR was just scanned < 2s ago.
    if (state.scans.isNotEmpty) {
      final latest = state.scans.first;
      if (latest.content == scan.content &&
          scan.scannedAt.difference(latest.scannedAt).abs().inSeconds < 2) {
        return;
      }
    }

    try {
      final insertedId = await _dbHelper.insertScan(scan);
      final saved = scan.copyWith(id: insertedId);
      state = state.copyWith(
        scans: [saved, ...state.scans],
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(error: 'Gagal menyimpan scan: $e');
    }
  }

  Future<void> deleteScan(int id) async {
    final previous = state.scans;
    state = state.copyWith(
      scans: previous.where((item) => item.id != id).toList(),
      clearError: true,
    );

    try {
      await _dbHelper.deleteScan(id);
    } catch (e) {
      state = state.copyWith(
        scans: previous,
        error: 'Gagal menghapus scan: $e',
      );
    }
  }

  Future<void> restoreScan(ScanHistory scan) async {
    try {
      final restoredId = await _dbHelper.insertScan(
        ScanHistory(
          content: scan.content,
          type: scan.type,
          scannedAt: scan.scannedAt,
        ),
      );
      final restored = scan.copyWith(id: restoredId);
      final updated = [...state.scans, restored]
        ..sort((a, b) => b.scannedAt.compareTo(a.scannedAt));
      state = state.copyWith(scans: updated, clearError: true);
    } catch (e) {
      state = state.copyWith(error: 'Gagal mengembalikan riwayat: $e');
    }
  }

  Future<void> deleteAllScans() async {
    final previous = state.scans;
    state = state.copyWith(scans: const [], clearError: true);

    try {
      await _dbHelper.deleteAllScans();
    } catch (e) {
      state = state.copyWith(
        scans: previous,
        error: 'Gagal menghapus riwayat: $e',
      );
    }
  }
}

final databaseHelperProvider = Provider<DatabaseHelper>((ref) {
  return DatabaseHelper();
});

final historyProvider =
    StateNotifierProvider<HistoryNotifier, HistoryState>((ref) {
  final dbHelper = ref.watch(databaseHelperProvider);
  return HistoryNotifier(dbHelper);
});
