import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../theme/app_theme.dart';
import 'owner_operations_sheets.dart';

final ownerOverviewProvider =
    FutureProvider.autoDispose.family<PortfolioOverview, String?>((ref, category) async {
  final res = await ref.read(apiClientProvider).get(
    '/properties/portfolio/overview',
    query: {if (category != null && category != 'ALL') 'category': category},
  );
  return PortfolioOverview.fromJson(res);
});

final ownerPropertiesProvider = FutureProvider.autoDispose<List<PropertyModel>>((ref) async {
  final res = await ref.read(apiClientProvider).get('/properties');
  final raw = (res['items'] as List<dynamic>?) ?? (res['properties'] as List<dynamic>?) ?? const [];
  return raw.map((e) => PropertyModel.fromJson(e as Map<String, dynamic>)).toList();
});

final ownerBillsProvider = FutureProvider.autoDispose.family<List<BillModel>, String>((ref, statusFilter) async {
  final res = await ref.read(apiClientProvider).get(
    '/bills',
    query: {if (statusFilter != 'ALL') 'status': statusFilter},
  );
  final raw = (res['items'] as List<dynamic>?) ?? (res['bills'] as List<dynamic>?) ?? const [];
  return raw.map((e) => BillModel.fromJson(e as Map<String, dynamic>)).toList();
});

class OwnerHomeShell extends ConsumerStatefulWidget {
  const OwnerHomeShell({super.key});

  @override
  ConsumerState<OwnerHomeShell> createState() => _OwnerHomeShellState();
}

class _OwnerHomeShellState extends ConsumerState<OwnerHomeShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final user = authState.user;
    final isOffline = ref.watch(isOfflineProvider);

    const pages = [
      _OwnerOverviewTab(),
      _OwnerPropertiesTab(),
      _OwnerBillingTab(),
      OwnerOperationsTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _tabIndex == 0
              ? 'Portfolio Overview'
              : _tabIndex == 1
                  ? 'Properties'
                  : _tabIndex == 2
                      ? 'Billing & Meters'
                      : 'Operations & AI',
        ),
        actions: [
          if (user != null)
            InkWell(
              onTap: () => context.push('/profile'),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Center(
                  child: Text(
                    user.fullName.split(' ').first,
                    style: const TextStyle(color: AppColors.slate, fontSize: 13),
                  ),
                ),
              ),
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
                  ref.read(authNotifierProvider.notifier).startLocalPreview(UserRole.tenant);
                },
                onExit: () => ref.read(authNotifierProvider.notifier).logout(),
              ),
            if (isOffline && !authState.isPreviewMode)
              OfflineBanner(
                onRetry: () {
                  ref.invalidate(ownerOverviewProvider(null));
                  ref.invalidate(ownerPropertiesProvider);
                  ref.invalidate(ownerBillsProvider('ALL'));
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
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.apartment_outlined),
            selectedIcon: Icon(Icons.apartment_rounded),
            label: 'Properties',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Billing',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome_rounded),
            label: 'Ops & AI',
          ),
        ],
      ),
    );
  }
}

class _OwnerOverviewTab extends ConsumerStatefulWidget {
  const _OwnerOverviewTab();

  @override
  ConsumerState<_OwnerOverviewTab> createState() => _OwnerOverviewTabState();
}

class _OwnerOverviewTabState extends ConsumerState<_OwnerOverviewTab> {
  String _category = 'ALL';

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(ownerOverviewProvider(_category == 'ALL' ? null : _category));

    return RefreshIndicator(
      onRefresh: () => ref.refresh(ownerOverviewProvider(_category == 'ALL' ? null : _category).future),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['ALL', 'RESIDENTIAL', 'COMMERCIAL', 'WAREHOUSE'].map((c) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(c),
                    selected: _category == c,
                    onSelected: (_) => setState(() => _category = c),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          asyncData.when(
            loading: () => const LoadingStateView(label: 'Loading portfolio analytics…'),
            error: (err, _) => ErrorStateCard(
              error: err,
              onRetry: () => ref.invalidate(ownerOverviewProvider(_category == 'ALL' ? null : _category)),
            ),
            data: (data) => GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.35,
              children: [
                KpiCard(
                  label: 'Properties',
                  value: '${data.totalProperties}',
                  subtitle: '${data.occupiedUnits}/${data.totalUnits} units occupied',
                ),
                KpiCard(
                  label: 'Active Tenants',
                  value: '${data.activeTenants}',
                  subtitle: '${data.vacantUnits} vacant',
                ),
                KpiCard(
                  label: 'Collected',
                  value: formatInrFromPaise(data.totalCollectedPaise),
                  valueColor: AppColors.success,
                  subtitle: 'Billed ${formatInrFromPaise(data.totalBilledPaise)}',
                ),
                KpiCard(
                  label: 'Outstanding',
                  value: formatInrFromPaise(data.totalOutstandingPaise),
                  valueColor: AppColors.warning,
                  subtitle: '${formatInrFromPaise(data.overdueAmountPaise)} overdue',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('Portfolio Workspace', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                avatar: const Icon(Icons.people_outline, size: 18),
                label: const Text('Tenants & Leases'),
                onPressed: () => context.push('/owner/tenancies'),
              ),
              ActionChip(
                avatar: const Icon(Icons.electric_meter_outlined, size: 18),
                label: const Text('Meters & Readings'),
                onPressed: () => context.push('/owner/meters'),
              ),
              ActionChip(
                avatar: const Icon(Icons.analytics_outlined, size: 18),
                label: const Text('Financial Reports'),
                onPressed: () => context.push('/owner/reports'),
              ),
              ActionChip(
                avatar: const Icon(Icons.folder_outlined, size: 18),
                label: const Text('Documents Vault'),
                onPressed: () => context.push('/owner/documents'),
              ),
              ActionChip(
                avatar: const Icon(Icons.shield_outlined, size: 18),
                label: const Text('Security Deposits'),
                onPressed: () => context.push('/deposits'),
              ),
              ActionChip(
                avatar: const Icon(Icons.receipt_outlined, size: 18),
                label: const Text('Expenses'),
                onPressed: () => context.push('/owner/expenses'),
              ),
              ActionChip(
                avatar: const Icon(Icons.build_outlined, size: 18),
                label: const Text('Maintenance'),
                onPressed: () => context.push('/maintenance'),
              ),
              ActionChip(
                avatar: const Icon(Icons.account_balance_outlined, size: 18),
                label: const Text('Rent Collection'),
                onPressed: () => context.push('/owner/rent-collection'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OwnerPropertiesTab extends ConsumerStatefulWidget {
  const _OwnerPropertiesTab();

  @override
  ConsumerState<_OwnerPropertiesTab> createState() => _OwnerPropertiesTabState();
}

class _OwnerPropertiesTabState extends ConsumerState<_OwnerPropertiesTab> {
  String _filter = 'ALL';

  Future<void> _showCreatePropertySheet() async {
    final nameCtrl = TextEditingController();
    final addrCtrl = TextEditingController();
    final cityCtrl = TextEditingController();
    final stateCtrl = TextEditingController();
    final postalCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final areaCtrl = TextEditingController();
    final powerCtrl = TextEditingController();
    final loadingCtrl = TextEditingController();

    String cat = 'RESIDENTIAL';
    String subtype = 'APARTMENT';
    String whUnit = 'SQFT';
    bool saving = false;

    const subtypesByCat = <String, List<String>>{
      'RESIDENTIAL': ['APARTMENT', 'FLAT', 'INDEPENDENT_HOUSE', 'PG', 'HOSTEL', 'ROOM'],
      'COMMERCIAL': ['RETAIL_SHOP', 'SHOWROOM', 'OFFICE', 'COMMERCIAL_BUILDING', 'COMMERCIAL_UNIT'],
      'WAREHOUSE': ['WAREHOUSE', 'GODOWN', 'INDUSTRIAL_STORAGE'],
    };

    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final subtypeChoices = subtypesByCat[cat] ?? const ['APARTMENT'];
          if (!subtypeChoices.contains(subtype)) {
            subtype = subtypeChoices.first;
          }
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Add Property',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'RESIDENTIAL', label: Text('Residential')),
                      ButtonSegment(value: 'COMMERCIAL', label: Text('Commercial')),
                      ButtonSegment(value: 'WAREHOUSE', label: Text('Warehouse')),
                    ],
                    selected: {cat},
                    onSelectionChanged: (s) => setSheetState(() {
                      cat = s.first;
                      subtype = subtypesByCat[cat]!.first;
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: subtype,
                    decoration: const InputDecoration(labelText: 'Property Subtype'),
                    items: subtypeChoices
                        .map((s) => DropdownMenuItem(value: s, child: Text(s.replaceAll('_', ' '))))
                        .toList(),
                    onChanged: (v) => setSheetState(() => subtype = v ?? subtype),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Property Name'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: addrCtrl,
                    decoration: const InputDecoration(labelText: 'Street Address'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: cityCtrl,
                          decoration: const InputDecoration(labelText: 'City'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: stateCtrl,
                          decoration: const InputDecoration(labelText: 'State'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: postalCtrl,
                    keyboardType: TextInputType.text,
                    decoration: const InputDecoration(labelText: 'Postal Code'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Description (Optional)'),
                  ),
                  if (cat == 'WAREHOUSE') ...[
                    const SizedBox(height: 12),
                    const Text('Warehouse Details', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: areaCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Total Area'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: whUnit,
                            decoration: const InputDecoration(labelText: 'Unit'),
                            items: const [
                              DropdownMenuItem(value: 'SQFT', child: Text('SQFT')),
                              DropdownMenuItem(value: 'SQM', child: Text('SQM')),
                            ],
                            onChanged: (v) => setSheetState(() => whUnit = v ?? 'SQFT'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: powerCtrl,
                      decoration: const InputDecoration(labelText: 'Power Availability (Optional)'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: loadingCtrl,
                      decoration: const InputDecoration(labelText: 'Loading / Unloading Facilities (Optional)'),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (nameCtrl.text.trim().length < 2 ||
                                addrCtrl.text.trim().length < 2 ||
                                cityCtrl.text.trim().length < 2 ||
                                stateCtrl.text.trim().length < 2 ||
                                postalCtrl.text.trim().length < 3) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(content: Text('Complete name, address, city, state, and postal code.')),
                              );
                              return;
                            }
                            final totalArea = num.tryParse(areaCtrl.text.trim());
                            if (cat == 'WAREHOUSE' && (totalArea == null || totalArea <= 0)) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(content: Text('Warehouse total area must be greater than 0.')),
                              );
                              return;
                            }
                            setSheetState(() => saving = true);
                            try {
                              await ref.read(apiClientProvider).post('/properties', data: {
                                'name': nameCtrl.text.trim(),
                                'category': cat,
                                'propertySubtype': subtype,
                                'addressLine1': addrCtrl.text.trim(),
                                'city': cityCtrl.text.trim(),
                                'state': stateCtrl.text.trim(),
                                'postalCode': postalCtrl.text.trim(),
                                'country': 'IN',
                                if (descCtrl.text.trim().isNotEmpty) 'description': descCtrl.text.trim(),
                                if (cat == 'WAREHOUSE')
                                  'warehouseDetails': {
                                    'totalArea': totalArea,
                                    'measurementUnit': whUnit,
                                    if (powerCtrl.text.trim().isNotEmpty)
                                      'powerAvailability': powerCtrl.text.trim(),
                                    if (loadingCtrl.text.trim().isNotEmpty)
                                      'loadingUnloadingFacilities': loadingCtrl.text.trim(),
                                  },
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
                    child: Text(saving ? 'Saving…' : 'Save Property'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (created == true) {
      ref.invalidate(ownerPropertiesProvider);
      ref.invalidate(ownerOverviewProvider(null));
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncProps = ref.watch(ownerPropertiesProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
        onPressed: _showCreatePropertySheet,
        icon: const Icon(Icons.add),
        label: const Text('Add Property'),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: ['ALL', 'RESIDENTIAL', 'COMMERCIAL', 'WAREHOUSE'].map((c) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(c),
                    selected: _filter == c,
                    onSelected: (_) => setState(() => _filter = c),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(ownerPropertiesProvider.future),
              child: asyncProps.when(
                loading: () => const LoadingStateView(label: 'Loading properties…'),
                error: (e, _) => ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ErrorStateCard(error: e, onRetry: () => ref.invalidate(ownerPropertiesProvider)),
                  ],
                ),
                data: (items) {
                  final list = _filter == 'ALL'
                      ? items
                      : items.where((p) => p.category == _filter).toList();
                  if (list.isEmpty) {
                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: const [
                        EmptyStateCard(
                          title: 'No properties yet',
                          description: 'Tap Add Property to create residential, commercial, or warehouse assets.',
                        ),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final p = list[idx];
                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('${p.addressLine1}, ${p.city}, ${p.state}'),
                          trailing: StatusBadge(status: p.category),
                          onTap: () => context.push('/owner/properties/${p.id}'),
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

class _OwnerBillingTab extends ConsumerStatefulWidget {
  const _OwnerBillingTab();

  @override
  ConsumerState<_OwnerBillingTab> createState() => _OwnerBillingTabState();
}

class _OwnerBillingTabState extends ConsumerState<_OwnerBillingTab> {
  String _statusFilter = 'ALL';

  Future<void> _openCreateBillSheet() async {
    final tenRes = await ref.read(apiClientProvider).get('/tenancies', query: {'status': 'ACTIVE'});
    final rawTen = (tenRes['items'] as List<dynamic>?) ?? (tenRes['tenancies'] as List<dynamic>?) ?? const [];
    final tenancies = rawTen.map((e) => TenancyModel.fromJson(e as Map<String, dynamic>)).toList();
    if (!mounted) return;
    if (tenancies.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('An ACTIVE tenancy is required before generating a bill.')),
      );
      return;
    }

    String tenancyId = tenancies.first.id;
    final now = DateTime.now();
    final startCtrl = TextEditingController(
      text: DateTime(now.year, now.month, 1).toIso8601String().substring(0, 10),
    );
    final endCtrl = TextEditingController(text: now.toIso8601String().substring(0, 10));
    final dueCtrl = TextEditingController(
      text: now.add(const Duration(days: 5)).toIso8601String().substring(0, 10),
    );
    final extraDescCtrl = TextEditingController();
    final extraAmtCtrl = TextEditingController();
    bool includeMaint = true;
    bool includePrev = true;
    bool publishNow = false;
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
                const Text('Create Individual Bill', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: tenancyId,
                  decoration: const InputDecoration(labelText: 'Active Tenancy'),
                  items: tenancies
                      .map((t) => DropdownMenuItem(
                            value: t.id,
                            child: Text('${t.tenantName ?? 'Tenant'} · ${t.unitNumber ?? ''}'),
                          ))
                      .toList(),
                  onChanged: (v) => setSheetState(() => tenancyId = v ?? tenancyId),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(controller: startCtrl, decoration: const InputDecoration(labelText: 'Period Start')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(controller: endCtrl, decoration: const InputDecoration(labelText: 'Period End')),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(controller: dueCtrl, decoration: const InputDecoration(labelText: 'Due Date (YYYY-MM-DD)')),
                const SizedBox(height: 8),
                TextField(
                  controller: extraDescCtrl,
                  decoration: const InputDecoration(labelText: 'Extra Item Description (Optional, e.g. Water)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: extraAmtCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Extra Item Amount (₹)'),
                ),
                SwitchListTile(
                  title: const Text('Include Maintenance Charge'),
                  value: includeMaint,
                  onChanged: (v) => setSheetState(() => includeMaint = v),
                ),
                SwitchListTile(
                  title: const Text('Carry Forward Previous Outstanding'),
                  value: includePrev,
                  onChanged: (v) => setSheetState(() => includePrev = v),
                ),
                SwitchListTile(
                  title: const Text('Approve & Publish Immediately'),
                  value: publishNow,
                  onChanged: (v) => setSheetState(() => publishNow = v),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          setSheetState(() => saving = true);
                          try {
                            final extraRupees = num.tryParse(extraAmtCtrl.text.trim()) ?? 0;
                            await ref.read(apiClientProvider).post('/bills', data: {
                              'tenancyId': tenancyId,
                              'billingPeriodStart': startCtrl.text.trim(),
                              'billingPeriodEnd': endCtrl.text.trim(),
                              'dueDate': dueCtrl.text.trim(),
                              'includeBaseRent': true,
                              'includeMaintenance': includeMaint,
                              'includePreviousOutstanding': includePrev,
                              'publishImmediately': publishNow,
                              if (extraRupees > 0 && extraDescCtrl.text.trim().isNotEmpty)
                                'extraItems': [
                                  {
                                    'itemType': 'EXTRA_CHARGE',
                                    'description': extraDescCtrl.text.trim(),
                                    'quantity': 1,
                                    'unitRatePaise': (extraRupees * 100).round(),
                                  }
                                ],
                            });
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } on ApiException catch (e) {
                            if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                          } finally {
                            if (ctx.mounted) setSheetState(() => saving = false);
                          }
                        },
                  child: Text(saving ? 'Generating…' : 'Create Bill'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (created == true) {
      ref.invalidate(ownerBillsProvider(_statusFilter));
      ref.invalidate(ownerOverviewProvider(null));
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncBills = ref.watch(ownerBillsProvider(_statusFilter));
    const statuses = ['ALL', 'DRAFT', 'PUBLISHED', 'PARTIALLY_PAID', 'PAID', 'OVERDUE'];

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateBillSheet,
        icon: const Icon(Icons.add),
        label: const Text('New Bill'),
      ),
      body: Column(
        children: [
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
              onRefresh: () => ref.refresh(ownerBillsProvider(_statusFilter).future),
              child: asyncBills.when(
                loading: () => const LoadingStateView(label: 'Loading bills…'),
                error: (e, _) => ListView(
                  padding: const EdgeInsets.all(16),
                  children: [ErrorStateCard(error: e, onRetry: () => ref.invalidate(ownerBillsProvider(_statusFilter)))],
                ),
                data: (bills) => ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () async {
                            final now = DateTime.now();
                            try {
                              final res = await ref.read(apiClientProvider).post('/bills/bulk-generate', data: {
                                'billingYear': now.year,
                                'billingMonth': now.month,
                                'includeMaintenance': true,
                                'publishImmediately': false,
                              });
                              ref.invalidate(ownerBillsProvider(_statusFilter));
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Generated ${res['generatedCount'] ?? 0} draft bills')),
                                );
                              }
                            } on ApiException catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
                              }
                            }
                          },
                          icon: const Icon(Icons.bolt, size: 18),
                          label: const Text('Bulk Generate Due Bills'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => context.push('/owner/meters'),
                          icon: const Icon(Icons.electric_meter_outlined, size: 18),
                          label: const Text('Meters'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (bills.isEmpty)
                      const EmptyStateCard(
                        title: 'No bills in this filter',
                        description: 'Create or bulk-generate bills for your active tenancies.',
                      )
                    else
                      ...bills.map(
                        (b) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Card(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () async {
                                await context.push('/bills/${b.id}');
                                ref.invalidate(ownerBillsProvider(_statusFilter));
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(14),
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
                                    Text('${b.tenantName ?? ''} · ${b.unitNumber ?? ''} · Due ${formatDateShort(b.dueDate)}'),
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('Total: ${formatInrFromPaise(b.totalAmountPaise)}'),
                                        Text(
                                          'Due: ${formatInrFromPaise(b.outstandingAmountPaise)}',
                                          style: const TextStyle(fontWeight: FontWeight.w700),
                                        ),
                                      ],
                                    ),
                                    if (b.status == 'DRAFT') ...[
                                      const SizedBox(height: 10),
                                      OutlinedButton(
                                        onPressed: () async {
                                          await ref.read(apiClientProvider).post('/bills/${b.id}/approve-publish');
                                          ref.invalidate(ownerBillsProvider(_statusFilter));
                                        },
                                        child: const Text('Approve & Publish Bill'),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
