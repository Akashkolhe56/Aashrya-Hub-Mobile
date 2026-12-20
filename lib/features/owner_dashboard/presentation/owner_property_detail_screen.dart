import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../theme/app_theme.dart';
import 'owner_home_shell.dart';

class OwnerPropertyDetailScreen extends ConsumerStatefulWidget {
  const OwnerPropertyDetailScreen({required this.propertyId, super.key});

  final String propertyId;

  @override
  ConsumerState<OwnerPropertyDetailScreen> createState() => _OwnerPropertyDetailScreenState();
}

class _OwnerPropertyDetailScreenState extends ConsumerState<OwnerPropertyDetailScreen> {
  Map<String, dynamic>? _dashboard;
  bool _loading = true;
  String? _error;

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
      final res = await ref.read(apiClientProvider).get('/properties/${widget.propertyId}/dashboard');
      if (mounted) setState(() => _dashboard = res);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _editPropertySheet(PropertyModel property) async {
    final nameCtrl = TextEditingController(text: property.name);
    final addrCtrl = TextEditingController(text: property.addressLine1);
    final cityCtrl = TextEditingController(text: property.city);
    final stateCtrl = TextEditingController(text: property.state);
    final postalCtrl = TextEditingController(text: property.postalCode ?? '');
    final descCtrl = TextEditingController(text: property.description ?? '');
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
                const Text('Edit Property', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Property Name')),
                const SizedBox(height: 10),
                TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'Address')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: TextField(controller: cityCtrl, decoration: const InputDecoration(labelText: 'City'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: stateCtrl, decoration: const InputDecoration(labelText: 'State'))),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(controller: postalCtrl, decoration: const InputDecoration(labelText: 'Postal Code')),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          setSheetState(() => saving = true);
                          try {
                            await ref.read(apiClientProvider).patch('/properties/${property.id}', data: {
                              'name': nameCtrl.text.trim(),
                              'addressLine1': addrCtrl.text.trim(),
                              'city': cityCtrl.text.trim(),
                              'state': stateCtrl.text.trim(),
                              if (postalCtrl.text.trim().isNotEmpty) 'postalCode': postalCtrl.text.trim(),
                              'description': descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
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
                  child: Text(saving ? 'Saving…' : 'Save Changes'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (updated == true) {
      ref.invalidate(ownerPropertiesProvider);
      ref.invalidate(ownerOverviewProvider);
      _load();
    }
  }

  Future<void> _archiveProperty(PropertyModel property) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Archive Property?'),
        content: Text('Archive "${property.name}"? Historical tenancies, bills, and payments remain preserved.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Archive')),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ref.read(apiClientProvider).delete('/properties/${property.id}');
      ref.invalidate(ownerPropertiesProvider);
      ref.invalidate(ownerOverviewProvider);
      if (mounted) context.pop();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _addFacilitySheet(PropertyModel property) async {
    String facilityType = 'LOADING_DOCK';
    final labelCtrl = TextEditingController();
    final detailsCtrl = TextEditingController();

    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Add Warehouse Facility', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: facilityType,
                decoration: const InputDecoration(labelText: 'Facility Type'),
                items: const [
                  DropdownMenuItem(value: 'LOADING_DOCK', child: Text('Loading / Unloading Dock')),
                  DropdownMenuItem(value: 'POWER_BACKUP', child: Text('3-Phase / Generator Power')),
                  DropdownMenuItem(value: 'SECURITY', child: Text('24x7 Security / CCTV')),
                  DropdownMenuItem(value: 'FORKLIFT', child: Text('Forklift / Material Handling')),
                  DropdownMenuItem(value: 'COLD_STORAGE', child: Text('Cold / Temperature Control')),
                ],
                onChanged: (v) => setSheetState(() => facilityType = v ?? 'LOADING_DOCK'),
              ),
              const SizedBox(height: 10),
              TextField(controller: labelCtrl, decoration: const InputDecoration(labelText: 'Label (e.g. Bay A Dock)')),
              const SizedBox(height: 10),
              TextField(controller: detailsCtrl, decoration: const InputDecoration(labelText: 'Details (Optional)')),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () async {
                  if (labelCtrl.text.trim().length < 2) return;
                  try {
                    await ref.read(apiClientProvider).post('/properties/${property.id}/facilities', data: {
                      'facilityType': facilityType,
                      'label': labelCtrl.text.trim(),
                      if (detailsCtrl.text.trim().isNotEmpty) 'details': detailsCtrl.text.trim(),
                    });
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  } on ApiException catch (e) {
                    if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                  }
                },
                child: const Text('Add Facility'),
              ),
            ],
          ),
        ),
      ),
    );
    if (added == true) _load();
  }

  Future<void> _unitSheet(String category, {UnitModel? existing}) async {
    final unitCtrl = TextEditingController(text: existing?.unitNumber ?? '');
    final floorCtrl = TextEditingController(text: existing?.floor ?? '');
    final areaCtrl = TextEditingController(text: existing?.areaSqft?.toString() ?? '');
    final rentCtrl = TextEditingController(
      text: existing != null ? (existing.monthlyRentPaise / 100).toStringAsFixed(0) : '12000',
    );
    final depCtrl = TextEditingController(
      text: existing != null ? (existing.securityDepositPaise / 100).toStringAsFixed(0) : '24000',
    );
    final elecCtrl = TextEditingController(
      text: existing != null ? (existing.electricityRatePaise / 100).toStringAsFixed(0) : '8',
    );
    final maintCtrl = TextEditingController(
      text: existing != null ? (existing.maintenanceChargePaise / 100).toStringAsFixed(0) : '0',
    );
    final capCtrl = TextEditingController(text: '${existing?.occupancyCapacity ?? 1}');
    final usageCtrl = TextEditingController(text: existing?.commercialUsageCategory ?? '');
    bool isDivisible = existing?.isDivisible ?? false;
    bool saving = false;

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
                Text(
                  existing == null ? 'Add Unit / Room / Bay' : 'Edit ${existing.unitNumber}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: unitCtrl,
                  decoration: InputDecoration(
                    labelText: category == 'COMMERCIAL'
                        ? 'Shop / Office Number'
                        : category == 'WAREHOUSE'
                            ? 'Warehouse Unit / Zone'
                            : 'Room / Flat Number',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(controller: floorCtrl, decoration: const InputDecoration(labelText: 'Floor (Optional)')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: areaCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Area (sq.ft)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: rentCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Monthly Rent (₹)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: depCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Security Deposit (₹)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: elecCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Elec Rate / unit (₹)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: maintCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Maintenance (₹)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: capCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Occupancy Capacity'),
                ),
                if (category == 'COMMERCIAL') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: usageCtrl,
                    decoration: const InputDecoration(labelText: 'Commercial Usage (e.g. Retail, Clinic, Office)'),
                  ),
                ],
                if (category == 'WAREHOUSE')
                  SwitchListTile(
                    title: const Text('Divisible Partial-Area Rentals Allowed'),
                    value: isDivisible,
                    onChanged: (v) => setSheetState(() => isDivisible = v),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (unitCtrl.text.trim().isEmpty) return;
                          setSheetState(() => saving = true);
                          try {
                            final area = num.tryParse(areaCtrl.text.trim());
                            final payload = <String, dynamic>{
                              'unitCode': unitCtrl.text.trim(),
                              if (floorCtrl.text.trim().isNotEmpty) 'floorLabel': floorCtrl.text.trim(),
                              if (area != null && area > 0) ...{'areaValue': area, 'areaUnit': 'SQFT'},
                              'monthlyRentPaise': (num.tryParse(rentCtrl.text) ?? 0).round() * 100,
                              'securityDepositPaise': (num.tryParse(depCtrl.text) ?? 0).round() * 100,
                              'electricityRatePaise': (num.tryParse(elecCtrl.text) ?? 0).round() * 100,
                              'maintenanceChargePaise': (num.tryParse(maintCtrl.text) ?? 0).round() * 100,
                              'occupancyCapacity': int.tryParse(capCtrl.text) ?? 1,
                              if (usageCtrl.text.trim().isNotEmpty) 'commercialUsageCategory': usageCtrl.text.trim(),
                            };
                            if (existing == null) {
                              payload['propertyId'] = widget.propertyId;
                              payload['isDivisible'] = isDivisible;
                              await ref.read(apiClientProvider).post('/units', data: payload);
                            } else {
                              await ref.read(apiClientProvider).patch('/units/${existing.id}', data: payload);
                            }
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } on ApiException catch (e) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                            }
                          } finally {
                            if (ctx.mounted) setSheetState(() => saving = false);
                          }
                        },
                  child: Text(saving
                      ? 'Saving…'
                      : existing == null
                          ? 'Create Unit & Invitation ID'
                          : 'Save Unit Changes'),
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
    final propJson = (_dashboard?['property'] as Map<String, dynamic>?) ?? const {};
    final property = PropertyModel.fromJson(propJson);
    final rawUnits = (_dashboard?['units'] as List<dynamic>?) ?? const [];
    final units = rawUnits.map((e) => UnitModel.fromJson(e as Map<String, dynamic>)).toList();
    final rawFacilities = (propJson['warehouseFacilities'] as List<dynamic>?) ?? const [];
    final financials =
        (_dashboard?['stats'] as Map<String, dynamic>?) ??
        (_dashboard?['financials'] as Map<String, dynamic>?) ??
        const {};

    return Scaffold(
      appBar: AppBar(
        title: Text(property.name.isEmpty ? 'Property Details' : property.name),
        actions: [
          if (_dashboard != null) ...[
            IconButton(
              tooltip: 'Edit Property',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _editPropertySheet(property),
            ),
            IconButton(
              tooltip: 'Archive Property',
              icon: const Icon(Icons.archive_outlined, color: AppColors.danger),
              onPressed: () => _archiveProperty(property),
            ),
          ],
        ],
      ),
      floatingActionButton: _dashboard != null
          ? FloatingActionButton.extended(
              onPressed: () => _unitSheet(property.category),
              icon: const Icon(Icons.add),
              label: const Text('Add Unit'),
            )
          : null,
      body: _loading
          ? const LoadingStateView(label: 'Loading property dashboard…')
          : _error != null
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: ErrorStateCard(error: _error!, onRetry: _load),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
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
                                  StatusBadge(status: property.category),
                                  Text(
                                    'Collected ${formatInrFromPaise((financials['totalCollectedPaise'] as num?)?.toInt())}',
                                    style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text('${property.addressLine1}, ${property.city}, ${property.state}'),
                              const SizedBox(height: 4),
                              Text(
                                'Outstanding: ${formatInrFromPaise((financials['totalOutstandingPaise'] as num?)?.toInt())} · Expenses: ${formatInrFromPaise(((financials['totalExpensesPaise'] ?? financials['expensesTotalPaise']) as num?)?.toInt())}',
                                style: const TextStyle(color: AppColors.slate, fontSize: 12),
                              ),
                              if (property.category == 'WAREHOUSE' && property.totalAreaSqft != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Area: Total ${property.totalAreaSqft} · Available ${property.availableAreaSqft ?? property.totalAreaSqft} · Leased ${property.leasedAreaSqft ?? 0} ${property.measurementUnit ?? 'SQFT'}',
                                  style: const TextStyle(color: AppColors.teal, fontWeight: FontWeight.w600, fontSize: 12),
                                ),
                              ],
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: () => context.push('/owner/documents'),
                                icon: const Icon(Icons.folder_outlined, size: 18),
                                label: const Text('Property & Tenancy Documents'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (property.category == 'WAREHOUSE') ...[
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Warehouse Facilities', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                            TextButton.icon(
                              onPressed: () => _addFacilitySheet(property),
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Add Facility'),
                            ),
                          ],
                        ),
                        if (rawFacilities.isEmpty)
                          const Card(
                            child: Padding(
                              padding: EdgeInsets.all(14),
                              child: Text('No warehouse facilities added yet.', style: TextStyle(color: AppColors.slate)),
                            ),
                          )
                        else
                          ...rawFacilities.map((f) {
                            final map = f as Map<String, dynamic>;
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                title: Text((map['label'] as String?) ?? ''),
                                subtitle: Text('${map['facilityType'] ?? ''}${map['details'] != null ? ' · ${map['details']}' : ''}'),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                                  onPressed: () async {
                                    await ref
                                        .read(apiClientProvider)
                                        .delete('/properties/${property.id}/facilities/${map['id']}');
                                    _load();
                                  },
                                ),
                              ),
                            );
                          }),
                      ],
                      const SizedBox(height: 16),
                      Text('Units (${units.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      if (units.isEmpty)
                        const EmptyStateCard(
                          title: 'No units added yet',
                          description: 'Add a room, shop, or warehouse unit to invite Tenants.',
                        )
                      else
                        ...units.map(
                          (u) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('Unit ${u.unitNumber}',
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                                        StatusBadge(status: u.occupancyStatus),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Rent: ${formatInrFromPaise(u.monthlyRentPaise)} · Deposit: ${formatInrFromPaise(u.securityDepositPaise)}',
                                    ),
                                    Text(
                                      'Elec: ${formatInrFromPaise(u.electricityRatePaise)}/unit · Maint: ${formatInrFromPaise(u.maintenanceChargePaise)}${u.areaSqft != null ? ' · ${u.areaSqft} ${u.areaUnit ?? 'SQFT'}' : ''}',
                                      style: const TextStyle(color: AppColors.slate, fontSize: 12),
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        OutlinedButton.icon(
                                          onPressed: () async {
                                            final res = await ref
                                                .read(apiClientProvider)
                                                .post('/invitations/rotate', data: {'unitId': u.id});
                                            final inv = (res['invitation'] as Map<String, dynamic>?) ?? const {};
                                            final code = (inv['invitationCode'] as String?) ?? '';
                                            if (code.isNotEmpty) {
                                              await Clipboard.setData(ClipboardData(text: code));
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(content: Text('New Invitation ID copied: $code')),
                                                );
                                              }
                                            }
                                          },
                                          icon: const Icon(Icons.key_rounded, size: 18),
                                          label: const Text('Rotate & Copy ID'),
                                        ),
                                        OutlinedButton.icon(
                                          onPressed: () => _unitSheet(property.category, existing: u),
                                          icon: const Icon(Icons.edit_outlined, size: 18),
                                          label: const Text('Edit'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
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
