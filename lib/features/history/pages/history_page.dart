import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/utils/constants.dart';
import '../../../models/scan_history.dart';
import '../providers/history_provider.dart';

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  static final DateFormat _dateFormat = DateFormat('dd-MM-yyyy HH:mm');

  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final historyState = ref.watch(historyProvider);
    final filteredScans = _query.isEmpty
        ? historyState.scans
        : historyState.scans.where((scan) {
            final q = _query.toLowerCase();
            return scan.content.toLowerCase().contains(q) ||
                scan.type.toLowerCase().contains(q);
          }).toList();

    return Scaffold(
      backgroundColor: AppConstants.darkBg,
      appBar: AppBar(
        backgroundColor: AppConstants.darkBg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                decoration: const InputDecoration(
                  hintText: 'Cari riwayat...',
                  hintStyle: TextStyle(color: Colors.white38),
                  border: InputBorder.none,
                ),
                onChanged: (value) => setState(() => _query = value.trim()),
              )
            : const Text(
                AppStrings.history,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
        actions: [
          if (historyState.scans.isNotEmpty)
            IconButton(
              icon: Icon(
                _isSearching ? Icons.close : Icons.search,
                color: Colors.white,
              ),
              tooltip: _isSearching ? 'Tutup pencarian' : 'Cari',
              onPressed: () {
                setState(() {
                  _isSearching = !_isSearching;
                  if (!_isSearching) {
                    _searchController.clear();
                    _query = '';
                  }
                });
              },
            ),
          if (historyState.scans.isNotEmpty && !_isSearching)
            IconButton(
              icon: const Icon(Icons.delete_sweep, color: Colors.redAccent),
              tooltip: AppStrings.deleteHistory,
              onPressed: () => _showDeleteAllDialog(context),
            ),
        ],
      ),
      body: Column(
        children: [
          if (historyState.error != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.redAccent.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.redAccent,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      historyState.error!,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        ref.read(historyProvider.notifier).loadScans(),
                    child: const Text('Muat Ulang'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: historyState.isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppConstants.accentCyan,
                    ),
                  )
                : filteredScans.isEmpty
                    ? _buildEmptyState(isSearchEmpty: _query.isNotEmpty)
                    : _buildHistoryList(filteredScans),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({required bool isSearchEmpty}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isSearchEmpty ? Icons.search_off : Icons.history,
            color: Colors.white24,
            size: 72,
          ),
          const SizedBox(height: 16),
          Text(
            isSearchEmpty
                ? 'Tidak ada riwayat yang cocok'
                : AppStrings.noHistory,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryList(List<ScanHistory> scans) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: scans.length,
      itemBuilder: (context, index) => _buildHistoryItem(scans[index], index),
    );
  }

  Widget _buildHistoryItem(ScanHistory scan, int index) {
    return Dismissible(
      key: ValueKey('scan_${scan.id ?? index}_${scan.scannedAt.microsecondsSinceEpoch}'),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete, color: Colors.redAccent),
      ),
      onDismissed: (_) {
        if (scan.id == null) return;
        ref.read(historyProvider.notifier).deleteScan(scan.id!);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: const Text(AppStrings.deletedItem),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppConstants.cardDark,
              action: SnackBarAction(
                label: AppStrings.undo,
                textColor: AppConstants.accentCyan,
                onPressed: () {
                  ref.read(historyProvider.notifier).restoreScan(scan);
                },
              ),
            ),
          );
      },
      child: GestureDetector(
        onTap: () {
          context.push('/result', extra: {
            'content': scan.content,
            'type': scan.type,
          });
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppConstants.cardDark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _getTypeColor(scan.type).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Icon(
                    _getTypeIcon(scan.type),
                    color: _getTypeColor(scan.type),
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      scan.content,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          _dateFormat.format(scan.scannedAt),
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _getTypeColor(scan.type)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            scan.type,
                            style: TextStyle(
                              color: _getTypeColor(scan.type),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: Colors.white24,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteAllDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppConstants.cardDark,
        title: const Text(
          AppStrings.deleteHistory,
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          AppStrings.deleteHistoryConfirm,
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              AppStrings.cancel,
              style: TextStyle(color: Colors.white54),
            ),
          ),
          TextButton(
            onPressed: () {
              ref.read(historyProvider.notifier).deleteAllScans();
              Navigator.pop(dialogContext);
            },
            child: const Text(
              AppStrings.hapus,
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'URL':
        return const Color(0xFF42A5F5);
      case 'WIFI':
        return const Color(0xFF66BB6A);
      case 'EMAIL':
        return const Color(0xFFEF5350);
      case 'PHONE':
        return const Color(0xFFAB47BC);
      case 'SMS':
        return const Color(0xFFFFA726);
      case 'CONTACT':
        return const Color(0xFF26C6DA);
      case 'LOCATION':
        return const Color(0xFF9CCC65);
      default:
        return const Color(0xFF78909C);
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'URL':
        return Icons.link;
      case 'WIFI':
        return Icons.wifi;
      case 'EMAIL':
        return Icons.email;
      case 'PHONE':
        return Icons.phone;
      case 'SMS':
        return Icons.sms;
      case 'CONTACT':
        return Icons.contact_page;
      case 'LOCATION':
        return Icons.location_on;
      default:
        return Icons.text_snippet;
    }
  }
}
