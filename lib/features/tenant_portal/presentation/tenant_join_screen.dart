import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../theme/app_theme.dart';
import 'tenant_home_shell.dart';

class TenantJoinScreen extends ConsumerStatefulWidget {
  const TenantJoinScreen({super.key});

  @override
  ConsumerState<TenantJoinScreen> createState() => _TenantJoinScreenState();
}

class _TenantJoinScreenState extends ConsumerState<TenantJoinScreen> {
  final _codeCtrl = TextEditingController();
  final _joiningDateCtrl = TextEditingController(
    text: DateTime.now().toIso8601String().substring(0, 10),
  );
  final _occupantsCtrl = TextEditingController(text: '1');
  final _notesCtrl = TextEditingController();
  Map<String, dynamic>? _preview;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _codeCtrl.dispose();
    _joiningDateCtrl.dispose();
    _occupantsCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookup() async {
    if (_codeCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Enter the Invitation ID shared by your Property Owner.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res = await ref
          .read(apiClientProvider)
          .get('/invitations/preview/${Uri.encodeComponent(_codeCtrl.text.trim())}');
      if (mounted) setState(() => _preview = res);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _preview = null;
          _error = e.message;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitJoin() async {
    final occupants = int.tryParse(_occupantsCtrl.text.trim()) ?? 1;
    if (occupants < 1) {
      setState(() => _error = 'Occupants count must be at least 1.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(apiClientProvider).post('/invitations/join', data: {
        'invitationCode': _codeCtrl.text.trim(),
        'joiningDate': _joiningDateCtrl.text.trim(),
        'occupantsCount': occupants,
        if (_notesCtrl.text.trim().isNotEmpty) 'notes': _notesCtrl.text.trim(),
      });
      ref.invalidate(tenantTenanciesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Joining request submitted. Upload your KYC documents next for Owner approval.'),
          ),
        );
        context.go('/tenant');
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prop = (_preview?['property'] as Map<String, dynamic>?) ?? const {};
    final unit = (_preview?['unit'] as Map<String, dynamic>?) ?? const {};

    return Scaffold(
      appBar: AppBar(title: const Text('Join With Invitation ID')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error != null) ...[
                      Text(_error!, style: const TextStyle(color: AppColors.danger)),
                      const SizedBox(height: 12),
                    ],
                    TextField(
                      controller: _codeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Owner Invitation ID',
                        hintText: 'INV-XXXXXXXX',
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _busy ? null : _lookup,
                      child: Text(_busy && _preview == null ? 'Checking…' : 'Verify Invitation'),
                    ),
                  ],
                ),
              ),
            ),
            if (_preview != null) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        (prop['name'] as String?) ?? '',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${prop['city'] ?? ''} · Unit ${((unit['unitCode'] ?? unit['unitNumber']) as String?) ?? ''}',
                        style: const TextStyle(color: AppColors.slate),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Monthly Rent: ${formatInrFromPaise((unit['monthlyRentPaise'] as num?)?.toInt())}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        'Security Deposit: ${formatInrFromPaise((unit['securityDepositPaise'] as num?)?.toInt())}',
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _joiningDateCtrl,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Preferred Joining Date',
                          suffixIcon: Icon(Icons.calendar_today_outlined),
                        ),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: DateTime.tryParse(_joiningDateCtrl.text) ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null && mounted) {
                            setState(() {
                              _joiningDateCtrl.text = picked.toIso8601String().substring(0, 10);
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _occupantsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Number of Occupants'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _notesCtrl,
                        decoration: const InputDecoration(labelText: 'Notes for Owner (Optional)'),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _busy ? null : _submitJoin,
                        child: Text(_busy ? 'Submitting…' : 'Submit Joining Request'),
                      ),
                    ],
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
