import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_theme.dart';

class MerchantShell extends StatelessWidget {
  final Widget child;
  const MerchantShell({super.key, required this.child});

  static const _tabs = [
    _Tab(icon: Icons.dashboard_rounded,    label: 'Dashboard',  route: '/m-dashboard'),
    _Tab(icon: Icons.inbox_rounded,        label: 'Requests',   route: '/m-requests'),
    _Tab(icon: Icons.campaign_rounded,     label: 'Offer',      route: '/m-offer'),
    _Tab(icon: Icons.bar_chart_rounded,    label: 'Analytics',  route: '/m-analytics'),
    _Tab(icon: Icons.manage_accounts_rounded, label: 'Profile', route: '/m-profile'),
  ];

  int _idx(BuildContext ctx) {
    final loc = GoRouterState.of(ctx).matchedLocation;
    for (int i = 0; i < _tabs.length; i++) {
      if (loc.startsWith(_tabs[i].route)) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _idx(context),
        onTap: (i) => context.go(_tabs[i].route),
        items: _tabs
            .map((t) => BottomNavigationBarItem(
                  icon: Icon(t.icon),
                  label: t.label,
                ))
            .toList(),
      ),
    );
  }
}

class _Tab {
  final IconData icon;
  final String label;
  final String route;
  const _Tab({required this.icon, required this.label, required this.route});
}
