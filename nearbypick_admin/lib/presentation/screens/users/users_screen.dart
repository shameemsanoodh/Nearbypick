import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/providers/providers.dart';
import '../../../core/models/models.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});
  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminUsersProvider>().loadUsers();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ChangeNotifierProvider(
      create: (_) => AdminUsersProvider()..loadUsers(),
      child: Consumer<AdminUsersProvider>(
        builder: (context, usersProv, _) {
          return Scaffold(
            backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
            appBar: AppBar(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              title: Text('Users (${usersProv.users.length})'),
              actions: [
                IconButton(icon: const Icon(Icons.refresh), onPressed: usersProv.loadUsers),
              ],
            ),
            body: Column(
              children: [
                // Search bar
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: usersProv.setSearch,
                    style: AppTextStyles.body(color: isDark ? Colors.white : AppColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Search by name or phone...',
                      hintStyle: AppTextStyles.body(color: AppColors.textMuted),
                      prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),

                // User list
                Expanded(
                  child: usersProv.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : usersProv.users.isEmpty
                          ? Center(child: Text('No users found', style: AppTextStyles.body(color: AppColors.textMuted)))
                          : ListView.builder(
                              itemCount: usersProv.users.length,
                              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                              itemBuilder: (context, idx) {
                                final user = usersProv.users[idx];
                                return _UserCard(
                                  user: user,
                                  isDark: isDark,
                                  onToggleActive: (val) => usersProv.toggleUserActive(user.userId, val),
                                );
                              },
                            ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  final AppUser user;
  final bool isDark;
  final ValueChanged<bool> onToggleActive;

  const _UserCard({required this.user, required this.isDark, required this.onToggleActive});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.primary.withValues(alpha: 0.15),
            backgroundImage: user.photoUrl != null ? NetworkImage(user.photoUrl!) : null,
            child: user.photoUrl == null ? Text(user.name.isNotEmpty ? user.name[0].toUpperCase() : '?', style: AppTextStyles.h3(color: AppColors.primary)) : null,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.name.isNotEmpty ? user.name : 'No Name', style: AppTextStyles.bodyMedium()),
                Text(user.phone, style: AppTextStyles.caption()),
                if (user.city.isNotEmpty) Text(user.city, style: AppTextStyles.caption(color: AppColors.textMuted)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _RoleBadge(role: user.role.value),
                    const SizedBox(width: 6),
                    if (user.isPremium)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: AppColors.warning.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                        child: Text('Premium', style: AppTextStyles.caption(color: AppColors.warning)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          // Toggle
          Switch(
            value: user.isActive,
            onChanged: onToggleActive,
            activeColor: AppColors.success,
          ),
        ],
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  final String role;
  const _RoleBadge({required this.role});

  @override
  Widget build(BuildContext context) {
    final color = role == 'merchant' ? AppColors.accent : AppColors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
      child: Text(role, style: AppTextStyles.caption(color: color)),
    );
  }
}
