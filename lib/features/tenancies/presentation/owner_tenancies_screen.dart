import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../theme/app_theme.dart';

final ownerTenanciesProvider =
    FutureProvider.autoDispose.family<List<TenancyModel>, String>((ref, statusFilter) async {
  final res = await ref.read(apiClientProvider).get(
    '/tenancies',
    query: {if (statusFilter != 'ALL') 'status': statusFilter},
  );
  final raw = (res['items'] as List<dynamic>?) ?? (res['tenancies'] as List<dynamic>?) ?? const [];
  return raw.map((e) => TenancyModel.fromJson(e as Map<String, dynamic>)).toList();
});

class OwnerTenanciesScreen extends ConsumerStatefulWidget {
  const OwnerTenanciesScreen({super.key});

  @override
  ConsumerState<OwnerTenanciesScreen> createState() => _OwnerTenanciesScreenState();
}

class _OwnerTenanciesScreenState extends ConsumerState<OwnerTenanciesScreen> {
  String _statusFilter = 'ALL';

  Future<void> _openDirectAssignSheet() async {
    final unitsRes = await ref.read(apiClientProvider).get('/units');
    final rawUnits = (unitsRes['items'] as List<dynamic>?) ?? (unitsRes['units'] as List<dynamic>?) ?? const [];
    final units = rawUnits
        .map((e) => UnitModel.fromJson(e as Map<String, dynamic>))
        .where((u) => u.occupancyStatus != 'ARCHIVED')
        .toList();
    if (!mounted) return;
    if (units.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a property and rental unit before assigning a Tenant.')),
      );
      return;
    }

    String unitId = units.first.id;
    final tenantIdCtrl = TextEditingController();
    final joinDateCtrl = TextEditingController(text: DateTime.now().toIso8601String().substring(0, 10));
    final occupantsCtrl = TextEditingController(text: '1');
    bool saving = false;

    final created = await showModalBottomSheet<bool>(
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
                const Text('Direct Assign Tenancy', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: unitId,
                  decoration: const InputDecoration(labelText: 'Rental Unit'),
                  items: units
                      .map((u) => DropdownMenuItem(value: u.id, child: Text('${u.unitNumber} (${u.occupancyStatus})')))
                      .toList(),
                  onChanged: (v) => setSheetState(() => unitId = v ?? unitId),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: tenantIdCtrl,
                  decoration: const InputDecoration(labelText: 'Registered Tenant User ID'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: joinDateCtrl,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Joining Date (Anchors Monthly Rent Cycle)',
                    suffixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: DateTime.tryParse(joinDateCtrl.text) ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setSheetState(() => joinDateCtrl.text = picked.toIso8601String().substring(0, 10));
                    }
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: occupantsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Occupants Count'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (tenantIdCtrl.text.trim().length < 3) return;
                          setSheetState(() => saving = true);
                          try {
                            await ref.read(apiClientProvider).post('/tenancies/assign', data: {
                              'unitId': unitId,
                              'tenantId': tenantIdCtrl.text.trim(),
                              'joiningDate': joinDateCtrl.text.trim(),
                              'occupantsCount': int.tryParse(occupantsCtrl.text) ?? 1,
                            });
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } on ApiException catch (e) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                            }
                          } finally {
                            if (ctx.mounted) setSheetState(() => saving = false);
                          }
                        },
                  child: Text(saving ? 'Assigning…' : 'Assign Tenant'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (created == true) {
      ref.invalidate(ownerTenanciesProvider(_statusFilter));
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncTenancies = ref.watch(ownerTenanciesProvider(_statusFilter));
    final isOffline = ref.watch(isOfflineProvider);
    const statuses = ['ALL', 'PENDING_APPROVAL', 'ACTIVE', 'MOVING_OUT', 'CLOSED', 'REJECTED'];

    return Scaffold(
      appBar: AppBar(title: const Text('Tenants & Leases')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openDirectAssignSheet,
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Assign Tenant'),
      ),
      body: Column(
        children: [
          if (isOffline) OfflineBanner(onRetry: () => ref.invalidate(ownerTenanciesProvider(_statusFilter))),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: statuses.map((s) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(s.replaceAll('_', ' ')),
                    selected: _statusFilter == s,
                    onSelected: (_) => setState(() => _statusFilter = s),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(ownerTenanciesProvider(_statusFilter).future),
              child: asyncTenancies.when(
                loading: () => const LoadingStateView(label: 'Loading tenancies…'),
                error: (err, _) => ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ErrorStateCard(
                      error: err,
                      onRetry: () => ref.invalidate(ownerTenanciesProvider(_statusFilter)),
                    ),
                  ],
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: const [
                        EmptyStateCard(
                          title: 'No tenancies in this status',
                          description: 'Share a unit Invitation ID with a Tenant or directly assign one.',
                        ),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final t = items[idx];
                      return Card(
                        child: ListTile(
                          title: Text(t.tenantName ?? t.id, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            '${t.propertyName ?? ''} · Unit ${t.unitNumber ?? ''}\nRent ${formatInrFromPaise(t.monthlyRentPaise)} · Joined ${formatDateShort(t.joiningDate)}',
                          ),
                          isThreeLine: true,
                          trailing: StatusBadge(status: t.status),
                          onTap: () async {
                            await context.push('/tenancies/${t.id}');
                            ref.invalidate(ownerTenanciesProvider(_statusFilter));
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
