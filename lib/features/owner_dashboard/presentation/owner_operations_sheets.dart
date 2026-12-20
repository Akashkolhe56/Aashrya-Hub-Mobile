import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../theme/app_theme.dart';

class OwnerOperationsTab extends ConsumerStatefulWidget {
  const OwnerOperationsTab({super.key});

  @override
  ConsumerState<OwnerOperationsTab> createState() => _OwnerOperationsTabState();
}

class _OwnerOperationsTabState extends ConsumerState<OwnerOperationsTab> {
  final _aiCtrl = TextEditingController();
  String? _aiResponse;
  String? _aiInteractionId;
  bool _aiRequiresApproval = false;
  bool _aiBusy = false;

  List<TenancyModel> _pendingTenancies = const [];
  List<NotificationModel> _notifications = const [];

  @override
  void initState() {
    super.initState();
    _loadOps();
  }

  @override
  void dispose() {
    _aiCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadOps() async {
    final api = ref.read(apiClientProvider);
    try {
      final tRes = await api.get('/tenancies', query: {'status': 'PENDING_APPROVAL'});
      final nRes = await api.get('/notifications');
      if (mounted) {
        setState(() {
          final rawTenancies =
              (tRes['items'] as List<dynamic>?) ?? (tRes['tenancies'] as List<dynamic>?) ?? const [];
          _pendingTenancies =
              rawTenancies.map((e) => TenancyModel.fromJson(e as Map<String, dynamic>)).toList();
          final rawNotifications =
              (nRes['items'] as List<dynamic>?) ?? (nRes['notifications'] as List<dynamic>?) ?? const [];
          _notifications =
              rawNotifications.map((e) => NotificationModel.fromJson(e as Map<String, dynamic>)).toList();
        });
      }
    } catch (_) {
      // Errors surfaced interactively on action retries.
    }
  }

  Future<void> _askAi() async {
    final q = _aiCtrl.text.trim();
    if (q.length < 2) return;
    setState(() => _aiBusy = true);
    try {
      final res = await ref.read(apiClientProvider).post('/ai/query', data: {'prompt': q});
      if (mounted) {
        setState(() {
          _aiResponse = res['answer'] as String?;
          _aiInteractionId = res['interactionId'] as String?;
          _aiRequiresApproval = res['requiresHumanApproval'] == true &&
              (res['approvalStatus'] as String?) == 'DRAFTED';
        });
        _aiCtrl.clear();
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  Future<void> _reviewAiDraft(String decision) async {
    final id = _aiInteractionId;
    if (id == null) return;
    setState(() => _aiBusy = true);
    try {
      await ref.read(apiClientProvider).post('/ai/interactions/$id/review', data: {
        'decision': decision,
      });
      if (mounted) {
        setState(() => _aiRequiresApproval = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('AI drafted action $decision.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadOps,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
                avatar: const Icon(Icons.analytics_outlined, size: 18),
                label: const Text('Reports'),
                onPressed: () => context.push('/owner/reports'),
              ),
              ActionChip(
                avatar: const Icon(Icons.folder_outlined, size: 18),
                label: const Text('Documents'),
                onPressed: () => context.push('/owner/documents'),
              ),
              ActionChip(
                avatar: const Icon(Icons.electric_meter_outlined, size: 18),
                label: const Text('Meters'),
                onPressed: () => context.push('/owner/meters'),
              ),
              ActionChip(
                avatar: const Icon(Icons.account_balance_outlined, size: 18),
                label: const Text('Rent Collection'),
                onPressed: () => context.push('/owner/rent-collection'),
              ),
              ActionChip(
                avatar: const Icon(Icons.receipt_outlined, size: 18),
                label: const Text('Expenses'),
                onPressed: () => context.push('/owner/expenses'),
              ),
              ActionChip(
                avatar: const Icon(Icons.shield_outlined, size: 18),
                label: const Text('Security Deposits'),
                onPressed: () => context.push('/deposits'),
              ),
              ActionChip(
                avatar: const Icon(Icons.build_outlined, size: 18),
                label: const Text('Maintenance'),
                onPressed: () => context.push('/maintenance'),
              ),
              ActionChip(
                avatar: const Icon(Icons.chat_bubble_outline, size: 18),
                label: const Text('Messages'),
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
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Aashrya AI Portfolio Assistant',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Queries only your Owner portfolio data through permission-scoped backend tools.',
                    style: TextStyle(color: AppColors.slate, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _aiCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Ask about rent collected, pending payments, or vacant units',
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: _aiBusy ? null : _askAi,
                    child: Text(_aiBusy ? 'Analyzing…' : 'Ask AI Assistant'),
                  ),
                  if (_aiResponse != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.tealSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(_aiResponse!, style: const TextStyle(color: AppColors.navy)),
                          if (_aiRequiresApproval) ...[
                            const SizedBox(height: 10),
                            const Text(
                              'This drafted action requires your explicit approval before execution:',
                              style: TextStyle(fontSize: 12, color: AppColors.slate, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton(
                                    onPressed: _aiBusy ? null : () => _reviewAiDraft('APPROVED'),
                                    child: const Text('Approve & Send'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: _aiBusy ? null : () => _reviewAiDraft('REJECTED'),
                                    child: const Text('Discard Draft'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Pending Tenant Joining Requests',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (_pendingTenancies.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No pending Tenant requests.'),
              ),
            )
          else
            ..._pendingTenancies.map(
              (t) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.tenantName ?? t.id, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${t.propertyName ?? ''} · Unit ${t.unitNumber ?? ''}'),
                      Text('Rent ${formatInrFromPaise(t.monthlyRentPaise)} · Joining ${formatDateShort(t.joiningDate)}'),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: () async {
                                await ref.read(apiClientProvider).post('/tenancies/${t.id}/approve');
                                _loadOps();
                              },
                              child: const Text('Approve'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => context.push('/tenancies/${t.id}'),
                              child: const Text('Inspect'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () async {
                                await ref
                                    .read(apiClientProvider)
                                    .post('/tenancies/${t.id}/reject', data: {'reason': 'Rejected by Owner'});
                                _loadOps();
                              },
                              child: const Text('Reject'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          const Text(
            'Recent Notifications',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (_notifications.isEmpty)
            const EmptyStateCard(
              title: 'All caught up',
              description: 'Rent reminders and payment submission notifications appear here.',
            )
          else
            ..._notifications.take(8).map(
                  (n) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(n.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(n.body),
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}
