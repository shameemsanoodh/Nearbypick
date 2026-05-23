import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/providers/providers.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/models/models.dart';

class MerchantOtpScreen extends StatefulWidget {
  final String phone;
  const MerchantOtpScreen({super.key, required this.phone});
  @override
  State<MerchantOtpScreen> createState() => _MerchantOtpScreenState();
}

class _MerchantOtpScreenState extends State<MerchantOtpScreen> {
  final List<TextEditingController> _ctrl =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focus = List.generate(6, (_) => FocusNode());

  String get _otp => _ctrl.map((c) => c.text).join();

  @override
  void dispose() {
    for (final c in _ctrl) c.dispose();
    for (final f in _focus) f.dispose();
    super.dispose();
  }

  void _onChanged(String val, int idx) {
    if (val.isNotEmpty && idx < 5) {
      _focus[idx + 1].requestFocus();
    }
    if (_otp.length == 6) _verify();
  }

  Future<void> _verify() async {
    final auth = context.read<AuthProvider>();
    final merchantProv = context.read<MerchantProvider>();
    final cred = await auth.verifyOtp(_otp);
    if (cred == null || !mounted) return;

    final uid = cred.user!.uid;
    // Check if merchant profile exists
    final db = FirestoreService();
    final user = await db.getUser(uid);

    if (!mounted) return;
    if (user?.merchantId != null) {
      await merchantProv.loadMerchant(user!.merchantId!);
      if (!mounted) return;
      context.go('/m-dashboard');
    } else {
      context.go('/m-onboarding?step=1');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Verify OTP')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Enter OTP', style: AppTextStyles.h2()),
              const SizedBox(height: 8),
              Text('Sent to ${widget.phone}',
                  style: AppTextStyles.body(color: AppColors.textSecondary)),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (i) => SizedBox(
                  width: 46, height: 56,
                  child: TextField(
                    controller: _ctrl[i],
                    focusNode: _focus[i],
                    maxLength: 1,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.h2(),
                    decoration: InputDecoration(
                      counterText: '',
                      contentPadding: EdgeInsets.zero,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onChanged: (v) => _onChanged(v, i),
                  ),
                )),
              ),
              if (auth.error != null) ...[
                const SizedBox(height: 16),
                Text(auth.error!, style: AppTextStyles.body(color: AppColors.error)),
              ],
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: auth.isLoading || _otp.length < 6 ? null : _verify,
                child: auth.isLoading
                    ? const SizedBox(width: 22, height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Verify & Continue'),
              ),
              const SizedBox(height: 16),
              Center(
                child: TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('Change Number'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
