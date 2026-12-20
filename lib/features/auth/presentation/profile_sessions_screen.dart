import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../theme/app_theme.dart';

final activeSessionsProvider = FutureProvider.autoDispose<List<SessionModel>>((ref) async {
  final res = await ref.read(apiClientProvider).get('/auth/sessions');
  final raw = (res['sessions'] as List<dynamic>?) ?? const [];
  return raw.map((e) => SessionModel.fromJson(e as Map<String, dynamic>)).toList();
});

class ProfileSessionsScreen extends ConsumerStatefulWidget {
  const ProfileSessionsScreen({super.key});

  @override
  ConsumerState<ProfileSessionsScreen> createState() => _ProfileSessionsScreenState();
}

class _ProfileSessionsScreenState extends ConsumerState<ProfileSessionsScreen> {
  final _nameCtrl = TextEditingController();
  final _businessCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _postalCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _occupationCtrl = TextEditingController();
  final _permAddrCtrl = TextEditingController();
  final _emergNameCtrl = TextEditingController();
  final _emergPhoneCtrl = TextEditingController();
  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _businessCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _postalCtrl.dispose();
    _addressCtrl.dispose();
    _occupationCtrl.dispose();
    _permAddrCtrl.dispose();
    _emergNameCtrl.dispose();
    _emergPhoneCtrl.dispose();
    super.dispose();
  }

  void _syncControllers(AuthUser? u) {
    if (_initialized || u == null) return;
    _initialized = true;
    _nameCtrl.text = u.fullName;
    _businessCtrl.text = u.businessName ?? '';
    _cityCtrl.text = u.city ?? '';
    _stateCtrl.text = u.state ?? '';
    _postalCtrl.text = u.postalCode ?? '';
    _addressCtrl.text = u.address ?? '';
    _occupationCtrl.text = u.occupation ?? '';
    _permAddrCtrl.text = u.permanentAddress ?? '';
    _emergNameCtrl.text = u.emergencyContactName ?? '';
    _emergPhoneCtrl.text = u.emergencyContactPhone ?? '';
  }

  Future<void> _saveProfile(UserRole role) async {
    if (_nameCtrl.text.trim().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Full name must be at least 2 characters.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final payload = <String, dynamic>{
        'fullName': _nameCtrl.text.trim(),
        if (_cityCtrl.text.trim().isNotEmpty) 'city': _cityCtrl.text.trim(),
        if (_stateCtrl.text.trim().isNotEmpty) 'state': _stateCtrl.text.trim(),
        if (_postalCtrl.text.trim().isNotEmpty) 'postalCode': _postalCtrl.text.trim(),
        if (_addressCtrl.text.trim().isNotEmpty) 'address': _addressCtrl.text.trim(),
      };
      if (role == UserRole.owner && _businessCtrl.text.trim().isNotEmpty) {
        payload['businessName'] = _businessCtrl.text.trim();
      }
      if (role == UserRole.tenant) {
        if (_occupationCtrl.text.trim().isNotEmpty) {
          payload['occupation'] = _occupationCtrl.text.trim();
        }
        if (_permAddrCtrl.text.trim().isNotEmpty) {
          payload['permanentAddress'] = _permAddrCtrl.text.trim();
        }
        if (_emergNameCtrl.text.trim().isNotEmpty) {
          payload['emergencyContactName'] = _emergNameCtrl.text.trim();
        }
        if (_emergPhoneCtrl.text.trim().isNotEmpty) {
          payload['emergencyContactPhone'] = _emergPhoneCtrl.text.trim();
        }
      }

      await ref.read(authNotifierProvider.notifier).updateProfile(payload);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).user;
    _syncControllers(user);
    final sessionsAsync = ref.watch(activeSessionsProvider);
    final role = user?.role ?? UserRole.tenant;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Active Sessions')),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(authNotifierProvider.notifier).refreshUserProfile();
          ref.invalidate(activeSessionsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Account Profile', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        StatusBadge(status: role == UserRole.owner ? 'OWNER' : 'TENANT'),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (user?.email != null) Text('Email: ${user!.email}', style: const TextStyle(color: AppColors.slate)),
                    if (user?.phone != null) Text('Phone: ${user!.phone}', style: const TextStyle(color: AppColors.slate)),
                    const SizedBox(height: 12),
                    TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
                    if (role == UserRole.owner) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _businessCtrl,
                        decoration: const InputDecoration(labelText: 'Business / Portfolio Name'),
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextField(controller: _addressCtrl, decoration: const InputDecoration(labelText: 'Address')),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(controller: _cityCtrl, decoration: const InputDecoration(labelText: 'City')),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(controller: _stateCtrl, decoration: const InputDecoration(labelText: 'State')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(controller: _postalCtrl, decoration: const InputDecoration(labelText: 'Postal Code')),
                    if (role == UserRole.tenant) ...[
                      const SizedBox(height: 10),
                      TextField(controller: _occupationCtrl, decoration: const InputDecoration(labelText: 'Occupation')),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _permAddrCtrl,
                        decoration: const InputDecoration(labelText: 'Permanent Address'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _emergNameCtrl,
                        decoration: const InputDecoration(labelText: 'Emergency Contact Name'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _emergPhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Emergency Contact Phone (E.164 e.g. +919876543210)',
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: _saving ? null : () => _saveProfile(role),
                      child: Text(_saving ? 'Saving…' : 'Save Profile'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Signed-In Devices', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                TextButton(
                  onPressed: () => ref.read(authNotifierProvider.notifier).logoutAllDevices(),
                  child: const Text('Sign Out All Devices', style: TextStyle(color: AppColors.danger)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            sessionsAsync.when(
              loading: () => const LoadingStateView(label: 'Loading active sessions…'),
              error: (err, _) => ErrorStateCard(error: err, onRetry: () => ref.invalidate(activeSessionsProvider)),
              data: (sessions) => Column(
                children: sessions
                    .map(
                      (s) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(s.deviceName ?? s.devicePlatform, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            '${s.devicePlatform} · Expires ${formatDateShort(s.expiresAt)}${s.ipAddress != null ? ' · ${s.ipAddress}' : ''}',
                          ),
                          trailing: s.isCurrent
                              ? const StatusBadge(status: 'ACTIVE')
                              : IconButton(
                                  tooltip: 'Revoke session',
                                  icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                                  onPressed: () async {
                                    await ref.read(apiClientProvider).delete('/auth/sessions/${s.id}');
                                    ref.invalidate(activeSessionsProvider);
                                  },
                                ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
