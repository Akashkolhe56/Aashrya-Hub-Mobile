import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/file_download_helper.dart';
import '../../../core/utils/formatters.dart';
import '../../../services/upi_launcher_service.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../theme/app_theme.dart';

final tenantTenanciesProvider = FutureProvider.autoDispose<List<TenancyModel>>((ref) async {
  final res = await ref.read(apiClientProvider).get('/tenancies/my');
  final raw = (res['tenancies'] as List<dynamic>?) ?? const [];
  return raw.map((e) => TenancyModel.fromJson(e as Map<String, dynamic>)).toList();
});

final tenantBillsProvider = FutureProvider.autoDispose<List<BillModel>>((ref) async {
  final res = await ref.read(apiClientProvider).get('/bills/my');
  final raw = (res['bills'] as List<dynamic>?) ?? const [];
  return raw.map((e) => BillModel.fromJson(e as Map<String, dynamic>)).toList();
});

final tenantPaymentsProvider = FutureProvider.autoDispose<List<PaymentModel>>((ref) async {
  final res = await ref.read(apiClientProvider).get('/payments/my');
  final raw = (res['payments'] as List<dynamic>?) ?? const [];
  return raw.map((e) => PaymentModel.fromJson(e as Map<String, dynamic>)).toList();
});

final tenantDepositsProvider = FutureProvider.autoDispose<List<DepositModel>>((ref) async {
  final res = await ref.read(apiClientProvider).get('/deposits/my');
  final raw = (res['deposits'] as List<dynamic>?) ?? const [];
  return raw.map((e) => DepositModel.fromJson(e as Map<String, dynamic>)).toList();
});

final tenantDocsProvider = FutureProvider.autoDispose<List<DocumentModel>>((ref) async {
  final res = await ref.read(apiClientProvider).get('/documents');
  final raw = (res['items'] as List<dynamic>?) ?? (res['documents'] as List<dynamic>?) ?? const [];
  return raw.map((e) => DocumentModel.fromJson(e as Map<String, dynamic>)).toList();
});

class TenantHomeShell extends ConsumerStatefulWidget {
  const TenantHomeShell({super.key});

  @override
  ConsumerState<TenantHomeShell> createState() => _TenantHomeShellState();
}

class _TenantHomeShellState extends ConsumerState<TenantHomeShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    const pages = [
      _TenantOverviewTab(),
      _TenantBillsTab(),
      _TenantRequestsAndDocsTab(),
    ];

    final authState = ref.watch(authNotifierProvider);
    final isOffline = ref.watch(isOfflineProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _tabIndex == 0
              ? 'My Tenancy'
              : _tabIndex == 1
                  ? 'Bills & Payments'
                  : 'Docs & Vault',
        ),
        actions: [
          IconButton(
            tooltip: 'Join via Invitation ID',
            icon: const Icon(Icons.key_rounded),
            onPressed: () => context.push('/tenant/join'),
          ),
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.push('/notifications'),
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => ref.read(authNotifierProvider.notifier).logout(),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (authState.isPreviewMode)
              PreviewModeBanner(
                onSwitchRole: () {
                  ref.read(authNotifierProvider.notifier).startLocalPreview(UserRole.owner);
                },
                onExit: () => ref.read(authNotifierProvider.notifier).logout(),
              ),
            if (isOffline && !authState.isPreviewMode)
              OfflineBanner(
                onRetry: () {
                  ref.invalidate(tenantTenanciesProvider);
                  ref.invalidate(tenantBillsProvider);
                  ref.invalidate(tenantPaymentsProvider);
                  ref.invalidate(tenantDepositsProvider);
                },
              ),
            Expanded(child: pages[_tabIndex]),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.payments_outlined),
            selectedIcon: Icon(Icons.payments_rounded),
            label: 'Bills & Pay',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_open_outlined),
            selectedIcon: Icon(Icons.folder_rounded),
            label: 'Docs & Care',
          ),
        ],
      ),
    );
  }
}

class _TenantOverviewTab extends ConsumerWidget {
  const _TenantOverviewTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tenanciesAsync = ref.watch(tenantTenanciesProvider);
    final billsAsync = ref.watch(tenantBillsProvider);
    final depositsAsync = ref.watch(tenantDepositsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(tenantTenanciesProvider);
        ref.invalidate(tenantBillsProvider);
        ref.invalidate(tenantDepositsProvider);
      },
      child: tenanciesAsync.when(
        loading: () => const LoadingStateView(label: 'Loading your tenancy…'),
        error: (e, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [ErrorStateCard(error: e, onRetry: () => ref.invalidate(tenantTenanciesProvider))],
        ),
        data: (tenancies) {
          if (tenancies.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                EmptyStateCard(
                  title: 'No tenancy connected yet',
                  description: 'Enter the Invitation ID from your Owner to join your room, shop, or warehouse.',
                  action: FilledButton(
                    onPressed: () => context.push('/tenant/join'),
                    child: const Text('Join With Invitation ID'),
                  ),
                ),
              ],
            );
          }
          final active = tenancies.firstWhere(
            (t) => t.status == 'ACTIVE',
            orElse: () => tenancies.first,
          );
          final openDuePaise = (billsAsync.valueOrNull ?? const [])
              .fold<int>(0, (sum, b) => sum + b.outstandingAmountPaise);
          final heldDepositPaise = (depositsAsync.valueOrNull ?? const [])
              .fold<int>(0, (sum, d) => sum + d.availableHeldPaise);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => context.push('/tenancies/${active.id}'),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                active.propertyName ?? 'My Property',
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                              ),
                            ),
                            StatusBadge(status: active.status),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Unit ${active.unitNumber ?? ''} · Next Due ${formatDateShort(active.nextDueDate)}',
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Tap to view full tenancy & rental agreement details →',
                          style: TextStyle(color: AppColors.teal, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.4,
                children: [
                  KpiCard(
                    label: 'Monthly Rent',
                    value: formatInrFromPaise(active.monthlyRentPaise),
                  ),
                  KpiCard(
                    label: 'Current Due',
                    value: formatInrFromPaise(openDuePaise),
                    valueColor: AppColors.warning,
                  ),
                  KpiCard(
                    label: 'Deposit Held',
                    value: formatInrFromPaise(heldDepositPaise),
                    valueColor: AppColors.teal,
                  ),
                  KpiCard(
                    label: 'Joined Date',
                    value: formatDateShort(active.joiningDate),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.shield_outlined, size: 18),
                    label: const Text('Security Deposit Ledger'),
                    onPressed: () => context.push('/deposits'),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.build_outlined, size: 18),
                    label: const Text('Maintenance Tickets'),
                    onPressed: () => context.push('/maintenance'),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.chat_bubble_outline, size: 18),
                    label: const Text('Messages With Owner'),
                    onPressed: () => context.push('/messages'),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.notifications_outlined, size: 18),
                    label: const Text('Notifications'),
                    onPressed: () => context.push('/notifications'),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.support_agent_outlined, size: 18),
                    label: const Text('Support'),
                    onPressed: () => context.push('/support'),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.manage_accounts_outlined, size: 18),
                    label: const Text('Profile & Sessions'),
                    onPressed: () => context.push('/profile'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TenantBillsTab extends ConsumerStatefulWidget {
  const _TenantBillsTab();

  @override
  ConsumerState<_TenantBillsTab> createState() => _TenantBillsTabState();
}

class _TenantBillsTabState extends ConsumerState<_TenantBillsTab> {
  bool _showHistory = false;

  Future<void> _openPayRentSheet(BuildContext context, BillModel bill) async {
    final amtCtrl = TextEditingController(text: (bill.outstandingAmountPaise / 100).toStringAsFixed(0));
    String channel = 'UPI_INTENT';
    String? createdOrderId;
    String? createdOrderCode;
    String? orderStatus;
    String? createdMode;
    String? qrData;
    String? upiIntentUri;
    bool submitting = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Pay ${bill.billNumber}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                if (createdOrderCode == null) ...[
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'UPI_INTENT', label: Text('UPI App')),
                      ButtonSegment(value: 'UPI_QR', label: Text('QR Code')),
                      ButtonSegment(value: 'CHECKOUT', label: Text('Checkout')),
                    ],
                    selected: {channel},
                    onSelectionChanged: (s) => setSheetState(() => channel = s.first),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amtCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Amount (₹) — Max ${formatInrFromPaise(bill.outstandingAmountPaise)}',
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: submitting
                        ? null
                        : () async {
                            final rupees = num.tryParse(amtCtrl.text) ?? 0;
                            if (rupees <= 0) return;
                            setSheetState(() => submitting = true);
                            try {
                              final res = await ref.read(apiClientProvider).post('/payments/rent/orders', data: {
                                'billId': bill.id,
                                'amountPaise': (rupees * 100).round(),
                                'paymentChannel': channel,
                              });
                              final checkout = (res['checkout'] as Map<String, dynamic>?) ?? const {};
                              final uri = checkout['upiIntentUri'] as String?;
                              if (channel == 'UPI_INTENT' && uri != null && uri.isNotEmpty) {
                                await const UpiLauncherService().launchUpiIntent(uri);
                              }
                              if (ctx.mounted) {
                                setSheetState(() {
                                  createdOrderId = res['orderId'] as String?;
                                  createdOrderCode = (res['orderCode'] as String?) ?? '';
                                  orderStatus = (res['status'] as String?) ?? 'PENDING';
                                  createdMode = checkout['mode'] as String?;
                                  qrData = (checkout['upiQrData'] ?? checkout['qrData']) as String?;
                                  upiIntentUri = uri;
                                });
                              }
                            } on ApiException catch (e) {
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                              }
                            } finally {
                              if (ctx.mounted) setSheetState(() => submitting = false);
                            }
                          },
                    child: Text(submitting ? 'Creating Gateway Order…' : 'Create Rent Payment Order'),
                  ),
                ] else ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Order: $createdOrderCode', style: const TextStyle(fontWeight: FontWeight.w700)),
                      StatusBadge(status: orderStatus ?? 'PENDING'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    createdMode == 'DEMO_SIMULATED'
                        ? 'Backend returned DEMO_SIMULATED gateway adapter. Payment stays PENDING until signed gateway webhook confirmation.'
                        : 'Complete the payment in your UPI app or gateway checkout. Balance updates only after verified webhook settlement.',
                    style: const TextStyle(color: AppColors.slate, fontSize: 13),
                  ),
                  if (qrData != null && qrData!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.canvas,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: SelectableText('UPI QR URI: $qrData', style: const TextStyle(fontSize: 11)),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (upiIntentUri != null)
                    OutlinedButton(
                      onPressed: () => const UpiLauncherService().launchUpiIntent(upiIntentUri!),
                      child: const Text('Open UPI App Again'),
                    ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: createdOrderId == null
                        ? null
                        : () async {
                            try {
                              final poll = await ref
                                  .read(apiClientProvider)
                                  .get('/payments/rent/orders/$createdOrderId');
                              final ord = (poll['order'] as Map<String, dynamic>?) ?? const {};
                              final nextStatus = (ord['status'] as String?) ?? 'PENDING';
                              if (ctx.mounted) {
                                setSheetState(() => orderStatus = nextStatus);
                              }
                              ref.invalidate(tenantBillsProvider);
                              ref.invalidate(tenantPaymentsProvider);
                            } on ApiException catch (e) {
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                              }
                            }
                          },
                    child: const Text('Check Gateway Settlement Status'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openOfflineProofSheet(BuildContext context, BillModel bill) async {
    final amtCtrl = TextEditingController(text: (bill.outstandingAmountPaise / 100).toStringAsFixed(0));
    final refCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String method = 'DIRECT_UPI';
    String? proofDocId;
    String? proofFileName;
    bool submitting = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Submit Offline Payment Proof (${bill.billNumber})',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: method,
                  decoration: const InputDecoration(labelText: 'Payment Method'),
                  items: const [
                    DropdownMenuItem(value: 'DIRECT_UPI', child: Text('Direct UPI')),
                    DropdownMenuItem(value: 'BANK_TRANSFER', child: Text('Bank Transfer')),
                    DropdownMenuItem(value: 'CASH', child: Text('Cash')),
                  ],
                  onChanged: (v) => setSheetState(() => method = v ?? 'DIRECT_UPI'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amtCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Amount Paid (₹)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: refCtrl,
                  decoration: const InputDecoration(labelText: 'UTR / Transaction Reference #'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Notes (Optional)'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await FilePicker.platform.pickFiles(
                      type: FileType.custom,
                      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
                    );
                    if (picked == null || picked.files.single.path == null) return;
                    final f = picked.files.single;
                    try {
                      final res = await ref.read(apiClientProvider).uploadMultipart(
                        '/documents/upload',
                        filePath: f.path!,
                        fileName: f.name,
                        fields: const {'category': 'PAYMENT_PROOF'},
                      );
                      final doc = (res['document'] as Map<String, dynamic>?) ?? const {};
                      setSheetState(() {
                        proofDocId = doc['id'] as String?;
                        proofFileName = f.name;
                      });
                    } on ApiException catch (e) {
                      if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                    }
                  },
                  icon: const Icon(Icons.attach_file_rounded),
                  label: Text(proofFileName == null ? 'Attach Screenshot / Receipt (Optional)' : 'Attached: $proofFileName'),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: submitting
                      ? null
                      : () async {
                          final rupees = num.tryParse(amtCtrl.text) ?? 0;
                          if (rupees <= 0 || refCtrl.text.trim().isEmpty) return;
                          setSheetState(() => submitting = true);
                          try {
                            await ref.read(apiClientProvider).post('/bills/${bill.id}/offline-payments', data: {
                              'amountPaise': (rupees * 100).round(),
                              'paymentMethod': method,
                              'referenceNumber': refCtrl.text.trim(),
                              if (proofDocId != null) 'proofDocumentId': proofDocId,
                              if (notesCtrl.text.trim().isNotEmpty) 'notes': notesCtrl.text.trim(),
                            });
                            ref.invalidate(tenantBillsProvider);
                            ref.invalidate(tenantPaymentsProvider);
                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(content: Text('Offline proof submitted for Owner approval.')),
                              );
                            }
                          } on ApiException catch (e) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                            }
                          } finally {
                            if (ctx.mounted) setSheetState(() => submitting = false);
                          }
                        },
                  child: Text(submitting ? 'Submitting…' : 'Submit Proof to Owner'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final billsAsync = ref.watch(tenantBillsProvider);
    final paymentsAsync = ref.watch(tenantPaymentsProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Rent Bills')),
              ButtonSegment(value: true, label: Text('Payment History & Receipts')),
            ],
            selected: {_showHistory},
            onSelectionChanged: (s) => setState(() => _showHistory = s.first),
          ),
        ),
        Expanded(
          child: !_showHistory
              ? RefreshIndicator(
                  onRefresh: () => ref.refresh(tenantBillsProvider.future),
                  child: billsAsync.when(
                    loading: () => const LoadingStateView(label: 'Loading rent bills…'),
                    error: (e, _) => ListView(
                      padding: const EdgeInsets.all(16),
                      children: [ErrorStateCard(error: e, onRetry: () => ref.invalidate(tenantBillsProvider))],
                    ),
                    data: (bills) {
                      if (bills.isEmpty) {
                        return ListView(
                          padding: const EdgeInsets.all(16),
                          children: const [
                            EmptyStateCard(
                              title: 'No rent bills yet',
                              description: 'Published monthly rent bills will appear here.',
                            ),
                          ],
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: bills.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, idx) {
                          final b = bills[idx];
                          return Card(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => context.push('/bills/${b.id}'),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(b.billNumber, style: const TextStyle(fontWeight: FontWeight.w700)),
                                        StatusBadge(status: b.status),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text('Due ${formatDateShort(b.dueDate)}'),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Total ${formatInrFromPaise(b.totalAmountPaise)} · Balance ${formatInrFromPaise(b.outstandingAmountPaise)}',
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                    if (b.outstandingAmountPaise > 0) ...[
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: FilledButton(
                                              onPressed: () => _openPayRentSheet(context, b),
                                              child: const Text('Pay via UPI'),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: OutlinedButton(
                                              onPressed: () => _openOfflineProofSheet(context, b),
                                              child: const Text('Offline Proof'),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => ref.refresh(tenantPaymentsProvider.future),
                  child: paymentsAsync.when(
                    loading: () => const LoadingStateView(label: 'Loading payment history…'),
                    error: (e, _) => ListView(
                      padding: const EdgeInsets.all(16),
                      children: [ErrorStateCard(error: e, onRetry: () => ref.invalidate(tenantPaymentsProvider))],
                    ),
                    data: (payments) {
                      if (payments.isEmpty) {
                        return ListView(
                          padding: const EdgeInsets.all(16),
                          children: const [
                            EmptyStateCard(
                              title: 'No payments recorded yet',
                              description: 'Your verified UPI, gateway, and offline payments and receipts appear here.',
                            ),
                          ],
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: payments.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, idx) {
                          final p = payments[idx];
                          return Card(
                            child: ListTile(
                              title: Text(
                                '${formatInrFromPaise(p.amountPaise)} · ${p.billNumber ?? p.billId}',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: Text(
                                '${p.paymentMode} · ${p.paymentChannel} · ${formatDateShort(p.paidAt ?? p.createdAt)}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  StatusBadge(status: p.verificationStatus),
                                  if (p.verificationStatus == 'CONFIRMED' && p.receiptNumber != null)
                                    IconButton(
                                      tooltip: 'Download Receipt PDF',
                                      icon: const Icon(Icons.download_rounded, color: AppColors.teal),
                                      onPressed: () => downloadAndSaveBackendFile(
                                        context,
                                        api: ref.read(apiClientProvider),
                                        path: '/bills/payments/${p.id}/receipt/pdf',
                                        filename: '${p.receiptNumber}.pdf',
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _TenantRequestsAndDocsTab extends ConsumerWidget {
  const _TenantRequestsAndDocsTab();

  Future<void> _uploadDocument(BuildContext context, WidgetRef ref, String category) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
    );
    if (result == null || result.files.single.path == null) return;

    final file = result.files.single;
    try {
      await ref.read(apiClientProvider).uploadMultipart(
        '/documents/upload',
        filePath: file.path!,
        fileName: file.name,
        fields: {
          'category': category,
          'isSensitive': category == 'TENANT_KYC' ? 'true' : 'false',
        },
      );
      ref.invalidate(tenantDocsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Document uploaded securely to private storage.')),
        );
      }
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docsAsync = ref.watch(tenantDocsProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: const Icon(Icons.build_outlined, size: 18),
              label: const Text('Maintenance Tickets'),
              onPressed: () => context.push('/maintenance'),
            ),
            ActionChip(
              avatar: const Icon(Icons.chat_bubble_outline, size: 18),
              label: const Text('Messages'),
              onPressed: () => context.push('/messages'),
            ),
            ActionChip(
              avatar: const Icon(Icons.shield_outlined, size: 18),
              label: const Text('Deposit Ledger'),
              onPressed: () => context.push('/deposits'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _uploadDocument(context, ref, 'TENANT_KYC'),
                icon: const Icon(Icons.badge_outlined, size: 18),
                label: const Text('Upload KYC'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _uploadDocument(context, ref, 'OTHER'),
                icon: const Icon(Icons.upload_file_rounded, size: 18),
                label: const Text('Other Doc'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        docsAsync.when(
          loading: () => const LoadingStateView(label: 'Loading documents…'),
          error: (e, _) => ErrorStateCard(error: e, onRetry: () => ref.invalidate(tenantDocsProvider)),
          data: (docs) => docs.isEmpty
              ? const EmptyStateCard(
                  title: 'No documents uploaded',
                  description: 'Upload Aadhaar, PAN, or signed rental agreements securely.',
                )
              : Column(
                  children: docs
                      .map(
                        (d) => Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            title: Text(d.fileName),
                            subtitle: Text('${d.documentCategory} · ${formatDateShort(d.createdAt)}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (d.isSensitive) const StatusBadge(status: 'SENSITIVE'),
                                const SizedBox(width: 6),
                                const Icon(Icons.download_rounded, color: AppColors.teal),
                              ],
                            ),
                            onTap: () async {
                              try {
                                final res = await ref
                                    .read(apiClientProvider)
                                    .get('/documents/${d.id}/download-url');
                                final url = res['url'] as String?;
                                if (url != null && url.isNotEmpty) {
                                  final uri = Uri.tryParse(url);
                                  if (uri != null) {
                                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                                  }
                                }
                              } on ApiException catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(SnackBar(content: Text(e.message)));
                                }
                              }
                            },
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
      ],
    );
  }
}
