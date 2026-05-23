import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/providers/providers.dart';
import '../presentation/screens/auth/merchant_login_screen.dart';
import '../presentation/screens/auth/merchant_otp_screen.dart';
import '../presentation/screens/onboarding/merchant_onboarding_screen.dart';
import '../presentation/screens/dashboard/merchant_shell.dart';
import '../presentation/screens/dashboard/dashboard_screen.dart';
import '../presentation/screens/requests/requests_screen.dart';
import '../presentation/screens/broadcast/create_offer_screen.dart';
import '../presentation/screens/analytics/analytics_screen.dart';
import '../presentation/screens/profile/merchant_profile_screen.dart';

class MerchantRouter {
  static GoRouter build(AuthProvider auth) {
    return GoRouter(
      initialLocation: '/m-login',
      routes: [
        GoRoute(
          path: '/m-login',
          builder: (_, __) => const MerchantLoginScreen(),
        ),
        GoRoute(
          path: '/m-otp',
          builder: (ctx, state) => MerchantOtpScreen(
            phone: state.extra as String? ?? '',
          ),
        ),
        GoRoute(
          path: '/m-onboarding',
          builder: (ctx, state) {
            final step = int.tryParse(
                    state.uri.queryParameters['step'] ?? '1') ??
                1;
            return MerchantOnboardingScreen(initialStep: step);
          },
        ),
        ShellRoute(
          builder: (ctx, state, child) => MerchantShell(child: child),
          routes: [
            GoRoute(
              path: '/m-dashboard',
              builder: (_, __) => const DashboardScreen(),
            ),
            GoRoute(
              path: '/m-requests',
              builder: (_, __) => const RequestsScreen(),
            ),
            GoRoute(
              path: '/m-offer',
              builder: (_, __) => const CreateOfferScreen(),
            ),
            GoRoute(
              path: '/m-analytics',
              builder: (_, __) => const AnalyticsScreen(),
            ),
            GoRoute(
              path: '/m-profile',
              builder: (_, __) => const MerchantProfileScreen(),
            ),
          ],
        ),
      ],
    );
  }
}
