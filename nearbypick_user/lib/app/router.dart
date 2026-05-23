import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/providers/providers.dart';
import '../presentation/screens/splash_screen.dart';
import '../presentation/screens/onboarding_carousel_screen.dart';
import '../presentation/screens/login_screen.dart';
import '../presentation/screens/otp_screen.dart';
import '../presentation/screens/role_selection_screen.dart';
import '../presentation/screens/onboarding/onboarding_screen.dart';
import '../presentation/screens/home/home_shell.dart';
import '../presentation/screens/home/home_screen.dart';
import '../presentation/screens/search/search_screen.dart';
import '../presentation/screens/search/broadcast_screen.dart';
import '../presentation/screens/shops/shop_detail_screen.dart';
import '../presentation/screens/reservations/reserve_screen.dart';
import '../presentation/screens/reservations/reservations_screen.dart';
import '../presentation/screens/offers/offers_screen.dart';
import '../presentation/screens/notifications/notifications_screen.dart';
import '../presentation/screens/profile/profile_screen.dart';

class AppRouter {
  static GoRouter build(AuthProvider auth) {
    return GoRouter(
      initialLocation: '/splash',
      redirect: (context, state) {
        final loggedIn = auth.isLoggedIn;
        final onSplash = state.matchedLocation == '/splash';
        if (onSplash) return null; // Always allow splash
        return null;
      },
      routes: [
        GoRoute(
          path: '/splash',
          name: 'splash',
          builder: (_, __) => const SplashScreen(),
        ),
        GoRoute(
          path: '/onboarding-carousel',
          name: 'onboarding-carousel',
          builder: (_, __) => const OnboardingCarouselScreen(),
        ),
        GoRoute(
          path: '/login',
          name: 'login',
          builder: (_, __) => const LoginScreen(),
        ),
        GoRoute(
          path: '/otp',
          name: 'otp',
          builder: (ctx, state) {
            final phone = state.extra as String? ?? '';
            return OtpScreen(phone: phone);
          },
        ),
        GoRoute(
          path: '/role-selection',
          name: 'role-selection',
          builder: (_, __) => const RoleSelectionScreen(),
        ),
        GoRoute(
          path: '/onboarding',
          name: 'onboarding',
          builder: (ctx, state) {
            final step = int.tryParse(state.uri.queryParameters['step'] ?? '1') ?? 1;
            return OnboardingScreen(initialStep: step);
          },
        ),
        // Home shell with bottom nav
        ShellRoute(
          builder: (context, state, child) => HomeShell(child: child),
          routes: [
            GoRoute(
              path: '/home',
              name: 'home',
              builder: (_, __) => const HomeScreen(),
            ),
            GoRoute(
              path: '/search',
              name: 'search',
              builder: (_, __) => const SearchScreen(),
            ),
            GoRoute(
              path: '/reservations',
              name: 'reservations',
              builder: (_, __) => const ReservationsScreen(),
            ),
            GoRoute(
              path: '/offers',
              name: 'offers',
              builder: (_, __) => const OffersScreen(),
            ),
            GoRoute(
              path: '/profile',
              name: 'profile',
              builder: (_, __) => const ProfileScreen(),
            ),
          ],
        ),
        // Non-shell routes
        GoRoute(
          path: '/broadcast/:broadcastId',
          name: 'broadcast',
          builder: (ctx, state) => BroadcastScreen(
            broadcastId: state.pathParameters['broadcastId']!,
          ),
        ),
        GoRoute(
          path: '/shop/:merchantId',
          name: 'shop-detail',
          builder: (ctx, state) => ShopDetailScreen(
            merchantId: state.pathParameters['merchantId']!,
          ),
        ),
        GoRoute(
          path: '/reserve',
          name: 'reserve',
          builder: (ctx, state) {
            final args = state.extra as Map<String, dynamic>? ?? {};
            return ReserveScreen(
              merchantId: args['merchantId'] as String? ?? '',
              broadcastId: args['broadcastId'] as String? ?? '',
              proposedPrice: args['proposedPrice'] as double?,
              merchantMessage: args['merchantMessage'] as String? ?? '',
            );
          },
        ),
        GoRoute(
          path: '/notifications',
          name: 'notifications',
          builder: (_, __) => const NotificationsScreen(),
        ),
      ],
    );
  }
}
