import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_theme.dart';
import '../../core/providers/providers.dart';
import '../../core/models/models.dart';
import '../../core/services/firebase_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OtpScreen extends StatefulWidget {
  final String phone;
  const OtpScreen({super.key, required this.phone});
  @override
  State<OtpScreen> createState() => _State();
}

class _State extends State<OtpScreen> {
  final List<TextEditingController> _ctrls = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _nodes = List.generate(6, (_) => FocusNode());
  int _countdown = 60;
  Timer? _timer;
  bool _canResend = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) => _nodes[0].requestFocus());
  }

  void _startTimer() {
    _countdown = 60;
    _canResend = false;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_countdown <= 1) {
        t.cancel();
        setState(() => _canResend = true);
      } else {
        setState(() => _countdown--);
      }
    });
  }

  String get _otp => _ctrls.map((c) => c.text).join();

  void _onChanged(int idx, String val) {
    if (val.isNotEmpty && idx < 5) {
      _nodes[idx + 1].requestFocus();
    } else if (val.isEmpty && idx > 0) {
      _nodes[idx - 1].requestFocus();
    }
    if (_otp.length == 6) _verify();
  }

  Future<void> _verify() async {
    final auth = context.read<AuthProvider>();
    final cred = await auth.verifyOtp(_otp);
    if (!mounted) return;

    if (cred == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Invalid OTP'), backgroundColor: AppColors.error),
      );
      // Clear OTP boxes
      for (final c in _ctrls) c.clear();
      _nodes[0].requestFocus();
      return;
    }

    final uid = cred.user!.uid;
    final userProvider = context.read<UserProvider>();
    await userProvider.loadUser(uid);
    final appUser = userProvider.user;

    if (appUser == null) {
      // New user — go to role selection
      context.go('/role-selection');
    } else if (!appUser.isOnboardingComplete) {
      context.go('/onboarding?step=1');
    } else {
      userProvider.listenToUser(uid);
      // Subscribe to FCM topics
      final fcm = FcmService();
      await fcm.requestPermission();
      final token = await fcm.getToken();
      if (token != null) {
        await FirebaseFirestore.instance.collection('users').doc(uid).update({'fcmToken': token});
      }
      context.go('/home');
    }
  }

  Future<void> _resend() async {
    final auth = context.read<AuthProvider>();
    await auth.sendOtp(widget.phone);
    _startTimer();
    setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _ctrls) c.dispose();
    for (final n in _nodes) n.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: AppColors.bgLight,
        elevation: 0,
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: SafeArea(
        child: Padding(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              Text('Verify your number', style: AppTextStyles.h2()),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text('OTP sent to ${widget.phone}', style: AppTextStyles.body(color: AppColors.textSecondary)),
                  TextButton(
                    onPressed: () => context.pop(),
                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
                    child: Text('Edit', style: AppTextStyles.caption(color: AppColors.primary)),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              // OTP boxes
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(6, (i) => _OtpBox(
                  controller: _ctrls[i],
                  focusNode: _nodes[i],
                  onChanged: (v) => _onChanged(i, v),
                )),
              ),
              const SizedBox(height: 32),
              // Resend row
              Center(
                child: _canResend
                    ? TextButton(
                        onPressed: _resend,
                        child: Text('Resend OTP', style: AppTextStyles.button(color: AppColors.primary)),
                      )
                    : Text(
                        'Resend OTP in ${_countdown}s',
                        style: AppTextStyles.body(color: AppColors.textSecondary),
                      ),
              ),
              const SizedBox(height: 32),
              // Verify button
              ElevatedButton(
                onPressed: (auth.isLoading || _otp.length < 6) ? null : _verify,
                child: auth.isLoading
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text('Verify & Continue', style: AppTextStyles.button()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final void Function(String) onChanged;
  const _OtpBox({required this.controller, required this.focusNode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 56,
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: onChanged,
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: Colors.white,
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary, width: 2),
          ),
        ),
        style: AppTextStyles.h2(),
      ),
    );
  }
}
