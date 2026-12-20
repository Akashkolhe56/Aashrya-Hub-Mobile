import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/file_download_helper.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../theme/app_theme.dart';

class BillDetailScreen extends ConsumerStatefulWidget {
  const BillDetailScreen({required this.billId, super.key});

  final String billId;

  @override
  ConsumerState<BillDetailScreen> createState() => _BillDetailScreenState();
}

class _BillDetailScreenState extends ConsumerState<BillDetailScreen> {
  BillDetailModel? _detail;
  bool _loading = true;
  Object? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get('/bills/${widget.billId}');
      final rawBill = (res['bill'] as Map<String, dynamic>?) ?? res;
      if (mounted) setState(() => _detail = BillDetailModel.fromJson(rawBill));
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _recordDirectOfflinePayment(BillDetailModel detail) async {
    final amtCtrl = TextEditingController(
      text: (detail.bill.outstandingAmountPaise / 100).toStringAsFixed(0),
    );
    final refCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String method = 'CASH';
    bool saving = false;

    final recorded = await showModalBottomSheet<bool>(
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
                const Text('Record Direct Payment Received', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: method,
                  decoration: const InputDecoration(labelText: 'Payment Method'),
                  items: const [
                    DropdownMenuItem(value: 'CASH', child: Text('Cash')),
                    DropdownMenuItem(value: 'DIRECT_UPI', child: Text('Direct UPI')),
                    DropdownMenuItem(value: 'BANK_TRANSFER', child: Text('Bank Transfer')),
                    DropdownMenuItem(value: 'OTHER', child: Text('Other')),
                  ],
                  onChanged: (v) => setSheetState(() => method = v ?? 'CASH'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amtCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Amount (₹) — Max ${formatInrFromPaise(detail.bill.outstandingAmountPaise)}',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: refCtrl,
                  decoration: const InputDecoration(labelText: 'Reference / Receipt # (Optional)'),
                ),
                const SizedBox(height: 10),
                TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes (Optional)')),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final rupees = num.tryParse(amtCtrl.text.trim()) ?? 0;
                          if (rupees <= 0) return;
                          setSheetState(() => saving = true);
                          try {
                            await ref.read(apiClientProvider).post(
                              '/bills/${detail.bill.id}/record-offline-payment',
                              data: {
                                'amountPaise': (rupees * 100).round(),
                                'paymentMethod': method,
                                if (refCtrl.text.trim().isNotEmpty) 'referenceNumber': refCtrl.text.trim(),
                                if (notesCtrl.text.trim().isNotEmpty) 'notes': notesCtrl.text.trim(),
                              },
                            );
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } on ApiException catch (e) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                            }
                          } finally {
                            if (ctx.mounted) setSheetState(() => saving = false);
                          }
                        },
                  child: Text(saving ? 'Recording…' : 'Confirm Payment'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (recorded == true) _load();
  }

  Future<void> _editDraftSheet(BillDetailModel detail) async {
    final dueCtrl = TextEditingController(text: detail.bill.dueDate);
    final discountCtrl = TextEditingController(text: (detail.discountPaise / 100).toStringAsFixed(0));
    final taxCtrl = TextEditingController(text: (detail.taxPaise / 100).toStringAsFixed(0));
    final extraDescCtrl = TextEditingController();
    final extraAmtCtrl = TextEditingController();
    bool saving = false;

    final updated = await showModalBottomSheet<bool>(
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
                const Text('Edit Draft Bill', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                TextField(controller: dueCtrl, decoration: const InputDecoration(labelText: 'Due Date (YYYY-MM-DD)')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: discountCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Discount (₹)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: taxCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Tax (₹)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: extraDescCtrl,
                  decoration: const InputDecoration(labelText: 'Add Extra Charge Description (Optional)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: extraAmtCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Add Extra Charge Amount (₹)'),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          setSheetState(() => saving = true);
                          try {
                            final baseItems = detail.items
                                .where((i) => !const {'PREVIOUS_OUTSTANDING', 'TAX', 'DISCOUNT'}.contains(i.itemType))
                                .map((i) => {
                                      'itemType': i.itemType,
                                      'description': i.description,
                                      'quantity': i.quantity,
                                      'unitRatePaise': i.unitRatePaise,
                                    })
                                .toList();
                            final extraRupees = num.tryParse(extraAmtCtrl.text.trim()) ?? 0;
                            if (extraRupees > 0 && extraDescCtrl.text.trim().isNotEmpty) {
                              baseItems.add({
                                'itemType': 'EXTRA_CHARGE',
                                'description': extraDescCtrl.text.trim(),
                                'quantity': 1,
                                'unitRatePaise': (extraRupees * 100).round(),
                              });
                            }
                            await ref.read(apiClientProvider).patch('/bills/${detail.bill.id}', data: {
                              'dueDate': dueCtrl.text.trim(),
                              'discountPaise': (num.tryParse(discountCtrl.text) ?? 0).round() * 100,
                              'taxPaise': (num.tryParse(taxCtrl.text) ?? 0).round() * 100,
                              'items': baseItems,
                            });
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } on ApiException catch (e) {
                            if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                          } finally {
                            if (ctx.mounted) setSheetState(() => saving = false);
                          }
                        },
                  child: Text(saving ? 'Saving…' : 'Update Draft'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (updated == true) _load();
  }

  Future<void> _verifyOfflinePayment(String paymentId, String action) async {
    setState(() => _busy = true);
    try {
      await ref.read(apiClientProvider).post('/bills/payments/$paymentId/verify', data: {
        'action': action,
        if (action == 'REJECTED') 'notes': 'Rejected by Owner after bank verification',
      });
      await _load();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = ref.watch(authNotifierProvider).user?.role == UserRole.owner;
    final detail = _detail;

    return Scaffold(
      appBar: AppBar(
        title: Text(detail?.bill.billNumber ?? 'Bill Details'),
        actions: [
          if (detail != null)
            IconButton(
              tooltip: 'Download Bill PDF',
              icon: const Icon(Icons.picture_as_pdf_outlined),
              onPressed: () => downloadAndSaveBackendFile(
                context,
                api: ref.read(apiClientProvider),
                path: '/bills/${detail.bill.id}/pdf',
                filename: '${detail.bill.billNumber}.pdf',
              ),
            ),
        ],
      ),
      body: _loading
          ? const LoadingStateView(label: 'Loading bill statement…')
          : _error != null || detail == null
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: ErrorStateCard(error: _error ?? 'Not found', onRetry: _load),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(detail.bill.billNumber,
                                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                                  StatusBadge(status: detail.bill.status),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text('${detail.bill.propertyName ?? ''} · ${detail.bill.unitNumber ?? ''}'),
                              Text(
                                'Period: ${formatDateShort(detail.billingPeriodStart)} – ${formatDateShort(detail.billingPeriodEnd)} · Due ${formatDateShort(detail.bill.dueDate)}',
                                style: const TextStyle(color: AppColors.slate, fontSize: 12),
                              ),
                              const Divider(height: 20),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Total: ${formatInrFromPaise(detail.bill.totalAmountPaise)}'),
                                  Text('Paid: ${formatInrFromPaise(detail.bill.paidAmountPaise)}',
                                      style: const TextStyle(color: AppColors.success)),
                                  Text('Due: ${formatInrFromPaise(detail.bill.outstandingAmountPaise)}',
                                      style: const TextStyle(fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (isOwner) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (detail.bill.status == 'DRAFT') ...[
                              FilledButton(
                                onPressed: _busy
                                    ? null
                                    : () async {
                                        setState(() => _busy = true);
                                        try {
                                          await ref
                                              .read(apiClientProvider)
                                              .post('/bills/${detail.bill.id}/approve-publish');
                                          await _load();
                                        } finally {
                                          if (mounted) setState(() => _busy = false);
                                        }
                                      },
                                child: const Text('Approve & Publish'),
                              ),
                              OutlinedButton(
                                onPressed: _busy ? null : () => _editDraftSheet(detail),
                                child: const Text('Edit Draft'),
                              ),
                            ],
                            if (detail.bill.outstandingAmountPaise > 0 &&
                                !const {'DRAFT', 'CANCELLED'}.contains(detail.bill.status))
                              FilledButton.icon(
                                onPressed: _busy ? null : () => _recordDirectOfflinePayment(detail),
                                icon: const Icon(Icons.payments_outlined, size: 18),
                                label: const Text('Record Direct Payment'),
                              ),
                            if (!const {'PAID', 'CANCELLED'}.contains(detail.bill.status))
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                                onPressed: _busy
                                    ? null
                                    : () async {
                                        setState(() => _busy = true);
                                        try {
                                          await ref.read(apiClientProvider).post('/bills/${detail.bill.id}/cancel');
                                          await _load();
                                        } finally {
                                          if (mounted) setState(() => _busy = false);
                                        }
                                      },
                                child: const Text('Cancel Bill'),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 16),
                      const Text('Line Items', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Card(
                        child: Column(
                          children: detail.items
                              .map(
                                (item) => ListTile(
                                  dense: true,
                                  title: Text(item.description),
                                  subtitle: Text('${item.itemType} · Qty ${item.quantity}'),
                                  trailing: Text(
                                    formatInrFromPaise(item.amountPaise),
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text('Payments & Verification', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      if (detail.payments.isEmpty)
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(14),
                            child: Text('No payments recorded for this bill yet.'),
                          ),
                        )
                      else
                        ...detail.payments.map(
                          (p) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(formatInrFromPaise(p.amountPaise),
                                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                      StatusBadge(status: p.verificationStatus),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text('${p.paymentMode} · ${p.paymentChannel} · ${formatDateShort(p.paidAt ?? p.createdAt)}'),
                                  if (p.receiptNumber != null) Text('Receipt: ${p.receiptNumber}'),
                                  if (isOwner && p.verificationStatus == 'PENDING_VERIFICATION') ...[
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: FilledButton(
                                            onPressed: _busy ? null : () => _verifyOfflinePayment(p.id, 'APPROVED'),
                                            child: const Text('Approve Proof'),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: OutlinedButton(
                                            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                                            onPressed: _busy ? null : () => _verifyOfflinePayment(p.id, 'REJECTED'),
                                            child: const Text('Reject'),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  if (p.verificationStatus == 'CONFIRMED' && p.receiptNumber != null) ...[
                                    const SizedBox(height: 8),
                                    OutlinedButton.icon(
                                      onPressed: () => downloadAndSaveBackendFile(
                                        context,
                                        api: ref.read(apiClientProvider),
                                        path: '/bills/payments/${p.id}/receipt/pdf',
                                        filename: '${p.receiptNumber}.pdf',
                                      ),
                                      icon: const Icon(Icons.download_rounded, size: 18),
                                      label: const Text('Download Receipt PDF'),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}
