import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/providers/providers.dart';
import '../presentation/screens/auth/admin_login_screen.dart';
import '../presentation/screens/dashboard/admin_shell.dart';
import '../presentation/screens/dashboard/dashboard_screen.dart';
import '../presentation/screens/users/users_screen.dart';
import '../presentation/screens/merchants/merchants_screen.dart';
import '../presentation/screens/broadcasts/broadcasts_screen.dart';
import '../presentation/screens/analytics/admin_analytics_screen.dart';

class AdminRouter {
  static GoRouter build(AdminAuthProvider auth) {
    return GoRouter(
      initialLocation: '/admin-login',
      redirect: (context, state) {
        final isLoggedIn = auth.isLoggedIn;
        final isLoginPage = state.matchedLocation == '/admin-login';
        if (!isLoggedIn && !isLoginPage) return '/admin-login';
        if (isLoggedIn && isLoginPage) return '/admin-dashboard';
        return null;
      },
      refreshListenable: auth,
      routes: [
        GoRoute(
          path: '/admin-login',
          builder: (_, __) => const AdminLoginScreen(),
        ),
        ShellRoute(
          builder: (ctx, state, child) => AdminShell(child: child),
          routes: [
            GoRoute(
              path: '/admin-dashboard',
              builder: (_, __) => const DashboardScreen(),
            ),
            GoRoute(
              path: '/admin-users',
              builder: (_, __) => const UsersScreen(),
            ),
            GoRoute(
              path: '/admin-merchants',
              builder: (_, __) => const MerchantsScreen(),
            ),
            GoRoute(
              path: '/admin-broadcasts',
              builder: (_, __) => const BroadcastsScreen(),
            ),
            GoRoute(
              path: '/admin-analytics',
              builder: (_, __) => const AdminAnalyticsScreen(),
            ),
          ],
        ),
      ],
    );
  }
}
