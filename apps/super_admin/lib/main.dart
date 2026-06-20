import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'firebase_options.dart';
import 'shared/admin_router.dart';
import 'shared/admin_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Integration tests pass --dart-define=useFirebaseEmulator=true. Inert in
  // shipped builds (kUseFirebaseEmulator is false). See ADR-0011.
  if (kUseFirebaseEmulator) {
    await connectFirebaseEmulators();
  }

  runApp(const ProviderScope(child: AdminApp()));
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
      theme: buildAdminTheme(),
      routerConfig: router,
    );
  }
}
