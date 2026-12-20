import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../../theme/app_theme.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _businessCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  String _role = 'OWNER';
  bool _awaitingOtp = false;
  String? _demoOtp;
  String? _error;
  bool _busy = false;
  int _resendCooldown = 0;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _nameCtrl.dispose();
    _businessCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _resendCooldown = 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _resendCooldown <= 1) {
        timer.cancel();
        if (mounted) setState(() => _resendCooldown = 0);
      } else {
        setState(() => _resendCooldown -= 1);
      }
    });
  }

  Future<void> _register() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_emailCtrl.text.trim().isEmpty && _phoneCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Enter either an email address or a phone number.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final demo = await ref.read(authNotifierProvider.notifier).register(
            fullName: _nameCtrl.text,
            role: _role,
            email: _emailCtrl.text,
            phone: _phoneCtrl.text,
            businessName: _role == 'OWNER' ? _businessCtrl.text : null,
            password: _passwordCtrl.text,
          );
      if (mounted) {
        setState(() {
          _awaitingOtp = true;
          _demoOtp = demo;
        });
        _startCooldown();
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resendOtp() async {
    if (_resendCooldown > 0 || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final hasEmail = _emailCtrl.text.trim().isNotEmpty;
      final demo = await ref.read(authNotifierProvider.notifier).resendOtp(
            channel: hasEmail ? 'email' : 'phone',
            target: hasEmail ? _emailCtrl.text.trim() : _phoneCtrl.text.trim(),
          );
      if (mounted) {
        if (demo != null) setState(() => _demoOtp = demo);
        _startCooldown();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Verification OTP re-sent.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyOtp() async {
    if (_otpCtrl.text.trim().length != 6) {
      setState(() => _error = 'Enter the 6-digit OTP code.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final hasEmail = _emailCtrl.text.trim().isNotEmpty;
      await ref.read(authNotifierProvider.notifier).verifyOtp(
            channel: hasEmail ? 'email' : 'phone',
            target: hasEmail ? _emailCtrl.text.trim() : _phoneCtrl.text.trim(),
            otpCode: _otpCtrl.text,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account verified. Sign in to continue.')),
        );
        context.go('/login');
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error != null) ...[
                      Text(_error!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
                      const SizedBox(height: 12),
                    ],
                    if (!_awaitingOtp) ...[
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'OWNER', label: Text('Property Owner')),
                          ButtonSegment(value: 'TENANT', label: Text('Tenant')),
                        ],
                        selected: {_role},
                        onSelectionChanged: (set) => setState(() => _role = set.first),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(labelText: 'Full Name'),
                        validator: (v) =>
                            (v == null || v.trim().length < 2) ? 'Enter your full name' : null,
                      ),
                      if (_role == 'OWNER') ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _businessCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Business / Portfolio Name (Optional)',
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(labelText: 'Email Address'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number (E.164)',
                          hintText: '+919876543210',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password (8+ chars, letters & number)',
                        ),
                        validator: (v) {
                          if (v == null || v.length < 8) return 'Minimum 8 characters';
                          if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
                            return 'Must contain at least 1 letter and 1 digit';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _busy ? null : _register,
                        child: Text(_busy ? 'Registering…' : 'Register & Send OTP'),
                      ),
                    ] else ...[
                      if (_demoOtp != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.tealSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Non-Prod Verification OTP: $_demoOtp',
                            style: const TextStyle(
                              color: AppColors.teal,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: _otpCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: '6-Digit Verification OTP'),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _busy ? null : _verifyOtp,
                        child: Text(_busy ? 'Verifying…' : 'Verify OTP & Complete'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: (_busy || _resendCooldown > 0) ? null : _resendOtp,
                        child: Text(
                          _resendCooldown > 0
                              ? 'Resend OTP (${_resendCooldown}s)'
                              : 'Resend OTP',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
