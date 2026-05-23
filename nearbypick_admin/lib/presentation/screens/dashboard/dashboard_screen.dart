import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/providers/providers.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminStatsProvider>().loadStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stats = context.watch<AdminStatsProvider>();
    final auth = context.watch<AdminAuthProvider>();

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => stats.loadStats(),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async => await auth.signOut(),
          ),
        ],
      ),
      body: stats.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: stats.loadStats,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.primaryDark],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Welcome back,', style: AppTextStyles.body(color: Colors.white70)),
                          const SizedBox(height: 4),
                          Text('Platform Overview', style: AppTextStyles.h1(color: Colors.white)),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('EEEE, d MMMM yyyy').format(DateTime.now()),
                            style: AppTextStyles.caption(color: Colors.white60),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Revenue highlight
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.currency_rupee, color: AppColors.success, size: 28),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Total Platform Revenue', style: AppTextStyles.label(color: AppColors.success)),
                                Text(
                                  '₹${NumberFormat('#,##,##0').format(stats.totalRevenue)}',
                                  style: AppTextStyles.h1(color: AppColors.success),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Stats grid
                    Text('Platform Stats', style: AppTextStyles.h3()),
                    const SizedBox(height: AppSpacing.sm),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: AppSpacing.sm,
                      mainAxisSpacing: AppSpacing.sm,
                      childAspectRatio: 1.4,
                      children: [
                        _StatCard(label: 'Total Users', value: '${stats.totalUsers}', icon: Icons.people, color: AppColors.primary, subtitle: 'Registered', isDark: isDark, onTap: () => context.go('/admin-users')),
                        _StatCard(label: 'Merchants', value: '${stats.totalMerchants}', icon: Icons.store, color: AppColors.accent, subtitle: 'All shops', isDark: isDark, onTap: () => context.go('/admin-merchants')),
                        _StatCard(label: 'Broadcasts', value: '${stats.totalBroadcasts}', icon: Icons.broadcast_on_personal, color: AppColors.warning, subtitle: '${stats.activeBroadcasts} active', isDark: isDark, onTap: () => context.go('/admin-broadcasts')),
                        _StatCard(label: 'Reservations', value: '${stats.totalReservations}', icon: Icons.book_online, color: AppColors.success, subtitle: 'All bookings', isDark: isDark, onTap: () => context.go('/admin-analytics')),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Alerts
                    if (stats.pendingVerification > 0) ...[
                      Text('Action Required', style: AppTextStyles.h3()),
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.pending_actions, color: AppColors.warning, size: 28),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${stats.pendingVerification} Merchant(s) Pending Verification', style: AppTextStyles.bodyMedium()),
                                  Text('Review and verify new merchant accounts', style: AppTextStyles.caption()),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () => context.go('/admin-merchants'),
                              child: const Text('Review'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),

                    // Quick actions
                    Text('Quick Actions', style: AppTextStyles.h3()),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(child: _ActionButton(label: 'Manage Users', icon: Icons.manage_accounts, onTap: () => context.go('/admin-users'), isDark: isDark)),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: _ActionButton(label: 'Verify Shops', icon: Icons.verified_outlined, onTap: () => context.go('/admin-merchants'), isDark: isDark)),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(child: _ActionButton(label: 'Live Broadcasts', icon: Icons.live_tv_outlined, onTap: () => context.go('/admin-broadcasts'), isDark: isDark)),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: _ActionButton(label: 'Analytics', icon: Icons.insights_outlined, onTap: () => context.go('/admin-analytics'), isDark: isDark)),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String subtitle;
  final bool isDark;
  final VoidCallback? onTap;

  const _StatCard({required this.label, required this.value, required this.icon, required this.color, required this.subtitle, required this.isDark, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 22),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
                  child: const Icon(Icons.arrow_forward_ios, color: AppColors.textMuted, size: 10),
                ),
              ],
            ),
            const Spacer(),
            Text(value, style: AppTextStyles.h1(color: color)),
            Text(label, style: AppTextStyles.bodyMedium()),
            Text(subtitle, style: AppTextStyles.caption()),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool isDark;

  const _ActionButton({required this.label, required this.icon, required this.onTap, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md, horizontal: AppSpacing.sm),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.primary, size: 20),
            const SizedBox(width: 8),
            Flexible(child: Text(label, style: AppTextStyles.label(), overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}
