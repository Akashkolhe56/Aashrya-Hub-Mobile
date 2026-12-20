import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../theme/app_theme.dart';

final adminOverviewProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  return ref.read(apiClientProvider).get('/admin/reports/overview');
});

final adminWebhooksProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final res = await ref.read(apiClientProvider).get('/admin/webhooks/events');
  final raw = (res['events'] as List<dynamic>?) ?? const [];
  return raw.cast<Map<String, dynamic>>();
});

final adminOwnersProvider = FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>((ref, search) async {
  final res = await ref.read(apiClientProvider).get(
    '/admin/owners',
    query: {if (search.trim().isNotEmpty) 'search': search.trim()},
  );
  final raw = (res['items'] as List<dynamic>?) ?? const [];
  return raw.cast<Map<String, dynamic>>();
});

final adminTenantsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final res = await ref.read(apiClientProvider).get('/admin/tenants');
  final raw = (res['items'] as List<dynamic>?) ?? const [];
  return raw.cast<Map<String, dynamic>>();
});

final adminTicketsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final res = await ref.read(apiClientProvider).get('/admin/support/tickets');
  final raw = (res['tickets'] as List<dynamic>?) ?? const [];
  return raw.cast<Map<String, dynamic>>();
});

final adminAuditLogsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final res = await ref.read(apiClientProvider).get('/admin/audit-logs');
  final raw = (res['items'] as List<dynamic>?) ?? const [];
  return raw.cast<Map<String, dynamic>>();
});

class AdminHomeShell extends ConsumerStatefulWidget {
  const AdminHomeShell({super.key});

  @override
  ConsumerState<AdminHomeShell> createState() => _AdminHomeShellState();
}

class _AdminHomeShellState extends ConsumerState<AdminHomeShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    const pages = [
      _AdminOverviewTab(),
      _AdminAccountsTab(),
      _AdminSupportAuditTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _tabIndex == 0
              ? 'Platform Oversight'
              : _tabIndex == 1
                  ? 'Accounts (Owners & Tenants)'
                  : 'Support & Audit Logs',
        ),
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => ref.read(authNotifierProvider.notifier).logout(),
          ),
        ],
      ),
      body: SafeArea(child: pages[_tabIndex]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.monitor_heart_outlined), label: 'Platform'),
          NavigationDestination(icon: Icon(Icons.manage_accounts_outlined), label: 'Accounts'),
          NavigationDestination(icon: Icon(Icons.policy_outlined), label: 'Support & Audit'),
        ],
      ),
    );
  }
}

class _AdminOverviewTab extends ConsumerWidget {
  const _AdminOverviewTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overviewAsync = ref.watch(adminOverviewProvider);
    final webhooksAsync = ref.watch(adminWebhooksProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(adminOverviewProvider);
        ref.invalidate(adminWebhooksProvider);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          overviewAsync.when(
            loading: () => const LoadingStateView(label: 'Loading platform telemetry…'),
            error: (e, _) => ErrorStateCard(error: e, onRetry: () => ref.invalidate(adminOverviewProvider)),
            data: (data) => GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.4,
              children: [
                KpiCard(label: 'Owners', value: '${data['totalOwners'] ?? 0}'),
                KpiCard(label: 'Tenants', value: '${data['totalTenants'] ?? 0}'),
                KpiCard(
                  label: 'Properties',
                  value: '${data['totalProperties'] ?? 0}',
                  subtitle: '${data['totalRentalUnits'] ?? 0} rental units',
                ),
                KpiCard(
                  label: 'Active Subs',
                  value: '${data['activeSubscriptions'] ?? 0}',
                  subtitle: '${data['expiredSubscriptions'] ?? 0} expired',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('Recent Gateway Webhooks', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          webhooksAsync.when(
            loading: () => const LoadingStateView(label: 'Loading webhooks…'),
            error: (e, _) => ErrorStateCard(error: e, onRetry: () => ref.invalidate(adminWebhooksProvider)),
            data: (events) => events.isEmpty
                ? const EmptyStateCard(
                    title: 'No webhook events yet',
                    description: 'Signed Cashfree/Razorpay webhook events appear here.',
                  )
                : Column(
                    children: events.take(15).map((ev) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text('${ev['provider'] ?? ''} · ${ev['eventType'] ?? ''}'),
                          subtitle: Text(
                            'Sig valid: ${ev['signatureValid']} · ${formatDateShort(ev['createdAt'] as String?)}',
                          ),
                          trailing: StatusBadge(status: (ev['processingStatus'] as String?) ?? 'UNKNOWN'),
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }
}

class _AdminAccountsTab extends ConsumerStatefulWidget {
  const _AdminAccountsTab();

  @override
  ConsumerState<_AdminAccountsTab> createState() => _AdminAccountsTabState();
}

class _AdminAccountsTabState extends ConsumerState<_AdminAccountsTab> {
  final _searchCtrl = TextEditingController();
  bool _showTenants = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleOwnerStatus(Map<String, dynamic> owner) async {
    final isSuspended = owner['status'] == 'SUSPENDED';
    final userId = owner['id'] as String;
    try {
      if (isSuspended) {
        await ref.read(apiClientProvider).post('/admin/owners/$userId/restore');
      } else {
        await ref.read(apiClientProvider).post(
          '/admin/owners/$userId/suspend',
          data: {'reason': 'Suspended via Private Super Admin Console'},
        );
      }
      ref.invalidate(adminOwnersProvider(_searchCtrl.text));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ownersAsync = ref.watch(adminOwnersProvider(_searchCtrl.text));
    final tenantsAsync = ref.watch(adminTenantsProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Property Owners')),
              ButtonSegment(value: true, label: Text('Tenants')),
            ],
            selected: {_showTenants},
            onSelectionChanged: (s) => setState(() => _showTenants = s.first),
          ),
        ),
        if (!_showTenants)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                labelText: 'Search Owners (name, business, email)',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () => setState(() {}),
                ),
              ),
              onSubmitted: (_) => setState(() {}),
            ),
          ),
        Expanded(
          child: !_showTenants
              ? RefreshIndicator(
                  onRefresh: () => ref.refresh(adminOwnersProvider(_searchCtrl.text).future),
                  child: ownersAsync.when(
                    loading: () => const LoadingStateView(label: 'Loading owners…'),
                    error: (e, _) => ErrorStateCard(
                      error: e,
                      onRetry: () => ref.invalidate(adminOwnersProvider(_searchCtrl.text)),
                    ),
                    data: (owners) => ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: owners.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final o = owners[idx];
                        final isSuspended = o['status'] == 'SUSPENDED';
                        return Card(
                          child: ListTile(
                            title: Text((o['fullName'] ?? o['email'] ?? o['id']) as String,
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text(
                              '${o['email'] ?? o['phone'] ?? ''} · Props ${o['propertiesCount'] ?? 0} · GW ${o['gatewayStatus'] ?? ''}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                StatusBadge(status: (o['status'] as String?) ?? 'ACTIVE'),
                                IconButton(
                                  tooltip: isSuspended ? 'Restore account' : 'Suspend account',
                                  icon: Icon(
                                    isSuspended ? Icons.restore_rounded : Icons.block_rounded,
                                    color: isSuspended ? AppColors.success : AppColors.danger,
                                  ),
                                  onPressed: () => _toggleOwnerStatus(o),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => ref.refresh(adminTenantsProvider.future),
                  child: tenantsAsync.when(
                    loading: () => const LoadingStateView(label: 'Loading tenants…'),
                    error: (e, _) => ErrorStateCard(error: e, onRetry: () => ref.invalidate(adminTenantsProvider)),
                    data: (tenants) => ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: tenants.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final t = tenants[idx];
                        return Card(
                          child: ListTile(
                            title: Text((t['fullName'] ?? t['email'] ?? t['id']) as String,
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text(
                              '${t['email'] ?? t['phone'] ?? ''} · Active Tenancies ${t['activeTenanciesCount'] ?? 0}',
                            ),
                            trailing: StatusBadge(status: (t['status'] as String?) ?? 'ACTIVE'),
                          ),
                        );
                      },
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _AdminSupportAuditTab extends ConsumerWidget {
  const _AdminSupportAuditTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticketsAsync = ref.watch(adminTicketsProvider);
    final logsAsync = ref.watch(adminAuditLogsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(adminTicketsProvider);
        ref.invalidate(adminAuditLogsProvider);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Support Tickets', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ticketsAsync.when(
            loading: () => const LoadingStateView(label: 'Loading support tickets…'),
            error: (e, _) => ErrorStateCard(error: e, onRetry: () => ref.invalidate(adminTicketsProvider)),
            data: (tickets) => tickets.isEmpty
                ? const EmptyStateCard(title: 'No support tickets', description: 'Customer tickets appear here.')
                : Column(
                    children: tickets.take(15).map((t) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text('${t['subject'] ?? ''} (${t['creatorRole'] ?? ''})'),
                          subtitle: Text('${t['creatorEmail'] ?? ''}\n${t['description'] ?? ''}'),
                          isThreeLine: true,
                          trailing: StatusBadge(status: (t['status'] as String?) ?? 'OPEN'),
                          onTap: () async {
                            await ref.read(apiClientProvider).patch(
                              '/admin/support/tickets/${t['id']}',
                              data: {'status': t['status'] == 'RESOLVED' ? 'CLOSED' : 'RESOLVED'},
                            );
                            ref.invalidate(adminTicketsProvider);
                          },
                        ),
                      );
                    }).toList(),
                  ),
          ),
          const SizedBox(height: 16),
          const Text('Recent Audit Logs', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          logsAsync.when(
            loading: () => const LoadingStateView(label: 'Loading audit logs…'),
            error: (e, _) => ErrorStateCard(error: e, onRetry: () => ref.invalidate(adminAuditLogsProvider)),
            data: (logs) => Column(
              children: logs.take(20).map((l) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    dense: true,
                    title: Text('${l['action'] ?? ''} (${l['entityType'] ?? ''})'),
                    subtitle: Text('${l['actorRole'] ?? ''} · ${formatDateShort(l['createdAt'] as String?)}'),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
