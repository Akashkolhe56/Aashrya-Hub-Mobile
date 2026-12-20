import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../theme/app_theme.dart';

final notificationsListProvider =
    FutureProvider.autoDispose<({int unreadCount, List<NotificationModel> items})>((ref) async {
  final res = await ref.read(apiClientProvider).get('/notifications');
  final raw = (res['items'] as List<dynamic>?) ?? (res['notifications'] as List<dynamic>?) ?? const [];
  return (
    unreadCount: (res['unreadCount'] as num?)?.toInt() ?? 0,
    items: raw.map((e) => NotificationModel.fromJson(e as Map<String, dynamic>)).toList(),
  );
});

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _openPreferencesSheet(BuildContext context, WidgetRef ref) async {
    Map<String, dynamic> prefs = {};
    try {
      final res = await ref.read(apiClientProvider).get('/notifications/preferences');
      prefs = (res['preferences'] as Map<String, dynamic>?) ?? {};
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e is ApiException ? e.message : 'Unable to load preferences')),
        );
      }
      return;
    }
    if (!context.mounted) return;

    bool inApp = prefs['inAppEnabled'] == true;
    bool email = prefs['emailEnabled'] == true;
    bool sms = prefs['smsEnabled'] == true;
    bool push = prefs['pushEnabled'] == true;
    bool whatsapp = prefs['whatsappEnabled'] == true;
    bool saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Notification Preferences',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                title: const Text('In-App Notifications'),
                value: inApp,
                onChanged: (v) => setSheetState(() => inApp = v),
              ),
              SwitchListTile(
                title: const Text('Email Alerts'),
                value: email,
                onChanged: (v) => setSheetState(() => email = v),
              ),
              SwitchListTile(
                title: const Text('SMS Alerts'),
                value: sms,
                onChanged: (v) => setSheetState(() => sms = v),
              ),
              SwitchListTile(
                title: const Text('Mobile Push Notifications'),
                value: push,
                onChanged: (v) => setSheetState(() => push = v),
              ),
              SwitchListTile(
                title: const Text('WhatsApp Rent Reminders'),
                subtitle: const Text('Requires explicit consent & Business template approval'),
                value: whatsapp,
                onChanged: (v) => setSheetState(() => whatsapp = v),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        setSheetState(() => saving = true);
                        try {
                          await ref.read(apiClientProvider).put('/notifications/preferences', data: {
                            'inAppEnabled': inApp,
                            'emailEnabled': email,
                            'smsEnabled': sms,
                            'pushEnabled': push,
                            'whatsappEnabled': whatsapp,
                            if (whatsapp) 'whatsappConsentGranted': true,
                          });
                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Notification preferences saved.')),
                            );
                          }
                        } on ApiException catch (e) {
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                          }
                        } finally {
                          if (ctx.mounted) setSheetState(() => saving = false);
                        }
                      },
                child: Text(saving ? 'Saving…' : 'Save Preferences'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(notificationsListProvider);
    final isOffline = ref.watch(isOfflineProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Notification Preferences',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => _openPreferencesSheet(context, ref),
          ),
          IconButton(
            tooltip: 'Mark All Read',
            icon: const Icon(Icons.done_all_rounded),
            onPressed: () async {
              try {
                await ref.read(apiClientProvider).post('/notifications/read-all');
                ref.invalidate(notificationsListProvider);
              } on ApiException catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
                }
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (isOffline) OfflineBanner(onRetry: () => ref.invalidate(notificationsListProvider)),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(notificationsListProvider.future),
              child: asyncData.when(
                loading: () => const LoadingStateView(label: 'Loading notifications…'),
                error: (err, _) => ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ErrorStateCard(error: err, onRetry: () => ref.invalidate(notificationsListProvider)),
                  ],
                ),
                data: (data) {
                  if (data.items.isEmpty) {
                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: const [
                        EmptyStateCard(
                          title: 'All caught up',
                          description: 'Rent reminders, bill publications, and payment confirmations appear here.',
                        ),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: data.items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final n = data.items[idx];
                      return Card(
                        color: n.isRead ? AppColors.surface : AppColors.tealSoft,
                        child: ListTile(
                          title: Text(
                            n.title,
                            style: TextStyle(
                              fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700,
                            ),
                          ),
                          subtitle: Text('${n.body}\n${formatDateShort(n.createdAt)}'),
                          isThreeLine: true,
                          trailing: n.isRead ? null : const StatusBadge(status: 'NEW'),
                          onTap: n.isRead
                              ? null
                              : () async {
                                  await ref.read(apiClientProvider).patch('/notifications/${n.id}/read');
                                  ref.invalidate(notificationsListProvider);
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
