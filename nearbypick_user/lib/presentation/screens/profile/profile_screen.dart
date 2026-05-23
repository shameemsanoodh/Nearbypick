import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/models/models.dart';
import '../../../core/providers/providers.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userProv = context.watch<UserProvider>();
    final authProv = context.watch<AuthProvider>();
    final user = userProv.user;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded),
            onPressed: () => context.push('/onboarding?step=1'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // ─── Avatar & Name ────────────────────────────────────────────
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                    backgroundImage: (user?.photoUrl.isNotEmpty == true)
                        ? NetworkImage(user!.photoUrl)
                        : null,
                    child: (user?.photoUrl.isNotEmpty != true)
                        ? Text(
                            (user?.name.isNotEmpty == true
                                ? user!.name[0].toUpperCase()
                                : '?'),
                            style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user?.name ?? 'User',
                    style: AppTextStyles.h2(
                        color: isDark ? Colors.white : AppColors.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?.phone ?? '',
                    style: AppTextStyles.body(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Verified User',
                      style: AppTextStyles.caption(color: AppColors.success),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // ─── Stats Row ────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                  )
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatItem(
                    value: user?.allDevices.length.toString() ?? '0',
                    label: 'Devices',
                    icon: Icons.devices_rounded,
                  ),
                  _VertDivider(),
                  _StatItem(
                    value: user?.categoryPreferences.length.toString() ?? '0',
                    label: 'Categories',
                    icon: Icons.category_rounded,
                  ),
                  _VertDivider(),
                  _StatItem(
                    value: '${user?.searchRadius.toStringAsFixed(0) ?? '3'} km',
                    label: 'Radius',
                    icon: Icons.radar_rounded,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ─── Profile Details ──────────────────────────────────────────
            _SectionCard(
              title: 'Personal Info',
              children: [
                _ProfileRow(
                    icon: Icons.person_rounded,
                    label: 'Name',
                    value: user?.name ?? '--'),
                _ProfileRow(
                    icon: Icons.phone_rounded,
                    label: 'Phone',
                    value: user?.phone ?? '--'),
                _ProfileRow(
                    icon: Icons.location_on_rounded,
                    label: 'City',
                    value: user?.city ?? '--'),
                _ProfileRow(
                    icon: Icons.home_work_rounded,
                    label: 'Home Type',
                    value: user?.homeType ?? '--'),
              ],
            ),

            const SizedBox(height: 14),

            _SectionCard(
              title: 'My Devices',
              children: (user?.allDevices.isEmpty ?? true)
                  ? [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text('No devices added',
                            style: AppTextStyles.body(
                                color: AppColors.textMuted)),
                      )
                    ]
                  : user!.allDevices
                      .map((d) => _ProfileRow(
                            icon: Icons.smartphone_rounded,
                            label: d.brand,
                            value: d.model,
                          ))
                      .toList(),
            ),

            const SizedBox(height: 14),

            _SectionCard(
              title: 'Shopping Preferences',
              children: (user?.categoryPreferences.isEmpty ?? true)
                  ? [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text('No preferences set',
                            style: AppTextStyles.body(
                                color: AppColors.textMuted)),
                      )
                    ]
                  : [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: (user?.categoryPreferences ?? [])
                              .map((c) => Chip(
                                    label: Text(c,
                                        style:
                                            const TextStyle(fontSize: 12)),
                                    backgroundColor: AppColors.primary
                                        .withValues(alpha: 0.08),
                                  ))
                              .toList(),
                        ),
                      ),
                    ],
            ),

            const SizedBox(height: 24),

            // ─── Settings ─────────────────────────────────────────────────
            _SectionCard(
              title: 'Settings',
              children: [
                _SettingsRow(
                  icon: Icons.notifications_rounded,
                  label: 'Notifications',
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/notifications'),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // ─── Sign Out ─────────────────────────────────────────────────
            OutlinedButton.icon(
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Sign Out?'),
                    content:
                        const Text('You will be redirected to the login screen.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel')),
                      ElevatedButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Sign Out')),
                    ],
                  ),
                );
                if (confirm == true && context.mounted) {
                  await authProv.signOut();
                  userProv.clear();
                  context.go('/login');
                }
              },
              icon: const Icon(Icons.logout_rounded, color: AppColors.error),
              label: const Text('Sign Out',
                  style: TextStyle(color: AppColors.error)),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                side: const BorderSide(color: AppColors.error),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),

            const SizedBox(height: 32),

            Text('NearbyPick v1.0.0',
                style: AppTextStyles.caption(color: AppColors.textMuted)),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ─── Helper Widgets ───────────────────────────────────────────────────────────
class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  const _StatItem(
      {required this.value, required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppColors.primary, size: 22),
        const SizedBox(height: 6),
        Text(value,
            style: AppTextStyles.h3(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : AppColors.textPrimary)),
        Text(label, style: AppTextStyles.caption()),
      ],
    );
  }
}

class _VertDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
        width: 1, height: 48, color: AppColors.shimmerBase);
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _SectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: AppTextStyles.label(color: AppColors.primary)),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _ProfileRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Text(label, style: AppTextStyles.caption()),
          const Spacer(),
          Text(value,
              style: AppTextStyles.body(
                  color: isDark ? Colors.white : AppColors.textPrimary)),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget trailing;
  final VoidCallback? onTap;
  const _SettingsRow({
    required this.icon,
    required this.label,
    required this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: AppTextStyles.body())),
            trailing,
          ],
        ),
      ),
    );
  }
}
