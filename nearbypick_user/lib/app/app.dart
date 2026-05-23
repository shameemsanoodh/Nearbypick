import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/providers/providers.dart';
import '../core/constants/app_theme.dart';
import 'router.dart';

class NearbyPickUserApp extends StatelessWidget {
  const NearbyPickUserApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final router = AppRouter.build(auth);
        return MaterialApp.router(
          title: 'NearbyPick',
          debugShowCheckedModeBanner: false,
          theme: buildLightTheme(),
          darkTheme: buildDarkTheme(),
          themeMode: ThemeMode.system,
          routerConfig: router,
        );
      },
    );
  }
}
