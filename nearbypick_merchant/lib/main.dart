import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'core/providers/providers.dart';
import 'core/constants/app_theme.dart';
import 'app/router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const NearbyPickMerchantApp());
}

class NearbyPickMerchantApp extends StatelessWidget {
  const NearbyPickMerchantApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => MerchantProvider()),
        ChangeNotifierProvider(create: (_) => NotificationsProvider()),
      ],
      child: Builder(builder: (ctx) {
        final auth = ctx.watch<AuthProvider>();
        return MaterialApp.router(
          title: 'NearbyPick Merchant',
          debugShowCheckedModeBanner: false,
          theme: buildLightTheme(),
          darkTheme: buildDarkTheme(),
          themeMode: ThemeMode.system,
          routerConfig: MerchantRouter.build(auth),
        );
      }),
    );
  }
}
