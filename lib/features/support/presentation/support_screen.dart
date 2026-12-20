import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/widgets/app_widgets.dart';

final supportTicketsProvider = FutureProvider.autoDispose<List<SupportTicketModel>>((ref) async {
  final res = await ref.read(apiClientProvider).get('/support/tickets');
  final raw = (res['tickets'] as List<dynamic>?) ?? const [];
  return raw.map((e) => SupportTicketModel.fromJson(e as Map<String, dynamic>)).toList();
});

class SupportScreen extends ConsumerStatefulWidget {
  const SupportScreen({super.key});

  @override
  ConsumerState<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends ConsumerState<SupportScreen> {
  Future<void> _openCreateTicketSheet() async {
    final subjectCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String category = 'GENERAL';
    String priority = 'MEDIUM';
    bool submitting = false;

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
                const Text('Contact Support', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    DropdownMenuItem(value: 'GENERAL', child: Text('General Inquiry')),
                    DropdownMenuItem(value: 'BILLING', child: Text('Billing')),
                    DropdownMenuItem(value: 'PAYMENT', child: Text('Payments & Settlement')),
                    DropdownMenuItem(value: 'ACCOUNT', child: Text('Account & Access')),
                    DropdownMenuItem(value: 'TECHNICAL', child: Text('Technical Issue')),
                  ],
                  onChanged: (v) => setSheetState(() => category = v ?? 'GENERAL'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: priority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: const [
                    DropdownMenuItem(value: 'LOW', child: Text('Low')),
                    DropdownMenuItem(value: 'MEDIUM', child: Text('Medium')),
                    DropdownMenuItem(value: 'HIGH', child: Text('High')),
                    DropdownMenuItem(value: 'URGENT', child: Text('Urgent')),
                  ],
                  onChanged: (v) => setSheetState(() => priority = v ?? 'MEDIUM'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: subjectCtrl,
                  decoration: const InputDecoration(labelText: 'Subject'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Describe your issue'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: submitting
                      ? null
                      : () async {
                          if (subjectCtrl.text.trim().length < 3 || descCtrl.text.trim().length < 5) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(content: Text('Please enter a subject and description.')),
                            );
                            return;
                          }
                          setSheetState(() => submitting = true);
                          try {
                            await ref.read(apiClientProvider).post('/support/tickets', data: {
                              'category': category,
                              'priority': priority,
                              'subject': subjectCtrl.text.trim(),
                              'description': descCtrl.text.trim(),
                            });
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } on ApiException catch (e) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                            }
                          } finally {
                            if (ctx.mounted) setSheetState(() => submitting = false);
                          }
                        },
                  child: Text(submitting ? 'Submitting…' : 'Submit Support Ticket'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (created == true) {
      ref.invalidate(supportTicketsProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncTickets = ref.watch(supportTicketsProvider);
    final isOffline = ref.watch(isOfflineProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateTicketSheet,
        icon: const Icon(Icons.add),
        label: const Text('New Ticket'),
      ),
      body: Column(
        children: [
          if (isOffline) OfflineBanner(onRetry: () => ref.invalidate(supportTicketsProvider)),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(supportTicketsProvider.future),
              child: asyncTickets.when(
                loading: () => const LoadingStateView(label: 'Loading support tickets…'),
                error: (err, _) => ListView(
                  padding: const EdgeInsets.all(16),
                  children: [ErrorStateCard(error: err, onRetry: () => ref.invalidate(supportTicketsProvider))],
                ),
                data: (tickets) {
                  if (tickets.isEmpty) {
                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: const [
                        EmptyStateCard(
                          title: 'No support tickets',
                          description: 'Raise a ticket for billing, payment, or account assistance.',
                        ),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                    itemCount: tickets.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final t = tickets[idx];
                      return Card(
                        child: ListTile(
                          title: Text(t.subject, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            '${t.category} · ${t.priority} · ${formatDateShort(t.createdAt)}\n${t.description}',
                          ),
                          isThreeLine: true,
                          trailing: StatusBadge(status: t.status),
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
