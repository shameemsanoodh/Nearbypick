import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/providers/providers.dart';
import 'package:provider/provider.dart';

class AdminShell extends StatefulWidget {
  final Widget child;
  const AdminShell({super.key, required this.child});
  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _selectedIndex = 0;

  final List<_NavItem> _navItems = const [
    _NavItem(path: '/admin-dashboard', icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard, label: 'Dashboard'),
    _NavItem(path: '/admin-users', icon: Icons.people_outline, activeIcon: Icons.people, label: 'Users'),
    _NavItem(path: '/admin-merchants', icon: Icons.store_outlined, activeIcon: Icons.store, label: 'Merchants'),
    _NavItem(path: '/admin-broadcasts', icon: Icons.broadcast_on_personal_outlined, activeIcon: Icons.broadcast_on_personal, label: 'Broadcasts'),
    _NavItem(path: '/admin-analytics', icon: Icons.bar_chart_outlined, activeIcon: Icons.bar_chart, label: 'Analytics'),
  ];

  void _onNavTap(int idx) {
    setState(() => _selectedIndex = idx);
    context.go(_navItems[idx].path);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final location = GoRouterState.of(context).matchedLocation;

    // Sync selected index
    for (int i = 0; i < _navItems.length; i++) {
      if (location == _navItems[i].path) {
        _selectedIndex = i;
        break;
      }
    }

    return Scaffold(
      body: widget.child,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onNavTap,
        type: BottomNavigationBarType.fixed,
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textMuted,
        selectedLabelStyle: AppTextStyles.caption(color: AppColors.primary),
        unselectedLabelStyle: AppTextStyles.caption(color: AppColors.textMuted),
        items: _navItems.map((item) => BottomNavigationBarItem(
          icon: Icon(item.icon),
          activeIcon: Icon(item.activeIcon),
          label: item.label,
        )).toList(),
      ),
    );
  }
}

class _NavItem {
  final String path;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem({required this.path, required this.icon, required this.activeIcon, required this.label});
}
