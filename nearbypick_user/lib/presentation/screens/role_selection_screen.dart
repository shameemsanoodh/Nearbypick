import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/constants/app_theme.dart';
import '../../core/providers/providers.dart';
import '../../core/models/models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});
  @override
  State<RoleSelectionScreen> createState() => _State();
}

class _State extends State<RoleSelectionScreen> {
  bool _isLoading = false;

  Future<void> _selectRole(UserRole role) async {
    setState(() => _isLoading = true);
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final phone = FirebaseAuth.instance.currentUser?.phoneNumber ?? '';

    if (role == UserRole.user) {
      // Create a partial user document
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'phone': phone,
        'role': 'user',
        'isActive': true,
        'isPremium': false,
        'searchRadius': 3.0,
        'createdAt': FieldValue.serverTimestamp(),
        'categoryPreferences': [],
        'allDevices': [],
        'appsUsed': [],
        'fcmToken': '',
        'photoUrl': '',
        'name': '',
        'address': '',
        'city': '',
        'location': const GeoPoint(0, 0),
      });
      if (mounted) context.go('/onboarding?step=1');
    } else {
      // Merchant — create partial user + show info
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'phone': phone,
        'role': 'merchant',
        'isActive': true,
        'isPremium': false,
        'createdAt': FieldValue.serverTimestamp(),
        'fcmToken': '',
        'photoUrl': '',
        'name': '',
        'address': '',
        'city': '',
        'location': const GeoPoint(0, 0),
      });
      if (mounted) {
        // Show merchant app redirect dialog
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text('You\'re a Shop Owner!', style: AppTextStyles.h3()),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.store, size: 64, color: AppColors.primary),
                const SizedBox(height: 16),
                Text(
                  'This is the Customer App.\nPlease download the NearbyPick Merchant App to manage your shop.',
                  style: AppTextStyles.body(),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  // Update role to merchant and go to merchant onboarding in same app
                  context.go('/onboarding?step=1');
                },
                child: const Text('Continue Here'),
              ),
            ],
          ),
        );
      }
    }
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgLight,
      body: SafeArea(
        child: Padding(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 48),
              Text('Who are you?', style: AppTextStyles.h1(), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text('Tell us how you want to use NearbyPick',
                  style: AppTextStyles.body(color: AppColors.textSecondary), textAlign: TextAlign.center),
              const SizedBox(height: 48),
              // Customer card
              _RoleCard(
                icon: Icons.shopping_bag_rounded,
                color: AppColors.primary,
                title: "I'm a Customer",
                subtitle: 'Find and buy from nearby local shops',
                onTap: _isLoading ? null : () => _selectRole(UserRole.user),
              ),
              const SizedBox(height: 20),
              // Shop Owner card
              _RoleCard(
                icon: Icons.store_rounded,
                color: AppColors.success,
                title: "I'm a Shop Owner",
                subtitle: 'Receive nearby customer requests and grow sales',
                onTap: _isLoading ? null : () => _selectRole(UserRole.merchant),
              ),
              const Spacer(),
              if (_isLoading) const CircularProgressIndicator(),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  const _RoleCard({required this.icon, required this.color, required this.title, required this.subtitle, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: AppDecorations.card(radius: 20),
        child: Row(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: color, size: 36),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.h3()),
                  const SizedBox(height: 4),
                  Text(subtitle, style: AppTextStyles.body(color: AppColors.textSecondary)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}
