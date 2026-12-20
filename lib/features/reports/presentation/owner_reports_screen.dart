import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/file_download_helper.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../theme/app_theme.dart';

class OwnerReportsScreen extends ConsumerStatefulWidget {
  const OwnerReportsScreen({super.key});

  @override
  ConsumerState<OwnerReportsScreen> createState() => _OwnerReportsScreenState();
}

class _OwnerReportsScreenState extends ConsumerState<OwnerReportsScreen> {
  String _reportType = 'rent_collection';
  Map<String, dynamic>? _data;
  bool _loading = true;
  Object? _error;

  static const _reportEndpoints = <String, ({String label, String path})>{
    'rent_collection': (label: 'Rent Collection', path: '/reports/rent-collection'),
    'property_revenue': (label: 'Property Revenue', path: '/reports/property-revenue'),
    'outstanding': (label: 'Outstanding & Overdue', path: '/reports/outstanding'),
    'expenses': (label: 'Expenses', path: '/reports/expenses'),
    'deposit_liabilities': (label: 'Deposit Liabilities', path: '/reports/deposit-liabilities'),
    'occupancy': (label: 'Occupancy', path: '/reports/occupancy'),
    'lease_expiries': (label: 'Lease Expiries', path: '/reports/lease-expiries'),
    'move_out_settlements': (label: 'Move-out Settlements', path: '/reports/move-out-settlements'),
  };

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final path = _reportEndpoints[_reportType]!.path;
      final res = await ref.read(apiClientProvider).get(path);
      if (mounted) setState(() => _data = res);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _runRemindersSweep() async {
    try {
      final res = await ref.read(apiClientProvider).post('/notifications/reminders/run');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Reminder check completed (${res['remindersDispatched'] ?? 0} evaluated).')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Widget _buildReportBody(Map<String, dynamic> data) {
    final rows = <Map<String, dynamic>>[];
    for (final entry in data.entries) {
      if (entry.value is List) {
        for (final item in (entry.value as List)) {
          if (item is Map<String, dynamic>) {
            rows.add(item);
          }
        }
      }
    }

    if (rows.isEmpty) {
      return const EmptyStateCard(
        title: 'No report records for selection',
        description: 'Records appear here as properties, tenancies, bills, and expenses accumulate.',
      );
    }

    return Column(
      children: rows.map((row) {
        final titleKey = row['propertyName'] ??
            row['billNumber'] ??
            row['month'] ??
            row['tenantName'] ??
            row['categoryName'] ??
            'Record';
        final subtitleParts = row.entries
            .where((e) => !e.key.endsWith('Paise') && e.value != null && e.value.toString() != titleKey.toString())
            .take(3)
            .map((e) => '${e.key}: ${e.value}')
            .join(' · ');
        final moneyParts = row.entries
            .where((e) => e.key.endsWith('Paise') && e.value is num)
            .map((e) => '${e.key.replaceAll('Paise', '')}: ${formatInrFromPaise((e.value as num).toInt())}')
            .join('\n');

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titleKey.toString(), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                if (subtitleParts.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(subtitleParts, style: const TextStyle(color: AppColors.slate, fontSize: 12)),
                ],
                if (moneyParts.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(moneyParts, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOffline = ref.watch(isOfflineProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Financial Reports & Reminders'),
        actions: [
          IconButton(
            tooltip: 'Trigger Due Rent Reminders',
            icon: const Icon(Icons.notifications_active_outlined),
            onPressed: _runRemindersSweep,
          ),
        ],
      ),
      body: Column(
        children: [
          if (isOffline) OfflineBanner(onRetry: _loadReport),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: _reportEndpoints.entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(entry.value.label),
                    selected: _reportType == entry.key,
                    onSelected: (_) {
                      setState(() => _reportType = entry.key);
                      _loadReport();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => downloadAndSaveBackendFile(
                      context,
                      api: ref.read(apiClientProvider),
                      path: '/reports/export',
                      query: {'reportType': _reportType, 'format': 'csv'},
                      filename: 'aashrya-$_reportType.csv',
                    ),
                    icon: const Icon(Icons.table_view_outlined, size: 18),
                    label: const Text('Export CSV'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => downloadAndSaveBackendFile(
                      context,
                      api: ref.read(apiClientProvider),
                      path: '/reports/export',
                      query: {'reportType': _reportType, 'format': 'pdf'},
                      filename: 'aashrya-$_reportType.pdf',
                    ),
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: const Text('Export PDF'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadReport,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_loading)
                    const LoadingStateView(label: 'Generating real-time report…')
                  else if (_error != null)
                    ErrorStateCard(error: _error!, onRetry: _loadReport)
                  else if (_data != null)
                    _buildReportBody(_data!),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
