import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'firebase_options.dart';
import 'shared/admin_router.dart';
import 'shared/admin_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Every font is bundled, so a missing one fails here instead of on someone's phone.
  GoogleFonts.config.allowRuntimeFetching = false;
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await HiveService().init(); // the shared login keeps its profile there
  await initSupabase();

  runApp(const ProviderScope(retry: retryNetwork, child: AdminApp()));
}

class AdminApp extends ConsumerWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(adminRouterProvider);
    // No ScreenUtilInit — the console sizes in logical pixels (ADR-0007).
    return MaterialApp.router(
      title: 'Mapalus Super Admin',
      debugShowCheckedModeBanner: false,
      theme: adminLightTheme,
      darkTheme: adminDarkTheme,
      themeMode: ref.watch(currentThemeModeProvider),
      routerConfig: router,
    );
  }
}
