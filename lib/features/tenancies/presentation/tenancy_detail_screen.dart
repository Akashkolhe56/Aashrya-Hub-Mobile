import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../theme/app_theme.dart';

class TenancyDetailScreen extends ConsumerStatefulWidget {
  const TenancyDetailScreen({required this.tenancyId, super.key});

  final String tenancyId;

  @override
  ConsumerState<TenancyDetailScreen> createState() => _TenancyDetailScreenState();
}

class _TenancyDetailScreenState extends ConsumerState<TenancyDetailScreen> {
  Map<String, dynamic>? _raw;
  bool _loading = true;
  Object? _error;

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
      final res = await ref.read(apiClientProvider).get('/tenancies/${widget.tenancyId}');
      if (mounted) setState(() => _raw = (res['tenancy'] as Map<String, dynamic>?) ?? res);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _rentRevisionSheet(TenancyModel t) async {
    final rentCtrl = TextEditingController(text: (t.monthlyRentPaise / 100).toStringAsFixed(0));
    final effCtrl = TextEditingController(text: DateTime.now().toIso8601String().substring(0, 10));
    final reasonCtrl = TextEditingController();
    bool busy = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Revise Monthly Rent', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              TextField(
                controller: rentCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'New Monthly Rent (₹)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: effCtrl,
                decoration: const InputDecoration(labelText: 'Effective Date (YYYY-MM-DD)'),
              ),
              const SizedBox(height: 10),
              TextField(controller: reasonCtrl, decoration: const InputDecoration(labelText: 'Reason (Optional)')),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        final rupees = num.tryParse(rentCtrl.text) ?? 0;
                        setSheetState(() => busy = true);
                        try {
                          await ref.read(apiClientProvider).post('/tenancies/${t.id}/rent-revision', data: {
                            'newMonthlyRentPaise': (rupees * 100).round(),
                            'effectiveDate': effCtrl.text.trim(),
                            if (reasonCtrl.text.trim().isNotEmpty) 'reason': reasonCtrl.text.trim(),
                          });
                          if (ctx.mounted) Navigator.pop(ctx, true);
                        } on ApiException catch (e) {
                          if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                        } finally {
                          if (ctx.mounted) setSheetState(() => busy = false);
                        }
                      },
                child: Text(busy ? 'Updating…' : 'Apply Rent Revision'),
              ),
            ],
          ),
        ),
      ),
    );
    if (saved == true) _load();
  }

  Future<void> _leaseRenewalSheet(TenancyModel t) async {
    final endCtrl = TextEditingController(
      text: DateTime.now().add(const Duration(days: 335)).toIso8601String().substring(0, 10),
    );
    final rentCtrl = TextEditingController(text: (t.monthlyRentPaise / 100).toStringAsFixed(0));
    final notesCtrl = TextEditingController();
    bool busy = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Renew Lease Agreement', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              TextField(controller: endCtrl, decoration: const InputDecoration(labelText: 'New End Date (YYYY-MM-DD)')),
              const SizedBox(height: 10),
              TextField(
                controller: rentCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Renewal Monthly Rent (₹)'),
              ),
              const SizedBox(height: 10),
              TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Renewal Notes')),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        final rupees = num.tryParse(rentCtrl.text) ?? 0;
                        setSheetState(() => busy = true);
                        try {
                          await ref.read(apiClientProvider).post('/tenancies/${t.id}/lease-renewal', data: {
                            'newEndDate': endCtrl.text.trim(),
                            'newMonthlyRentPaise': (rupees * 100).round(),
                            if (notesCtrl.text.trim().isNotEmpty) 'renewalNotes': notesCtrl.text.trim(),
                          });
                          if (ctx.mounted) Navigator.pop(ctx, true);
                        } on ApiException catch (e) {
                          if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                        } finally {
                          if (ctx.mounted) setSheetState(() => busy = false);
                        }
                      },
                child: Text(busy ? 'Renewing…' : 'Confirm Lease Renewal'),
              ),
            ],
          ),
        ),
      ),
    );
    if (saved == true) _load();
  }

  Future<void> _moveOutSettlementSheet(TenancyModel t) async {
    final dateCtrl = TextEditingController(text: DateTime.now().toIso8601String().substring(0, 10));
    final meterCtrl = TextEditingController();
    final pendingCtrl = TextEditingController(text: '0');
    final extraCtrl = TextEditingController(text: '0');
    final damageCtrl = TextEditingController(text: '0');
    final deductionCtrl = TextEditingController(text: '0');
    final notesCtrl = TextEditingController();
    bool busy = false;

    final saved = await showModalBottomSheet<bool>(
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
                const Text('Move-out & Final Settlement', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                const Text(
                  'Closes tenancy, settles security deposit refund/deductions, rotates unit invitation ID, and preserves full financial history.',
                  style: TextStyle(color: AppColors.slate, fontSize: 12),
                ),
                const SizedBox(height: 12),
                TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Move-out Date (YYYY-MM-DD)')),
                const SizedBox(height: 10),
                TextField(
                  controller: meterCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Final Meter Reading (Optional)'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: pendingCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Pending Rent (₹)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: extraCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Extra Charges (₹)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: damageCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Damage Charges (₹)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: deductionCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Deposit Deduction (₹)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Settlement Notes')),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
                  onPressed: busy
                      ? null
                      : () async {
                          setSheetState(() => busy = true);
                          try {
                            final meter = num.tryParse(meterCtrl.text.trim());
                            final ded = num.tryParse(deductionCtrl.text.trim());
                            await ref.read(apiClientProvider).post('/tenancies/${t.id}/move-out', data: {
                              'moveOutDate': dateCtrl.text.trim(),
                              if (meter != null) 'finalMeterReading': meter,
                              'pendingRentPaise': (num.tryParse(pendingCtrl.text) ?? 0).round() * 100,
                              'extraChargesPaise': (num.tryParse(extraCtrl.text) ?? 0).round() * 100,
                              'damageChargesPaise': (num.tryParse(damageCtrl.text) ?? 0).round() * 100,
                              if (ded != null) 'depositDeductionPaise': ded.round() * 100,
                              if (notesCtrl.text.trim().isNotEmpty) 'settlementNotes': notesCtrl.text.trim(),
                            });
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } on ApiException catch (e) {
                            if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                          } finally {
                            if (ctx.mounted) setSheetState(() => busy = false);
                          }
                        },
                  child: Text(busy ? 'Settling…' : 'Complete Move-out & Settlement'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (saved == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = ref.watch(authNotifierProvider).user?.role == UserRole.owner;
    final tenancy = _raw != null ? TenancyModel.fromJson(_raw!) : null;
    final rawBills = (_raw?['bills'] as List<dynamic>?) ?? const [];
    final bills = rawBills.map((e) => BillModel.fromJson(e as Map<String, dynamic>)).toList();

    return Scaffold(
      appBar: AppBar(title: Text(tenancy?.tenantName ?? 'Tenancy Details')),
      body: _loading
          ? const LoadingStateView(label: 'Loading tenancy details…')
          : _error != null || tenancy == null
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
                                  Expanded(
                                    child: Text(
                                      '${tenancy.propertyName ?? 'Property'} · ${tenancy.unitNumber ?? ''}',
                                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  StatusBadge(status: tenancy.status),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (tenancy.tenantName != null) Text('Tenant: ${tenancy.tenantName}'),
                              if (tenancy.tenantPhone != null || tenancy.tenantEmail != null)
                                Text(
                                  '${tenancy.tenantEmail ?? ''} ${tenancy.tenantPhone ?? ''}'.trim(),
                                  style: const TextStyle(color: AppColors.slate, fontSize: 13),
                                ),
                              const SizedBox(height: 8),
                              Text('Monthly Rent: ${formatInrFromPaise(tenancy.monthlyRentPaise)}'),
                              Text('Security Deposit: ${formatInrFromPaise(tenancy.securityDepositPaise)}'),
                              Text(
                                'Joined: ${formatDateShort(tenancy.joiningDate)} · Billing Day: ${tenancy.billingDayOfMonth ?? '—'}',
                                style: const TextStyle(color: AppColors.slate, fontSize: 13),
                              ),
                              if (tenancy.leaseEndDate != null)
                                Text('Lease Ends: ${formatDateShort(tenancy.leaseEndDate)}'),
                              if (tenancy.moveOutDate != null)
                                Text('Moved Out: ${formatDateShort(tenancy.moveOutDate)}'),
                            ],
                          ),
                        ),
                      ),
                      if (isOwner && tenancy.status == 'PENDING_APPROVAL') ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton(
                                onPressed: () async {
                                  await ref.read(apiClientProvider).post('/tenancies/${tenancy.id}/approve');
                                  _load();
                                },
                                child: const Text('Approve Tenancy'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () async {
                                  await ref
                                      .read(apiClientProvider)
                                      .post('/tenancies/${tenancy.id}/reject', data: {'reason': 'Rejected by Owner'});
                                  _load();
                                },
                                child: const Text('Reject'),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (isOwner && tenancy.status == 'ACTIVE') ...[
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _rentRevisionSheet(tenancy),
                              icon: const Icon(Icons.trending_up_rounded, size: 18),
                              label: const Text('Revise Rent'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _leaseRenewalSheet(tenancy),
                              icon: const Icon(Icons.autorenew_rounded, size: 18),
                              label: const Text('Renew Lease'),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                              onPressed: () => _moveOutSettlementSheet(tenancy),
                              icon: const Icon(Icons.logout_rounded, size: 18),
                              label: const Text('Move-out Settlement'),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ActionChip(
                            avatar: const Icon(Icons.shield_outlined, size: 18),
                            label: const Text('Security Deposits'),
                            onPressed: () => context.push('/deposits'),
                          ),
                          ActionChip(
                            avatar: const Icon(Icons.folder_outlined, size: 18),
                            label: const Text('Documents & KYC'),
                            onPressed: () => context.push(isOwner ? '/owner/documents' : '/tenant'),
                          ),
                          ActionChip(
                            avatar: const Icon(Icons.chat_bubble_outline, size: 18),
                            label: const Text('Messages'),
                            onPressed: () => context.push('/messages'),
                          ),
                        ],
                      ),
                      if (bills.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const Text('Recent Bills', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        ...bills.map(
                          (b) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              title: Text(b.billNumber, style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                'Due ${formatDateShort(b.dueDate)} · Bal ${formatInrFromPaise(b.outstandingAmountPaise)}',
                              ),
                              trailing: StatusBadge(status: b.status),
                              onTap: () => context.push('/bills/${b.id}'),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }
}
